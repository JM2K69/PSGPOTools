function New-ADOrganizationalUnit {
    <#
    .SYNOPSIS
        Makes an organizational unit, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Makes an organizational unit in -Path, by default at the root of the domain. As with
        Microsoft's module it is protected from accidental deletion unless
        -ProtectedFromAccidentalDeletion $false.

        The object is made in one go: when one of its attributes is refused, it is deleted again and
        the command fails. The change is written to the audit log of HGPM.

    .PARAMETER Name
        Name of the organizational unit (its ou), 64 characters at most.

    .PARAMETER City
        City (l).

    .PARAMETER Country
        Country, by its two letters (c).

    .PARAMETER Description
        Description (description).

    .PARAMETER DisplayName
        Display name (displayName).

    .PARAMETER Instance
        An object whose properties are taken for the new one (a template): an organizational unit
        Get-ADOrganizationalUnit returned. -Name and the other parameters come before it. The names
        of the template are not taken.

    .PARAMETER ManagedBy
        User or group that manages the object: a distinguished name, a GUID, a SID, an account name
        or an object.

    .PARAMETER OtherAttributes
        Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER Path
        Distinguished name of the container of the organizational unit. By default, the domain.

    .PARAMETER PostalCode
        Postal code (postalCode).

    .PARAMETER ProtectedFromAccidentalDeletion
        Protects it from accidental deletion: the default. $false does not.

    .PARAMETER State
        State or province (st).

    .PARAMETER StreetAddress
        Street address (streetAddress for a user, street for an organizational unit).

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
        New-ADOrganizationalUnit -Name Paris -Path 'OU=Sites,DC=example,DC=com' -City Paris -Country FR

        Makes a protected organizational unit.

    .EXAMPLE
        New-ADOrganizationalUnit -Name Test -ProtectedFromAccidentalDeletion $false

        Makes one at the root of the domain that can be deleted at once.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-adorganizationalunit/

    .LINK
        New-PSGPOOrganizationalUnit

    .LINK
        Remove-ADOrganizationalUnit
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADOrganizationalUnit')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$City,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Country,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Description,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$DisplayName,

        [object]$Instance,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$ManagedBy,

        [hashtable]$OtherAttributes,

        [switch]$PassThru,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Path,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$PostalCode,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$ProtectedFromAccidentalDeletion,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$State,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$StreetAddress,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    begin { $commandLine = [string[]]@($PSBoundParameters.Keys) }

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryNewObject -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type OrganizationalUnit -Name $Name -Class 'organizationalUnit'
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'New')) { New-PSGPOActiveDirectoryObject -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
        Clear-PSGPOPipelineParameter -BoundParameters $PSBoundParameters -Keep $commandLine
    }
}
