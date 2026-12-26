function Remove-ADReplicationSiteLink {
    <#
    .SYNOPSIS
        Deletes a site link, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Deletes a site link, and takes it out of its bridges. It asks for a confirmation; a script
        passes -Confirm:$false. The changes are written in order, and undone when one is refused.
        The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The site link: a distinguished name, a GUID or a name, or an object another command
        returned.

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
        Remove-ADReplicationSiteLink -Identity Paris-Lyon

        Deletes a site link, after a confirmation.

    .EXAMPLE
        Get-ADReplicationSiteLink -Filter 'SitesIncluded -eq "Lyon"' | Remove-ADReplicationSiteLink -Confirm:$false

        Deletes the site links of a site without asking.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-adreplicationsitelink/

    .LINK
        Remove-PSGPOReplicationSiteLink

    .LINK
        Get-ADReplicationSiteLink
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type ReplicationSiteLink
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Remove')) { Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command Remove-PSGPOReplicationSiteLink }
    }
}
