function Set-PSGPODelegationRole {
    <#
    .SYNOPSIS
        Changes a role of the delegation of control of the domain: its name, its description, its
        tasks, its permissions.
    .DESCRIPTION
        The role is changed in the configuration of the domain (Delegation.Roles), only what is
        given: -Task and -Permission replace those it has. The containers it was granted on keep
        their entries: Get-PSGPORoleAssignment says where it is now partial, Grant-PSGPODelegation
        -Role gives it again as it is.

        Only the administrators of the domain write its configuration; its other settings are
        kept. A role OADUC left in the domain is changed the same way: the first change copies its
        roles and its DHCP servers in the configuration of HGPM. -WhatIf says what would be written.
    .PARAMETER Name
        The role, by its name.
    .PARAMETER NewName
        Its new name.
    .PARAMETER Description
        What the role is for.
    .PARAMETER Task
        Its tasks, as Get-PSGPODelegationTask names them.
    .PARAMETER Permission
        Its own permissions, as New-PSGPODelegationRole takes them.
    .PARAMETER PassThru
        Gives the role once written.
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
        Set-PSGPODelegationRole -Name 'Helpdesk' -Task ResetUserPasswords, UnlockUsers, ReadLapsPasswords, ExpireLapsPasswords
    .OUTPUTS
        GPOToolsDelegationRole
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgpodelegationrole/
    .LINK
        Get-PSGPODelegationRole
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDelegationRole])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [string]$Name,

        [string]$NewName,

        [string]$Description,

        [ValidateSet('ManageUsers', 'ResetUserPasswords', 'UnlockUsers', 'ReadUsers', 'ManageGroups', 'ModifyGroupMembership', 'ManageComputers', 'ManageGroupPolicyLinks',
            'RsopPlanning', 'RsopLogging', 'ManageInetOrgPersons', 'ResetInetOrgPersonPasswords', 'ReadInetOrgPersons', 'ReadLapsPasswords', 'ExpireLapsPasswords', 'LapsComputerSelf')]
        [string[]]$Task,

        [hashtable[]]$Permission,

        [switch]$PassThru,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    begin {
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    }
    process {
        Use-PSGPODomainConfiguration -Directory $Directory
        try {
            # The roles as the domain has them now: another console may have changed them.
            Use-PSGPODomainConfiguration -Directory $Directory -Force
            $roles = @(Get-PSGPODelegationRoleList)
            $role = Get-PSGPODelegationRoleByName -Name $Name
            $changed = [GPOToolsDelegationRole]@{ Name = $role.Name; Description = $role.Description; Tasks = $role.Tasks; Permissions = $role.Permissions }
            if ($PSBoundParameters.ContainsKey('NewName')) {
                $changed.Name = $NewName.Trim()
                if (-not [string]::Equals($changed.Name, $role.Name, [System.StringComparison]::OrdinalIgnoreCase) -and
                    @($roles | Where-Object { [string]::Equals($_.Name, $changed.Name, [System.StringComparison]::OrdinalIgnoreCase) }).Count) { throw "The role '$NewName' is already defined." }
            }
            if ($PSBoundParameters.ContainsKey('Description')) { $changed.Description = $Description }
            if ($PSBoundParameters.ContainsKey('Task')) { $changed.Tasks = [string[]]@($Task) }
            if ($PSBoundParameters.ContainsKey('Permission')) { $changed.Permissions = [object[]]@($Permission) }
            $problems = @(Test-PSGPODelegationRoleData -Role @(ConvertTo-PSGPODelegationRoleData -Role $changed))
            if ($problems.Count) { throw ($problems -join ' ') }
            if ($PSCmdlet.ShouldProcess($Directory.GetConfigurationPath(), "Change the role '$($role.Name)'$(Get-PSGPOOaducTakeOverText)")) {
                Save-PSGPODelegationRoleList -Directory $Directory -Role @(foreach ($each in $roles) { if ($each.Name -eq $role.Name) { $changed } else { $each } })
                if ($PassThru) { Get-PSGPODelegationRoleByName -Name $changed.Name }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetDelegationRole', 'WriteError', $Name))
        }
    }
}
