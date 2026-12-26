function New-ADObject {
    <#
    .SYNOPSIS
        Makes an object of any class, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Makes an object of the class -Type in -Path: a contact, a container, a user, a group, an
        organizational unit, a computer, or another class of the schema whose required attributes
        are given by -OtherAttributes.

        A user, a group and a computer get what New-ADUser, New-ADGroup and New-ADComputer give them
        by default (an account name from -Name; a global security group). The object is made in one
        go: when one of its attributes is refused, it is deleted again and the command fails. The
        change is written to the audit log of HGPM.

    .PARAMETER Name
        Name of the object, 64 characters at most.

    .PARAMETER Type
        Class of the object, by its LDAP name: contact, container, organizationalUnit...

    .PARAMETER Description
        Description (description).

    .PARAMETER DisplayName
        Display name (displayName).

    .PARAMETER Instance
        An object whose properties are taken for the new one (a template): an object Get-ADObject
        returned. -Name and the other parameters come before it. The names of the template are not
        taken.

    .PARAMETER OtherAttributes
        Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER Path
        Distinguished name of the container of the object. By default, the domain; Users for a user
        or a group, Computers for a computer.

    .PARAMETER ProtectedFromAccidentalDeletion
        Protects the object from accidental deletion, or no longer with $false.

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
        New-ADObject -Name 'Jane Partner' -Type contact -Path 'OU=Contacts,DC=example,DC=com' -OtherAttributes @{ mail = 'jane@partner.com'; givenName = 'Jane'; sn = 'Partner' }

        Makes a contact.

    .EXAMPLE
        New-ADObject -Name Templates -Type container -Path 'CN=System,DC=example,DC=com'

        Makes a container below System.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-adobject/

    .LINK
        New-PSGPOContact

    .LINK
        Set-ADObject
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADObject')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory, Position = 1, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Type,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Description,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$DisplayName,

        [object]$Instance,

        [hashtable]$OtherAttributes,

        [switch]$PassThru,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Path,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$ProtectedFromAccidentalDeletion,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    begin { $commandLine = [string[]]@($PSBoundParameters.Keys) }

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryNewObject -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type Object -Name $Name -Class $Type
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'New')) { New-PSGPOActiveDirectoryObject -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
        Clear-PSGPOPipelineParameter -BoundParameters $PSBoundParameters -Keep $commandLine
    }
}
