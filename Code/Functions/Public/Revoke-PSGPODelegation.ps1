function Revoke-PSGPODelegation {
    <#
    .SYNOPSIS
        Takes back the control of containers delegated to users or groups for some tasks.
    .DESCRIPTION
        The entries the tasks set on the container for each account (as Grant-PSGPODelegation and
        the Delegation of Control Wizard of Active Directory Users and Computers set them) are
        removed; the other entries of the account are left. Let the computers write their own LAPS
        password is for SELF, without -Principal.

        Each entry removed is asked first to the add-ons, then written to the audit log
        (RemovePermission). -WhatIf says what would be taken back.
    .PARAMETER Identity
        The containers: an organizational unit, a container or the domain, by its distinguished
        name or name; the objects of Get-PSGPOObject, piped; or a zone of the DNS, or
        CN=MicrosoftDNS of a partition, by its distinguished name.
    .PARAMETER Principal
        The users or groups: their name, account name, DOMAIN\name, a well-known name or a SID.
    .PARAMETER Task
        The tasks, as Get-PSGPODelegationTask names them.
    .PARAMETER Role
        The roles of the configuration of the domain, by their name (Get-PSGPODelegationRole): their
        tasks and their own permissions.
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
        Revoke-PSGPODelegation -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -Task UnlockUsers -WhatIf
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/revoke-psgpodelegation/
    .LINK
        Grant-PSGPODelegation
    .LINK
        Get-PSGPODelegation
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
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
            if (-not $Task.Count -and -not $Role.Count) { throw 'Give the tasks (-Task) or the roles (-Role) to take back.' }
            $item = Resolve-PSGPODelegationContainer -Directory $Directory -Identity $Identity
            if ($Role.Count -and (Get-PSGPODelegationTarget -DistinguishedName $item.DistinguishedName) -ne 'Directory') { throw "The roles of the domain are delegated on its containers, not on $($item.Name): give its tasks (-Task)." }
            foreach ($name in $Task) { Assert-PSGPODelegationTaskTarget -Task $name -Item $item }
            foreach ($definition in @(foreach ($each in $Role) { Get-PSGPODelegationRoleByName -Name $each })) {
                if (-not $Principal) { throw "The role $($definition.Name) is delegated to accounts: give -Principal." }
                foreach ($account in $Principal) {
                    $sid = Resolve-PSGPOPrincipalSid -Directory $Directory -Principal $account
                    $aces = Get-PSGPODelegationRoleAce -Directory $Directory -Role $definition -Sid $sid
                    if ($PSCmdlet.ShouldProcess($item.DistinguishedName, "Take back the role '$($definition.Name)' from $account")) {
                        $null = $Directory.RemovePermission($item, @($aces))
                    }
                }
            }
            foreach ($name in $Task) {
                $definition = $script:PSGPODelegationTask[$name]
                # A task of LAPS in a forest without LAPS: its entries cannot be there.
                if ($definition.Laps -and -not @($Directory.GetLapsSchema()).Count) { Write-Verbose "The schema of the forest has no LAPS: nothing of $name to take back."; continue }
                $accounts = if ($definition.Self) { @('NT AUTHORITY\SELF') } elseif ($Principal) { $Principal } else { throw "The task $name is delegated to accounts: give -Principal." }
                foreach ($account in $accounts) {
                    $sid = Resolve-PSGPOPrincipalSid -Directory $Directory -Principal $account
                    $aces = Get-PSGPODelegationAce -Directory $Directory -Task $name -Sid $sid
                    if ($PSCmdlet.ShouldProcess($item.DistinguishedName, "Take back '$(Get-PSGPOText $definition.Text)' from $account")) {
                        $null = $Directory.RemovePermission($item, @($aces))
                    }
                }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORevokeDelegation', 'WriteError', $Identity))
        }
    }
}
