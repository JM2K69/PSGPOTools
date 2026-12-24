<#
    What the account of the console manages in the objects of the domain: every account sees the whole domain,
    as in Active Directory Users and Computers; what it does not manage is greyed and read only, or
    not shown with View.ShowUnmanaged = $false (the containers above what it manages then shown
    greyed, as the path to it).

    Read from the permissions: an object is managed when an entry of its DACL that applies to it
    gives the account (its SID, or one of its groups as tokenGroups gives them) a right that changes
    it: delete, write, a validated write, an extended right, the permissions, the owner, Full
    control. A container is managed when one of its entries gives such a right on it or
    on the objects below it (the users delegated to a helpdesk). The entries of Everyone and
    Authenticated Users are not counted, nor Change Password (everyone changes their own). An
    administrator of the domain manages everything, and so does a directory in memory unless it is
    shown as an account sees it (its ManagerSids).
#>

# The rights that change something: create and delete child objects, a validated write, write a
# property, delete a subtree, an extended right, delete, modify the permissions, the owner, and the
# generic Full control and Write.
$script:PSGPOManageMask = [long]0x500D016B
$script:PSGPOChangePasswordGuid = [guid]'ab721a53-1e2f-11d0-9819-00aa0040529b'
# The links of the Group Policy (gPLink, gPOptions): a domain, an organizational unit or a site has
# them, not an object; their delegation (Manage Group Policy links) changes no object below.
$script:PSGPOContainerOnlyAttribute = @([guid]'f30e3bbe-9ff0-11d1-b603-0000f80367c1', [guid]'f30e3bbf-9ff0-11d1-b603-0000f80367c1')

# The account (its SIDs) manages the object or the container of this security descriptor ($Class:
# the GUID of its class; $Self: the object is the account itself, its entries for SELF count).
function Test-PSGPOManagedDescriptor {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] [GPOToolsSecurityDescriptor]$Descriptor,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [string[]]$Sid,
        [guid]$Class = [guid]::Empty,
        [bool]$Container,
        [switch]$Self
    )

    foreach ($ace in @($Descriptor.Dacl)) {
        if (-not $ace -or -not $ace.IsKnown() -or $ace.IsDeny()) { continue }
        $mine = $Sid -contains $ace.Sid -or ($Self -and $ace.Sid -eq 'S-1-5-10')
        if (-not $mine) { continue }
        $rights = [long]$ace.Mask -band $script:PSGPOManageMask
        # An object: creating or deleting objects below it is not changing it (the computers a
        # helpdesk may create in its unit).
        if (-not $Container) { $rights = $rights -band (-bnot [long]0x3) }
        if (-not $rights) { continue }
        # Change Password alone: everyone may change their own.
        if ($rights -eq 0x100 -and $ace.ObjectType -eq $script:PSGPOChangePasswordGuid) { continue }
        # A container: managed by an entry for it or for the objects below it.
        if ($Container) { return $true }
        if ($ace.Flags -band [GPOToolsAce]::InheritOnly) { continue }
        if ($script:PSGPOContainerOnlyAttribute -contains $ace.ObjectType) { continue }
        if ($ace.InheritedObjectType -ne [guid]::Empty -and $ace.InheritedObjectType -ne $Class) { continue }
        return $true
    }
    $false
}

# The rights the account (its SIDs) has on the object of this security descriptor, as the domain
# controller decides them: the entries that apply to the object itself in their order (denied then
# allowed, explicit then inherited), the first entry that names a right deciding it; Full control
# gives every right. $ObjectType: the rights for a property or a class too (write the name, delete
# a child of a class); else only the entries for no property nor class. $Class: the class of the
# object, for the entries set for one class.
function Get-PSGPOEffectiveMask {
    [CmdletBinding()]
    [OutputType([long])]
    param(
        [Parameter(Mandatory)] [GPOToolsSecurityDescriptor]$Descriptor,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [string[]]$Sid,
        [guid]$Class = [guid]::Empty,
        [guid]$ObjectType = [guid]::Empty,
        [switch]$Self
    )

    [long]$granted = 0
    [long]$denied = 0
    foreach ($ace in @($Descriptor.Dacl)) {
        if (-not $ace -or -not $ace.IsKnown()) { continue }
        if (-not ($Sid -contains $ace.Sid -or ($Self -and $ace.Sid -eq 'S-1-5-10'))) { continue }
        if ($ace.Flags -band [GPOToolsAce]::InheritOnly) { continue }
        if ($ace.InheritedObjectType -ne [guid]::Empty -and $ace.InheritedObjectType -ne $Class) { continue }
        if ($ace.ObjectType -ne [guid]::Empty -and $ace.ObjectType -ne $ObjectType) { continue }
        [long]$mask = $ace.Mask
        # Generic All and Generic Write, as the domain controller maps them.
        if ($mask -band 0x10000000) { $mask = $mask -bor 0xF01FF }
        if ($mask -band 0x40000000) { $mask = $mask -bor 0x20028 }
        $mask = $mask -band 0x00FFFFFF
        $undecided = $mask -band (-bnot ($granted -bor $denied))
        if ($ace.IsDeny()) { $denied = $denied -bor $undecided } else { $granted = $granted -bor $undecided }
    }
    $granted
}

# What the account may do to an item it manages, as Active Directory Users and Computers offers it:
# Delegate (modify the permissions), Delete (delete it, or delete the objects of its class from its
# container) and Move, Rename (write its name). $Parent: the security descriptor of its container;
# $NameAttribute: the GUID of the attribute name, found once for a list.
function Get-PSGPOAllowedAction {
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsSecurityDescriptor]$Descriptor,
        [AllowNull()] [GPOToolsSecurityDescriptor]$Parent,
        [guid]$Class = [guid]::Empty,
        [guid]$ParentClass = [guid]::Empty,
        [guid]$NameAttribute = [guid]::Empty,
        [switch]$Self
    )

    $sids = [string[]]@($Directory.ManagerSids)
    $mask = Get-PSGPOEffectiveMask -Descriptor $Descriptor -Sid $sids -Class $Class -Self:$Self
    $allowed = [System.Collections.Generic.List[string]]::new()
    # WRITE_DAC
    if ($mask -band 0x40000) { $allowed.Add('Delegate') }
    # DELETE, or DELETE_CHILD of its container for its class
    $delete = [bool]($mask -band 0x10000)
    if (-not $delete -and $Parent) { $delete = [bool]((Get-PSGPOEffectiveMask -Descriptor $Parent -Sid $sids -Class $ParentClass -ObjectType $Class) -band 0x2) }
    if ($delete) { $allowed.Add('Delete') }
    # WRITE_PROPERTY of its name
    $name = if ($PSBoundParameters.ContainsKey('NameAttribute')) { $NameAttribute } else { Get-PSGPONameAttributeGuid -Directory $Directory }
    if ((Get-PSGPOEffectiveMask -Descriptor $Descriptor -Sid $sids -Class $Class -ObjectType $name -Self:$Self) -band 0x20) { $allowed.Add('Rename') }
    , [string[]]$allowed
}

# The account may delegate the item (change its permissions): it manages it and its rights give
# modify the permissions (Allowed); everything for an administrator of the domain.
function Test-PSGPODelegationAllowed {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] [object]$Item)

    [bool]($Item -and $Item.IsManaged -and @($Item.Allowed) -contains 'Delegate')
}

# The GUID of the attribute name (an empty GUID when the schema does not say it).
function Get-PSGPONameAttributeGuid {
    [CmdletBinding()]
    [OutputType([guid])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    try { Find-PSGPOSchemaGuid -Directory $Directory -Name 'name' -Kind Attribute } catch { [guid]::Empty }
}

# The descriptors of the containers of items, those $Known does not hold read (by DN).
function Get-PSGPOParentDescriptor {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Item, [hashtable]$Known)

    $map = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
    $missing = [System.Collections.Generic.List[object]]::new()
    foreach ($parent in @($Item | ForEach-Object { [GPOToolsDirectory]::GetParentDistinguishedName($_.DistinguishedName) } | Where-Object { $_ } | Select-Object -Unique)) {
        if ($Known -and $Known[$parent]) { $map[$parent] = $Known[$parent] } else { $missing.Add([pscustomobject]@{ DistinguishedName = $parent }) }
    }
    if ($missing.Count) { $read = Get-PSGPODescriptorMap -Directory $Directory -Item $missing.ToArray(); foreach ($dn in $read.Keys) { $map[$dn] = $read[$dn] } }
    $map
}

# The SIDs of the account a directory is read with (its own first, then its groups, as tokenGroups
# gives them), for what it manages; left unset when they cannot be read (nothing greyed: the domain
# controller decides).
function Set-PSGPODirectoryManager {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The properties of a directory in memory.')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] $Connection,
        [Parameter(Mandatory)] [string]$DomainDistinguishedName,
        [Parameter(Mandatory)] [string]$Account
    )

    try {
        # One list: the function gives its SIDs as one object.
        [string[]]$sids = Get-PSGPOAccountGroupSid -Connection $Connection -DomainDistinguishedName $DomainDistinguishedName -Account $Account
    } catch {
        Write-Verbose "The groups of $Account are not read: $($_.Exception.GetBaseException().Message)"
        return
    }
    if (-not $sids.Count) { return }
    $Directory.AccountSid = $sids[0]
    $Directory.ManagerSids = $sids
}

# The SIDs an account of a directory in memory has in its token: its own, those of its groups (and
# of the groups of its groups), its primary group; for a directory in memory shown as this account
# sees it.
function Get-PSGPOMemoryManagerSid {
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Principal
    )

    $sid = Resolve-PSGPOPrincipalSid -Directory $Directory -Principal $Principal
    $sids = [System.Collections.Generic.List[string]]::new()
    $sids.Add($sid)
    $dn = $Directory.FindDistinguishedNameBySid($sid)
    if (-not $dn) { return , [string[]]$sids }
    $account = $Directory.FindObject($dn)
    $queue = [System.Collections.Generic.Queue[string]]::new()
    foreach ($group in @($account.MemberOf)) { if ($group) { $queue.Enqueue($group) } }
    if ($account.PSObject.Properties['PrimaryGroupId'] -and $account.PrimaryGroupId -and $sid -match '^(S-1-5-21-\d+-\d+-\d+)-\d+$') {
        $primary = $Directory.FindDistinguishedNameBySid("$($Matches[1])-$($account.PrimaryGroupId)")
        if ($primary) { $queue.Enqueue($primary) }
    }
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    while ($queue.Count) {
        $next = $queue.Dequeue()
        if (-not $seen.Add($next)) { continue }
        $group = try { $Directory.FindObject($next) } catch { $null }
        if (-not $group) { continue }
        if ($group.ObjectSid -and -not $sids.Contains($group.ObjectSid)) { $sids.Add($group.ObjectSid) }
        foreach ($above in @($group.MemberOf)) { if ($above) { $queue.Enqueue($above) } }
    }
    , [string[]]$sids
}

# The item is the account of the console itself (the first of its SIDs): its entries for SELF are
# its own; not those of its groups.
function Test-PSGPOAccountItem {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [object]$Item)

    $Item.PSObject.Properties['ObjectSid'] -and $Item.ObjectSid -and @($Directory.ManagerSids).Count -and $Item.ObjectSid -eq @($Directory.ManagerSids)[0]
}

# The class of each item of a list, as a GUID, found once for each class.
function Get-PSGPOItemClassGuid {
    [CmdletBinding()]
    [OutputType([guid])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [object]$Item, [Parameter(Mandatory)] [hashtable]$Known)

    $class = Get-PSGPOItemClass -Item $Item
    if (-not $Known.ContainsKey($class)) { $Known[$class] = try { Find-PSGPOSchemaGuid -Directory $Directory -Name $class -Kind Class } catch { [guid]::Empty } }
    $Known[$class]
}

# Whether the account, as ManagerSids gives it, manages each item, and what it may do to it, from
# the security descriptors of the items ($Descriptors, by DN) and of their containers. An item whose
# descriptor cannot be read is not greyed and offers everything: the domain controller decides.
function Set-PSGPOItemManagedState {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The properties of objects in memory.')]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Item, [Parameter(Mandatory)] [hashtable]$Descriptors)

    $classes = @{}
    $parents = Get-PSGPOParentDescriptor -Directory $Directory -Item $Item -Known $Descriptors
    $nameAttribute = Get-PSGPONameAttributeGuid -Directory $Directory
    foreach ($each in $Item) {
        $descriptor = $Descriptors[$each.DistinguishedName]
        $class = Get-PSGPOItemClassGuid -Directory $Directory -Item $each -Known $classes
        $self = Test-PSGPOAccountItem -Directory $Directory -Item $each
        if (-not $descriptor) {
            $each.IsManaged = $true
        } else {
            $each.IsManaged = Test-PSGPOManagedDescriptor -Descriptor $descriptor -Sid $Directory.ManagerSids -Class $class -Container ($each -is [GPOToolsContainer]) -Self:$self
            $parentName = [GPOToolsDirectory]::GetParentDistinguishedName($each.DistinguishedName)
            $parentContainer = if ($parentName) { try { $Directory.FindContainer($parentName) } catch { $null } }
            $parentClass = if ($parentContainer) { Get-PSGPOItemClassGuid -Directory $Directory -Item $parentContainer -Known $classes } else { [guid]::Empty }
            # Nothing for what it does not manage (an empty list, not $null).
            $each.Allowed = [string[]]::new(0)
            if ($each.IsManaged) {
                $each.Allowed = Get-PSGPOAllowedAction -Directory $Directory -Descriptor $descriptor -Parent $(if ($parentName) { $parents[$parentName] }) -Class $class -ParentClass $parentClass -NameAttribute $nameAttribute -Self:$self
            }
        }
        $each.ManagedKnown = $true
    }
}

# Whether the account of a directory in memory, as ManagerSids gives it, manages each item.
function Read-PSGPOMemoryManagedState {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Item)

    $descriptors = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($each in $Item) { $descriptors[$each.DistinguishedName] = Get-PSGPOMemorySecurityDescriptor -Directory $Directory -DistinguishedName $each.DistinguishedName }
    Set-PSGPOItemManagedState -Directory $Directory -Item $Item -Descriptors $descriptors
}

# The DACLs of the objects of a container, read in one search (paged): by DN.
function Read-PSGPOLdapChildDescriptor {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] $Connection, [Parameter(Mandatory)] [string]$SearchBase)

    $found = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
    $request = [System.DirectoryServices.Protocols.SearchRequest]::new($SearchBase, '(objectClass=*)', 'OneLevel', 'nTSecurityDescriptor')
    [void]$request.Controls.Add([System.DirectoryServices.Protocols.SecurityDescriptorFlagControl]::new([System.DirectoryServices.Protocols.SecurityMasks]::Dacl))
    $page = [System.DirectoryServices.Protocols.PageResultRequestControl]::new(500)
    [void]$request.Controls.Add($page)
    do {
        $response = $Connection.SendRequest($request)
        foreach ($entry in $response.Entries) {
            $value = $entry.Attributes['nTSecurityDescriptor']
            if ($value) { try { $found[$entry.DistinguishedName] = [GPOToolsSecurityDescriptor]::Parse([byte[]]$value.GetValues([byte[]])[0]) } catch { Write-Verbose "The DACL of $($entry.DistinguishedName) is not read." } }
        }
        $cookie = ($response.Controls | Where-Object { $_ -is [System.DirectoryServices.Protocols.PageResultResponseControl] } | Select-Object -First 1).Cookie
        $page.Cookie = $cookie
    } while ($cookie -and $cookie.Length)
    $found
}

# Whether the account of the directory, as ManagerSids gives it, manages each item: the DACLs of
# the items of a container read in one search (Get-PSGPODescriptorMap). An item whose DACL cannot be
# read is not greyed: the domain controller decides.
function Read-PSGPOLdapManagedState {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory, [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Item)

    Set-PSGPOItemManagedState -Directory $Directory -Item $Item -Descriptors (Get-PSGPODescriptorMap -Directory $Directory -Item $Item)
}

# A container, or one below it, is managed: the path to what the account manages.
function Test-PSGPOManagedBelow {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [GPOToolsContainer]$Container)

    if ($Container.IsManaged) { return $true }
    foreach ($child in $Container.Children) { if (Test-PSGPOManagedBelow -Container $child) { return $true } }
    $false
}
