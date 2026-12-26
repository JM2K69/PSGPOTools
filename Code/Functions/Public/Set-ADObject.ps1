function Set-ADObject {
    <#
    .SYNOPSIS
        Changes an object of any class, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Changes the attributes of an object of any class, in the domain or in the configuration of
        the forest, and its protection from accidental deletion. The attributes the domain
        controller keeps, the names (Rename-ADObject) and the passwords are refused; the schema is
        never changed.

        What has a parameter is changed by it; the other attributes by their LDAP names with -Add,
        -Remove, -Replace and -Clear. An empty value ('' or $null) of a parameter empties its
        attribute.

        -Instance takes an object a Get-AD command returned whose properties were changed, and
        writes only those: a property that was not read is not on the object, and cannot be set
        there. The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The object: a distinguished name or a GUID, or an object another command returned. Not an
        account name.

    .PARAMETER Instance
        An object Get-ADObject returned, with its properties changed: those changed are written.

    .PARAMETER Description
        Description (description).

    .PARAMETER DisplayName
        Display name (displayName).

    .PARAMETER ProtectedFromAccidentalDeletion
        Protects the object from accidental deletion, or no longer with $false.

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
        Set-ADObject -Identity 'CN=Jane Partner,OU=Contacts,DC=example,DC=com' -Replace @{ mail = 'jane@partner.com' }

        Changes the address of a contact.

    .EXAMPLE
        Get-ADObject -Filter * -SearchBase 'OU=Sites,DC=example,DC=com' -SearchScope OneLevel | Set-ADObject -ProtectedFromAccidentalDeletion $true

        Protects what is directly in an organizational unit.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adobject/

    .LINK
        Set-PSGPOObject

    .LINK
        Get-ADObject
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADObject')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, ParameterSetName = 'Instance')]
        [ValidateNotNullOrEmpty()]
        [object]$Instance,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Description,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$DisplayName,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$ProtectedFromAccidentalDeletion,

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
        $target = Resolve-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Object
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
