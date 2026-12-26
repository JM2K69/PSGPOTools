function Move-ADObject {
    <#
    .SYNOPSIS
        Moves an object to another container, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Moves an object, or a container with all it holds, to another container of the same domain.
        Another domain (-TargetServer) is not supported: an error. An object protected from
        accidental deletion is refused by the domain controller: clear its protection first. The
        change is written to the audit log of HGPM.

    .PARAMETER Identity
        The object: a distinguished name or a GUID, or an object another command returned. Not an
        account name.

    .PARAMETER TargetPath
        Distinguished name, or GUID, of the container the object goes to.

    .PARAMETER TargetServer
        Domain controller of another domain the object goes to, which HGPM does not do: an error.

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
        Move-ADObject -Identity 'CN=John Doe,CN=Users,DC=example,DC=com' -TargetPath 'OU=Users,OU=Paris,DC=example,DC=com'

        Moves a user to an organizational unit.

    .EXAMPLE
        Get-ADComputer -Filter 'Name -like "PAR-*"' | Move-ADObject -TargetPath 'OU=Computers,OU=Paris,DC=example,DC=com'

        Moves the computers of a site.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/move-adobject/

    .LINK
        Move-PSGPOObject

    .LINK
        Rename-ADObject
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADObject')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [string]$TargetPath,

        [string]$TargetServer,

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
        if ($TargetServer) {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -TargetObject $Identity -ErrorObject (New-PSGPOActiveDirectoryException -Type 'ADInvalidOperationException' -Message '-TargetServer is not supported: HGPM moves an object in its own domain.')
            return
        }
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Object
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, "Move to $TargetPath")) {
            $target.Path = $TargetPath
            Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru -Command {
                param($Moved)
                $path = Sync-PSGPOActiveDirectoryContainer -Directory $Moved.Directory -DistinguishedName $Moved.Path
                Move-PSGPOObject -Identity $Moved.DistinguishedName -TargetPath $path -Directory $Moved.Directory -Confirm:$false -ErrorAction Stop
            }
        }
    }
}
