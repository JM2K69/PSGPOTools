function Get-PSGPOObjectProperty {
    <#
    .SYNOPSIS
        Gives the properties of an object, as its property pages in Active Directory Users and
        Computers.
    .DESCRIPTION
        Reads every attribute of an object (one search of the domain controller), then gives its
        pages as Active Directory Users and Computers shows them for its kind:

        - a user: General, Address, Account (its logon names and options: disabled, locked out,
          password never expires...), Profile, Telephones, Organization (its manager, its direct
          reports), Member Of (its primary group included), Object;
        - a contact: General, Address, Telephones, Organization, Member Of, Object;
        - a group: General (its scope and type), Members, Member Of, Managed By, Object;
        - a computer: General (its role: workstation or server, domain controller, read-only
          domain controller), Operating System, Member Of, Location, Managed By, Object;
        - an organizational unit: General, Managed By, Object; another object: General, Object.

        With -Advanced, the page Attributes too: every attribute and its values, as the attribute
        editor of the advanced view. The members of a large group are all read (range by range on
        Active Directory). The attributes read are in Attributes, by their name: the values of
        each, objectGUID and objectSid as their text.

        With -Directory, the domain already read; else it is read first (-Server, else the domain
        of the computer). A directory imported from a file (Import-PSGPODirectory) gives the
        attributes of its objects.
    .PARAMETER DistinguishedName
        Distinguished name of the object: a user, a group, a computer, a contact, an organizational
        unit...; or an object of Get-PSGPOObject or Find-PSGPOObject, piped.
    .PARAMETER Advanced
        Also the page Attributes: every attribute of the object.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        $sheet = Get-PSGPOObjectProperty -DistinguishedName 'CN=Alice Martin,OU=Users,DC=corp,DC=contoso,DC=com'
        $sheet.GetPage('Account').Fields | Format-Table Label, Value, Checked
    .EXAMPLE
        # The members of a group
        (Get-PSGPOObjectProperty -Directory $domain -DistinguishedName "CN=Domain Admins,CN=Users,$($domain.Domain.DistinguishedName)").GetPage('Members').Items
    .EXAMPLE
        # Every attribute of the users found
        Find-PSGPOObject -Directory $domain -Name 'martin' -Type User | Get-PSGPOObjectProperty -Directory $domain |
            ForEach-Object { $_.Attributes['telephoneNumber'] }
    .OUTPUTS
        GPOToolsPropertySheet
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpoobjectproperty/
    .LINK
        Get-PSGPOObject
    .LINK
        Find-PSGPOObject
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsPropertySheet])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [string]$DistinguishedName,

        [switch]$Advanced,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    begin {
        if (-not $Directory) {
            $read = @{}
            foreach ($name in 'Server', 'Credential', 'UseSsl') { if ($PSBoundParameters.ContainsKey($name)) { $read[$name] = $PSBoundParameters[$name] } }
            $Directory = Get-PSGPODirectory @read -SkipGpo -ErrorAction Stop
        }
    }

    process {
        New-PSGPOPropertySheet -Directory $Directory -DistinguishedName $DistinguishedName -Advanced:$Advanced
    }
}
