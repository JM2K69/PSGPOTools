function Rename-ADObject {
    <#
    .SYNOPSIS
        Renames an object, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Changes the name of an object (its cn, its ou): its distinguished name changes, and those of
        what it holds. The account name of a user, of a group or of a computer stays: Set-ADUser and
        the others change it. The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The object: a distinguished name or a GUID, or an object another command returned. Not an
        account name.

    .PARAMETER NewName
        New name of the object, 64 characters at most, without CN= or OU=.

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
        Rename-ADObject -Identity 'OU=Paris,OU=Sites,DC=example,DC=com' -NewName 'Paris-Nord'

        Renames an organizational unit.

    .EXAMPLE
        Get-ADUser jdoe | Rename-ADObject -NewName 'John Doe (external)' -PassThru

        Renames a user and returns it.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/rename-adobject/

    .LINK
        Rename-PSGPOObject

    .LINK
        Move-ADObject
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADObject')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [string]$NewName,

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
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Object
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Rename')) { Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command Rename-PSGPOObject -Parameter @{ NewName = $NewName } -PassThru:$PassThru }
    }
}
