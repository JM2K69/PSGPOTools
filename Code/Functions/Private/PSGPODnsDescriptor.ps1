<#
    The permissions of a DNS object created on a domain controller of Windows, in a domain made by
    Samba. A new object takes those of its class (defaultSecurityDescriptor of the schema), whose
    accounts, such as DA (Domain Admins), are those of a domain: in an application partition
    (DomainDnsZones, ForestDnsZones), the one msDS-SDReferenceDomain names on its crossRef. Windows
    writes it when it makes the partition; Samba does not, and does without. A domain controller of
    Windows then refuses every object created without permissions (0x217F,
    ERROR_DS_NO_REF_DOMAIN): it is given the same ones, worked out here.
#>

# The rights of an entry in SDDL, two letters each, for an object of the directory.
$script:PSGPOSddlRight = @{
    CC = 0x1; DC = 0x2; LC = 0x4; SW = 0x8; RP = 0x10; WP = 0x20; DT = 0x40; LO = 0x80; CR = 0x100
    SD = 0x10000; RC = 0x20000; WD = 0x40000; WO = 0x80000; GA = 0x10000000; GX = 0x20000000; GW = 0x40000000; GR = [uint32]2147483648
}
$script:PSGPOSddlFlag = @{ OI = 0x1; CI = 0x2; NP = 0x4; IO = 0x8 }
# The accounts of an entry in SDDL: a SID, or the end of one of the domain (-512).
$script:PSGPOSddlAccount = @{
    WD = 'S-1-1-0'; CO = 'S-1-3-0'; CG = 'S-1-3-1'; ED = 'S-1-5-9'; PS = 'S-1-5-10'; AU = 'S-1-5-11'; SY = 'S-1-5-18'; AN = 'S-1-5-7'; NU = 'S-1-5-2'; IU = 'S-1-5-4'
    BA = 'S-1-5-32-544'; BU = 'S-1-5-32-545'; BG = 'S-1-5-32-546'; AO = 'S-1-5-32-548'; SO = 'S-1-5-32-549'; PO = 'S-1-5-32-550'; RU = 'S-1-5-32-554'
    DA = '-512'; DU = '-513'; DG = '-514'; DC = '-515'; DD = '-516'; CA = '-517'; SA = '-518'; EA = '-519'; PA = '-520'
}

# The entries of the DACL of a text in SDDL, such as defaultSecurityDescriptor, for a domain. What
# is not known here is refused: a permission is never left out without a word.
function ConvertFrom-PSGPOSddlDacl {
    [CmdletBinding()]
    [OutputType([GPOToolsAce])]
    param([Parameter(Mandatory)] [string]$Sddl, [Parameter(Mandatory)] [string]$DomainSid)

    # The whole list, up to the audit entries (S:) or the end: one of another form would cut it short.
    $dacl = [regex]::Match($Sddl, 'D:[A-Z]*(?<entries>(\([^()]*\))+)(?=S:|$)')
    if (-not $dacl.Success) { throw "These permissions have no list of entries that is known: $Sddl" }
    foreach ($match in [regex]::Matches($dacl.Groups['entries'].Value, '\(([^()]*)\)')) {
        $part = $match.Groups[1].Value -split ';'
        $type = @{ A = 0; D = 1; OA = 5; OD = 6 }[$part[0]]
        if ($part.Count -ne 6 -or $null -eq $type) { throw "This permission is not known: $($match.Value)" }
        [uint32]$mask = 0
        if ($part[2] -match '^0x[0-9a-f]+$') { $mask = [Convert]::ToUInt32($part[2].Substring(2), 16) }
        else {
            foreach ($right in [regex]::Matches($part[2], '..?')) {
                if (-not $script:PSGPOSddlRight.ContainsKey($right.Value)) { throw "The right $($right.Value) is not known: $($match.Value)" }
                $mask = $mask -bor [uint32]$script:PSGPOSddlRight[$right.Value]
            }
        }
        [byte]$flags = 0
        foreach ($flag in [regex]::Matches($part[1], '..?')) {
            if (-not $script:PSGPOSddlFlag.ContainsKey($flag.Value)) { throw "The flag $($flag.Value) is not known: $($match.Value)" }
            $flags = $flags -bor [byte]$script:PSGPOSddlFlag[$flag.Value]
        }
        $sid = if ($part[5] -match '^S-1-') { $part[5] } else { $script:PSGPOSddlAccount[$part[5]] }
        if (-not $sid) { throw "The account $($part[5]) is not known: $($match.Value)" }
        if ($sid.StartsWith('-')) { $sid = "$DomainSid$sid" }
        $ace = [GPOToolsAce]::new([byte]$type, $flags, $mask, $sid, $(if ($part[3]) { [guid]$part[3] } else { [guid]::Empty }))
        if ($part[4]) { $ace.InheritedObjectType = [guid]$part[4] }
        $ace
    }
}

# The security descriptor a DNS object of a class gets by default, in a partition whose domain of
# reference is $ReferenceDomain (its DN): the permissions of its class, and its owner, as the domain
# controller chooses it (Domain Admins for one of its members, else the account).
function Get-PSGPODnsDefaultDescriptor {
    [CmdletBinding()]
    [OutputType([GPOToolsSecurityDescriptor])]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory, [Parameter(Mandatory)] $Connection, [Parameter(Mandatory)] [ValidateSet('dnsZone', 'dnsNode')] [string]$ObjectClass, [Parameter(Mandatory)] [string]$ReferenceDomain)

    $domain = Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $ReferenceDomain -Scope Base -Attribute 'objectSid' -BinaryAttribute 'objectSid' -AllowMissing
    $bytes = if ($domain) { @($domain.Attributes['objectSid'])[0] }
    if (-not $bytes) { throw "The SID of $ReferenceDomain cannot be read." }
    $domainSid = ConvertFrom-PSGPOBinarySid -Bytes ([byte[]]$bytes)
    $class = @(Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Directory.GetNamingContexts().Schema -Scope OneLevel -Filter "(lDAPDisplayName=$ObjectClass)" -Attribute 'defaultSecurityDescriptor')[0]
    $sddl = if ($class) { "$(Get-PSGPOLdapValue -Entry $class -Name 'defaultSecurityDescriptor')" }
    if (-not $sddl) { throw "The default permissions of the class $ObjectClass cannot be read." }

    $descriptor = [GPOToolsSecurityDescriptor]::new()
    $descriptor.Dacl = [System.Collections.Generic.List[GPOToolsAce]]::new()
    foreach ($ace in @(ConvertFrom-PSGPOSddlDacl -Sddl $sddl -DomainSid $domainSid)) { $descriptor.Dacl.Add($ace) }
    $admins = "$domainSid-512"
    # The groups of an administrator of the domain are not kept (ManagerSids), only that it is one.
    # Another account whose SID is not known: the refusal of the domain controller stands.
    $isAdmin = $Directory.IsDomainAdministrator
    if (-not $isAdmin -and -not $Directory.AccountSid) { throw 'The SID of the account cannot be read.' }
    $descriptor.Owner = $isAdmin ? $admins : $Directory.AccountSid
    $descriptor.Group = $isAdmin ? $admins : "$($Directory.AccountSid -replace '-\d+$')-513"
    $descriptor
}

# Sends the creation of a DNS object. Refused because its partition names no domain of reference, it
# is sent again with the permissions of its class, worked out here.
function Send-PSGPODnsAddRequest {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory, [Parameter(Mandatory)] $Connection, [Parameter(Mandatory)] [System.DirectoryServices.Protocols.AddRequest]$Request, [Parameter(Mandatory)] [ValidateSet('dnsZone', 'dnsNode')] [string]$ObjectClass)

    try { Send-PSGPOLdapChange -Connection $Connection -Request $Request; return }
    catch {
        $base = $_.Exception.GetBaseException()
        $response = if ($base.PSObject.Properties['Response']) { $base.Response }
        if (-not $response -or "$($response.ResultCode)" -ne 'UnwillingToPerform' -or "$($response.ErrorMessage)" -notmatch '^\s*0*217F\b') { throw }
        $refused = $_
    }
    $forest = $Directory.GetNamingContexts().RootDomain
    $reference = if ($forest -and $Request.DistinguishedName -match "(?i),DC=ForestDnsZones,$([regex]::Escape($forest))$") { $forest } else { $Directory.Domain.DistinguishedName }
    try { $descriptor = Get-PSGPODnsDefaultDescriptor -Directory $Directory -Connection $Connection -ObjectClass $ObjectClass -ReferenceDomain $reference }
    catch {
        Write-PSGPOLogEntry -Level Warning -Source 'LDAP' -Message "The default permissions of $($Request.DistinguishedName) cannot be worked out." -ErrorRecord $_
        throw $refused
    }
    Write-Verbose "The partition of $($Request.DistinguishedName) names no domain of reference (msDS-SDReferenceDomain): created with the permissions of its class."
    [void]$Request.Attributes.Add([System.DirectoryServices.Protocols.DirectoryAttribute]::new('nTSecurityDescriptor', [byte[]]$descriptor.ToBytes()))
    [void]$Request.Controls.Add([System.DirectoryServices.Protocols.SecurityDescriptorFlagControl]::new([System.DirectoryServices.Protocols.SecurityMasks]'Owner,Group,Dacl'))
    Send-PSGPOLdapChange -Connection $Connection -Request $Request
}
