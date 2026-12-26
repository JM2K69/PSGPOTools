function New-PSGPODelegationRole {
    <#
    .SYNOPSIS
        Defines a role of the delegation of control of the domain: tasks and permissions under a
        name.
    .DESCRIPTION
        A role (a helpdesk, a team, a service) is written to the configuration of the domain
        (Delegation.Roles of SYSVOL\<domain>\PSGPOTools\Configuration.psd1), for every console of the
        domain: its tasks (those of Get-PSGPODelegationTask) and its own permissions, as
        Add-PSGPOObjectPermission takes them (without the account: the role gives them to the
        account it is granted to). Grant-PSGPODelegation -Role gives it on containers.

        -Predefined adds the predefined roles of HGPM the domain has not yet, named in the language
        of the interface: Helpdesk, Account managers, Group managers, Group members, Workstation
        technicians, LAPS readers, Readers, Group Policy links, Phone book; then the roles of a
        tiered administration, one for each function a domain local group of the tiers is given
        (AGDLP): User accounts, Groups, Computers, Contact managers, Domain join, BitLocker
        recovery, LAPS expiration. A role of LAPS is left out when the schema has no LAPS, BitLocker
        recovery when it has no msFVE-RecoveryInformation. Once added, they are roles as the
        others: Set-PSGPODelegationRole and Remove-PSGPODelegationRole change and delete them.

        Only the administrators of the domain write its configuration; its other settings are
        kept. The first change of a role copies there the roles and the DHCP servers OADUC left in
        the domain (Get-PSGPOConfiguration, Oaduc). A name already used is refused. -WhatIf says what would be written.
    .PARAMETER Name
        The name of the role: Helpdesk Paris, Tier 1 servers...
    .PARAMETER Description
        What the role is for.
    .PARAMETER Task
        Its tasks, as Get-PSGPODelegationTask names them.
    .PARAMETER Permission
        Its own permissions: tables @{ rights = 'ReadProperty', 'WriteProperty'; objectType =
        'telephoneNumber'; appliesTo = 'Descendants'; inheritedObjectType = 'user' } (type:
        Allow, the default, or Deny).
    .PARAMETER Predefined
        Adds the predefined roles the domain has not yet, instead of a role of its own.
    .PARAMETER PassThru
        Gives the role once written; with -Predefined, the roles added.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        New-PSGPODelegationRole -Name 'Helpdesk' -Description 'The passwords of the users, the LAPS passwords' -Task ResetUserPasswords, UnlockUsers, ReadLapsPasswords
    .EXAMPLE
        New-PSGPODelegationRole -Predefined -PassThru | Format-Table Name, Tasks
    .EXAMPLE
        New-PSGPODelegationRole -Name 'Phone book' -Permission @{ rights = 'ReadProperty', 'WriteProperty'; objectType = 'telephoneNumber'; appliesTo = 'Descendants'; inheritedObjectType = 'user' }
    .OUTPUTS
        GPOToolsDelegationRole
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgpodelegationrole/
    .LINK
        Get-PSGPODelegationRole
    .LINK
        Grant-PSGPODelegation
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDelegationRole])]
    param(
        [Parameter(Mandatory, Position = 0, ParameterSetName = 'Domain')]
        [Parameter(Mandatory, Position = 0, ParameterSetName = 'Directory')]
        [string]$Name,

        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'Directory')]
        [string]$Description,

        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'Directory')]
        [ValidateSet('ManageUsers', 'ResetUserPasswords', 'UnlockUsers', 'ReadUsers', 'ManageGroups', 'ModifyGroupMembership', 'ManageComputers', 'ManageGroupPolicyLinks',
            'RsopPlanning', 'RsopLogging', 'ManageInetOrgPersons', 'ResetInetOrgPersonPasswords', 'ReadInetOrgPersons', 'ReadLapsPasswords', 'ExpireLapsPasswords', 'LapsComputerSelf')]
        [string[]]$Task = @(),

        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'Directory')]
        [hashtable[]]$Permission = @(),

        [Parameter(Mandatory, ParameterSetName = 'PredefinedDomain')]
        [Parameter(Mandatory, ParameterSetName = 'PredefinedDirectory')]
        [switch]$Predefined,

        [switch]$PassThru,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [Parameter(Mandatory, ParameterSetName = 'PredefinedDirectory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'PredefinedDomain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'PredefinedDomain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'PredefinedDomain')]
        [switch]$UseSsl
    )

    $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    # The roles as the domain has them now: another console may have changed them.
    Use-PSGPODomainConfiguration -Directory $Directory -Force
    $roles = @(Get-PSGPODelegationRoleList)
    if ($Predefined) {
        $added = @(Get-PSGPOMissingDelegationRolePreset -Directory $Directory)
        if (-not $added.Count) { Write-Verbose "The domain $($Directory.DomainName) has the predefined roles already."; return }
        if ($PSCmdlet.ShouldProcess($Directory.GetConfigurationPath(), "Add the predefined roles $(@($added.Name) -join ', ')$(Get-PSGPOOaducTakeOverText)")) {
            Save-PSGPODelegationRoleList -Directory $Directory -Role (@($roles) + @($added))
            if ($PassThru) { foreach ($each in $added) { Get-PSGPODelegationRoleByName -Name $each.Name } }
        }
        return
    }
    if (@($roles | Where-Object { [string]::Equals($_.Name, $Name.Trim(), [System.StringComparison]::OrdinalIgnoreCase) }).Count) { throw "The role '$Name' is already defined: Set-PSGPODelegationRole changes it." }
    $role = [GPOToolsDelegationRole]@{ Name = $Name.Trim(); Description = $Description; Tasks = [string[]]$Task; Permissions = [object[]]$Permission }
    $problems = @(Test-PSGPODelegationRoleData -Role @(ConvertTo-PSGPODelegationRoleData -Role $role))
    if ($problems.Count) { throw ($problems -join ' ') }
    if ($PSCmdlet.ShouldProcess($Directory.GetConfigurationPath(), "Define the role '$($role.Name)'$(Get-PSGPOOaducTakeOverText)")) {
        Save-PSGPODelegationRoleList -Directory $Directory -Role (@($roles) + @($role))
        if ($PassThru) { Get-PSGPODelegationRoleByName -Name $role.Name }
    }
}
