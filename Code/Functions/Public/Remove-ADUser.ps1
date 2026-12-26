function Remove-ADUser {
    <#
    .SYNOPSIS
        Deletes a user, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Deletes a user of the domain. It asks for a confirmation; a script passes -Confirm:$false.
        An object protected from accidental deletion is refused: clear its protection first. The
        deletion is written to the audit log of HGPM.

    .PARAMETER Identity
        The user: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an
        object another command returned.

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
        Remove-ADUser -Identity jdoe

        Deletes a user, after a confirmation.

    .EXAMPLE
        Get-ADUser -Filter 'Enabled -eq $false' -SearchBase 'OU=Leavers,DC=example,DC=com' | Remove-ADUser -Confirm:$false

        Deletes the disabled users of an organizational unit without asking.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-aduser/

    .LINK
        Remove-PSGPOObject

    .LINK
        Disable-ADAccount
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type User
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Remove')) { Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command Remove-PSGPOObject }
    }
}
