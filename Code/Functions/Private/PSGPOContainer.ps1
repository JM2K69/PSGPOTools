<#
    The containers of the domain read over LDAP, as the tree of Users and Computers shows them: the
    organizational units, the containers such as CN=Users, the builtin domain, and those of the
    advanced view, with what the account may create in each. Read the first time a console or a
    command asks for them (GetRootContainer of the directory): the GPOs do not need them.
#>

# The kind of a container by its classes (objectClass): an OU, the builtin domain, else a container.
function Get-PSGPOContainerKind {
    [CmdletBinding()]
    [OutputType([GPOToolsContainerKind])]
    param([AllowEmptyCollection()] [string[]]$ObjectClass = @())

    if ($ObjectClass -contains 'organizationalUnit') { return [GPOToolsContainerKind]::OrganizationalUnit }
    # LostAndFound: the objects whose container was deleted while they were created.
    if ($ObjectClass -contains 'lostAndFound') { return [GPOToolsContainerKind]::Container }
    if ($ObjectClass -contains 'builtinDomain') { return [GPOToolsContainerKind]::Builtin }
    [GPOToolsContainerKind]::Container
}

# Adds the containers of search entries to a directory, each below its parent (parents first, by
# number of RDNs), those already there left; then sorts the containers by name. A container below
# one the directory does not have is left out (below CN=System when the advanced view is not read).
# A container is advanced when it is kept for the advanced view, or below one that is.
function Add-PSGPOContainerEntry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [AllowEmptyCollection()] [object[]]$Entry = @(),
        [switch]$EffectiveRights
    )

    $byDn = @{}
    foreach ($known in $Directory.GetContainers()) { $byDn[$known.DistinguishedName] = $known }
    $depth = { @([regex]::Matches($_.DistinguishedName, '(?<!\\),')).Count }
    foreach ($item in @($Entry | Sort-Object $depth, { $_.DistinguishedName })) {
        if ($byDn.ContainsKey($item.DistinguishedName)) { continue }
        $parent = $byDn["$([GPOToolsDirectory]::GetParentDistinguishedName($item.DistinguishedName))"]
        if (-not $parent) {
            Write-Verbose "Container left out, its parent is not read: $($item.DistinguishedName)"
            continue
        }
        $name = Get-PSGPOLdapValue $item 'name'
        if (-not $name) { $name = [GPOToolsDirectory]::GetRdnValue($item.DistinguishedName) }
        $container = $Directory.AddContainer($parent, $name, $item.DistinguishedName, (Get-PSGPOContainerKind -ObjectClass @($item.Attributes['objectClass'])))
        $container.Description = Get-PSGPOLdapValue $item 'description'
        $container.IsAdvanced = $parent.IsAdvanced -or "$(Get-PSGPOLdapValue $item 'showInAdvancedViewOnly')" -eq 'TRUE'
        $container.CreatableClasses = if ($EffectiveRights) { [string[]]@($item.Attributes['allowedChildClassesEffective'] | Where-Object { $_ }) } else { [string[]]@('*') }
        $byDn[$container.DistinguishedName] = $container
    }
    # By name below each parent, as Active Directory Users and Computers shows them.
    $Directory.SortContainers()
}

# Gives a directory its containers from the entries read: the domain (its description, the classes
# the account may create in it) and those below it (name, objectClass, description,
# showInAdvancedViewOnly, allowedChildClassesEffective). Without -EffectiveRights, every right is
# assumed.
function Set-PSGPODirectoryContainerEntry {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The properties of a directory in memory.')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] $DomainEntry,
        [AllowEmptyCollection()] [object[]]$ContainerEntry = @(),
        [switch]$EffectiveRights
    )

    $Directory.ContainersRead = $true
    $root = $Directory.RootContainer
    $root.Children.Clear()
    $root.CreatableClasses = if ($EffectiveRights) { [string[]]@($DomainEntry.Attributes['allowedChildClassesEffective'] | Where-Object { $_ }) } else { [string[]]@('*') }
    $root.Description = Get-PSGPOLdapValue $DomainEntry 'description'
    Add-PSGPOContainerEntry -Directory $Directory -Entry $ContainerEntry -EffectiveRights:$EffectiveRights
}

# The containers the tree shows, read from the domain controller of the directory: the OUs, the
# builtin domain, the containers not kept for the advanced view. And what an account that is not an
# administrator manages, read from its SIDs (its own, its groups).
function Read-PSGPODirectoryContainer {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        # A connection already open, left open; a connection of its own by default.
        [object]$Connection
    )

    $domainDN = $Directory.Domain.DistinguishedName
    $own = -not $Connection
    if ($own) { $Connection = New-PSGPODirectoryConnection -Directory $Directory }
    try {
        # allowedChildClassesEffective: what the account may create there, for its rights.
        $domain = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $domainDN -Scope Base -Attribute 'description', 'allowedChildClassesEffective'
        if (-not $domain) { throw "The domain object $domainDN cannot be read: the account has no access to the directory (anonymous bind?)." }
        $entries = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $domainDN -Scope Subtree `
                -Filter '(|(objectClass=organizationalUnit)(objectClass=builtinDomain)(&(objectClass=container)(!(showInAdvancedViewOnly=TRUE))))' `
                -Attribute 'name', 'objectClass', 'description', 'showInAdvancedViewOnly', 'allowedChildClassesEffective')
        if (-not $Directory.IsDomainAdministrator -and $Directory.Account -and $Directory.Account -ne 'Anonymous') {
            Set-PSGPODirectoryManager -Directory $Directory -Connection $connection -DomainDistinguishedName $domainDN -Account $Directory.Account
        }
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The containers of the domain cannot be read from $($Directory.Server)." -ErrorRecord $_
        throw
    } finally {
        if ($own) { $Connection.Dispose() }
    }
    Set-PSGPODirectoryContainerEntry -Directory $Directory -DomainEntry $domain -ContainerEntry $entries -EffectiveRights
}

# The containers of the advanced view of Active Directory Users and Computers (CN=System and what is
# in it, LostAndFound, Program Data...), read the first time the view is asked for and added to the
# directory, flagged advanced.
function Read-PSGPOAdvancedContainer {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory)

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $entries = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Directory.Domain.DistinguishedName -Scope Subtree `
                -Filter '(|(objectClass=organizationalUnit)(objectClass=builtinDomain)(objectClass=container)(objectClass=lostAndFound))' `
                -Attribute 'name', 'objectClass', 'description', 'showInAdvancedViewOnly', 'allowedChildClassesEffective')
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The containers of the advanced view cannot be read from $($Directory.Server)." -ErrorRecord $_
        throw
    } finally {
        $connection.Dispose()
    }
    Add-PSGPOContainerEntry -Directory $Directory -Entry $entries -EffectiveRights
}
