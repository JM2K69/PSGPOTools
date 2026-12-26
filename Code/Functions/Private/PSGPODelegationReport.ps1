<#
    What the containers of a domain delegate, read in one pass for the console of the delegation
    (Show-DelegationAvalonia): for each container, the roles of the domain it gives and to whom
    (granted, or partial: the drift from the role), and the tasks of the Delegation of Control Wizard
    it gives that are not part of a role granted to the same account there. The security descriptors
    of the containers are read once (Get-PSGPODescriptorMap); a container whose descriptor cannot be
    read is left out. The DNS too, for the whole domain: the tasks of the DNS its zones and the
    containers of its zones (CN=MicrosoftDNS of DomainDnsZones and ForestDnsZones) give.
#>

# The roles and tasks the containers of $Directory give (those below $SearchBase), each one an
# entry: Kind (Role, Task), Name (the role, or the task as Get-PSGPODelegationTask names it), Text,
# Principal, Sid, State (Granted, Partial), Missing, the container and its DN, IsManaged (whether the
# account manages the container, read for an account that is not an administrator of the domain),
# CanDelegate (whether its rights there give modify the permissions: grant again, take back).
function Read-PSGPODelegationReport {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [string]$SearchBase
    )

    $base = if ($SearchBase) { $Directory.FindObject($SearchBase).DistinguishedName } else { $Directory.Domain.DistinguishedName }
    $containers = @($Directory.GetContainers() | Where-Object {
            $_.Kind -ne [GPOToolsContainerKind]::Builtin -and ([string]::Equals($_.DistinguishedName, $base, [System.StringComparison]::OrdinalIgnoreCase) -or
                $_.DistinguishedName.EndsWith(",$base", [System.StringComparison]::OrdinalIgnoreCase))
        })
    $nameCache = @{}
    $taskTemplate = Get-PSGPODelegationTemplate -Directory $Directory
    if ($containers.Count) { Read-PSGPOContainerDelegation -Directory $Directory -Container $containers -NameCache $nameCache -TaskTemplate $taskTemplate }
    if ([string]::Equals($base, $Directory.Domain.DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase)) {
        Read-PSGPODnsDelegation -Directory $Directory -NameCache $nameCache -TaskTemplate $taskTemplate
    }
}

# The roles and tasks of the containers of the domain, as Read-PSGPODelegationReport gives them.
# -PreferTask (the shields of the console of the users and computers): a partial role whose entries
# found are all those of tasks granted to the same account there is said as these tasks. The ACL
# has no history: two tasks delegated by the wizard look like a role of the domain that holds them
# and more; the console of the delegation still says the role partial, its drift.
function Read-PSGPOContainerDelegation {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [object[]]$Container, [hashtable]$NameCache, [System.Collections.IDictionary]$TaskTemplate,
        # Their security descriptors by DN, already read (Get-PSGPODescriptorMap)
        [hashtable]$DescriptorMap,
        [switch]$PreferTask
    )

    # The loop below names its container as the parameter: the list kept apart.
    $containers = $Container
    $Directory.ReadManagedState([object[]]$containers)
    $descriptors = if ($DescriptorMap) { $DescriptorMap } else { Get-PSGPODescriptorMap -Directory $Directory -Item $containers }
    if (-not $TaskTemplate) { $TaskTemplate = Get-PSGPODelegationTemplate -Directory $Directory }
    $roles = @(Get-PSGPODelegationRoleList)
    $assignments = @(if ($roles.Count) { Find-PSGPORoleAssignment -Directory $Directory -Container $containers -Role $roles -DescriptorMap $descriptors -NameCache $nameCache })
    foreach ($container in $containers) {
        $descriptor = $descriptors[$container.DistinguishedName]
        if (-not $descriptor) { continue }
        $canDelegate = Test-PSGPODelegationAllowed -Item $container
        $here =@($assignments | Where-Object { [string]::Equals($_.DistinguishedName, $container.DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase) })
        $delegations = @(Find-PSGPODelegation -Directory $Directory -DistinguishedName $container.DistinguishedName -Descriptor $descriptor -TaskTemplate $TaskTemplate -NameCache $nameCache)
        if ($PreferTask) {
            $here = @($here | Where-Object { $_.State -ne 'Partial' -or -not (Test-PSGPOTaskExplainedRole -Assignment $_ -Delegation $delegations -TaskTemplate $TaskTemplate) })
        }
        foreach ($assignment in $here) {
            [pscustomobject]@{
                Kind = 'Role'; Name = $assignment.Role; Text = $assignment.Role; Principal = $assignment.Principal; Sid = $assignment.Sid; State = $assignment.State
                Missing = $assignment.Missing; DistinguishedName = $container.DistinguishedName; Container = $container; IsManaged = $container.IsManaged; CanDelegate = $canDelegate
            }
        }
        foreach ($delegation in $delegations) {
            # A task of a role granted to the account there: the role says it.
            $covered = @($here | Where-Object {
                    $assignment = $_
                    $assignment.Sid -eq $delegation.Sid -and $assignment.State -eq 'Granted' -and @(@($roles | Where-Object Name -EQ $assignment.Role)[0].Tasks) -contains $delegation.Task
                })
            if ($covered.Count) { continue }
            [pscustomobject]@{
                Kind = 'Task'; Name = $delegation.Task; Text = $delegation.Text; Principal = $delegation.Principal; Sid = $delegation.Sid; State = $delegation.State
                Missing = $delegation.Missing; DistinguishedName = $container.DistinguishedName; Container = $container; IsManaged = $container.IsManaged; CanDelegate = $canDelegate
            }
        }
    }
}

# The entries a role found on a container has (Find-PSGPORoleAssignment) are all those of tasks
# granted in full to the same account there (Find-PSGPODelegation): the tasks explain them.
function Test-PSGPOTaskExplainedRole {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] [GPOToolsRoleAssignment]$Assignment,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Delegation,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$TaskTemplate
    )

    $entries = @($Assignment.Entries)
    if (-not $entries.Count) { return $false }
    $granted = @(foreach ($each in $Delegation) {
            if ($each.Sid -eq $Assignment.Sid -and $each.State -eq 'Granted') { Copy-PSGPOAceForSid -Ace $TaskTemplate[$each.Task] -Sid $each.Sid }
        })
    foreach ($entry in $entries) {
        if (-not @($granted | Where-Object { Test-PSGPOSameAce -Left $_ -Right $entry }).Count) { return $false }
    }
    $true
}

# The tasks of the DNS its zones (forward and reverse) and the containers of its zones
# (CN=MicrosoftDNS of DomainDnsZones and ForestDnsZones) give, as Read-PSGPODelegationReport gives
# them; what cannot be read left out.
function Read-PSGPODnsDelegation {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [hashtable]$NameCache, [System.Collections.IDictionary]$TaskTemplate)

    $zones = @(try { $Directory.GetDnsZones() | Where-Object Kind -In 'Forward', 'Reverse' } catch { Write-Verbose "The DNS zones are not read: $($_.Exception.Message)" })
    $names = @(foreach ($partition in 'DomainDnsZones', 'ForestDnsZones') { "CN=MicrosoftDNS,DC=$partition,$($Directory.Domain.DistinguishedName)" }) + @($zones | ForEach-Object { $_.DistinguishedName })
    foreach ($name in $names) {
        try {
            $item = $Directory.FindObject($name)
            $descriptor = $Directory.ReadSecurityDescriptor($name)
        } catch {
            Write-Verbose "The delegations of $name are not read: $($_.Exception.Message)"
            continue
        }
        # What the account manages there: all of it for an administrator of the domain.
        $managed = if ($Directory.ManagerSids) { Test-PSGPOManagedDescriptor -Descriptor $descriptor -Sid $Directory.ManagerSids -Container $true } else { $true }
        # Grant again, take back: modify the permissions (WRITE_DAC).
        $canDelegate = if ($Directory.ManagerSids) { $managed -and [bool]((Get-PSGPOEffectiveMask -Descriptor $descriptor -Sid $Directory.ManagerSids) -band 0x40000) } else { $true }
        foreach ($delegation in @(Find-PSGPODelegation -Directory $Directory -DistinguishedName $name -Descriptor $descriptor -TaskTemplate $TaskTemplate -NameCache $NameCache)) {
            [pscustomobject]@{
                Kind = 'Task'; Name = $delegation.Task; Text = $delegation.Text; Principal = $delegation.Principal; Sid = $delegation.Sid; State = $delegation.State
                Missing = $delegation.Missing; DistinguishedName = $name; Container = $item; IsManaged = $managed; CanDelegate = $canDelegate
            }
        }
    }
}
# A role in short, in the language of the interface: its tasks and its own permissions.
function Get-PSGPORoleSummary {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDelegationRole]$Role)

    $tasks = @($Role.Tasks).Count
    $permissions = @($Role.Permissions).Count
    @(
        if ($tasks) { Get-PSGPOText $(if ($tasks -eq 1) { '1 task' } else { '{0} tasks' }) $tasks }
        if ($permissions) { Get-PSGPOText $(if ($permissions -eq 1) { '1 permission of its own' } else { '{0} permissions of its own' }) $permissions }
    ) -join ', '
}

# An entry of the report as a row of the console: the folder of the container, the account, the
# role or the task, whether all its entries are there.
function ConvertTo-PSGPOAccessRow {
    [CmdletBinding()]
    [OutputType([AvaloniaAccessRow])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [object]$Entry)

    [AvaloniaAccessRow]@{
        Container = Get-PSGPOContainerPath -DistinguishedName $Entry.DistinguishedName -DomainName $Directory.DomainName
        Account = $Entry.Principal
        Granted = $Entry.Text
        Kind = Get-PSGPOText $(if ($Entry.Kind -eq 'Role') { 'Role' } elseif ($Entry.Kind -eq 'Other') { 'Permissions' } else { 'Task' })
        State = if ($Entry.State -eq 'Granted') { Get-PSGPOText 'Granted' } elseif ($Entry.Missing -eq 1) { Get-PSGPOText 'Partial: 1 entry missing' } else { Get-PSGPOText 'Partial: {0} entries missing' $Entry.Missing }
        Opacity = if ($Entry.IsManaged) { 1 } else { 0.45 }
        Entry = $Entry
    }
}
