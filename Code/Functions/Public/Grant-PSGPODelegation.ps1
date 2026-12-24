function Grant-PSGPODelegation {
    <#
    .SYNOPSIS
        Delegates the control of containers to users or groups, for common tasks.
    .DESCRIPTION
        As the Delegation of Control Wizard of Active Directory Users and Computers: for each task
        (Get-PSGPODelegationTask), the entries it needs are set on the container for each account,
        as the wizard of Windows sets them (Reset user passwords: Reset Password and pwdLastSet on
        the descendant users...); those the container has already are left. The tasks of LAPS set
        the entries of the attributes of LAPS the schema of the forest has; Let the computers write
        their own LAPS password is for SELF, without -Principal. The tasks of the DNS are delegated
        on a zone (ManageDnsRecords, ManageDnsZone) or on the container of the zones of a partition,
        CN=MicrosoftDNS (ManageDnsZones); the roles of the domain on its containers only.

        Each entry is asked first to the add-ons, then written to the audit log (AddPermission).
        -WhatIf says what would be delegated.
    .PARAMETER Identity
        The containers: an organizational unit, a container or the domain, by its distinguished
        name or name; the objects of Get-PSGPOObject, piped; or a zone of the DNS, or
        CN=MicrosoftDNS of a partition, by its distinguished name (Get-PSGPODnsZone, piped).
    .PARAMETER Principal
        The users or groups: their name, account name, DOMAIN\name, a well-known name or a SID.
    .PARAMETER Task
        The tasks, as Get-PSGPODelegationTask names them.
    .PARAMETER Role
        The roles of the configuration of the domain, by their name (Get-PSGPODelegationRole): their
        tasks and their own permissions.
    .PARAMETER PassThru
        Gives the delegations of the container to these accounts once done (Get-PSGPODelegation).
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
        Grant-PSGPODelegation -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Lyon-Helpdesk' -Task ResetUserPasswords, UnlockUsers
    .EXAMPLE
        Grant-PSGPODelegation -Identity 'OU=Workstations,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Lyon-Helpdesk' -Task ReadLapsPasswords -WhatIf
    .EXAMPLE
        Grant-PSGPODelegation -Identity 'OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Lyon-Helpdesk' -Role 'Helpdesk'
    .EXAMPLE
        Get-PSGPODnsZone -Name corp.contoso.com | Grant-PSGPODelegation -Principal 'GG-DNS-Operators' -Task ManageDnsRecords
    .OUTPUTS
        GPOToolsDelegation
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/grant-psgpodelegation/
    .LINK
        Revoke-PSGPODelegation
    .LINK
        Get-PSGPODelegationTask
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDelegation], [GPOToolsRoleAssignment])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [string[]]$Principal,

        [ValidateSet('ManageUsers', 'ResetUserPasswords', 'UnlockUsers', 'ReadUsers', 'ManageGroups', 'ModifyGroupMembership', 'ManageComputers', 'ManageGroupPolicyLinks',
            'RsopPlanning', 'RsopLogging', 'ManageInetOrgPersons', 'ResetInetOrgPersonPasswords', 'ReadInetOrgPersons', 'ReadLapsPasswords', 'ExpireLapsPasswords', 'LapsComputerSelf',
            'ManageDnsRecords', 'ManageDnsZone', 'ManageDnsZones')]
        [string[]]$Task = @(),

        [string[]]$Role = @(),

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
            if (-not $Task.Count -and -not $Role.Count) { throw 'Give the tasks (-Task) or the roles (-Role) to delegate.' }
            $item = Resolve-PSGPODelegationContainer -Directory $Directory -Identity $Identity
            if ($Role.Count -and (Get-PSGPODelegationTarget -DistinguishedName $item.DistinguishedName) -ne 'Directory') { throw "The roles of the domain are delegated on its containers, not on $($item.Name): give its tasks (-Task)." }
            foreach ($name in $Task) { Assert-PSGPODelegationTaskTarget -Task $name -Item $item }
            $sids = [System.Collections.Generic.List[string]]::new()
            foreach ($definition in @(foreach ($each in $Role) { Get-PSGPODelegationRoleByName -Name $each })) {
                if (-not $Principal) { throw "The role $($definition.Name) is delegated to accounts: give -Principal." }
                foreach ($account in $Principal) {
                    $sid = Resolve-PSGPOPrincipalSid -Directory $Directory -Principal $account
                    $aces = Get-PSGPODelegationRoleAce -Directory $Directory -Role $definition -Sid $sid
                    if ($PSCmdlet.ShouldProcess($item.DistinguishedName, "Delegate the role '$($definition.Name)' to $account")) {
                        $null = $Directory.AddPermission($item, @($aces))
                        $sids.Add($sid)
                    }
                }
            }
            foreach ($name in $Task) {
                $definition = $script:PSGPODelegationTask[$name]
                $accounts = if ($definition.Self) { @('NT AUTHORITY\SELF') } elseif ($Principal) { $Principal } else { throw "The task $name is delegated to accounts: give -Principal." }
                foreach ($account in $accounts) {
                    $sid = Resolve-PSGPOPrincipalSid -Directory $Directory -Principal $account
                    $aces = Get-PSGPODelegationAce -Directory $Directory -Task $name -Sid $sid
                    if ($PSCmdlet.ShouldProcess($item.DistinguishedName, "Delegate '$(Get-PSGPOText $definition.Text)' to $account")) {
                        $null = $Directory.AddPermission($item, @($aces))
                        $sids.Add($sid)
                    }
                }
            }
            if ($PassThru -and $sids.Count) {
                @(Find-PSGPODelegation -Directory $Directory -DistinguishedName $item.DistinguishedName | Where-Object { $sids -contains $_.Sid -and $Task -contains $_.Task })
                if ($Role.Count) { @(Find-PSGPORoleAssignment -Directory $Directory -Container @($item) -Role @(foreach ($each in $Role) { Get-PSGPODelegationRoleByName -Name $each }) | Where-Object { $sids -contains $_.Sid }) }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOGrantDelegation', 'WriteError', $Identity))
        }
    }
}
