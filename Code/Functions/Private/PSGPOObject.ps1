<#
    The objects of a container, as the list of Active Directory Users and Computers shows them:
    read when the container is opened (one level, paged), never the whole domain at once, so that
    a domain of many objects opens as fast as a small one. The containers the tree shows
    (organizational units, containers, the builtin domain) are not objects of the list: the tree
    has them (Get-PSGPODirectory).
#>

# What is read of each object: enough for the list and its icons; the properties of an object are
# read when they are shown.
$script:PSGPOObjectAttribute = @(
    'name', 'objectClass', 'description', 'objectGUID', 'objectSid', 'whenCreated', 'whenChanged', 'showInAdvancedViewOnly',
    'sAMAccountName', 'userPrincipalName', 'displayName', 'givenName', 'sn', 'mail', 'userAccountControl', 'lockoutTime',
    'lastLogonTimestamp', 'pwdLastSet', 'accountExpires', 'primaryGroupID', 'memberOf', 'groupType', 'managedBy',
    'dNSHostName', 'operatingSystem', 'operatingSystemVersion',
    # The expiration of the LAPS password of a computer (not confidential; none without LAPS)
    'msLAPS-PasswordExpirationTime', 'ms-Mcs-AdmPwdExpirationTime'
)

# The filter of the objects of a container: not the classes the tree shows, not those of the
# advanced view unless -Advanced.
function Get-PSGPOObjectFilter {
    [CmdletBinding()]
    [OutputType([string])]
    param([switch]$Advanced)

    $notTree = '(!(objectClass=organizationalUnit))(!(objectClass=container))(!(objectClass=builtinDomain))(!(objectClass=lostAndFound))'
    if ($Advanced) { return "(&$notTree)" }
    "(&$notTree(!(showInAdvancedViewOnly=TRUE)))"
}

# A time of the directory as a FILETIME (lastLogonTimestamp, pwdLastSet, accountExpires,
# lockoutTime), in UTC; $null for 0 and for never (0x7FFFFFFFFFFFFFFF).
function ConvertFrom-PSGPOFileTime {
    [CmdletBinding()]
    [OutputType([Nullable[datetime]])]
    param([AllowNull()] [AllowEmptyString()] [string]$Value)

    $ticks = [long]0
    if (-not [long]::TryParse($Value, [ref]$ticks) -or $ticks -le 0 -or $ticks -eq [long]::MaxValue) { return $null }
    try { [datetime]::FromFileTimeUtc($ticks) } catch { $null }
}

# An object from a search entry (Invoke-PSGPOLdapSearch, objectGUID and objectSid read as bytes):
# a user, a group, a computer, a contact by its classes, else an object. No network, so that it
# can be tested.
function ConvertTo-PSGPODirectoryObject {
    [CmdletBinding()]
    [OutputType([GPOToolsObject])]
    param([Parameter(Mandatory)] $Entry)

    $classes = @($Entry.Attributes['objectClass'] | Where-Object { $_ })
    $text = { param([string]$Name) "$(Get-PSGPOLdapValue $Entry $Name)" }
    $number = {
        param([string]$Name)
        $parsed = [long]0
        if (-not [long]::TryParse((& $text $Name), [ref]$parsed)) { return 0 }
        # A signed 32-bit value (groupType: -2147483646 for a global security group), written
        # unsigned by some servers.
        if ($parsed -gt [int]::MaxValue) { $parsed -= 4294967296 }
        [int]$parsed
    }
    # The managed service accounts are computers too: their class says which they are.
    $object = if ($classes -contains 'computer') { [GPOToolsComputer]::new() }
    elseif ($classes -contains 'group') { [GPOToolsGroup]::new() }
    elseif ($classes -contains 'user') { [GPOToolsUser]::new() }
    elseif ($classes -contains 'contact') { [GPOToolsContact]::new() }
    else { [GPOToolsObject]::new() }

    $object.DistinguishedName = $Entry.DistinguishedName
    $object.Name = & $text 'name'
    if (-not $object.Name) { $object.Name = [GPOToolsDirectory]::GetRdnValue($Entry.DistinguishedName) }
    # The most specific class is the last one (top, person, organizationalPerson, user).
    $object.ObjectClass = if ($classes.Count) { $classes[-1] } else { '' }
    $object.Description = & $text 'description'
    $object.IsAdvanced = (& $text 'showInAdvancedViewOnly') -eq 'TRUE'
    $object.WhenCreated = ConvertFrom-PSGPOGeneralizedTime (& $text 'whenCreated')
    $object.WhenChanged = ConvertFrom-PSGPOGeneralizedTime (& $text 'whenChanged')
    # The bytes taken from the entry itself: a function that returns a byte[] unrolls it.
    $guid = $Entry.Attributes['objectGUID']
    if ($guid) { $guid = $guid[0] }
    if ($guid -is [byte[]] -and $guid.Length -eq 16) { $object.ObjectGuid = [guid]::new($guid).ToString() }
    $sid = $Entry.Attributes['objectSid']
    if ($sid) { $sid = $sid[0] }
    if ($sid -is [byte[]] -and $sid.Length -ge 8) { $object.ObjectSid = ConvertFrom-PSGPOBinarySid -Bytes $sid }

    $memberOf = [string[]]@($Entry.Attributes['memberOf'] | Where-Object { $_ })
    $control = & $number 'userAccountControl'
    if ($object -is [GPOToolsUser]) {
        $object.SamAccountName = & $text 'sAMAccountName'
        $object.UserPrincipalName = & $text 'userPrincipalName'
        $object.DisplayName = & $text 'displayName'
        $object.GivenName = & $text 'givenName'
        $object.Surname = & $text 'sn'
        $object.Mail = & $text 'mail'
        $object.UserAccountControl = $control
        $object.IsDisabled = ($control -band 0x2) -ne 0
        $object.PasswordNeverExpires = ($control -band 0x10000) -ne 0
        $object.LockoutTime = ConvertFrom-PSGPOFileTime (& $text 'lockoutTime')
        $object.LastLogon = ConvertFrom-PSGPOFileTime (& $text 'lastLogonTimestamp')
        $object.PasswordLastSet = ConvertFrom-PSGPOFileTime (& $text 'pwdLastSet')
        $object.AccountExpires = ConvertFrom-PSGPOFileTime (& $text 'accountExpires')
        $object.PrimaryGroupId = & $number 'primaryGroupID'
        $object.MemberOf = $memberOf
    } elseif ($object -is [GPOToolsComputer]) {
        $object.SamAccountName = & $text 'sAMAccountName'
        $object.DnsHostName = & $text 'dNSHostName'
        $object.OperatingSystem = & $text 'operatingSystem'
        $object.OperatingSystemVersion = & $text 'operatingSystemVersion'
        $object.UserAccountControl = $control
        $object.IsDisabled = ($control -band 0x2) -ne 0
        $object.IsDomainController = ($control -band 0x2000) -ne 0
        $object.IsReadOnlyDomainController = ($control -band 0x4000000) -ne 0
        $object.LastLogon = ConvertFrom-PSGPOFileTime (& $text 'lastLogonTimestamp')
        $object.PrimaryGroupId = & $number 'primaryGroupID'
        $object.MemberOf = $memberOf
        Set-PSGPOComputerLapsExpiration -Computer $object -Windows (& $text 'msLAPS-PasswordExpirationTime') -Legacy (& $text 'ms-Mcs-AdmPwdExpirationTime')
    } elseif ($object -is [GPOToolsGroup]) {
        $object.SamAccountName = & $text 'sAMAccountName'
        $object.SetGroupType((& $number 'groupType'))
        $object.Mail = & $text 'mail'
        $object.ManagedBy = & $text 'managedBy'
        $object.MemberOf = $memberOf
    } elseif ($object -is [GPOToolsContact]) {
        $object.DisplayName = & $text 'displayName'
        $object.GivenName = & $text 'givenName'
        $object.Surname = & $text 'sn'
        $object.Mail = & $text 'mail'
        $object.MemberOf = $memberOf
    }
    $object
}

# The objects of a container, read from the domain controller of the directory: one level, paged.
function Read-PSGPOContainerObject {
    [CmdletBinding()]
    [OutputType([GPOToolsObject])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Container,
        [switch]$Advanced
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $entries = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Container -Scope OneLevel -Filter (Get-PSGPOObjectFilter -Advanced:$Advanced) `
                -Attribute $script:PSGPOObjectAttribute -BinaryAttribute 'objectGUID', 'objectSid')
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The objects of $Container cannot be read from $($Directory.Server)." -ErrorRecord $_
        throw
    } finally {
        $connection.Dispose()
    }
    foreach ($entry in $entries) { ConvertTo-PSGPODirectoryObject -Entry $entry }
}

# The kind of an object, as the commands filter them: User, Group, Computer, Contact, Other.
function Get-PSGPOObjectKind {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsObject]$Object)

    if ($Object -is [GPOToolsUser]) { return 'User' }
    if ($Object -is [GPOToolsGroup]) { return 'Group' }
    if ($Object -is [GPOToolsComputer]) { return 'Computer' }
    if ($Object -is [GPOToolsContact]) { return 'Contact' }
    'Other'
}

# The filter of a search, as Find of Active Directory Users and Computers: the objects of the
# types asked (all: users, groups, computers, contacts), their name like the text by ambiguous
# name resolution (anr: the name, the display name, the given name and the surname, the account),
# not those of the advanced view unless -Advanced. No text: every object of the types.
function Get-PSGPOSearchFilter {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowEmptyString()] [string]$Text,
        [ValidateSet('User', 'Group', 'Computer', 'Contact')] [string[]]$Type = @(),
        [switch]$Advanced
    )

    $classes = [ordered]@{ User = '(&(objectClass=user)(!(objectClass=computer)))'; Group = '(objectClass=group)'; Computer = '(objectClass=computer)'; Contact = '(objectClass=contact)' }
    # Assigned in each branch: an if that returns an array of one value unrolls it.
    if ($Type.Count) { $types = [string[]]@($Type | Select-Object -Unique) } else { $types = [string[]]@($classes.Keys) }
    $kind = if ($types.Count -eq 1) { $classes[$types[0]] } else { '(|' + (($types | ForEach-Object { $classes[$_] }) -join '') + ')' }
    $parts = @($kind)
    if ("$Text".Trim()) { $parts += "(anr=$(ConvertTo-PSGPOLdapFilterValue "$Text".Trim()))" }
    if (-not $Advanced) { $parts += '(!(showInAdvancedViewOnly=TRUE))' }
    "(&$($parts -join ''))"
}

# Whether an object of a directory in memory matches the text of a search, as the ambiguous name
# resolution of a domain controller does: its name, display name, given name, surname or account
# begins with the text; "given surname" (or "surname given") matches both at once.
function Test-PSGPOObjectMatch {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] [GPOToolsObject]$Object,
        [AllowEmptyString()] [string]$Text
    )

    $text = "$Text".Trim()
    if (-not $text) { return $true }
    $starts = { param([string]$Value, [string]$Prefix) $Value -and $Value.StartsWith($Prefix, [System.StringComparison]::CurrentCultureIgnoreCase) }
    $values = @($Object.Name)
    foreach ($name in 'DisplayName', 'GivenName', 'Surname', 'SamAccountName') { if ($Object.PSObject.Properties[$name]) { $values += $Object.$name } }
    foreach ($value in $values) { if (& $starts $value $text) { return $true } }
    $words = @($text -split '\s+', 2)
    if ($words.Count -eq 2 -and $Object.PSObject.Properties['GivenName']) {
        if ((& $starts $Object.GivenName $words[0]) -and (& $starts $Object.Surname $words[1])) { return $true }
        if ((& $starts $Object.Surname $words[0]) -and (& $starts $Object.GivenName $words[1])) { return $true }
    }
    $false
}

# The objects found in a container and below, read from the domain controller of the directory:
# one search of the subtree, paged, the first ones only.
function Find-PSGPOLdapObject {
    [CmdletBinding()]
    [OutputType([GPOToolsObject])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$SearchBase,
        [AllowEmptyString()] [string]$Text,
        [string[]]$Type = @(),
        [switch]$Advanced,
        [int]$First = 0
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $entries = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $SearchBase -Scope Subtree -Filter (Get-PSGPOSearchFilter -Text $Text -Type $Type -Advanced:$Advanced) `
                -Attribute $script:PSGPOObjectAttribute -BinaryAttribute 'objectGUID', 'objectSid' -First $First)
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The objects like '$Text' cannot be searched in $SearchBase on $($Directory.Server)." -ErrorRecord $_
        throw
    } finally {
        $connection.Dispose()
    }
    foreach ($entry in $entries) { ConvertTo-PSGPODirectoryObject -Entry $entry }
}

# The folder of an object as the list of the search shows it: its domain, then its containers from
# the top (corp.contoso.com/Sites/Paris/Users).
function Get-PSGPOObjectFolder {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [Parameter(Mandatory)] [string]$DomainName
    )

    $parent = [GPOToolsDirectory]::GetParentDistinguishedName($DistinguishedName)
    $names = [System.Collections.Generic.List[string]]::new()
    while ($parent -and $parent -notmatch '^DC=') {
        $names.Insert(0, [GPOToolsDirectory]::GetRdnValue($parent))
        $parent = [GPOToolsDirectory]::GetParentDistinguishedName($parent)
    }
    (@($DomainName) + $names) -join '/'
}

# The objects shown as a table by default: their name, class and description (Format-List *
# gives everything).
foreach ($typeName in 'GPOToolsObject', 'GPOToolsUser', 'GPOToolsGroup', 'GPOToolsComputer', 'GPOToolsContact') {
    Update-TypeData -TypeName $typeName -DefaultDisplayPropertySet 'Name', 'ObjectClass', 'Description' -Force
}
