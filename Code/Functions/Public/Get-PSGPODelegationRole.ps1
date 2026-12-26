function Get-PSGPODelegationRole {
    <#
    .SYNOPSIS
        The roles of the delegation of control of the domain: tasks and permissions under a name.
    .DESCRIPTION
        The roles the configuration of the domain defines (Delegation.Roles of
        SYSVOL\<domain>\PSGPOTools\Configuration.psd1, the same for every console of the domain): for
        each one its name, its description, its tasks (those of Get-PSGPODelegationTask) and its
        own permissions. Grant-PSGPODelegation -Role gives one to users or groups on containers;
        Get-PSGPORoleAssignment says who holds which role where.

        Then the roles OADUC, now part of HGPM, left in the domain (Source: OADUC), those whose name
        no role of HGPM has: they are read in its configuration, and copied in the one of HGPM with
        the first change of a role or of a DHCP server.
    .PARAMETER Name
        Only these roles, by their name (wildcards).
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
        Get-PSGPODelegationRole | Format-Table Name, Source, Tasks, Description
    .OUTPUTS
        GPOToolsDelegationRole
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpodelegationrole/
    .LINK
        New-PSGPODelegationRole
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDelegationRole])]
    param(
        [Parameter(Position = 0)]
        [string[]]$Name,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    Use-PSGPODomainConfiguration -Directory $Directory
    foreach ($role in Get-PSGPODelegationRoleList) {
        if ($Name -and -not @($Name | Where-Object { $role.Name -like $_ }).Count) { continue }
        $role
    }
}
