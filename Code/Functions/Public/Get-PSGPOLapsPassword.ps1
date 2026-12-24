function Get-PSGPOLapsPassword {
    <#
    .SYNOPSIS
        The LAPS password of computers: the password of their local administrator, as LAPS keeps it.
    .DESCRIPTION
        As the LAPS tab of Active Directory Users and Computers and Get-LapsADPassword: the password
        Windows LAPS keeps in the computer object (msLAPS-Password: its account, the time it was
        set, the password; msLAPS-EncryptedPassword when it is encrypted), else the one of legacy
        Microsoft LAPS (ms-Mcs-AdmPwd), and when it expires. Windows and Samba AD domains, read over
        LDAP from Windows and Linux.

        The passwords are confidential attributes: only the accounts given the right read them (by
        default, the administrators of the domain). A computer without a password the account may
        read is an error that says why. The password is a SecureString, its text with -AsPlainText.
        Each read that gives a password goes to the audit log (ReadLapsPassword), never the password.

        An encrypted password (msLAPS-EncryptedPassword, DPAPI-NG; msLAPS-EncryptedDSRMPassword for
        a domain controller) is decrypted when the account is among its readers (the policy of
        Windows LAPS names them): on Windows by the system, on Linux with the key the domain
        controller gives (GetKey of the Group Key Distribution Service, called with the Samba
        Python bindings and the Kerberos ticket of the session). Only Windows domain controllers
        give it: a Samba AD domain has no encrypted password. When it is not decrypted, an error
        says why. -IncludeHistory gives the passwords kept before it too (encrypted Windows LAPS).
    .PARAMETER Identity
        The computers: their distinguished name, account name (PC01$) or name; the objects of
        Get-PSGPOObject and Find-PSGPOObject, piped.
    .PARAMETER AsPlainText
        The password as a text, not a SecureString.
    .PARAMETER IncludeHistory
        The passwords kept before the current one too (msLAPS-EncryptedPasswordHistory), newest
        first: their IsHistory is set.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Get-PSGPOLapsPassword -Identity PAR-WS-001 -AsPlainText
    .EXAMPLE
        # Linux, Samba AD: a Kerberos ticket first
        kinit administrator@HARDENBOX.LABO
        Get-PSGPOObject -Server dc.hardenbox.labo -Container 'OU=Workstations,DC=hardenbox,DC=labo' -Type Computer |
            Where-Object LapsKind | Get-PSGPOLapsPassword -Server dc.hardenbox.labo | Format-Table ComputerName, Account, ExpirationTime, Source
    .OUTPUTS
        PSGPOTools.LapsPassword
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpolapspassword/
    .LINK
        Set-PSGPOLapsPasswordExpiration
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType('PSGPOTools.LapsPassword')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [switch]$AsPlainText,

        [switch]$IncludeHistory,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    begin {
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    }
    process {
        Use-PSGPODomainConfiguration -Directory $Directory
        try {
            $laps = $Directory.ReadLapsPassword($Directory.FindObject($Identity))
            if ($laps.DecryptionError) { throw "The LAPS password of $($laps.ComputerName) is encrypted and is not decrypted: $($laps.DecryptionError)" }
            ConvertTo-PSGPOLapsPasswordOutput -Laps $laps -AsPlainText:$AsPlainText
            if ($IncludeHistory) {
                foreach ($old in $Directory.ReadLapsPasswordHistory($laps)) {
                    if ($old.DecryptionError) { Write-Warning "A password kept before the LAPS password of $($laps.ComputerName) is not decrypted: $($old.DecryptionError)"; continue }
                    ConvertTo-PSGPOLapsPasswordOutput -Laps $old -AsPlainText:$AsPlainText
                }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOGetLapsPassword', 'ReadError', $Identity))
        }
    }
}
