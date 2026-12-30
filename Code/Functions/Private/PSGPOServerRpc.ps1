<#
    What a domain controller does itself, asked over its RPC with the identity of the user:

    - the replication ([MS-DRSR], drsuapi): DsReplicaSync, a naming context replicated now from a
      source, as Active Directory Sites and Services (Replicate Now) and repadmin ask for it. Samba
      and Windows answer it alike;
    - the DNS server of Windows ([MS-DNSP], dnsserver): a zone moved to another partition, taken out
      of Active Directory to a file or put in it, the zones it keeps in files. Samba does not
      implement these operations: PSGPODnsZoneMove.ps1 moves its zones over LDAP.

    From Linux, both go through the RPC client of Samba (python3-samba): one python3 process by
    call, which reads its requests on its standard input and answers a line of JSON for each. From
    Windows, the replication through ntdsapi.dll, the client of the system (there without the RSAT);
    the DNS through the cmdlets of Microsoft (the DnsServer module of the RSAT).
#>

$script:PSGPOServerRpcScript = @'
import json
import sys

def said(error):
    args = getattr(error, "args", ())
    if len(args) == 2 and isinstance(args[0], int):
        return args[0] & 0xFFFFFFFF, str(args[1])
    return 0, str(error) or type(error).__name__

def answer(value):
    sys.stdout.write(json.dumps(value) + "\n")
    sys.stdout.flush()

def refuse(error, prefix=""):
    code, text = said(error)
    answer({"ok": False, "code": code, "message": prefix + text})

given = json.load(sys.stdin)
requests = given["requests"]
server = given["server"]
state = {}

def everything_refused(error, prefix):
    for request in requests:
        refuse(error, prefix)
    sys.exit(0)

try:
    from samba import credentials, param
    from samba.dcerpc import dnsp, dnsserver, drsuapi, misc
    from samba.drs_utils import drs_DsBind
    lp = param.LoadParm()
    lp.load_default()
    creds = credentials.Credentials()
    creds.guess(lp)
    if given.get("user"):
        creds.parse_string(given["user"])
        creds.set_password(given["password"])
    else:
        creds.set_kerberos_state(credentials.MUST_USE_KERBEROS)
except Exception as failure:
    everything_refused(failure, "The RPC client of Samba (python3-samba) is not there: ")

def replica_sync(request):
    if "drs" not in state:
        drs = drsuapi.drsuapi("ncacn_ip_tcp:%s[seal]" % server, lp, creds)
        drs.request_timeout = given["timeout"]
        state["drs"] = (drs, drs_DsBind(drs)[0])
    drs, handle = state["drs"]
    context = drsuapi.DsReplicaObjectIdentifier()
    context.dn = request["partition"]
    sync = drsuapi.DsReplicaSyncRequest1()
    sync.naming_context = context
    sync.source_dsa_guid = misc.GUID(request["source"])
    sync.options = drsuapi.DRSUAPI_DRS_WRIT_REP if request["writable"] else 0
    drs.DsReplicaSync(handle, 1, sync)
    return None

def dns():
    if "dns" not in state:
        connection = dnsserver.dnsserver("ncacn_ip_tcp:%s[seal]" % server, lp, creds)
        connection.request_timeout = given["timeout"]
        state["dns"] = connection
    return state["dns"]

version = 0x00070000

def dns_move(request):
    move = dnsserver.DNS_RPC_ZONE_CHANGE_DP()
    move.dwRpcStructureVersion = 1
    move.pszDestPartition = request["partition"]
    dns().DnssrvOperation2(version, 0, server, request["zone"], 0, "ZoneChangeDirectoryPartition",
                           dnsserver.DNSSRV_TYPEID_ZONE_CHANGE_DP, move)
    return None

def dns_convert(request):
    info = dnsserver.DNS_RPC_ZONE_CREATE_INFO_LONGHORN()
    info.dwRpcStructureVersion = 2
    info.pszZoneName = request["zone"]
    info.dwZoneType = dnsp.DNS_ZONE_TYPE_PRIMARY
    if request.get("file"):
        info.fDsIntegrated = 0
        info.pszDataFile = request["file"]
        info.dwDpFlags = 0
    else:
        info.fDsIntegrated = 1
        info.dwDpFlags = {"Legacy": dnsserver.DNS_DP_LEGACY, "Domain": dnsserver.DNS_DP_DOMAIN_DEFAULT,
                          "Forest": dnsserver.DNS_DP_FOREST_DEFAULT}[request["partition"]]
    dns().DnssrvOperation2(version, 0, server, request["zone"], 0, "ZoneTypeReset",
                           dnsserver.DNSSRV_TYPEID_ZONE_CREATE, info)
    return None

def dns_noupdate(request):
    value = dnsserver.DNS_RPC_NAME_AND_PARAM()
    value.pszNodeName = "AllowUpdate"
    value.dwParam = dnsp.DNS_ZONE_UPDATE_OFF
    dns().DnssrvOperation2(version, 0, server, request["zone"], 0, "ResetDwordProperty",
                           dnsserver.DNSSRV_TYPEID_NAME_AND_PARAM, value)
    return None

def dns_info(name):
    return dns().DnssrvQuery2(version, 0, server, name, "ZoneInfo")[1]

def dns_list(request):
    wanted = (dnsserver.DNS_ZONE_REQUEST_PRIMARY | dnsserver.DNS_ZONE_REQUEST_SECONDARY |
              dnsserver.DNS_ZONE_REQUEST_FORWARDER | dnsserver.DNS_ZONE_REQUEST_STUB |
              dnsserver.DNS_ZONE_REQUEST_FORWARD | dnsserver.DNS_ZONE_REQUEST_REVERSE |
              dnsserver.DNS_ZONE_REQUEST_NON_DS)
    zones = dns().DnssrvComplexOperation2(version, 0, server, None, "EnumZones",
                                          dnsserver.DNSSRV_TYPEID_DWORD, wanted)[1]
    found = []
    for zone in zones.ZoneArray:
        if zone.Flags & (dnsserver.DNS_RPC_ZONE_DSINTEGRATED | dnsserver.DNS_RPC_ZONE_AUTOCREATED):
            continue
        info = dns_info(zone.pszZoneName)
        found.append({"name": zone.pszZoneName, "type": int(zone.ZoneType), "file": info.pszDataFile,
                      "update": int(info.fAllowUpdate), "aging": bool(info.fAging),
                      "norefresh": int(info.dwNoRefreshInterval), "refresh": int(info.dwRefreshInterval)})
    return found

operations = {"sync": replica_sync, "move": dns_move, "convert": dns_convert, "noupdate": dns_noupdate,
              "list": dns_list}
for request in requests:
    try:
        answer({"ok": True, "result": operations[request["operation"]](request)})
    except Exception as failure:
        refuse(failure)
'@

# The names of the errors of the RPC the user may meet, in words: what to do is said with them.
$script:PSGPOServerRpcErrorText = @{
    5    = 'the access is denied: the account may not do it on this domain controller'
    120  = 'the domain controller does not implement this operation'
    1722 = 'the RPC server is unavailable: the domain controller is off, or a firewall closes its ports (TCP 135 and 49152-65535)'
    1723 = 'the RPC server is too busy'
    1753 = 'the service does not run on this domain controller'
    8437 = 'the domain controller refuses the request: one of its parameters is wrong'
    8439 = 'the distinguished name of the naming context is not one of this domain controller'
    8440 = 'the domain controller does not have this naming context'
    8442 = 'the replication failed inside the domain controller: see its event log'
    8446 = 'the domain controller is out of memory for the replication'
    8451 = 'the database of the domain controller met an error during the replication: see its event log'
    8452 = 'the domain controller does not replicate this naming context from this source'
    8453 = 'the access is denied: the account does not have the right Replication Synchronization (Replicating Directory Changes and Manage Replication Topology) on this naming context'
    8456 = 'the source does not send its changes: its outbound replication is disabled'
    8457 = 'the domain controller does not take changes: its inbound replication is disabled'
    8524 = 'the name of the source is not found in the DNS (<GUID>._msdcs.<forest>): check the DNS servers of the domain controller'
    8606 = 'an object of the change is not on the domain controller (a lingering object): see its event log'
    8614 = 'the last replication from this source is older than the tombstone lifetime: the replication from it is refused'
    9601 = 'the zone does not exist on this DNS server'
    9603 = 'the DNS server does not allow this operation on this zone'
    9607 = 'the zone is locked: the DNS server loads or transfers it now, do it again later'
    9609 = 'the zone exists already on this DNS server'
    9611 = 'the type of the zone does not allow it'
    9621 = 'the zone is shut down on this DNS server: see its event log'
    9717 = 'the DNS server cannot reach Active Directory, or is not on a domain controller'
    9718 = 'the zone exists already in Active Directory'
    9901 = 'the directory partition does not exist on this DNS server'
    9903 = 'the DNS server is not enlisted in this directory partition'
    9905 = 'the directory partition is not ready: do it again later'
}

# An error of the RPC in words, with its code and the name the server gave it.
function Get-PSGPOServerRpcErrorText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [long]$Code, [AllowEmptyString()] [string]$Message)

    if ($Code -and $script:PSGPOServerRpcErrorText.ContainsKey([int]($Code -band 0x7FFFFFFFL))) { return "$(Get-PSGPOText $script:PSGPOServerRpcErrorText[[int]($Code -band 0x7FFFFFFFL)]) ($Code)." }
    # HRESULT_FROM_WIN32, and the errors of the runtime of the RPC of Samba (NTSTATUS)
    if (($Code -band 0xFFFF0000L) -eq 0x80070000L) { return (Get-PSGPOServerRpcErrorText -Code ($Code -band 0xFFFF) -Message $Message) }
    if ($Code -in 0xC0000022L, 0xC002002CL) { return "$(Get-PSGPOText $script:PSGPOServerRpcErrorText[5]) ($('0x{0:X8}' -f $Code))." }
    if ($Code -in 0xC0000236L, 0xC00000B5L, 0xC000023CL, 0xC000023DL, 0xC0000034L, 0xC00000BEL, 0xC0020017L) { return "$(Get-PSGPOText $script:PSGPOServerRpcErrorText[1722]) ($('0x{0:X8}' -f $Code))." }
    $text = "$Message".Trim()
    if (-not $text) { $text = Get-PSGPOText 'the domain controller answers an error' }
    if (-not $Code) { return $text }
    "$($text.TrimEnd('.')) ($(if ($Code -gt 0xFFFF) { '0x{0:X8}' -f $Code } else { $Code }))."
}

# The account of a directory for the RPC. From Linux, CORP\user or user alone is given as
# user@corp.contoso.com: Kerberos needs the DNS name of the domain, and the RPC client of Samba
# falls back to NTLM without it, which a domain may refuse.
function Get-PSGPOServerRpcCredential {
    [CmdletBinding()]
    [OutputType([pscredential])]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory)

    $credential = $Directory.Credential
    if (-not $credential -or $IsWindows -or $credential.UserName.Contains('@')) { return $credential }
    $domain, $user = $credential.UserName -split '\\', 2
    if (-not $user) { $user = $domain; $domain = '' }
    if ($domain -and $domain -notin $Directory.NetBiosName, $Directory.DomainName) { return $credential }
    [pscredential]::new("$user@$($Directory.DomainName)", $credential.Password)
}

# Requests to the RPC of a domain controller from Linux: for each one, @{ Ok; Code; Message; Result }.
function Invoke-PSGPOServerRpc {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [string]$Server,
        [AllowNull()] [pscredential]$Credential,
        [Parameter(Mandatory)] [hashtable[]]$Request,
        # Of one request; the replication of a naming context answers once it is done.
        [ValidateRange(1, 3600)] [int]$TimeoutSeconds = 600
    )

    $python = Get-Command -Name python3 -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $python) { throw (Get-PSGPOText 'The RPC of a domain controller is asked from Linux by the RPC client of Samba: install python3 and python3-samba.') }
    if (-not $Credential) { Assert-PSGPOKerberosTicket }
    $given = @{ server = $Server; timeout = $TimeoutSeconds; requests = @($Request) }
    if ($Credential) { $given.user = $Credential.UserName; $given.password = $Credential.GetNetworkCredential().Password }
    $result = Invoke-PSGPONativeCommand -FilePath $python.Source -ArgumentList '-I', '-c', $script:PSGPOServerRpcScript -InputText (ConvertTo-Json -InputObject $given -Depth 5 -Compress) -TimeoutSeconds ([Math]::Min(3600, 30 + $TimeoutSeconds * $Request.Count))
    $lines = @($result.Output | Where-Object { $_.StartsWith('{') })
    for ($i = 0; $i -lt $Request.Count; $i++) {
        if ($i -lt $lines.Count) {
            $said = ConvertFrom-Json -InputObject $lines[$i] -AsHashtable
            @{ Ok = [bool]$said['ok']; Code = [long]$said['code']; Message = "$($said['message'])"; Result = $said['result'] }
        } else {
            $why = @("$($result.Error)" -split '\r?\n' | Where-Object { $_.Trim() } | Select-Object -Last 1)[0]
            @{ Ok = $false; Code = 0; Message = "The RPC client of Samba stopped$(if ($why) { ": $why" } else { '.' })"; Result = $null }
        }
    }
}

$script:PSGPONtdsApiSource = @'
using System;
using System.Runtime.InteropServices;

// The replication of a domain controller through ntdsapi.dll: a session (DsBindWithCred), which
// asks it to replicate a naming context from a source now (DsReplicaSync).
public sealed class PSGPONtdsApi : IDisposable {
    [DllImport("ntdsapi.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    static extern uint DsMakePasswordCredentialsW(string user, string domain, string password, out IntPtr credentials);
    [DllImport("ntdsapi.dll", ExactSpelling = true)]
    static extern void DsFreePasswordCredentials(IntPtr credentials);
    [DllImport("ntdsapi.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    static extern uint DsBindWithCredW(string domainController, string domain, IntPtr credentials, out IntPtr session);
    [DllImport("ntdsapi.dll", ExactSpelling = true)]
    static extern uint DsUnBindW(ref IntPtr session);
    [DllImport("ntdsapi.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    static extern uint DsReplicaSyncW(IntPtr session, string namingContext, ref Guid source, uint options);

    // DS_REPSYNC_WRITEABLE
    const uint Writable = 0x2;
    IntPtr session;
    IntPtr credentials;

    // 0, or the error of Windows; the session is then not open.
    public uint Open(string server, string user, string domain, string password) {
        if (!string.IsNullOrEmpty(user)) {
            uint made = DsMakePasswordCredentialsW(user, string.IsNullOrEmpty(domain) ? null : domain, password, out credentials);
            if (made != 0) return made;
        }
        return DsBindWithCredW(server, null, credentials, out session);
    }

    public uint Sync(string namingContext, Guid source, bool writable) {
        return DsReplicaSyncW(session, namingContext, ref source, writable ? Writable : 0);
    }

    public void Dispose() {
        if (session != IntPtr.Zero) { DsUnBindW(ref session); session = IntPtr.Zero; }
        if (credentials != IntPtr.Zero) { DsFreePasswordCredentials(credentials); credentials = IntPtr.Zero; }
    }
}
'@

# Asks a domain controller (its DNS name) to replicate naming contexts now: $Request, one by
# naming context and source (@{ Partition; Source: the GUID of the NTDS Settings of the source;
# Writable }); the answer of each, @{ Ok; Code; Message; Seconds }, in the same order. -OnAnswer is
# called after each one is known.
function Invoke-PSGPOReplicaSync {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [string]$Server,
        [AllowNull()] [pscredential]$Credential,
        [Parameter(Mandatory)] [hashtable[]]$Request
    )

    if (-not $IsWindows) {
        # One process for all of them: the time of each is the one of the call, shared.
        $clock = [System.Diagnostics.Stopwatch]::StartNew()
        $asked = @($Request | ForEach-Object { @{ operation = 'sync'; partition = $_.Partition; source = "$($_.Source)"; writable = [bool]$_.Writable } })
        $answers = @(Invoke-PSGPOServerRpc -Server $Server -Credential $Credential -Request $asked)
        $seconds = [Math]::Round($clock.Elapsed.TotalSeconds / $Request.Count, 1)
        foreach ($answer in $answers) {
            # A source it does not replicate from: 8452 for Windows, 2 for Samba (WERR_FILE_NOT_FOUND).
            $said = if ($answer.Ok) { '' } elseif ($answer.Code -eq 2) { "$(Get-PSGPOText $script:PSGPOServerRpcErrorText[8452]) (2)." } else { Get-PSGPOServerRpcErrorText -Code $answer.Code -Message $answer.Message }
            @{ Ok = $answer.Ok; Code = $answer.Code; Message = $said; Seconds = $seconds }
        }
        return
    }
    if (-not ('PSGPONtdsApi' -as [type])) { Add-Type -TypeDefinition $script:PSGPONtdsApiSource }
    $session = [PSGPONtdsApi]::new()
    try {
        $network = if ($Credential) { $Credential.GetNetworkCredential() }
        $opened = $session.Open($Server, "$(if ($network) { $network.UserName })", "$(if ($network) { $network.Domain })", "$(if ($network) { $network.Password })")
        foreach ($each in $Request) {
            $clock = [System.Diagnostics.Stopwatch]::StartNew()
            $code = if ($opened) { $opened } else { $session.Sync($each.Partition, [guid]$each.Source, [bool]$each.Writable) }
            @{ Ok = ($code -eq 0); Code = [long]$code; Message = $(if ($code) { Get-PSGPOServerRpcErrorText -Code $code -Message ([System.ComponentModel.Win32Exception]::new([int]$code).Message) } else { '' }); Seconds = [Math]::Round($clock.Elapsed.TotalSeconds, 1) }
        }
    } finally {
        $session.Dispose()
    }
}
