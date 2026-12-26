function Remove-ADObject {
    <#
    .SYNOPSIS
        Deletes an object of any class, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Deletes an object; with what it holds only when -Recursive is given. It asks for a
        confirmation; a script passes -Confirm:$false. An object protected from accidental deletion
        is refused: clear its protection first. The deletion is written to the audit log of HGPM.
        HGPM does not delete for good an object already deleted: -IncludeDeletedObjects is an error.

    .PARAMETER Identity
        The object: a distinguished name or a GUID, or an object another command returned. Not an
        account name.

    .PARAMETER Recursive
        Deletes what the object holds too. Without it, one that is not empty is refused.

    .PARAMETER IncludeDeletedObjects
        Finds the deleted objects too, to delete them for good, which HGPM does not do: an error.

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
        Remove-ADObject -Identity 'CN=Jane Partner,OU=Contacts,DC=example,DC=com'

        Deletes a contact, after a confirmation.

    .EXAMPLE
        Get-ADObject -Filter 'ObjectClass -eq "contact"' -SearchBase 'OU=Old,DC=example,DC=com' | Remove-ADObject -Confirm:$false

        Deletes the contacts of an organizational unit without asking.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-adobject/

    .LINK
        Remove-PSGPOObject

    .LINK
        Get-ADObject
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [switch]$Recursive,

        [switch]$IncludeDeletedObjects,

        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        if ($IncludeDeletedObjects) {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -TargetObject $Identity -ErrorObject (New-PSGPOActiveDirectoryException -Type 'ADInvalidOperationException' -Message '-IncludeDeletedObjects is not supported: HGPM does not delete for good an object already deleted.')
            return
        }
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Object
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Remove')) { Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command Remove-PSGPOObject -Parameter @{ Recursive = [bool]$Recursive } }
    }
}
