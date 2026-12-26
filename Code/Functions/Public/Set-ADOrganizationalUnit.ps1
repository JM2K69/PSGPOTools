function Set-ADOrganizationalUnit {
    <#
    .SYNOPSIS
        Changes an organizational unit, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Changes the properties of an organizational unit, and its protection from accidental
        deletion.

        What has a parameter is changed by it; the other attributes by their LDAP names with -Add,
        -Remove, -Replace and -Clear. An empty value ('' or $null) of a parameter empties its
        attribute.

        -Instance takes an object a Get-AD command returned whose properties were changed, and
        writes only those: a property that was not read is not on the object, and cannot be set
        there. The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The organizational unit: a distinguished name or a GUID, or an object another command
        returned.

    .PARAMETER Instance
        An object Get-ADOrganizationalUnit returned, with its properties changed: those changed are
        written.

    .PARAMETER City
        City (l).

    .PARAMETER Country
        Country, by its two letters (c).

    .PARAMETER Description
        Description (description).

    .PARAMETER DisplayName
        Display name (displayName).

    .PARAMETER ManagedBy
        User or group that manages the object: a distinguished name, a GUID, a SID, an account name
        or an object.

    .PARAMETER PostalCode
        Postal code (postalCode).

    .PARAMETER ProtectedFromAccidentalDeletion
        Protects the object from accidental deletion, or no longer with $false.

    .PARAMETER State
        State or province (st).

    .PARAMETER StreetAddress
        Street address (streetAddress for a user, street for an organizational unit).

    .PARAMETER Add
        Values to add to attributes, by their LDAP names.

    .PARAMETER Remove
        Values to remove from attributes, by their LDAP names.

    .PARAMETER Replace
        Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone =
        '01', '02' }. An empty value is an error: use -Clear.

    .PARAMETER Clear
        LDAP names of the attributes to empty.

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
        Set-ADOrganizationalUnit -Identity 'OU=Paris,OU=Sites,DC=example,DC=com' -ProtectedFromAccidentalDeletion $false

        Lets an organizational unit be deleted.

    .EXAMPLE
        Get-ADOrganizationalUnit -Filter 'City -eq "Paris"' | Set-ADOrganizationalUnit -Country FR

        Writes the country of the organizational units of a city.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adorganizationalunit/

    .LINK
        Set-PSGPOObject

    .LINK
        Get-ADOrganizationalUnit
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADOrganizationalUnit')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, ParameterSetName = 'Instance')]
        [ValidateNotNullOrEmpty()]
        [object]$Instance,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$City,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Country,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Description,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$DisplayName,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$ManagedBy,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$PostalCode,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$ProtectedFromAccidentalDeletion,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$State,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$StreetAddress,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Add,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Remove,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Replace,

        [Parameter(ParameterSetName = 'Identity')]
        [string[]]$Clear,

        [switch]$PassThru,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type OrganizationalUnit
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
