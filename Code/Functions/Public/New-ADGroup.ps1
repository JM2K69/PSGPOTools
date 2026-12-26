function New-ADGroup {
    <#
    .SYNOPSIS
        Makes a group, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Makes a group in -Path, by default in the container Users of the domain: a security group
        unless -GroupCategory says otherwise. Without -SamAccountName its account name is -Name.

        The object is made in one go: when one of its attributes is refused, it is deleted again and
        the command fails. The change is written to the audit log of HGPM.

    .PARAMETER Name
        Name of the group (its cn), 64 characters at most.

    .PARAMETER GroupScope
        DomainLocal (or 0), Global (or 1) or Universal (or 2).

    .PARAMETER Description
        Description (description).

    .PARAMETER DisplayName
        Display name (displayName).

    .PARAMETER GroupCategory
        Security (or 1, the default), a group permissions are given to, or Distribution (or 0), a
        mailing list.

    .PARAMETER HomePage
        Web page (wWWHomePage).

    .PARAMETER Instance
        An object whose properties are taken for the new one (a template): a group Get-ADGroup
        returned. -Name and the other parameters come before it. The names of the template are not
        taken.

    .PARAMETER ManagedBy
        User or group that manages the object: a distinguished name, a GUID, a SID, an account name
        or an object.

    .PARAMETER OtherAttributes
        Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER Path
        Distinguished name of the container of the group. By default, the container Users of the
        domain.

    .PARAMETER SamAccountName
        Account name (sAMAccountName), 256 characters at most. By default, -Name.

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
        New-ADGroup -Name 'L-S-T0_Logon' -GroupScope DomainLocal -Path 'OU=Groups,DC=example,DC=com' -Description 'Logon on the tier 0'

        Makes a domain local security group.

    .EXAMPLE
        New-ADGroup 'News' Universal -GroupCategory Distribution -OtherAttributes @{ mail = 'news@example.com' }

        Makes a distribution group with an e-mail address.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-adgroup/

    .LINK
        New-PSGPOGroup

    .LINK
        Add-ADGroupMember
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADGroup')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory, Position = 1, ValueFromPipelineByPropertyName)]
        [ValidateSet('DomainLocal', 'Global', 'Universal', '0', '1', '2')]
        [string]$GroupScope,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Description,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$DisplayName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [ValidateSet('Distribution', 'Security', '0', '1')]
        [string]$GroupCategory,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$HomePage,

        [object]$Instance,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$ManagedBy,

        [hashtable]$OtherAttributes,

        [switch]$PassThru,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Path,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$SamAccountName,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    begin { $commandLine = [string[]]@($PSBoundParameters.Keys) }

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryNewObject -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type Group -Name $Name -Class 'group'
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'New')) { New-PSGPOActiveDirectoryObject -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
        Clear-PSGPOPipelineParameter -BoundParameters $PSBoundParameters -Keep $commandLine
    }
}
