<#
    The members of a group, as Active Directory Users and Computers changes them (Add to a group,
    the pages Members and Member Of): GPOToolsDirectory.AddGroupMember and RemoveGroupMember.

    A member is a user, a group, a computer or a contact; the scopes of the groups say which group
    holds which ([MS-ADTS] 3.1.1.2.3.5, one domain): a global group holds users, computers and
    global groups; a universal group global and universal groups too; a domain local group any of
    them. A group is not a member of itself. The primary group of an account is not in its
    attribute member (primaryGroupID): it is not removed. An object already a member, or no longer,
    is left as it is.

    Over LDAP, a ModifyRequest of the attribute member of the group for each member (the domain
    controller keeps memberOf), then the audit log with the members changed.
#>

# Why $Member cannot be a member of $Group; nothing when it can.
function Test-PSGPOGroupMember {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [object]$Group,
        [Parameter(Mandatory)] [object]$Member
    )

    if ($Group -isnot [GPOToolsGroup]) { "$($Group.Name) is not a group."; return }
    if ($Member -isnot [GPOToolsUser] -and $Member -isnot [GPOToolsGroup] -and $Member -isnot [GPOToolsComputer] -and $Member -isnot [GPOToolsContact]) {
        "$($Member.Name) cannot be a member of a group: a user, a group, a computer or a contact can."
        return
    }
    if ([string]::Equals($Group.DistinguishedName, $Member.DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase)) { "A group is not a member of itself: $($Group.Name)."; return }
    if ($Member -isnot [GPOToolsGroup]) { return }
    if ($Group.Scope -eq [GPOToolsGroupScope]::Global -and $Member.Scope -ne [GPOToolsGroupScope]::Global) {
        "$($Member.Name) is a $(Get-PSGPOGroupScopeName $Member.Scope) group: a global group holds users, computers and global groups."
    } elseif ($Group.Scope -eq [GPOToolsGroupScope]::Universal -and $Member.Scope -eq [GPOToolsGroupScope]::DomainLocal) {
        "$($Member.Name) is a domain local group: a universal group holds users, computers, global and universal groups."
    }
}

# A scope of a group as a sentence says it: global, domain local, universal.
function Get-PSGPOGroupScopeName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsGroupScope]$Scope)

    switch ($Scope) { 'Global' { 'global' } 'Universal' { 'universal' } default { 'domain local' } }
}

# The RID of the primary group of an account (primaryGroupID), 0 for another object.
function Get-PSGPOPrimaryGroupRid {
    [CmdletBinding()]
    [OutputType([int])]
    param([Parameter(Mandatory)] [object]$Member)

    if ($Member.PSObject.Properties['PrimaryGroupId'] -and $Member.PrimaryGroupId) { return [int]$Member.PrimaryGroupId }
    0
}

# The group is the primary group of the member: the RID of its SID is the primaryGroupID of the
# member.
function Test-PSGPOPrimaryGroup {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] [object]$Group,
        [Parameter(Mandatory)] [object]$Member
    )

    $rid = Get-PSGPOPrimaryGroupRid -Member $Member
    [bool]($rid -and $Group.ObjectSid -and $Group.ObjectSid -match "-$rid`$")
}

# Adds members to a group, or removes them, on the domain controller: a request for each, those
# already members (or no longer) left; the audit log says those changed. The members changed.
function Set-PSGPOLdapGroupMember {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    [OutputType([GPOToolsObject])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGroup]$Group,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Member,
        [Parameter(Mandatory)] [ValidateSet('Add', 'Remove')] [string]$Change
    )

    $operation = if ($Change -eq 'Add') { [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Add } else { [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Delete }
    # What the domain controller answers for a member already there, or not there.
    $unchanged = if ($Change -eq 'Add') { @('AttributeOrValueExists', 'EntryAlreadyExists') } else { @('NoSuchAttribute', 'UnwillingToPerform') }
    $changed = [System.Collections.Generic.List[object]]::new()
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        foreach ($item in $Member) {
            $request = [System.DirectoryServices.Protocols.ModifyRequest]::new($Group.DistinguishedName, $operation, 'member', [string]$item.DistinguishedName)
            try {
                Send-PSGPOLdapChange -Connection $connection -Request $request
                $changed.Add($item)
            } catch {
                $base = $_.Exception.GetBaseException()
                if ($base.PSObject.Properties['Response'] -and "$($base.Response.ResultCode)" -in $unchanged) {
                    Write-Verbose "$($item.DistinguishedName) is $(if ($Change -eq 'Add') { 'already' } else { 'not' }) a member of $($Group.DistinguishedName)."
                    continue
                }
                Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "$($Change)GroupMember of $($item.DistinguishedName) to $($Group.DistinguishedName) on $($Directory.Server) failed." -ErrorRecord $_
                $done = if ($changed.Count) { " ($(@($changed.Name) -join ', ') $(if ($Change -eq 'Add') { 'added' } else { 'removed' }) first)" } else { '' }
                $message = Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change "$(if ($Change -eq 'Add') { 'Adding' } else { 'Removing' }) $($item.Name) $(if ($Change -eq 'Add') { 'to' } else { 'from' }) $($Group.Name)" -Directory $Directory
                if ($changed.Count) { Write-PSGPOGroupMemberAudit -Directory $Directory -Group $Group -Member $changed.ToArray() -Change $Change }
                throw "$message$done"
            }
        }
    } finally {
        $connection.Dispose()
    }
    if ($changed.Count) { Write-PSGPOGroupMemberAudit -Directory $Directory -Group $Group -Member $changed.ToArray() -Change $Change }
    $changed.ToArray()
}

# The line of the audit log of the members added to a group, or removed.
function Write-PSGPOGroupMemberAudit {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGroup]$Group,
        [Parameter(Mandatory)] [object[]]$Member,
        [Parameter(Mandatory)] [string]$Change
    )

    Write-PSGPOAuditEntry -Directory $Directory -Action "$($Change)GroupMember" -Target $Group.DistinguishedName -ObjectClass 'group' -ObjectName $Group.Name `
        -Details ([ordered]@{ Members = [string[]]@($Member.DistinguishedName) })
}

# In memory: the groups of the members (memberOf), those already members (or no longer) left. The
# members changed.
function Set-PSGPOMemoryGroupMember {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the state in memory of a change.')]
    [OutputType([GPOToolsObject])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGroup]$Group,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Member,
        [Parameter(Mandatory)] [ValidateSet('Add', 'Remove')] [string]$Change
    )

    $dn = $Group.DistinguishedName
    foreach ($item in $Member) {
        # The object of the directory (a variable of another name: $Member is the parameter).
        $object = $Directory.FindObject($item.DistinguishedName)
        $is = @($object.MemberOf | Where-Object { [string]::Equals($_, $dn, [System.StringComparison]::OrdinalIgnoreCase) }).Count -gt 0
        if ($Change -eq 'Add' -and -not $is) { $object.MemberOf = [string[]]@(@($object.MemberOf) + $dn); $object }
        elseif ($Change -eq 'Remove' -and $is) { $object.MemberOf = [string[]]@($object.MemberOf | Where-Object { -not [string]::Equals($_, $dn, [System.StringComparison]::OrdinalIgnoreCase) }); $object }
    }
    $Directory.PasswordPolicyStore = $null
}
