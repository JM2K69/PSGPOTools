function Remove-ADPrincipalGroupMembership {
    <#
    .SYNOPSIS
        Removes an account from groups, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Removes a user, a computer, a service account or a group from one or several groups. It asks
        for a confirmation; a script passes -Confirm:$false. When one of the groups is not found, it
        is removed from none. An account is not removed from its primary group. The change is
        written to the audit log of HGPM, group by group.

    .PARAMETER Identity
        The account or the group: a distinguished name, a GUID, a SID or an account name (that of a
        computer ends with $), or an object another command returned.

    .PARAMETER MemberOf
        The groups: a distinguished name, a GUID, a SID or an account name (sAMAccountName) for
        each, or objects another command returned.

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
        Remove-ADPrincipalGroupMembership -Identity jdoe -MemberOf 'Sales'

        Removes a user from a group, after a confirmation.

    .EXAMPLE
        Get-ADUser jdoe | Remove-ADPrincipalGroupMembership -MemberOf 'Sales', 'Paris' -Confirm:$false

        Removes a user from two groups without asking.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-adprincipalgroupmembership/

    .LINK
        Remove-PSGPOGroupMember

    .LINK
        Get-ADPrincipalGroupMembership
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADPrincipal')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [object[]]$MemberOf,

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
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Principal
        if (-not $target) { return }
        $target.Group = Resolve-PSGPOActiveDirectoryPrincipal -Cmdlet $PSCmdlet -Directory $target.Directory -Identity $MemberOf -Type Group
        if ($target.Group -and $PSCmdlet.ShouldProcess($target.DistinguishedName, "Remove from groups: $(@($target.Group | ForEach-Object { $_.DistinguishedName }) -join '; ')")) {
            Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru -Command { param($Member) foreach ($group in $Member.Group) { Set-PSGPOActiveDirectoryMember -Directory $Member.Directory -Group $group.DistinguishedName -Member $Member.Entry -Change Remove } }
        }
    }
}
