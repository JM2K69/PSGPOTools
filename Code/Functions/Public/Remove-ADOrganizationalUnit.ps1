function Remove-ADOrganizationalUnit {
    <#
    .SYNOPSIS
        Deletes an organizational unit, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Deletes an organizational unit; with what it holds only when -Recursive is given. It asks
        for a confirmation; a script passes -Confirm:$false. An object protected from accidental
        deletion is refused: clear its protection first. The deletion is written to the audit log of
        HGPM.

    .PARAMETER Identity
        The organizational unit: a distinguished name or a GUID, or an object another command
        returned.

    .PARAMETER Recursive
        Deletes what the organizational unit holds too, the protected objects in it included.
        Without it, one that is not empty is refused.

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
        Set-ADOrganizationalUnit 'OU=Test,DC=example,DC=com' -ProtectedFromAccidentalDeletion $false; Remove-ADOrganizationalUnit 'OU=Test,DC=example,DC=com'

        Clears the protection of an organizational unit, then deletes it.

    .EXAMPLE
        Remove-ADOrganizationalUnit -Identity 'OU=Test,DC=example,DC=com' -Recursive -Confirm:$false

        Deletes an organizational unit and all it holds, without asking.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-adorganizationalunit/

    .LINK
        Remove-PSGPOObject

    .LINK
        Set-ADOrganizationalUnit
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [switch]$Recursive,

        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type OrganizationalUnit
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Remove')) { Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command Remove-PSGPOObject -Parameter @{ Recursive = [bool]$Recursive } }
    }
}
