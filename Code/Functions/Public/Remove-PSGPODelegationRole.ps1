function Remove-PSGPODelegationRole {
    <#
    .SYNOPSIS
        Deletes a role of the delegation of control of the domain.
    .DESCRIPTION
        The role is removed from the configuration of the domain (Delegation.Roles). The containers
        it was granted on keep their entries: take them back first with Revoke-PSGPODelegation
        -Role, where Get-PSGPORoleAssignment finds it.

        Only the administrators of the domain write its configuration; its other settings are
        kept. A role OADUC left in the domain is deleted the same way: the others are copied in the
        configuration of HGPM, with its DHCP servers, and the one of OADUC, read no more, is left as
        it is. -WhatIf says what would be written.
    .PARAMETER Name
        The role, by its name.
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
        Remove-PSGPODelegationRole -Name 'Phone book' -WhatIf
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgpodelegationrole/
    .LINK
        Get-PSGPODelegationRole
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [string]$Name,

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
            $role = Get-PSGPODelegationRoleByName -Name $Name
            if ($PSCmdlet.ShouldProcess($Directory.GetConfigurationPath(), "Delete the role '$($role.Name)'$(Get-PSGPOOaducTakeOverText)")) {
                Save-PSGPODelegationRoleList -Directory $Directory -Role @(Get-PSGPODelegationRoleList | Where-Object { $_.Name -ne $role.Name })
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveDelegationRole', 'WriteError', $Name))
        }
    }
}
