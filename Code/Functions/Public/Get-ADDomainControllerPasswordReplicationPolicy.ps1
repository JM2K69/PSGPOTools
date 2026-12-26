function Get-ADDomainControllerPasswordReplicationPolicy {
    <#
    .SYNOPSIS
        Gets the password replication policy of a read-only domain controller, as the command of the
        same name of the ActiveDirectory module.

    .DESCRIPTION
        Gets the users, the computers and the groups whose passwords a read-only domain controller
        may keep (-Allowed, the default: msDS-RevealOnDemandGroup) or never keeps (-Denied:
        msDS-NeverRevealGroup). A writable domain controller has no such policy: it is an error.
        HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba
        domain answers as a Windows one.

    .PARAMETER Identity
        The read-only domain controller: its name, its DNS name, a distinguished name, a GUID, or
        what Get-ADDomainController returned.

    .PARAMETER Allowed
        Those whose passwords it may keep. The default.

    .PARAMETER Denied
        Those whose passwords it never keeps.

    .PARAMETER Server
        Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or
        the name of its domain. By default, the domain controller HGPM finds for this computer.

    .PARAMETER Credential
        Account to connect with. By default, the one of the session (Kerberos). Outside Windows its
        password goes over LDAPS, which this parameter turns on.

    .PARAMETER AuthType
        Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential,
        over LDAPS).

    .EXAMPLE
        Get-ADDomainControllerPasswordReplicationPolicy -Identity RODC1 -Allowed

        Whose passwords a read-only domain controller may keep.

    .EXAMPLE
        Get-ADDomainController -Filter 'IsReadOnly -eq $true' | Get-ADDomainControllerPasswordReplicationPolicy -Denied

        Whose passwords the read-only domain controllers never keep.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-addomaincontrollerpasswordreplicationpolicy/

    .LINK
        Get-PSGPOObject

    .LINK
        Get-ADDomainController
    #>
    [CmdletBinding(DefaultParameterSetName = 'AllowedPRP')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADPrincipal')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(ParameterSetName = 'AllowedPRP')]
        [switch]$Allowed,

        [Parameter(Mandatory, ParameterSetName = 'DeniedPRP')]
        [switch]$Denied,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        try {
            $directory = Get-PSGPOActiveDirectory -BoundParameters $PSBoundParameters
            $found = Resolve-PSGPOReplicationServer -Directory $directory -Identity $Identity
            $attribute = if ($Denied) { 'msDS-NeverRevealGroup' } else { 'msDS-RevealOnDemandGroup' }
            $computer = Resolve-PSGPOActiveDirectoryIdentity -Directory $directory -Identity "$($found.GetFirst('serverReference'))" -Type Computer -Attribute 'userAccountControl', $attribute
            # PARTIAL_SECRETS_ACCOUNT: a read-only domain controller
            if (-not ([long]"0$($computer.GetFirst('userAccountControl'))" -band 0x4000000)) { throw (New-PSGPOActiveDirectoryException -Type 'ADInvalidOperationException' -Message "$($found.GetFirst('name')) is not a read-only domain controller: it has no password replication policy.") }
            $results = @(foreach ($dn in $computer.GetText($attribute)) { Get-PSGPOActiveDirectoryObject -Directory $directory -Identity $dn -Type Principal })
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $Identity
            return
        }
        $results
    }
}
