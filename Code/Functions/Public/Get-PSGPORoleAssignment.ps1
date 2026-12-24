function Get-PSGPORoleAssignment {
    <#
    .SYNOPSIS
        Who holds which role of the delegation of control, and where: granted, or partial.
    .DESCRIPTION
        The containers of the domain (or those below -SearchBase) are read: for each account their
        own entries are set for, each role of the configuration of the domain
        (Get-PSGPODelegationRole) whose entries are all there (State Granted), or some of them
        (State Partial, Missing: how many are not): the drift of a container from a role, a role
        changed since it was granted, an entry removed by hand. Their permissions are read in one
        search for the containers of a same container.
    .PARAMETER Role
        Only these roles, by their name (wildcards).
    .PARAMETER Principal
        Only the roles of these accounts: their name as the results give it (wildcards), their
        account name or their SID.
    .PARAMETER SearchBase
        The container to read and those below it: its distinguished name or name. The domain by
        default.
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
        Get-PSGPORoleAssignment | Format-Table Role, Principal, DistinguishedName, State
    .EXAMPLE
        # The drift: the roles no longer whole
        Get-PSGPORoleAssignment -Role 'Helpdesk*' | Where-Object State -EQ 'Partial'
    .OUTPUTS
        GPOToolsRoleAssignment
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgporoleassignment/
    .LINK
        Get-PSGPODelegationRole
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsRoleAssignment])]
    param(
        [string[]]$Role,

        [string[]]$Principal,

        [string]$SearchBase,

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
    # All the roles read: a role within a wider one granted to the same account there is that one.
    $roles = @(Get-PSGPODelegationRoleList)
    $base = if ($SearchBase) { $Directory.FindObject($SearchBase).DistinguishedName } else { $Directory.Domain.DistinguishedName }
    $containers = @($Directory.GetContainers() | Where-Object {
            [string]::Equals($_.DistinguishedName, $base, [System.StringComparison]::OrdinalIgnoreCase) -or $_.DistinguishedName.EndsWith(",$base", [System.StringComparison]::OrdinalIgnoreCase)
        })
    foreach ($assignment in Find-PSGPORoleAssignment -Directory $Directory -Container $containers -Role $roles) {
        if ($Role -and -not @($Role | Where-Object { $assignment.Role -like $_ }).Count) { continue }
        if ($Principal) {
            $account = ($assignment.Principal -split '\\')[-1]
            if (-not @($Principal | Where-Object { $assignment.Principal -like $_ -or $account -like $_ -or $assignment.Sid -eq $_ }).Count) { continue }
        }
        $assignment
    }
}
