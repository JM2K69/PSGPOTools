<#
    The decryption of the encrypted Windows LAPS passwords: the group key the domain controller
    gives (GetKey of the Group Key Distribution Service, [MS-GKDI]) to the accounts the protection
    descriptor of the password names, then the DPAPI-NG blob decrypted (PSGPODpapiNg.ps1).

    - Windows: the system does it all (NCryptUnprotectSecret), with the identity of the session.
    - Linux: GetKey is called with the Samba Python bindings (python3-samba, Kerberos: the ticket of
      the session), the envelope returned on the standard output, never written to a log; HGPM
      decrypts the blob itself.

    Samba AD does not serve the Group Key Distribution Service: its domains have no encrypted LAPS
    password (a client cannot encrypt one there).
#>

# How the passwords are decrypted: Auto (the system on Windows, GetKey on Linux), Gkdi (GetKey and
# HGPM, the tests), Windows.
$script:PSGPOLapsDecryption = 'Auto'

# GetKey of the domain controller, with the Kerberos ticket of the session: the GroupKeyEnvelope in
# hexadecimal on the standard output. Exit codes: 3 the account may not, 4 another HRESULT, 5 no
# Group Key Distribution Service.
$script:PSGPOGkdiGetKeyPython = @'
import sys
from samba import credentials, param, NTSTATUSError
from samba.dcerpc import gkdi, misc
server, sd_hex, root, l0, l1, l2 = sys.argv[1:7]
lp = param.LoadParm()
lp.load_default()
creds = credentials.Credentials()
creds.guess(lp)
creds.set_kerberos_state(credentials.MUST_USE_KERBEROS)
try:
    conn = gkdi.gkdi("ncacn_ip_tcp:%s[seal]" % server, lp, creds)
except NTSTATUSError as e:
    sys.stderr.write("NOSERVICE %s\n" % (e.args[1] if len(e.args) > 1 else e))
    sys.exit(5)
root_id = misc.GUID(root) if root else None
out_len, out, result = conn.GetKey(list(bytes.fromhex(sd_hex)), root_id, int(l0), int(l1), int(l2))
code = result & 0xffffffff
if code == 0x80070005:
    sys.exit(3)
if code != 0:
    sys.stderr.write("HRESULT 0x%08x\n" % code)
    sys.exit(4)
sys.stdout.write(bytes(out).hex())
'@

# The group key of a key identifier for a SID, from the domain controller of the directory (GetKey
# with the Samba Python bindings): its GroupKeyEnvelope.
function Get-PSGPOGkdiGroupKey {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Sid,
        [Parameter(Mandatory)] [hashtable]$KeyIdentifier
    )

    if ($Directory.Credential) { throw 'The encrypted LAPS passwords are decrypted with the Kerberos ticket of the session (kinit), not with -Credential.' }
    $python = Get-Command -Name 'python3' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $python) { throw 'The encrypted LAPS passwords need python3 and the Samba Python bindings on Linux (Debian/Ubuntu: apt install python3-samba).' }
    Assert-PSGPOKerberosTicket
    $sd = [System.Convert]::ToHexString((New-PSGPOGkdiSecurityDescriptor -Sid $Sid))
    $result = Invoke-PSGPONativeCommand -FilePath $python.Source -ArgumentList @('-c', $script:PSGPOGkdiGetKeyPython, $Directory.Server, $sd, $KeyIdentifier.RootKeyId.ToString(),
        "$($KeyIdentifier.L0)", "$($KeyIdentifier.L1)", "$($KeyIdentifier.L2)")
    switch ($result.ExitCode) {
        0 { return ConvertFrom-PSGPOGroupKeyEnvelope -Bytes ([System.Convert]::FromHexString((@($result.Output) -join ''))) }
        3 { throw "The account may not decrypt it: the domain controller gives its key to $Sid only (the readers of the policy of Windows LAPS)." }
        5 { throw "$($Directory.Server) does not serve the Group Key Distribution Service: the encrypted LAPS passwords need a Windows domain controller (Samba AD does not serve it)." }
        default {
            $lines = @("$($result.Error)" -split '\r?\n' | Where-Object { $_ })
            $message = if ($lines -match 'ModuleNotFoundError') { 'the Samba Python bindings are missing (Debian/Ubuntu: apt install python3-samba)' } elseif ($lines) { $lines[-1] } else { "exit code $($result.ExitCode)" }
            throw "The group key is not given by $($Directory.Server): $message"
        }
    }
}

# A DPAPI-NG blob decrypted by Windows (NCryptUnprotectSecret), with the identity of the session.
function Invoke-PSGPONCryptUnprotect {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [byte[]]$Blob)

    if (-not ('PSGPONCrypt' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class PSGPONCrypt {
    [DllImport("ncrypt.dll")]
    private static extern int NCryptUnprotectSecret(out IntPtr descriptor, int flags, byte[] blob, int blobLength, IntPtr memPara, IntPtr window, out IntPtr data, out int dataLength);
    [DllImport("ncrypt.dll")]
    private static extern int NCryptCloseProtectionDescriptor(IntPtr descriptor);
    [DllImport("kernel32.dll")]
    private static extern IntPtr LocalFree(IntPtr memory);
    public static int Unprotect(byte[] blob, out byte[] content) {
        IntPtr descriptor, data;
        int length;
        content = null;
        int status = NCryptUnprotectSecret(out descriptor, 0x40, blob, blob.Length, IntPtr.Zero, IntPtr.Zero, out data, out length);
        if (descriptor != IntPtr.Zero) { NCryptCloseProtectionDescriptor(descriptor); }
        if (status != 0) { return status; }
        content = new byte[length];
        Marshal.Copy(data, content, 0, length);
        LocalFree(data);
        return 0;
    }
}
'@
    }
    $content = $null
    $status = [PSGPONCrypt]::Unprotect($Blob, [ref]$content)
    if ($status -eq 0) { return , [byte[]]$content }
    $code = '0x{0:X8}' -f $status
    if ($code -eq '0x80070005') { throw 'The account may not decrypt it: Windows gives its key only to the readers of the policy of Windows LAPS.' }
    throw "Windows does not decrypt it: $code ($([System.ComponentModel.Win32Exception]::new($status).Message))."
}

# An encrypted Windows LAPS password (a value of msLAPS-EncryptedPassword or of its history)
# decrypted: its account, the time it was set, the password.
function Unprotect-PSGPOLapsPassword {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [byte[]]$Bytes
    )

    $laps = ConvertFrom-PSGPOLapsEncryptedBlob -Bytes $Bytes
    $method = if ($script:PSGPOLapsDecryption -ne 'Auto') { $script:PSGPOLapsDecryption } elseif ($IsWindows) { 'Windows' } else { 'Gkdi' }
    $content = if ($method -eq 'Windows') {
        Invoke-PSGPONCryptUnprotect -Blob $laps.Blob
    } else {
        $blob = ConvertFrom-PSGPODpapiNgBlob -Bytes $laps.Blob
        if (-not $blob.Sid) { throw 'The encrypted LAPS password has no SID protection descriptor.' }
        $envelope = Get-PSGPOGkdiGroupKey -Directory $Directory -Sid $blob.Sid -KeyIdentifier $blob.KeyIdentifier
        Unprotect-PSGPODpapiNgBlob -Blob $blob -Envelope $envelope
    }
    $data = ConvertFrom-PSGPOLapsDecryptedContent -Bytes $content
    if (-not $data.Updated) { $data.Updated = $laps.Updated }
    $data
}
