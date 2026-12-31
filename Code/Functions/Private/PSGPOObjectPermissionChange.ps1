<#
    The changes of the permissions of an object, as Advanced Security Settings of Active Directory
    Users and Computers makes them: entries added or removed (set on the object, the denied ones
    first), another owner, the inheritance of the permissions of its container disabled (its
    inherited entries kept as its own, or removed) or enabled again. Over LDAP the DACL is written
    without its inherited entries (the domain controller computes them again), then each change goes
    to the audit log; in memory the permissions of the item change.
#>

# Two entries are the same: their type, what they apply to, their rights, their account and what
# they are for (an inherited one and its copy set on the object are the same).
function Test-PSGPOSameAce {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [GPOToolsAce]$Left, [Parameter(Mandatory)] [GPOToolsAce]$Right)

    $Left.IsKnown() -and $Right.IsKnown() -and $Left.Type -eq $Right.Type -and ($Left.Flags -band 0x0F) -eq ($Right.Flags -band 0x0F) -and
    $Left.Mask -eq $Right.Mask -and $Left.Sid -eq $Right.Sid -and $Left.ObjectType -eq $Right.ObjectType -and $Left.InheritedObjectType -eq $Right.InheritedObjectType
}

# An entry as one set on the object: not inherited.
function Copy-PSGPOOwnAce {
    [CmdletBinding()]
    [OutputType([GPOToolsAce])]
    param([Parameter(Mandatory)] [GPOToolsAce]$Ace)

    $own = [GPOToolsAce]::new($Ace.Type, [byte]($Ace.Flags -band 0xEF), $Ace.Mask, $Ace.Sid, $Ace.ObjectType)
    $own.InheritedObjectType = $Ace.InheritedObjectType
    $own
}

# The entry is the protection from accidental deletion of Active Directory Users and Computers:
# Everyone denied Delete and Delete subtree on the object.
function Test-PSGPOProtectionAce {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [GPOToolsAce]$Ace)

    $Ace.Type -eq [GPOToolsAce]::AccessDenied -and $Ace.Sid -eq $script:PSGPOEveryoneSid -and $Ace.Mask -eq $script:PSGPODeleteMask -and -not ($Ace.Flags -band 0x0F)
}

# What the audit log keeps of an entry: its account (by name and SID) and the entry in SDDL.
function Get-PSGPOAceAuditDetail {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [GPOToolsAce]$Ace)

    $principal = try { $Directory.ResolveAccountNames(@($Ace.Sid))[$Ace.Sid] } catch { $Ace.Sid }
    [ordered]@{ Principal = $principal; Sid = $Ace.Sid; Type = $(if ($Ace.IsDeny()) { 'Deny' } else { 'Allow' }); Entry = $Ace.ToSddl() }
}

# Why the domain controller refused a change of the permissions of $Name: the message of LDAP made
# readable, or the one already said.
function Get-PSGPOPermissionChangeError {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.ErrorRecord]$ErrorRecord,
        [Parameter(Mandatory)] [string]$Change,
        [GPOToolsLdapDirectory]$Directory
    )

    if ($ErrorRecord.Exception.GetBaseException().PSObject.Properties['Response']) { return Get-PSGPOLdapChangeErrorMessage -ErrorRecord $ErrorRecord -Change $Change -Directory $Directory }
    $ErrorRecord.Exception.GetBaseException().Message
}

# The permissions of an item of a directory in memory, ready to change: its own entries read once.
function Get-PSGPOMemorySecurity {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [object]$Item)

    if (-not $Item.MemorySecurity) { $Item.MemorySecurity = @{ Owner = ''; InheritanceDisabled = $false; Permissions = @(); Aces = $null } }
    # Turns the entries described into ACEs, once.
    $null = Get-PSGPOMemoryExplicitAce -Directory $Directory -Item $Item
    $Item.MemorySecurity
}

# Entries added to or removed from those an item of a directory in memory has as its own: the
# protection from accidental deletion as the directory keeps it. The number changed.
function Set-PSGPOMemoryPermission {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [Parameter(Mandatory)] [GPOToolsAce[]]$Ace,
        [Parameter(Mandatory)] [ValidateSet('Add', 'Remove')] [string]$Change
    )

    $security = Get-PSGPOMemorySecurity -Directory $Directory -Item $Item
    $count = 0
    foreach ($entry in $Ace) {
        if (Test-PSGPOProtectionAce -Ace $entry) {
            if ($Change -eq 'Add' -and -not $Item.IsProtected) { $Item.IsProtected = $true; $count++ }
            elseif ($Change -eq 'Remove' -and $Item.IsProtected) { $Item.IsProtected = $false; $count++ }
            continue
        }
        $same = @($security.Aces | Where-Object { Test-PSGPOSameAce -Left $_ -Right $entry })
        if ($Change -eq 'Add') {
            if ($same.Count) { continue }
            $security.Aces.Add((Copy-PSGPOOwnAce -Ace $entry))
            $count++
        } else {
            foreach ($found in $same) { $null = $security.Aces.Remove($found); $count++ }
        }
    }
    $count
}

# The inheritance of an item of a directory in memory enabled, or disabled: its inherited entries
# kept as its own with $KeepInherited.
function Set-PSGPOMemoryInheritance {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [Parameter(Mandatory)] [bool]$Enabled,
        [bool]$KeepInherited
    )

    $security = Get-PSGPOMemorySecurity -Directory $Directory -Item $Item
    if ($Enabled -or $security.InheritanceDisabled) { $security.InheritanceDisabled = -not $Enabled; return }
    if ($KeepInherited) {
        $descriptor = Get-PSGPOMemorySecurityDescriptor -Directory $Directory -DistinguishedName $Item.DistinguishedName
        foreach ($ace in @($descriptor.Dacl | Where-Object { $_.Flags -band [GPOToolsAce]::Inherited })) {
            if (@($security.Aces | Where-Object { Test-PSGPOSameAce -Left $_ -Right $ace }).Count) { continue }
            $security.Aces.Add((Copy-PSGPOOwnAce -Ace $ace))
        }
    }
    $security.InheritanceDisabled = $true
}

# Entries added to or removed from those an object of the domain controller has as its own (its
# DACL written without the inherited ones), then each one to the audit log. The number changed.
function Set-PSGPOLdapPermission {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [Parameter(Mandatory)] [GPOToolsAce[]]$Ace,
        [Parameter(Mandatory)] [ValidateSet('Add', 'Remove')] [string]$Change
    )

    $changed = [System.Collections.Generic.List[GPOToolsAce]]::new()
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $descriptor = Get-PSGPODomainSecurityDescriptor -Connection $connection -DistinguishedName $Item.DistinguishedName
        $explicit = Get-PSGPOExplicitDescriptor -Descriptor $descriptor
        foreach ($entry in $Ace) {
            $same = @($explicit.Dacl | Where-Object { Test-PSGPOSameAce -Left $_ -Right $entry })
            if ($Change -eq 'Add') {
                if ($same.Count) { continue }
                $own = Copy-PSGPOOwnAce -Ace $entry
                $explicit.AddAce($own)
                $changed.Add($own)
            } else {
                foreach ($found in $same) { $null = $explicit.Dacl.Remove($found); $changed.Add($found) }
            }
        }
        if ($changed.Count) { Set-PSGPODomainDacl -Connection $connection -DistinguishedName $Item.DistinguishedName -Descriptor $explicit -Name $Item.Name }
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The permissions of $($Item.DistinguishedName) cannot be changed on $($Directory.Server)." -ErrorRecord $_
        throw (Get-PSGPOPermissionChangeError -ErrorRecord $_ -Change "The change of the permissions of $($Item.Name)" -Directory $Directory)
    } finally {
        $connection.Dispose()
    }
    $class = Get-PSGPOItemClass -Item $Item
    foreach ($entry in $changed) {
        Write-PSGPOAuditEntry -Directory $Directory -Action $(if ($Change -eq 'Add') { 'AddPermission' } else { 'RemovePermission' }) -Target $Item.DistinguishedName `
            -ObjectClass $class -ObjectName $Item.Name -Details (Get-PSGPOAceAuditDetail -Directory $Directory -Ace $entry)
    }
    $changed.Count
}

# Another owner for an object of the domain controller (only its owner written), then the audit log.
function Set-PSGPOLdapOwner {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [Parameter(Mandatory)] [string]$Sid
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $descriptor = Get-PSGPODomainSecurityDescriptor -Connection $connection -DistinguishedName $Item.DistinguishedName
        $before = $descriptor.Owner
        if ($before -eq $Sid) { return }
        $descriptor.Owner = $Sid
        $request = [System.DirectoryServices.Protocols.ModifyRequest]::new($Item.DistinguishedName,
            [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Replace, 'nTSecurityDescriptor', [byte[]]$descriptor.ToBytes())
        [void]$request.Controls.Add([System.DirectoryServices.Protocols.SecurityDescriptorFlagControl]::new([System.DirectoryServices.Protocols.SecurityMasks]::Owner))
        Send-PSGPOLdapChange -Connection $connection -Request $request
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The owner of $($Item.DistinguishedName) cannot be changed on $($Directory.Server)." -ErrorRecord $_
        throw (Get-PSGPOPermissionChangeError -ErrorRecord $_ -Change "The owner of $($Item.Name)" -Directory $Directory)
    } finally {
        $connection.Dispose()
    }
    $names = try { $Directory.ResolveAccountNames(@($before, $Sid)) } catch { @{} }
    Write-PSGPOAuditEntry -Directory $Directory -Action 'SetOwner' -Target $Item.DistinguishedName -ObjectClass (Get-PSGPOItemClass -Item $Item) -ObjectName $Item.Name `
        -Details ([ordered]@{ Before = $(if ($names[$before]) { $names[$before] } else { $before }); BeforeSid = $before; After = $(if ($names[$Sid]) { $names[$Sid] } else { $Sid }); AfterSid = $Sid })
}

# The inheritance of an object of the domain controller enabled, or disabled: its inherited entries
# kept as its own with $KeepInherited, else removed; then the audit log.
function Set-PSGPOLdapInheritance {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [Parameter(Mandatory)] [bool]$Enabled,
        [bool]$KeepInherited
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $descriptor = Get-PSGPODomainSecurityDescriptor -Connection $connection -DistinguishedName $Item.DistinguishedName
        $protected = ($descriptor.Control -band [GPOToolsSecurityDescriptor]::DaclProtected) -ne 0
        if ($protected -ne $Enabled) { return }
        $explicit = Get-PSGPOExplicitDescriptor -Descriptor $descriptor
        if ($Enabled) {
            $explicit.Control = [uint16]($explicit.Control -band (0xFFFF -bxor [GPOToolsSecurityDescriptor]::DaclProtected))
        } else {
            $explicit.Control = [uint16]($explicit.Control -bor [GPOToolsSecurityDescriptor]::DaclProtected)
            if ($KeepInherited) {
                foreach ($ace in @($descriptor.Dacl | Where-Object { $_.IsKnown() -and ($_.Flags -band [GPOToolsAce]::Inherited) })) {
                    if (@($explicit.Dacl | Where-Object { Test-PSGPOSameAce -Left $_ -Right $ace }).Count) { continue }
                    $explicit.AddAce((Copy-PSGPOOwnAce -Ace $ace))
                }
            }
        }
        Set-PSGPODomainDacl -Connection $connection -DistinguishedName $Item.DistinguishedName -Descriptor $explicit -Name $Item.Name
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The inheritance of the permissions of $($Item.DistinguishedName) cannot be changed on $($Directory.Server)." -ErrorRecord $_
        throw (Get-PSGPOPermissionChangeError -ErrorRecord $_ -Change "The inheritance of the permissions of $($Item.Name)" -Directory $Directory)
    } finally {
        $connection.Dispose()
    }
    Write-PSGPOAuditEntry -Directory $Directory -Action 'SetInheritance' -Target $Item.DistinguishedName -ObjectClass (Get-PSGPOItemClass -Item $Item) -ObjectName $Item.Name `
        -Details ([ordered]@{ InheritanceEnabled = $Enabled; KeepInherited = [bool]($KeepInherited -and -not $Enabled) })
}
