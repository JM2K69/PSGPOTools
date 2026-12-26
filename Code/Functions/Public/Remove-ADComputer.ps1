function Remove-ADComputer {
    <#
    .SYNOPSIS
        Deletes a computer account, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Deletes a computer account of the domain. A computer that holds other objects (a printer, a
        BitLocker recovery key) is refused, as with Microsoft's module: Remove-ADObject -Recursive
        deletes them with it. It asks for a confirmation; a script passes -Confirm:$false. An object
        protected from accidental deletion is refused: clear its protection first. The deletion is
        written to the audit log of HGPM.

    .PARAMETER Identity
        The computer: a distinguished name, a GUID, a SID or an account name (with or without its
        $), or an object another command returned.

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
        Remove-ADComputer -Identity PC01 -Confirm:$false

        Deletes a computer account without asking.

    .EXAMPLE
        Get-ADComputer PC01 | Remove-ADObject -Recursive

        Deletes a computer and the objects it holds.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-adcomputer/

    .LINK
        Remove-PSGPOObject

    .LINK
        Get-ADComputer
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
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Computer
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Remove')) { Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command Remove-PSGPOObject }
    }
}
