function Remove-ADReplicationSubnet {
    <#
    .SYNOPSIS
        Deletes a subnet, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Deletes a subnet: the computers in it no longer have a site by it. It asks for a
        confirmation; a script passes -Confirm:$false. The change is written to the audit log of
        HGPM.

    .PARAMETER Identity
        The subnet: its name (10.1.0.0/16), a distinguished name or a GUID, or an object another
        command returned.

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
        Remove-ADReplicationSubnet -Identity 10.1.0.0/16

        Deletes a subnet, after a confirmation.

    .EXAMPLE
        Get-ADReplicationSubnet -Filter 'Site -eq "Lyon"' | Remove-ADReplicationSubnet -Confirm:$false

        Deletes the subnets of a site without asking.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-adreplicationsubnet/

    .LINK
        Remove-PSGPOReplicationSubnet

    .LINK
        Get-ADReplicationSubnet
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
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type ReplicationSubnet
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Remove')) { Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command Remove-PSGPOReplicationSubnet }
    }
}
