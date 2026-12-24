<#
    The permissions of an object as Active Directory Users and Computers shows them (Advanced
    Security Settings): its security descriptor read (the owner and the DACL), each access control
    entry in words. An object ACE names a class, an attribute, a property set, an extended right or
    a validated write by its GUID: the names are read once from the schema and the extended rights
    of the forest (GPOToolsDirectory.GetSchemaGuids); a directory in memory knows those of the table
    below. The same GUID can be several of them (member is an attribute and the validated write
    Add/Remove self as member): the rights of the ACE say which one it is.

    An inherited entry comes from a container above the object: the nearest one whose DACL has it
    as its own entry (not inherited), read up to the domain.
#>

# The names a directory in memory knows: the classes, attributes, property sets, extended rights and
# validated writes the permissions of Active Directory Users and Computers use most, as the schema of
# Windows Server and of Samba AD defines them (the tests check them against the lab). Over LDAP they
# name these GUIDs too, as Active Directory Users and Computers does: Samba AD names some extended
# rights otherwise (User Force Change Password for Reset Password).
$script:PSGPOSchemaGuidTable = @(
    # Classes
    'bf967aba-0de6-11d0-a285-00aa003049e2|Class|user'
    'bf967a9c-0de6-11d0-a285-00aa003049e2|Class|group'
    'bf967a86-0de6-11d0-a285-00aa003049e2|Class|computer'
    '5cb41ed0-0e4c-11d0-a286-00aa003049e2|Class|contact'
    'bf967aa5-0de6-11d0-a285-00aa003049e2|Class|organizationalUnit'
    '4828cc14-1437-45bc-9b07-ad6f015e5f28|Class|inetOrgPerson'
    'e0fa1e8b-9b45-11d0-afdd-00c04fd930c9|Class|dnsZone'
    'e0fa1e8c-9b45-11d0-afdd-00c04fd930c9|Class|dnsNode'
    'ce206244-5827-4a86-ba1c-1c0c386c1b64|Class|msDS-ManagedServiceAccount'
    '7b8b558a-93a5-4af7-adca-c017e67f1057|Class|msDS-GroupManagedServiceAccount'
    'bf967aa8-0de6-11d0-a285-00aa003049e2|Class|printQueue'
    'bf967a8b-0de6-11d0-a285-00aa003049e2|Class|container'
    'f30e3bc2-9ff0-11d1-b603-0000f80367c1|Class|groupPolicyContainer'
    'ea715d30-8f53-40d0-bd1e-6109186d782c|Class|msFVE-RecoveryInformation'
    # Attributes
    'bf967a0e-0de6-11d0-a285-00aa003049e2|Attribute|name'
    'bf9679c0-0de6-11d0-a285-00aa003049e2|Attribute|member'
    'e0fa1e69-9b45-11d0-afdd-00c04fd930c9|Attribute|dnsRecord'
    '675a15fe-3b70-11d2-90cc-00c04fd91ab1|Attribute|dNSProperty'
    'd5eb2eb7-be4e-463b-a214-634a44d7392e|Attribute|dNSTombstoned'
    'bf967a0a-0de6-11d0-a285-00aa003049e2|Attribute|pwdLastSet'
    '28630ebf-41d5-11d1-a9c1-0000f80367c1|Attribute|lockoutTime'
    'bf967a68-0de6-11d0-a285-00aa003049e2|Attribute|userAccountControl'
    'bf967950-0de6-11d0-a285-00aa003049e2|Attribute|description'
    'bf967953-0de6-11d0-a285-00aa003049e2|Attribute|displayName'
    'f30e3bbe-9ff0-11d1-b603-0000f80367c1|Attribute|gPLink'
    'f30e3bbf-9ff0-11d1-b603-0000f80367c1|Attribute|gPOptions'
    '0296c120-40da-11d1-a9c0-0000f80367c1|Attribute|managedBy'
    'f3a64788-5306-11d1-a9c5-0000f80367c1|Attribute|servicePrincipalName'
    '72e39547-7b18-11d1-adef-00c04fd8d5cd|Attribute|dNSHostName'
    '3f78c3e5-f79a-46bd-a0b8-9d18116ddc79|Attribute|msDS-AllowedToActOnBehalfOfOtherIdentity'
    '5b47d60f-6090-40b2-9f37-2a4de88f3063|Attribute|msDS-KeyCredentialLink'
    '3e0abfd0-126a-11d0-a060-00aa006c33ed|Attribute|sAMAccountName'
    '28630ebb-41d5-11d1-a9c1-0000f80367c1|Attribute|userPrincipalName'
    'bf967961-0de6-11d0-a285-00aa003049e2|Attribute|mail'
    'bf967a49-0de6-11d0-a285-00aa003049e2|Attribute|telephoneNumber'
    'f0f8ffa3-1191-11d0-a060-00aa006c33ed|Attribute|mobile'
    'bf9679f7-0de6-11d0-a285-00aa003049e2|Attribute|physicalDeliveryOfficeName'
    'bf967915-0de6-11d0-a285-00aa003049e2|Attribute|accountExpires'
    # Property sets
    '77b5b886-944a-11d1-aebd-0000f80367c1|PropertySet|Personal Information'
    'e48d0154-bcf8-11d1-8702-00c04fb96050|PropertySet|Public Information'
    '59ba2f42-79a2-11d0-9020-00c04fc2d3cf|PropertySet|General Information'
    '4c164200-20c0-11d0-a768-00aa006e0529|PropertySet|Account Restrictions'
    '5f202010-79a5-11d0-9020-00c04fc2d4cf|PropertySet|Logon Information'
    'bc0ac240-79a9-11d0-9020-00c04fc2d4cf|PropertySet|Group Membership'
    'e45795b3-9455-11d1-aebd-0000f80367c1|PropertySet|Web Information'
    'e45795b2-9455-11d1-aebd-0000f80367c1|PropertySet|Phone and Mail Options'
    '037088f8-0ae1-11d2-b422-00a0c968f939|PropertySet|Remote Access Information'
    '72e39547-7b18-11d1-adef-00c04fd8d5cd|PropertySet|DNS Host Name Attributes'
    '91e647de-d96f-4b70-9557-d63ff4f3ccd8|PropertySet|Private Information'
    # Extended rights
    '00299570-246d-11d0-a768-00aa006e0529|ExtendedRight|Reset Password'
    'ab721a53-1e2f-11d0-9819-00aa0040529b|ExtendedRight|Change Password'
    'ab721a54-1e2f-11d0-9819-00aa0040529b|ExtendedRight|Send As'
    'ab721a56-1e2f-11d0-9819-00aa0040529b|ExtendedRight|Receive As'
    '68b1d179-0d15-4d4f-ab71-46152e79a7bc|ExtendedRight|Allowed to Authenticate'
    '1131f6aa-9c07-11d1-f79f-00c04fc2dcd2|ExtendedRight|Replicating Directory Changes'
    '1131f6ad-9c07-11d1-f79f-00c04fc2dcd2|ExtendedRight|Replicating Directory Changes All'
    '1131f6ab-9c07-11d1-f79f-00c04fc2dcd2|ExtendedRight|Replication Synchronization'
    '1131f6ac-9c07-11d1-f79f-00c04fc2dcd2|ExtendedRight|Manage Replication Topology'
    'b7b1b3dd-ab09-4242-9e30-9980e5d322f7|ExtendedRight|Generate Resultant Set of Policy (Planning)'
    'b7b1b3de-ab09-4242-9e30-9980e5d322f7|ExtendedRight|Generate Resultant Set of Policy (Logging)'
    'edacfd8f-ffb3-11d1-b41d-00a0c968f939|ExtendedRight|Apply Group Policy'
    'ccc2dc7d-a6ad-4a7a-8846-c04e3cc53501|ExtendedRight|Unexpire Password'
    # Validated writes
    '9b026da6-0d3c-465c-8bee-5199d7165cba|ValidatedWrite|Validated write to computer attributes'
    '72e39547-7b18-11d1-adef-00c04fd8d5cd|ValidatedWrite|Validated write to DNS host name'
    'f3a64788-5306-11d1-a9c5-0000f80367c1|ValidatedWrite|Validated write to service principal name'
    'bf9679c0-0de6-11d0-a285-00aa003049e2|ValidatedWrite|Add/Remove self as member'
)

# The rights of the directory ([MS-ADTS] 5.1.3.2), in the order Active Directory Users and
# Computers lists them, and the generic rights as the directory maps them.
$script:PSGPORight = [ordered]@{
    CreateChild = 0x1; DeleteChild = 0x2; ListChildren = 0x4; Self = 0x8; ReadProperty = 0x10; WriteProperty = 0x20
    DeleteTree = 0x40; ListObject = 0x80; ControlAccess = 0x100; Delete = 0x10000; ReadControl = 0x20000; WriteDacl = 0x40000; WriteOwner = 0x80000
}
$script:PSGPOFullControlMask = 0x000F01FF
$script:PSGPOReadMask = 0x00020094
$script:PSGPOWriteMask = 0x00000028

# A table of names by GUID: for each GUID, its name as each kind (Class, Attribute, PropertySet,
# ExtendedRight, ValidatedWrite).
function New-PSGPOSchemaGuidName {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowEmptyCollection()] [object[]]$Entry = @())

    $names = @{}
    foreach ($item in $Entry) {
        # A line of the table (GUID|Kind|Name), or the three values read from the forest.
        if ($item -is [string]) { $item = $item.Split('|') }
        $guid = [guid]$item[0]
        if (-not $names.ContainsKey($guid)) { $names[$guid] = @{} }
        $names[$guid][$item[1]] = $item[2]
    }
    $names
}

# The names a directory in memory knows (the table above).
function Get-PSGPOBuiltInSchemaGuid {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    New-PSGPOSchemaGuidName -Entry $script:PSGPOSchemaGuidTable
}

# What an entry applies to, as the flags of an ACE: this object only, this object and its
# descendants, its descendants only, its children only, this object and its children.
$script:PSGPOAppliesTo = [ordered]@{ This = 0x00; ThisAndDescendants = 0x02; Descendants = 0x0A; Children = 0x0E; ThisAndChildren = 0x06 }
# The rights named as a whole: Full control, Read, Write of Active Directory Users and Computers.
$script:PSGPORightAlias = @{ GenericAll = 0x000F01FF; FullControl = 0x000F01FF; GenericRead = 0x00020094; GenericWrite = 0x00020028 }

# The permissions an entry of a JSON description gives (Import-PSGPODirectory): its owner, whether it
# does not inherit those of its container, its entries as described (turned into ACEs when they are
# read, once its accounts are there); $null when it gives none.
function ConvertFrom-PSGPOMemorySecurityEntry {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowNull()] [System.Collections.IDictionary]$Entry)

    if (-not $Entry -or -not ($Entry.Contains('owner') -or $Entry.Contains('permissions') -or $Entry.Contains('inheritanceDisabled'))) { return $null }
    @{ Owner = "$($Entry['owner'])"; InheritanceDisabled = [bool]$Entry['inheritanceDisabled']; Permissions = @($Entry['permissions'] | Where-Object { $_ }); Aces = $null }
}

# The SID of an account a permission names: a SID (*S-1-...), a well-known name (Everyone,
# NT AUTHORITY\SYSTEM, BUILTIN\Administrators, Domain Admins in English or in French), else an
# account of the directory (its name, account name, or DOMAIN\account name).
function Resolve-PSGPOPrincipalSid {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Principal
    )

    $text = $Principal.Trim().TrimStart('*')
    if ($text -match '^S-1-\d+(-\d+)+$') { return $text }
    $known = [GPOToolsWellKnownSid]::FindByName($text, $true)
    if ($known) {
        $sid = $known.GetSid((Get-PSGPODirectoryDomainSid -Directory $Directory))
        if ($sid) { return $sid }
    }
    $account = ($text -split '\\')[-1]
    $found = $Directory.FindObject($account)
    if (-not $found.PSObject.Properties['ObjectSid'] -or -not $found.ObjectSid) { throw "$Principal is not an account: it has no SID." }
    $found.ObjectSid
}

# The GUID of a name of the schema or of the extended rights of the forest, as one of the kinds
# given: a class or an attribute by its lDAPDisplayName (user, pwdLastSet), a property set, an
# extended right or a validated write by its name (Personal Information, Reset Password); a GUID
# as it is.
function Find-PSGPOSchemaGuid {
    [CmdletBinding()]
    [OutputType([guid])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [string[]]$Kind
    )

    $parsed = [guid]::Empty
    if ([guid]::TryParse($Name.Trim(), [ref]$parsed)) { return $parsed }
    $names = $Directory.GetSchemaGuids()
    $text = $Name.Trim()
    foreach ($wanted in $Kind) {
        foreach ($guid in $names.Keys) {
            $known = $names[$guid]
            if (-not $known.ContainsKey($wanted)) { continue }
            if ([string]::Equals($known[$wanted], $text, [System.StringComparison]::OrdinalIgnoreCase)) { return $guid }
            # A property set, an extended right, a validated write: by its name in the language of the interface too.
            if ($wanted -notin 'Class', 'Attribute' -and [string]::Equals((Get-PSGPOText $known[$wanted]), $text, [System.StringComparison]::OrdinalIgnoreCase)) { return $guid }
        }
    }
    throw "'$Name' names no $((@($Kind) | ForEach-Object { switch ($_) { 'PropertySet' { 'property set' } 'ExtendedRight' { 'extended right' } 'ValidatedWrite' { 'validated write' } default { $_.ToLowerInvariant() } } }) -join ' nor ') of the forest of $($Directory.DomainName)."
}

# An access control entry from its description (a permission of a JSON description,
# Add-PSGPOObjectPermission): its account, Allow or Deny, its rights, the class, attribute,
# property set, extended right or validated write it is for, what it applies to and the class of
# the descendants it applies to.
function ConvertTo-PSGPOAce {
    [CmdletBinding()]
    [OutputType([GPOToolsAce])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Permission
    )

    $get = { param([string]$Key) if ($Permission -is [System.Collections.IDictionary]) { $Permission[$Key] } else { $Permission.$Key } }
    $principal = "$(& $get 'principal')"
    if (-not $principal) { throw 'A permission names no account (principal).' }
    $type = if (& $get 'type') { "$(& $get 'type')" } else { 'Allow' }
    if ($type -notin 'Allow', 'Deny') { throw "The permission of $principal is of type '$type': Allow or Deny." }
    [long]$mask = 0
    foreach ($right in @(& $get 'rights' | Where-Object { $_ } | ForEach-Object { "$_" })) {
        if ($script:PSGPORightAlias.ContainsKey($right)) { $mask = $mask -bor $script:PSGPORightAlias[$right] }
        elseif ($script:PSGPORight.Contains($right)) { $mask = $mask -bor $script:PSGPORight[$right] }
        else { throw "'$right' is not a right: $(@($script:PSGPORightAlias.Keys | Sort-Object) + @($script:PSGPORight.Keys) -join ', ')." }
    }
    if (-not $mask) { throw "The permission of $principal gives no right." }
    $applies = if (& $get 'appliesTo') { "$(& $get 'appliesTo')" } else { 'This' }
    if (-not $script:PSGPOAppliesTo.Contains($applies)) { throw "The permission of $principal applies to '$applies': $($script:PSGPOAppliesTo.Keys -join ', ')." }
    $objectGuid = [guid]::Empty
    $objectName = "$(& $get 'objectType')"
    if ($objectName) {
        # What the GUID is, by the rights it is for.
        $kinds = @(
            if ($mask -band 0x3) { 'Class' }
            if ($mask -band 0x100) { 'ExtendedRight' }
            if ($mask -band 0x8) { 'ValidatedWrite' }
            if ($mask -band 0x30) { 'Attribute', 'PropertySet' }
        )
        if (-not $kinds.Count) { $kinds = @('ExtendedRight', 'PropertySet', 'Attribute', 'ValidatedWrite', 'Class') }
        $objectGuid = Find-PSGPOSchemaGuid -Directory $Directory -Name $objectName -Kind $kinds
    }
    $inheritedName = "$(& $get 'inheritedObjectType')"
    $inheritedGuid = if ($inheritedName) { Find-PSGPOSchemaGuid -Directory $Directory -Name $inheritedName -Kind Class } else { [guid]::Empty }
    $object = $objectGuid -ne [guid]::Empty -or $inheritedGuid -ne [guid]::Empty
    $aceType = if ($type -eq 'Deny') { if ($object) { [GPOToolsAce]::AccessDeniedObject } else { [GPOToolsAce]::AccessDenied } } else { if ($object) { [GPOToolsAce]::AccessAllowedObject } else { [GPOToolsAce]::AccessAllowed } }
    $ace = [GPOToolsAce]::new([byte]$aceType, [byte]$script:PSGPOAppliesTo[$applies], [uint32]$mask, (Resolve-PSGPOPrincipalSid -Directory $Directory -Principal $principal), $objectGuid)
    $ace.InheritedObjectType = $inheritedGuid
    $ace
}

# The class of an item of a directory (its objectClass): a container by its kind.
function Get-PSGPOItemClass {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [object]$Item)

    if ($Item -is [GPOToolsContainer]) {
        switch ($Item.Kind) {
            'Domain' { return 'domainDNS' }
            'OrganizationalUnit' { return 'organizationalUnit' }
            'Builtin' { return 'builtinDomain' }
            default { return 'container' }
        }
    }
    "$($Item.ObjectClass)"
}

# The entries an item of a directory in memory has as its own: those described (turned into ACEs
# once), and its protection from accidental deletion as Active Directory Users and Computers writes
# it (Everyone denied Delete and Delete subtree on it, Delete all child objects on the container of
# one protected); the denied ones first, as Windows orders them.
function Get-PSGPOMemoryExplicitAce {
    [CmdletBinding()]
    [OutputType([GPOToolsAce])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item
    )

    $own = [System.Collections.Generic.List[GPOToolsAce]]::new()
    $security = $Item.MemorySecurity
    if ($security) {
        if ($null -eq $security.Aces) {
            $read = [System.Collections.Generic.List[GPOToolsAce]]::new()
            foreach ($described in @($security.Permissions)) { $read.Add((ConvertTo-PSGPOAce -Directory $Directory -Permission $described)) }
            $security.Aces = $read
        }
        $own.AddRange($security.Aces)
    }
    if ($Item.IsProtected) { $own.Add([GPOToolsAce]::new([GPOToolsAce]::AccessDenied, 0, 0x00010040, 'S-1-1-0', [guid]::Empty)) }
    if ($Item -is [GPOToolsContainer]) {
        $children = @($Item.Children | Where-Object IsProtected)
        if ($null -ne $Directory.MemoryObjects -and $Directory.MemoryObjects.ContainsKey($Item.DistinguishedName)) {
            $children += @($Directory.MemoryObjects[$Item.DistinguishedName] | Where-Object IsProtected)
        }
        if ($children.Count) { $own.Add([GPOToolsAce]::new([GPOToolsAce]::AccessDenied, 0, 0x00000002, 'S-1-1-0', [guid]::Empty)) }
    }
    @($own | Where-Object { $_.IsDeny() }) + @($own | Where-Object { -not $_.IsDeny() })
}

# The security descriptor of an item of a directory in memory, as a domain controller computes it:
# its owner (Domain Admins by default), its own entries, then those its containers pass on to it
# (unless its inheritance is disabled): an entry for its descendants of another class only passes
# through it (inherit only), one for its children only stops at it.
function Get-PSGPOMemorySecurityDescriptor {
    [CmdletBinding()]
    [OutputType([GPOToolsSecurityDescriptor])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$DistinguishedName
    )

    $item = $Directory.FindObject($DistinguishedName)
    $security = $item.MemorySecurity
    $descriptor = [GPOToolsSecurityDescriptor]::new()
    $descriptor.Control = [GPOToolsSecurityDescriptor]::DaclPresent -bor [GPOToolsSecurityDescriptor]::DaclAutoInherited
    $domainSid = Get-PSGPODirectoryDomainSid -Directory $Directory
    $descriptor.Owner = if ($security -and $security.Owner) { Resolve-PSGPOPrincipalSid -Directory $Directory -Principal $security.Owner } elseif ($domainSid) { "$domainSid-512" } else { $null }
    $descriptor.Group = $descriptor.Owner
    $descriptor.Dacl = [System.Collections.Generic.List[GPOToolsAce]]::new()
    foreach ($ace in @(Get-PSGPOMemoryExplicitAce -Directory $Directory -Item $item)) { $descriptor.Dacl.Add($ace) }
    $disabled = $security -and $security.InheritanceDisabled
    if ($disabled) { $descriptor.Control = $descriptor.Control -bor [GPOToolsSecurityDescriptor]::DaclProtected }
    if ($disabled -or ($item -is [GPOToolsContainer] -and $item.Kind -eq 'Domain')) { return $descriptor }

    $above = Get-PSGPOMemorySecurityDescriptor -Directory $Directory -DistinguishedName ([GPOToolsDirectory]::GetParentDistinguishedName($DistinguishedName))
    $class = try { Find-PSGPOSchemaGuid -Directory $Directory -Name (Get-PSGPOItemClass -Item $item) -Kind Class } catch { [guid]::Empty }
    foreach ($ace in @($above.Dacl)) {
        if (-not ($ace.Flags -band [GPOToolsAce]::ContainerInherit)) { continue }
        $once = ($ace.Flags -band 0x04) -ne 0
        $fits = $ace.InheritedObjectType -eq [guid]::Empty -or $ace.InheritedObjectType -eq $class
        if ($once -and -not $fits) { continue }
        [int]$flags = [GPOToolsAce]::Inherited
        if (-not $once) { $flags = $flags -bor [GPOToolsAce]::ContainerInherit }
        if (-not $fits) { $flags = $flags -bor [GPOToolsAce]::InheritOnly }
        $inherited = [GPOToolsAce]::new($ace.Type, [byte]$flags, $ace.Mask, $ace.Sid, $ace.ObjectType)
        $inherited.InheritedObjectType = $ace.InheritedObjectType
        $descriptor.Dacl.Add($inherited)
    }
    $descriptor
}

# The names of the schema and of the extended rights of the forest, read from the domain controller,
# those of Active Directory Users and Computers over them.
function Read-PSGPOLdapSchemaGuid {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory)

    # The names of Active Directory Users and Computers last: they win.
    New-PSGPOSchemaGuidName -Entry (@(Read-PSGPOLdapSchemaGuidEntry -Directory $Directory) + $script:PSGPOSchemaGuidTable)
}

# The names of the schema and of the extended rights of the forest as the domain controller gives
# them: the classes and attributes (schemaIDGUID), the property sets, extended rights and validated
# writes (rightsGuid, by validAccesses); each one GUID, kind, name.
function Read-PSGPOLdapSchemaGuidEntry {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory)

    $entries = [System.Collections.Generic.List[object]]::new()
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $root = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase '' -Scope Base -Attribute 'schemaNamingContext', 'configurationNamingContext'
        $schema = Get-PSGPOLdapValue $root 'schemaNamingContext'
        $configuration = Get-PSGPOLdapValue $root 'configurationNamingContext'
        foreach ($item in Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $schema -Scope OneLevel -Filter '(|(objectClass=classSchema)(objectClass=attributeSchema))' `
                -Attribute 'lDAPDisplayName', 'schemaIDGUID', 'objectClass' -BinaryAttribute 'schemaIDGUID') {
            $bytes = @($item.Attributes['schemaIDGUID'])[0]
            $name = Get-PSGPOLdapValue $item 'lDAPDisplayName'
            if (-not $bytes -or -not $name) { continue }
            $kind = if (@($item.Attributes['objectClass']) -contains 'classSchema') { 'Class' } else { 'Attribute' }
            $entries.Add(@([guid]::new([byte[]]$bytes).ToString(), $kind, $name))
        }
        foreach ($item in Invoke-PSGPOLdapSearch -Connection $connection -SearchBase "CN=Extended-Rights,$configuration" -Scope OneLevel -Filter '(objectClass=controlAccessRight)' `
                -Attribute 'displayName', 'rightsGuid', 'validAccesses' -AllowMissing) {
            $right = Get-PSGPOLdapValue $item 'rightsGuid'
            $name = Get-PSGPOLdapValue $item 'displayName'
            $parsed = [guid]::Empty
            if (-not $name -or -not [guid]::TryParse("$right", [ref]$parsed)) { continue }
            $access = [int](Get-PSGPOLdapValue $item 'validAccesses')
            if ($access -band 0x30) { $entries.Add(@($parsed.ToString(), 'PropertySet', $name)) }
            if ($access -band 0x100) { $entries.Add(@($parsed.ToString(), 'ExtendedRight', $name)) }
            if ($access -band 0x8) { $entries.Add(@($parsed.ToString(), 'ValidatedWrite', $name)) }
        }
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The schema of $($Directory.DomainName) cannot be read from $($Directory.Server)." -ErrorRecord $_
        throw
    } finally {
        $connection.Dispose()
    }
    # Each entry one object: the pipeline unrolls the list, not the entries.
    $entries.ToArray()
}

# The name of a GUID of an ACE as $Kind, in the words of the interface (a class as Active Directory
# Users and Computers names it); the GUID when the forest does not name it so.
function Get-PSGPOSchemaGuidText {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [hashtable]$Names,
        [Parameter(Mandatory)] [guid]$Guid,
        # One kind, or the first of several the GUID is
        [Parameter(Mandatory)] [string[]]$Kind
    )

    $known = $Names[$Guid]
    if (-not $known) { return $Guid.ToString() }
    # The kinds asked first, else what the forest names it otherwise (a property set Samba AD does
    # not give as an extended right too).
    foreach ($wanted in @($Kind) + @('Attribute', 'PropertySet', 'ExtendedRight', 'ValidatedWrite', 'Class')) {
        if (-not $known.ContainsKey($wanted)) { continue }
        if ($wanted -eq 'Class') {
            # As Active Directory Users and Computers names the classes in the permissions.
            if ($known[$wanted] -eq 'inetOrgPerson') { return 'InetOrgPerson' }
            return Get-PSGPOObjectClassText -ObjectClass $known[$wanted]
        }
        if ($wanted -eq 'Attribute') { return $known[$wanted] }
        return Get-PSGPOText $known[$wanted]
    }
    $Guid.ToString()
}

# The access of an ACE in the words of Active Directory Users and Computers: Full control, Read,
# Write, the rights one by one, and for an object ACE what it names (Reset Password, Create User
# objects, Read and write Personal Information...).
function Get-PSGPOPermissionAccessText {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [GPOToolsAce]$Ace,
        [Parameter(Mandatory)] [hashtable]$Names
    )

    [long]$mask = $Ace.Mask
    # The generic rights, as the directory maps them.
    if ($mask -band 0x10000000) { $mask = $mask -bor $script:PSGPOFullControlMask }
    if ($mask -band 0x80000000L) { $mask = $mask -bor $script:PSGPOReadMask }
    if ($mask -band 0x40000000) { $mask = $mask -bor 0x20028 }
    if ($mask -band 0x20000000) { $mask = $mask -bor 0x20004 }
    $mask = $mask -band $script:PSGPOFullControlMask
    $object = $Ace.ObjectType -ne [guid]::Empty
    if (-not $object -and ($mask -band $script:PSGPOFullControlMask) -eq $script:PSGPOFullControlMask) { return Get-PSGPOText 'Full control' }
    $parts = [System.Collections.Generic.List[string]]::new()
    if (-not $object -and ($mask -band $script:PSGPOReadMask) -eq $script:PSGPOReadMask) { $parts.Add((Get-PSGPOText 'Read')); $mask -= $script:PSGPOReadMask }
    if (-not $object -and ($mask -band $script:PSGPOWriteMask) -eq $script:PSGPOWriteMask) { $parts.Add((Get-PSGPOText 'Write')); $mask -= $script:PSGPOWriteMask }
    $both = $object -and ($mask -band 0x30) -eq 0x30
    foreach ($right in $script:PSGPORight.Keys) {
        $bit = $script:PSGPORight[$right]
        if (-not ($mask -band $bit)) { continue }
        $text = if ($object) {
            switch ($right) {
                'CreateChild' { Get-PSGPOText 'Create {0} objects' (Get-PSGPOSchemaGuidText -Names $Names -Guid $Ace.ObjectType -Kind Class) }
                'DeleteChild' { Get-PSGPOText 'Delete {0} objects' (Get-PSGPOSchemaGuidText -Names $Names -Guid $Ace.ObjectType -Kind Class) }
                'Self' { Get-PSGPOSchemaGuidText -Names $Names -Guid $Ace.ObjectType -Kind ValidatedWrite, Attribute }
                'ReadProperty' { Get-PSGPOText $(if ($both) { 'Read and write {0}' } else { 'Read {0}' }) (Get-PSGPOSchemaGuidText -Names $Names -Guid $Ace.ObjectType -Kind Attribute, PropertySet) }
                'WriteProperty' { if (-not $both) { Get-PSGPOText 'Write {0}' (Get-PSGPOSchemaGuidText -Names $Names -Guid $Ace.ObjectType -Kind Attribute, PropertySet) } }
                'ControlAccess' {
                    # An extended right by its name; on a property (a confidential attribute, a property
                    # set), the control access to it.
                    $known = $Names[$Ace.ObjectType]
                    if ($known -and -not $known.ContainsKey('ExtendedRight') -and ($known.ContainsKey('Attribute') -or $known.ContainsKey('PropertySet'))) {
                        Get-PSGPOText 'Control access to {0}' (Get-PSGPOSchemaGuidText -Names $Names -Guid $Ace.ObjectType -Kind Attribute, PropertySet)
                    } else { Get-PSGPOSchemaGuidText -Names $Names -Guid $Ace.ObjectType -Kind ExtendedRight }
                }
                default { $null }
            }
        } else { $null }
        if ($null -eq $text -and -not ($object -and $right -eq 'WriteProperty' -and $both)) { $text = Get-PSGPOText (Get-PSGPORightText -Right $right) }
        if ($text -and -not $parts.Contains($text)) { $parts.Add($text) }
    }
    if (-not $parts.Count) { return Get-PSGPOText 'Special' }
    $parts -join ', '
}

# A right of the directory as Active Directory Users and Computers names it alone.
function Get-PSGPORightText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Right)

    switch ($Right) {
        'CreateChild' { 'Create all child objects' }
        'DeleteChild' { 'Delete all child objects' }
        'ListChildren' { 'List contents' }
        'Self' { 'All validated writes' }
        'ReadProperty' { 'Read all properties' }
        'WriteProperty' { 'Write all properties' }
        'DeleteTree' { 'Delete subtree' }
        'ListObject' { 'List object' }
        'ControlAccess' { 'All extended rights' }
        'Delete' { 'Delete' }
        'ReadControl' { 'Read permissions' }
        'WriteDacl' { 'Modify permissions' }
        'WriteOwner' { 'Modify owner' }
    }
}

# What an ACE applies to, in the words of Active Directory Users and Computers: this object, its
# descendants, those of a class.
function Get-PSGPOPermissionScopeText {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [GPOToolsAce]$Ace,
        [Parameter(Mandatory)] [hashtable]$Names
    )

    $inherit = ($Ace.Flags -band [GPOToolsAce]::ContainerInherit) -ne 0
    $only = ($Ace.Flags -band [GPOToolsAce]::InheritOnly) -ne 0
    $once = ($Ace.Flags -band 0x04) -ne 0
    $class = if ($Ace.InheritedObjectType -ne [guid]::Empty) { Get-PSGPOSchemaGuidText -Names $Names -Guid $Ace.InheritedObjectType -Kind Class }
    if (-not $inherit) { return Get-PSGPOText 'This object only' }
    if ($once) {
        if (-not $only) { return Get-PSGPOText 'This object and its child objects' }
        if ($class) { return Get-PSGPOText 'Child {0} objects only' $class }
        return Get-PSGPOText 'Child objects only'
    }
    if ($only) {
        if ($class) { return Get-PSGPOText 'Descendant {0} objects' $class }
        return Get-PSGPOText 'All descendant objects'
    }
    if ($class) { return Get-PSGPOText 'This object and descendant {0} objects' $class }
    Get-PSGPOText 'This object and all descendant objects'
}

# The ACE of a container an inherited ACE comes from: the same entry, its own (not inherited), and
# passed on to its descendants.
function Test-PSGPOInheritedAceSource {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [GPOToolsAce]$Inherited, [Parameter(Mandatory)] [GPOToolsAce]$Candidate)

    -not ($Candidate.Flags -band [GPOToolsAce]::Inherited) -and ($Candidate.Flags -band [GPOToolsAce]::ContainerInherit) -and
    $Candidate.Type -eq $Inherited.Type -and $Candidate.Mask -eq $Inherited.Mask -and $Candidate.Sid -eq $Inherited.Sid -and
    $Candidate.ObjectType -eq $Inherited.ObjectType -and $Candidate.InheritedObjectType -eq $Inherited.InheritedObjectType
}

# The containers the inherited ACEs of a DACL come from, by their index: the nearest one above the
# object whose DACL has the entry as its own, read up to the domain; an index missing when none is
# found (a container the account may not read).
function Find-PSGPOInheritedSource {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [Parameter(Mandatory)] [GPOToolsSecurityDescriptor]$Descriptor
    )

    $sources = @{}
    $waiting = [System.Collections.Generic.List[int]]::new()
    for ($i = 0; $i -lt @($Descriptor.Dacl).Count; $i++) {
        $ace = $Descriptor.Dacl[$i]
        if ($ace.IsKnown() -and ($ace.Flags -band [GPOToolsAce]::Inherited)) { $waiting.Add($i) }
    }
    $domain = $Directory.Domain.DistinguishedName
    $current = $DistinguishedName
    while ($waiting.Count -and -not [string]::Equals($current, $domain, [System.StringComparison]::OrdinalIgnoreCase)) {
        $current = [GPOToolsDirectory]::GetParentDistinguishedName($current)
        if (-not $current) { break }
        try { $above = $Directory.ReadSecurityDescriptor($current) }
        catch { Write-Verbose "The permissions of $current are not read: $($_.Exception.GetBaseException().Message)"; break }
        foreach ($index in @($waiting)) {
            foreach ($candidate in @($above.Dacl)) {
                if ($candidate.IsKnown() -and (Test-PSGPOInheritedAceSource -Inherited $Descriptor.Dacl[$index] -Candidate $candidate)) {
                    $sources[$index] = $current
                    $null = $waiting.Remove($index)
                    break
                }
            }
        }
    }
    $sources
}

# The permissions of an object of a directory, as the Security tab of Active Directory Users and
# Computers shows them: its owner, whether it inherits, its entries in words (those of an unknown
# type, kept as they are, are not shown); where each inherited one comes from with -Source.
function ConvertTo-PSGPOObjectSecurity {
    [CmdletBinding()]
    [OutputType([GPOToolsObjectSecurity])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [switch]$Source
    )

    $descriptor = $Directory.ReadSecurityDescriptor($DistinguishedName)
    $names = $Directory.GetSchemaGuids()
    $aces = @($descriptor.Dacl | Where-Object { $_ -and $_.IsKnown() })
    $principals = $Directory.ResolveAccountNames([string[]]@(@($descriptor.Owner) + @($aces.Sid) | Where-Object { $_ } | Select-Object -Unique))
    $sources = if ($Source) { Find-PSGPOInheritedSource -Directory $Directory -DistinguishedName $DistinguishedName -Descriptor $descriptor } else { @{} }
    $security = [GPOToolsObjectSecurity]::new()
    $security.DistinguishedName = $DistinguishedName
    $security.Name = [GPOToolsDirectory]::GetRdnValue($DistinguishedName)
    $security.OwnerSid = $descriptor.Owner
    $security.Owner = if ($descriptor.Owner -and $principals.ContainsKey($descriptor.Owner)) { $principals[$descriptor.Owner] } else { $descriptor.Owner }
    $security.InheritanceEnabled = -not ($descriptor.Control -band [GPOToolsSecurityDescriptor]::DaclProtected)
    $security.Descriptor = $descriptor
    $security.Permissions = [GPOToolsPermission[]]@(for ($i = 0; $i -lt @($descriptor.Dacl).Count; $i++) {
            $ace = $descriptor.Dacl[$i]
            if (-not $ace.IsKnown()) { continue }
            $permission = [GPOToolsPermission]::new()
            $permission.DistinguishedName = $DistinguishedName
            $permission.Sid = $ace.Sid
            $permission.Principal = if ($principals.ContainsKey($ace.Sid)) { $principals[$ace.Sid] } else { $ace.Sid }
            $permission.Type = if ($ace.IsDeny()) { 'Deny' } else { 'Allow' }
            $permission.Access = Get-PSGPOPermissionAccessText -Ace $ace -Names $names
            $permission.AppliesTo = Get-PSGPOPermissionScopeText -Ace $ace -Names $names
            $permission.IsInherited = ($ace.Flags -band [GPOToolsAce]::Inherited) -ne 0
            $permission.InheritedFrom = if ($sources.ContainsKey($i)) { $sources[$i] } else { '' }
            $permission.Mask = $ace.Mask
            $permission.ObjectType = if ($ace.ObjectType -ne [guid]::Empty) { Get-PSGPOSchemaGuidText -Names $names -Guid $ace.ObjectType -Kind Attribute, PropertySet, ExtendedRight, ValidatedWrite, Class } else { '' }
            $permission.InheritedObjectType = if ($ace.InheritedObjectType -ne [guid]::Empty) { Get-PSGPOSchemaGuidText -Names $names -Guid $ace.InheritedObjectType -Kind Class } else { '' }
            $permission.Ace = $ace
            $permission
        })
    $security
}

# The security descriptor of an object, read from the domain controller (its owner, group and DACL).
function Read-PSGPOLdapSecurityDescriptor {
    [CmdletBinding()]
    [OutputType([GPOToolsSecurityDescriptor])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$DistinguishedName
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        Get-PSGPODomainSecurityDescriptor -Connection $connection -DistinguishedName $DistinguishedName
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The permissions of $DistinguishedName cannot be read from $($Directory.Server)." -ErrorRecord $_
        throw
    } finally {
        $connection.Dispose()
    }
}

# The name of a well-known SID as Windows writes it in an ACL (NT AUTHORITY\SYSTEM, BUILTIN\Administrators,
# Everyone, CORP\Domain Admins for an account of the domain $DomainSid); $null for another one.
function Get-PSGPOWellKnownSidText {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [string]$Sid,
        [string]$DomainSid,
        [string]$NetBiosName
    )

    $known = [GPOToolsWellKnownSid]::FindBySid($Sid)
    if (-not $known) { return $null }
    if ($known.IsDomainAccount() -and -not ($DomainSid -and $Sid -eq $known.GetSid($DomainSid))) { return $null }
    $known.GetQualifiedName($NetBiosName)
}

# The names of SIDs in the domain of the domain controller: the well-known ones, the others by their
# account (CORP\name); a SID found nowhere (another domain) keeps its text.
function Resolve-PSGPOLdapSidName {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [AllowEmptyCollection()] [string[]]$Sid = @()
    )

    $names = @{}
    $wanted = @($Sid | Where-Object { $_ } | Select-Object -Unique)
    if (-not $wanted.Count) { return $names }
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        # The SID of the domain: its accounts every domain has are named by their RID (Key Admins,
        # which a Samba AD domain does not have).
        $domainSid = Get-PSGPODirectoryDomainSid -Directory $Directory
        $others = [System.Collections.Generic.List[string]]::new()
        foreach ($value in $wanted) {
            $known = [GPOToolsWellKnownSid]::FindBySid($value)
            if ($known -and -not $known.IsDomainAccount()) { $names[$value] = $known.GetQualifiedName('') } else { $others.Add($value) }
        }
        $found = if ($others.Count) { Resolve-PSGPODomainSid -Connection $connection -DomainDistinguishedName $Directory.Domain.DistinguishedName -Sid $others.ToArray() } else { @{} }
    } finally {
        $connection.Dispose()
    }
    foreach ($value in $others) {
        $name = $found[$value]
        if ($name -and $name -ne $value) { $names[$value] = if ($Directory.NetBiosName) { "$($Directory.NetBiosName)\$name" } else { $name }; continue }
        $known = Get-PSGPOWellKnownSidText -Sid $value -DomainSid $domainSid -NetBiosName $Directory.NetBiosName
        $names[$value] = if ($known) { $known } else { $value }
    }
    $names
}

# The names of SIDs in a directory in memory: the well-known ones, the accounts of its objects
# (CORP\name); another SID keeps its text.
function Resolve-PSGPOMemorySidName {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [AllowEmptyCollection()] [string[]]$Sid = @()
    )

    $names = @{}
    $domainSid = Get-PSGPODirectoryDomainSid -Directory $Directory
    foreach ($value in @($Sid | Where-Object { $_ } | Select-Object -Unique)) {
        # BUILTIN\Administrators, NT AUTHORITY\SYSTEM: as Windows names them, not as accounts of the domain.
        $known = [GPOToolsWellKnownSid]::FindBySid($value)
        if ($known -and -not $known.IsDomainAccount()) { $names[$value] = $known.GetQualifiedName(''); continue }
        $dn = $Directory.FindDistinguishedNameBySid($value)
        $name = $null
        if ($dn) {
            $object = try { $Directory.FindObject($dn) } catch { $null }
            $account = if ($object -and $object.PSObject.Properties['SamAccountName'] -and $object.SamAccountName) { $object.SamAccountName } else { [GPOToolsDirectory]::GetRdnValue($dn) }
            $name = if ($Directory.NetBiosName) { "$($Directory.NetBiosName)\$account" } else { $account }
        }
        if (-not $name) { $name = Get-PSGPOWellKnownSidText -Sid $value -DomainSid $domainSid -NetBiosName $Directory.NetBiosName }
        $names[$value] = if ($name) { $name } else { $value }
    }
    $names
}
