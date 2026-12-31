<#
    Rename, Move and Delete of Active Directory Users and Computers, for an object or a container
    (GPOToolsDirectory.RenameObject, MoveObject, RemoveObject), and the protection from accidental
    deletion (SetDeletionProtection, TestDeletionProtection).

    Over LDAP: a ModifyDNRequest renames or moves (the domain controller keeps the links: the
    members of the groups follow), a DeleteRequest deletes (with the tree delete control for a
    container and what it holds); an object protected from accidental deletion is refused before,
    as dsa.msc does, and the domain controller refuses the objects of the system. Then the audit
    log. The tree of the directory, and in memory its objects, follow: their DNs, their containers,
    the groups of the objects.
#>

# The objects of a directory whose DN, account name, user principal name or name is $Identity (a
# user, a group, a computer, a contact; a DN can be any object): one for a DN or an account name.
function Find-PSGPOLdapObjectByIdentity {
    [CmdletBinding()]
    [OutputType([GPOToolsObject])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Identity
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        if ($Identity -match '^\w+=') {
            $entries = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Identity -Scope Base -AllowMissing -Attribute $script:PSGPOObjectAttribute -BinaryAttribute 'objectGUID', 'objectSid')
        } else {
            $name = ConvertTo-PSGPOLdapFilterValue -Value (($Identity -split '\\')[-1])
            $filter = "(&(|(objectClass=user)(objectClass=group)(objectClass=contact))(|(sAMAccountName=$name)(sAMAccountName=$name`$)(userPrincipalName=$name)(cn=$name)))"
            $entries = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Directory.Domain.DistinguishedName -Scope Subtree -Filter $filter `
                    -Attribute $script:PSGPOObjectAttribute -BinaryAttribute 'objectGUID', 'objectSid' -First 50)
        }
    } finally {
        $connection.Dispose()
    }
    $found = @($entries | Where-Object { $_ } | ForEach-Object { ConvertTo-PSGPODirectoryObject -Entry $_ })
    $name = ($Identity -split '\\')[-1]
    $exact = @($found | Where-Object { $_.PSObject.Properties['SamAccountName'] -and [string]::Equals($_.SamAccountName, $name, [System.StringComparison]::OrdinalIgnoreCase) })
    if ($exact.Count -eq 1) { return $exact[0] }
    $found
}

# The first RDN of a DN: CN=Alice Martin of CN=Alice Martin,OU=Users,DC=corp.
function Get-PSGPORelativeDistinguishedName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$DistinguishedName)

    $match = [regex]::Match($DistinguishedName, '(?<!\\),')
    if ($match.Success) { return $DistinguishedName.Substring(0, $match.Index) }
    $DistinguishedName
}

# A DN changed from $Old to $New: the same, or one below it (its end), else as it is.
function Get-PSGPOMovedDistinguishedName {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowEmptyString()] [string]$DistinguishedName,
        [Parameter(Mandatory)] [string]$Old,
        [Parameter(Mandatory)] [string]$New
    )

    if ([string]::Equals($DistinguishedName, $Old, [System.StringComparison]::OrdinalIgnoreCase)) { return $New }
    if ($DistinguishedName.EndsWith(",$Old", [System.StringComparison]::OrdinalIgnoreCase)) { return $DistinguishedName.Substring(0, $DistinguishedName.Length - $Old.Length) + $New }
    $DistinguishedName
}

# Renames or moves an object of the domain controller: one ModifyDNRequest, then the audit log.
function Move-PSGPOLdapObject {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [Parameter(Mandatory)] [string]$NewDistinguishedName,
        # RenameObject or MoveObject
        [Parameter(Mandatory)] [ValidateSet('RenameObject', 'MoveObject')] [string]$Action
    )

    $old = $Item.DistinguishedName
    $request = [System.DirectoryServices.Protocols.ModifyDNRequest]::new($old, [GPOToolsDirectory]::GetParentDistinguishedName($NewDistinguishedName), (Get-PSGPORelativeDistinguishedName -DistinguishedName $NewDistinguishedName))
    $request.DeleteOldRdn = $true
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        Send-PSGPOLdapChange -Connection $connection -Request $request
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "$Action of $old to $NewDistinguishedName on $($Directory.Server) failed." -ErrorRecord $_
        $base = $_.Exception.GetBaseException()
        if ($base.PSObject.Properties['Response'] -and "$($base.Response.ResultCode)" -eq 'EntryAlreadyExists') {
            throw "An object named '$([GPOToolsDirectory]::GetRdnValue($NewDistinguishedName))' already exists in $([GPOToolsDirectory]::GetParentDistinguishedName($NewDistinguishedName))."
        }
        throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change "$(if ($Action -eq 'RenameObject') { 'Renaming' } else { 'Moving' }) $($Item.Name)" -Directory $Directory)
    } finally {
        $connection.Dispose()
    }
    $class = if ($Item -is [GPOToolsContainer]) { if ($Item.Kind -eq 'OrganizationalUnit') { 'organizationalUnit' } else { 'container' } } else { $Item.ObjectClass }
    Write-PSGPOAuditEntry -Directory $Directory -Action $Action -Target $old -ObjectClass $class -ObjectName $Item.Name -Details ([ordered]@{ From = $old; To = $NewDistinguishedName })
}

# The object is protected from accidental deletion, on the domain controller (its DACL).
function Test-PSGPOLdapDeletionProtection {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$DistinguishedName
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try { Test-PSGPODeletionProtection -Descriptor (Get-PSGPODomainSecurityDescriptor -Connection $connection -DistinguishedName $DistinguishedName) }
    finally { $connection.Dispose() }
}

# Protects an object of the domain controller from accidental deletion, or no longer; then the
# audit log.
function Set-PSGPOLdapDeletionProtection {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [Parameter(Mandatory)] [bool]$Protected
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        Set-PSGPODomainDeletionProtection -Connection $connection -DistinguishedName $Item.DistinguishedName -Protected $Protected -Name $Item.Name
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "SetDeletionProtection of $($Item.DistinguishedName) on $($Directory.Server) failed." -ErrorRecord $_
        throw
    } finally {
        $connection.Dispose()
    }
    Write-PSGPOAuditEntry -Directory $Directory -Action 'SetDeletionProtection' -Target $Item.DistinguishedName -ObjectName $Item.Name -Details ([ordered]@{ ProtectedFromAccidentalDeletion = $Protected })
}

# Deletes an object of the domain controller: refused when it is protected from accidental
# deletion, or holds objects without $Recursive (then the tree delete control); then the audit log.
function Remove-PSGPOLdapObject {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [bool]$Recursive
    )

    $dn = $Item.DistinguishedName
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $protected = $false
        try { $protected = Test-PSGPODeletionProtection -Descriptor (Get-PSGPODomainSecurityDescriptor -Connection $connection -DistinguishedName $dn) }
        catch { Write-Verbose "The protection of $dn is not read: $($_.Exception.GetBaseException().Message)" }
        if ($protected) { throw "$($Item.Name) is protected from accidental deletion: clear its protection first (Set-PSGPOObject -ProtectedFromAccidentalDeletion `$false)." }
        $children = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $dn -Scope OneLevel -Attribute 'objectClass' -First 1 -AllowMissing)
        if ($children.Count -and -not $Recursive) { throw "$($Item.Name) contains other objects: delete them first, or delete it with all of the objects it contains (-Recursive)." }
        $request = [System.DirectoryServices.Protocols.DeleteRequest]::new($dn)
        if ($children.Count) { [void]$request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new()) }
        try {
            Send-PSGPOLdapChange -Connection $connection -Request $request
        } catch {
            Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "RemoveObject of $dn on $($Directory.Server) failed." -ErrorRecord $_
            throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change "Deleting $($Item.Name)" -Directory $Directory)
        }
    } finally {
        $connection.Dispose()
    }
    $class = if ($Item -is [GPOToolsContainer]) { if ($Item.Kind -eq 'OrganizationalUnit') { 'organizationalUnit' } else { 'container' } } else { $Item.ObjectClass }
    Write-PSGPOAuditEntry -Directory $Directory -Action 'RemoveObject' -Target $dn -ObjectClass $class -ObjectName $Item.Name -Details ([ordered]@{ Recursive = [bool]$children.Count })
}

# The tree of a directory and, in memory, its objects after a rename or a move: the DN of the item
# and of what is below it, its container, the groups of the objects (memberOf).
function Set-PSGPODirectoryItemName {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the state in memory of a change made.')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [Parameter(Mandatory)] [string]$NewDistinguishedName
    )

    $old = $Item.DistinguishedName
    $oldParent = [GPOToolsDirectory]::GetParentDistinguishedName($old)
    $newParent = [GPOToolsDirectory]::GetParentDistinguishedName($NewDistinguishedName)
    if ($Item -is [GPOToolsContainer]) {
        if (-not [string]::Equals($oldParent, $newParent, [System.StringComparison]::OrdinalIgnoreCase)) {
            $target = $Directory.FindContainer($newParent)
            $null = $Item.Parent.Children.Remove($Item)
            $target.Children.Add($Item)
            $Item.Parent = $target
        }
        $stack = [System.Collections.Generic.Stack[GPOToolsContainer]]::new()
        $stack.Push($Item)
        while ($stack.Count) {
            $container = $stack.Pop()
            $container.DistinguishedName = Get-PSGPOMovedDistinguishedName -DistinguishedName $container.DistinguishedName -Old $old -New $NewDistinguishedName
            foreach ($child in $container.Children) { $stack.Push($child) }
        }
        $Item.Name = [GPOToolsDirectory]::GetRdnValue($NewDistinguishedName)
        $Item.Parent.Children.Sort([System.Comparison[GPOToolsContainer]] { param($a, $b) [string]::Compare($a.Name, $b.Name, $true) })
    }
    if ($null -ne $Directory.MemoryObjects) {
        # The lists of the containers below a container renamed or moved, under their new DN.
        foreach ($key in @($Directory.MemoryObjects.Keys)) {
            $moved = Get-PSGPOMovedDistinguishedName -DistinguishedName $key -Old $old -New $NewDistinguishedName
            if ($moved -ne $key) {
                $list = $Directory.MemoryObjects[$key]
                $null = $Directory.MemoryObjects.Remove($key)
                $Directory.MemoryObjects[$moved] = $list
            }
        }
        # An object moved to another container.
        if ($Item -is [GPOToolsObject] -and -not [string]::Equals($oldParent, $newParent, [System.StringComparison]::OrdinalIgnoreCase)) {
            if ($Directory.MemoryObjects.ContainsKey($oldParent)) { $null = $Directory.MemoryObjects[$oldParent].Remove($Item) }
            if (-not $Directory.MemoryObjects.ContainsKey($newParent)) { $Directory.MemoryObjects[$newParent] = [System.Collections.Generic.List[GPOToolsObject]]::new() }
            $Directory.MemoryObjects[$newParent].Add($Item)
        }
        foreach ($list in $Directory.MemoryObjects.Values) {
            foreach ($object in $list) {
                $object.DistinguishedName = Get-PSGPOMovedDistinguishedName -DistinguishedName $object.DistinguishedName -Old $old -New $NewDistinguishedName
                if ($object.PSObject.Properties['MemberOf']) { $object.MemberOf = [string[]]@($object.MemberOf | ForEach-Object { Get-PSGPOMovedDistinguishedName -DistinguishedName $_ -Old $old -New $NewDistinguishedName }) }
                if ($object.PSObject.Properties['ManagedBy'] -and $object.ManagedBy) { $object.ManagedBy = Get-PSGPOMovedDistinguishedName -DistinguishedName $object.ManagedBy -Old $old -New $NewDistinguishedName }
            }
        }
        $Directory.PasswordPolicyStore = $null
    }
    if ($Item -is [GPOToolsObject]) {
        $Item.DistinguishedName = $NewDistinguishedName
        $Item.Name = [GPOToolsDirectory]::GetRdnValue($NewDistinguishedName)
    }
}

# In memory, an item can be deleted as a domain controller would let it: not protected, nor
# anything below it; without $Recursive, nothing below it.
function Assert-PSGPOMemoryRemovable {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [bool]$Recursive
    )

    $dn = $Item.DistinguishedName
    $below = @()
    $containers = @()
    if ($Item -is [GPOToolsContainer]) {
        $stack = [System.Collections.Generic.Stack[GPOToolsContainer]]::new()
        $stack.Push($Item)
        while ($stack.Count) {
            $container = $stack.Pop()
            $containers += $container
            foreach ($child in $container.Children) { $stack.Push($child) }
        }
        foreach ($list in @(if ($Directory.MemoryObjects) { $Directory.MemoryObjects.Values })) {
            foreach ($object in $list) { if ($object.DistinguishedName.EndsWith(",$dn", [System.StringComparison]::OrdinalIgnoreCase)) { $below += $object } }
        }
    }
    foreach ($candidate in @($containers) + @($below) + @(if ($Item -isnot [GPOToolsContainer]) { $Item })) {
        if ($candidate.IsProtected) {
            if ($candidate -eq $Item) { throw "$($Item.Name) is protected from accidental deletion: clear its protection first (Set-PSGPOObject -ProtectedFromAccidentalDeletion `$false)." }
            throw "$($Item.Name) holds $($candidate.Name), protected from accidental deletion: clear its protection first."
        }
    }
    if (-not $Recursive -and (($Item -is [GPOToolsContainer] -and $Item.Children.Count) -or $below.Count)) {
        throw "$($Item.Name) contains other objects: delete them first, or delete it with all of the objects it contains (-Recursive)."
    }
}

# The tree of a directory and, in memory, its objects after a delete: the item and what is below
# it, and the groups of the objects that named them.
function Remove-PSGPODirectoryItem {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the state in memory of a change made.')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item
    )

    $dn = $Item.DistinguishedName
    if ($Item -is [GPOToolsContainer] -and $Item.Parent) { $null = $Item.Parent.Children.Remove($Item) }
    if ($null -eq $Directory.MemoryObjects) { return }
    $gone = { param([string]$Value) [string]::Equals($Value, $dn, [System.StringComparison]::OrdinalIgnoreCase) -or $Value.EndsWith(",$dn", [System.StringComparison]::OrdinalIgnoreCase) }
    foreach ($key in @($Directory.MemoryObjects.Keys)) { if (& $gone $key) { $null = $Directory.MemoryObjects.Remove($key) } }
    foreach ($list in $Directory.MemoryObjects.Values) {
        for ($i = $list.Count - 1; $i -ge 0; $i--) { if (& $gone $list[$i].DistinguishedName) { $list.RemoveAt($i) } }
        foreach ($object in $list) {
            if ($object.PSObject.Properties['MemberOf']) { $object.MemberOf = [string[]]@($object.MemberOf | Where-Object { -not (& $gone $_) }) }
        }
    }
    $Directory.PasswordPolicyStore = $null
}
