function Set-ADGroup {
    <#
    .SYNOPSIS
        Changes a group, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Changes the properties of a group: its description, its manager, its scope, its category.
        The domain controller refuses the changes of scope the directory does not allow (global to
        domain local goes through universal).

        What has a parameter is changed by it; the other attributes by their LDAP names with -Add,
        -Remove, -Replace and -Clear. An empty value ('' or $null) of a parameter empties its
        attribute.

        -Instance takes an object a Get-AD command returned whose properties were changed, and
        writes only those: a property that was not read is not on the object, and cannot be set
        there. The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an
        object another command returned.

    .PARAMETER Instance
        An object Get-ADGroup returned, with its properties changed: those changed are written.

    .PARAMETER Description
        Description (description).

    .PARAMETER DisplayName
        Display name (displayName).

    .PARAMETER GroupCategory
        Security (or 1), a group permissions are given to, or Distribution (or 0), a mailing list.

    .PARAMETER GroupScope
        DomainLocal (or 0), Global (or 1) or Universal (or 2).

    .PARAMETER HomePage
        Web page (wWWHomePage).

    .PARAMETER ManagedBy
        User or group that manages the object: a distinguished name, a GUID, a SID, an account name
        or an object.

    .PARAMETER SamAccountName
        Account name before Windows 2000 (sAMAccountName).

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
        Set-ADGroup -Identity 'L-S-T0_Logon' -Description 'Logon on the tier 0' -ManagedBy 'Domain Admins'

        Changes the description and the manager of a group.

    .EXAMPLE
        Get-ADGroup 'Sales' | Set-ADGroup -GroupScope Universal -PassThru

        Makes a group universal and returns it.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adgroup/

    .LINK
        Set-PSGPOObject

    .LINK
        Add-ADGroupMember
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADGroup')]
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
        [ValidateSet('Distribution', 'Security', '0', '1')]
        [string]$GroupCategory,

        [Parameter(ParameterSetName = 'Identity')]
        [ValidateSet('DomainLocal', 'Global', 'Universal', '0', '1', '2')]
        [string]$GroupScope,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$HomePage,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$ManagedBy,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$SamAccountName,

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
        $target = Resolve-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Group
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
