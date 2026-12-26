function Add-ADGroupMember {
    <#
    .SYNOPSIS
        Adds members to a group, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Adds users, groups, computers or service accounts to a group. When one of them is not found,
        or cannot be in a group of this scope, none is added. A member that is one already is left,
        unless -DisablePermissiveModify. A temporary member (-MemberTimeToLive) is not supported: an
        error. The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an
        object another command returned.

    .PARAMETER Members
        What to add: a distinguished name, a GUID, a SID, an account name (that of a computer ends
        with $) or an object another command returned.

    .PARAMETER DisablePermissiveModify
        Refuses the change when one of them is already as asked (a member, or not one). By default
        they are left as they are.

    .PARAMETER MemberTimeToLive
        How long the members stay in the group, which HGPM does not write: an error.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER Partition
        Distinguished name of the naming context where -Identity is looked for when it is not a
        distinguished name. By default, the domain.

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
        Add-ADGroupMember -Identity 'L-S-T0_Logon' -Members jdoe, 'Domain Admins'

        Adds a user and a group to a group.

    .EXAMPLE
        Add-ADGroupMember -Identity 'Paris computers' -Members (Get-ADComputer -Filter 'Name -like "PAR-*"')

        Adds the computers of a site to a group.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/add-adgroupmember/

    .LINK
        Add-PSGPOGroupMember

    .LINK
        Get-ADGroupMember
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADGroup')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [object[]]$Members,

        [switch]$DisablePermissiveModify,

        [timespan]$MemberTimeToLive,

        [switch]$PassThru,

        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        if ($PSBoundParameters.ContainsKey('MemberTimeToLive')) {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -TargetObject $Identity -ErrorObject (New-PSGPOActiveDirectoryException -Type 'ADInvalidOperationException' -Message '-MemberTimeToLive is not supported: HGPM does not write the temporary members of a group.')
            return
        }
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Group
        if (-not $target) { return }
        $target.Member = Resolve-PSGPOActiveDirectoryPrincipal -Cmdlet $PSCmdlet -Directory $target.Directory -Identity $Members -Type Principal
        if ($target.Member -and $PSCmdlet.ShouldProcess($target.DistinguishedName, "Add members: $(@($target.Member | ForEach-Object { $_.DistinguishedName }) -join '; ')")) {
            $target.Strict = [bool]$DisablePermissiveModify
            Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru -Command { param($Group) Set-PSGPOActiveDirectoryMember -Directory $Group.Directory -Group $Group.DistinguishedName -Member $Group.Member -Change Add -Strict:$Group.Strict }
        }
    }
}
