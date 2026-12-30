<#
    The accounts the commands of the GPOs show: owners, trustees of a GPO, security groups of a
    backup. HGPM names an account by its sAMAccountName; Microsoft gives its domain, its type and its
    distinguished name too.
#>

# The accounts read, by domain and SID: @{ Account; Read }. Kept as long as a domain read.
$script:PSGPOGpoAccounts = @{}
# What a domain is, by DNS name: it does not change.
$script:PSGPOGpoDomainIdentities = @{}

# The NetBIOS name of a domain (CONTOSO), from its crossRef; $null when it is not found. -Connection:
# the one open on the domain controller, with its account and its port, else one of the session.
function Get-PSGPONetBiosName {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [string]$Server,
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [AllowEmptyString()] [string]$Configuration,
        $Connection
    )

    if (-not $Configuration) { return }
    $opened = if (-not $Connection) { New-PSGPOLdapConnection -Server $Server }
    try {
        $entry = @(Invoke-PSGPOLdapSearch -Connection $(if ($opened) { $opened } else { $Connection }) -SearchBase "CN=Partitions,$Configuration" -Scope OneLevel `
                -Filter "(&(objectClass=crossRef)(nCName=$(ConvertTo-PSGPOLdapFilterValue $DistinguishedName)))" -Attribute 'nETBIOSName')[0]
        if ($entry) { Get-PSGPOLdapValue $entry 'nETBIOSName' }
    } finally {
        if ($opened) { $opened.Dispose() }
    }
}

# What a domain is: NetBiosName, DnsName, Sid and ObjectGuid ($null and empty in a directory in memory).
function Get-PSGPOGpoDomainIdentity {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $key = $Directory.DomainName.ToLowerInvariant()
    $inMemory = $Directory -isnot [GPOToolsLdapDirectory]
    if (-not $inMemory -and $script:PSGPOGpoDomainIdentities[$key]) { return $script:PSGPOGpoDomainIdentities[$key] }
    # CONTOSO\user, else the first label of the DNS name, as a domain is named by default.
    $netBios = if ("$($Directory.Account)" -match '^([^\\@=]+)\\') { $Matches[1] } else { ($Directory.DomainName -split '\.')[0].ToUpperInvariant() }
    $identity = [pscustomobject]@{ NetBiosName = $netBios; DnsName = $Directory.DomainName; Sid = $null; ObjectGuid = [guid]::Empty }
    if ($inMemory) { return $identity }
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $root = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase '' -Scope Base -Attribute 'configurationNamingContext'
        $domain = @(Invoke-PSGPOLdapBinarySearch -Connection $connection -SearchBase $Directory.Domain.DistinguishedName -Scope Base -Attribute 'objectSid', 'objectGUID')[0]
        if ($domain.Values['objectSid']) { $identity.Sid = ConvertFrom-PSGPOBinarySid -Bytes ([byte[]]$domain.Values['objectSid'][0]) }
        if ($domain.Values['objectGUID']) { $identity.ObjectGuid = [guid]::new([byte[]]$domain.Values['objectGUID'][0]) }
        $name = Get-PSGPONetBiosName -Server $Directory.Server -DistinguishedName $Directory.Domain.DistinguishedName -Connection $connection `
            -Configuration (Get-PSGPOLdapValue $root 'configurationNamingContext')
        if ($name) { $identity.NetBiosName = $name }
    } finally {
        $connection.Dispose()
    }
    $script:PSGPOGpoDomainIdentities[$key] = $identity
    $identity
}

# Accounts by their SIDs, a hashtable: Sid, Name, Domain (its NetBIOS name, NT AUTHORITY, BUILTIN...),
# QualifiedName (DOMAIN\name), SidType (as Microsoft: User, Group, Alias, WellKnownGroup, Computer,
# Unknown), GroupType (as a backup of GPMC: User, Computer, LocalGroup, GlobalGroup, UniversalGroup,
# Unknown), DistinguishedName, UserPrincipalName, DnsDomain. A SID the domain does not know keeps its
# text for name.
function Get-PSGPOGpoAccount {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [AllowEmptyCollection()] [string[]]$Sid = @()
    )

    $new = {
        param([string]$Value, [string]$Name, [string]$Domain, [string]$SidType, [string]$GroupType)
        [pscustomobject]@{
            Sid = $Value; Name = $Name; Domain = $Domain; QualifiedName = $(if ($Domain) { "$Domain\$Name" } else { $Name }); SidType = $SidType; GroupType = $GroupType
            DistinguishedName = $null; UserPrincipalName = $null; DnsDomain = $null
        }
    }
    $result = @{}
    $unknown = [System.Collections.Generic.List[string]]::new()
    foreach ($value in @($Sid | Where-Object { $_ } | Select-Object -Unique)) {
        $known = @([GPOToolsWellKnownSid]::All | Where-Object { $_.Sid -eq $value })[0]
        if ($known) {
            $result[$value] = & $new $value $known.Name $known.Authority $(if ($known.Authority -eq 'BUILTIN') { 'Alias' } else { 'WellKnownGroup' }) 'Unknown'
        } elseif ($Directory -isnot [GPOToolsLdapDirectory]) {
            # In memory: the names the directory knows, an account of the domain when it has one.
            $name = "$($Directory.ResolveAccountNames([string[]]@($value))[$value])"
            $isSid = $name -match '^S-1-'
            $result[$value] = & $new $value $name $(if (-not $isSid) { (Get-PSGPOGpoDomainIdentity -Directory $Directory).NetBiosName }) $(if ($isSid) { 'Unknown' } else { 'Group' }) $(if ($isSid) { 'Unknown' } else { 'GlobalGroup' })
        } else {
            $kept = $script:PSGPOGpoAccounts["$($Directory.DomainName)|$value"]
            if ($kept -and [datetime]::UtcNow - $kept.Read -lt $script:PSGPOGpoDirectoryLifetime) { $result[$value] = $kept.Account } else { $unknown.Add($value) }
        }
    }
    if (-not $unknown.Count) { return $result }

    $identity = Get-PSGPOGpoDomainIdentity -Directory $Directory
    $text = { param($Entry, [string]$Name) if ($Entry.Values[$Name]) { [System.Text.Encoding]::UTF8.GetString([byte[]]$Entry.Values[$Name][0]) } }
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        for ($start = 0; $start -lt $unknown.Count; $start += 50) {
            $chunk = $unknown.GetRange($start, [Math]::Min(50, $unknown.Count - $start))
            $filter = '(|{0})' -f (-join ($chunk | ForEach-Object { "(objectSid=$(ConvertTo-PSGPOLdapBinaryFilter -Bytes ([GPOToolsSecurityDescriptor]::ConvertSidToBytes($_))))" }))
            foreach ($entry in @(Invoke-PSGPOLdapBinarySearch -Connection $connection -SearchBase $Directory.Domain.DistinguishedName -Filter $filter `
                        -Attribute 'objectSid', 'sAMAccountName', 'objectClass', 'groupType', 'userPrincipalName')) {
                $name = & $text $entry 'sAMAccountName'
                if (-not $name -or -not $entry.Values['objectSid']) { continue }
                $value = ConvertFrom-PSGPOBinarySid -Bytes ([byte[]]$entry.Values['objectSid'][0])
                $classes = @($entry.Values['objectClass'] | ForEach-Object { [System.Text.Encoding]::ASCII.GetString([byte[]]$_) })
                $types = if ($classes -contains 'group') {
                    $groupType = [long](& $text $entry 'groupType')
                    if ($groupType -band 8) { 'Group', 'UniversalGroup' } elseif ($groupType -band 4) { 'Alias', 'LocalGroup' } else { 'Group', 'GlobalGroup' }
                } elseif ($classes -contains 'computer') { 'Computer', 'Computer' } else { 'User', 'User' }
                $account = & $new $value $name $identity.NetBiosName $types[0] $types[1]
                $account.DistinguishedName = $entry.DistinguishedName
                $account.DnsDomain = $identity.DnsName
                $upn = & $text $entry 'userPrincipalName'
                # As GPMC writes it for a group, which has none.
                $account.UserPrincipalName = if ($upn) { $upn } else { "$name@$($identity.DnsName)" }
                $result[$value] = $account
                $script:PSGPOGpoAccounts["$($Directory.DomainName)|$value"] = @{ Account = $account; Read = [datetime]::UtcNow }
            }
        }
    } finally {
        $connection.Dispose()
    }
    # Deleted, or of another domain: not kept, it may be created meanwhile.
    foreach ($value in $unknown) { if (-not $result[$value]) { $result[$value] = & $new $value $value '' 'Unknown' 'Unknown' } }
    $result
}

# The permissions of a GPO as Get-GPPermission of Microsoft gives them: Trustee (Domain, DSPath, Name,
# Sid, SidType), Permission (GpoRead, GpoApply, GpoEdit, GpoEditDeleteModifySecurity, GpoCustom),
# Inherited, Denied.
function Get-PSGPOGpoPermission {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo
    )

    $rows = @(Get-PSGPOPermissionFromDescriptor -Descriptor $Directory.LoadGpoDescriptor($Gpo))
    $accounts = Get-PSGPOGpoAccount -Directory $Directory -Sid @($rows | ForEach-Object { $_.Sid })
    foreach ($row in $rows) {
        $account = $accounts[$row.Sid]
        # Text: SecurityIdentifier exists on Windows only. Scripts read .Sid or .Sid.Value.
        $sid = [psobject]::new($row.Sid)
        $sid.PSObject.Properties.Add([psnoteproperty]::new('Value', $row.Sid))
        $trustee = [pscustomobject]@{
            PSTypeName = 'PSGPOGpoTrustee'
            Domain = $account.Domain; DSPath = $account.DistinguishedName; Name = $account.Name; Sid = $sid; SidType = $account.SidType
        }
        $trustee | Add-Member -MemberType ScriptMethod -Name ToString -Value { $this.Name } -Force
        [pscustomobject]@{
            PSTypeName = 'PSGPOGpoPermission'
            Trustee = $trustee
            Permission = $row.Permission
            Inherited = $row.Inherited
            Denied = $row.Denied
        }
    }
}
