function Add-PSGPOObjectPermission {
    <#
    .SYNOPSIS
        Adds an entry to the permissions of objects of the directory: an account allowed or denied
        rights on them.
    .DESCRIPTION
        As Add of Advanced Security Settings of Active Directory Users and Computers: an entry set
        on the object (not inherited) that allows or denies rights to an account, for a class, an
        attribute, a property set, an extended right or a validated write when -ObjectType names
        one, on the object, its descendants or those of a class (-AppliesTo, -InheritedObjectType).
        The denied entries come first, as Windows orders them; an entry the object already has is
        left. The domain controller computes again the entries its descendants inherit.

        The change is asked first to the add-ons (BeforeChange), then written to the audit log
        (AddPermission), the entry in SDDL. -WhatIf says what would be added.
    .PARAMETER Identity
        The objects or containers: their distinguished name, account name or name; the objects of
        Get-PSGPOObject and Find-PSGPOObject, piped.
    .PARAMETER Principal
        The account: its name, account name, DOMAIN\name, a well-known name (Everyone,
        NT AUTHORITY\SELF, BUILTIN\Administrators, Domain Admins in English or in French) or a SID.
    .PARAMETER Rights
        The rights: GenericAll (Full control), GenericRead (Read), GenericWrite (Write),
        CreateChild, DeleteChild, ListChildren, Self (validated writes), ReadProperty,
        WriteProperty, DeleteTree, ListObject, ControlAccess (extended rights), Delete,
        ReadControl (Read permissions), WriteDacl (Modify permissions), WriteOwner (Modify owner).
    .PARAMETER Type
        Allow, the default, or Deny.
    .PARAMETER ObjectType
        What the rights are for: a class for CreateChild and DeleteChild (user, computer...), an
        attribute or a property set for ReadProperty and WriteProperty (pwdLastSet, Personal
        Information...), an extended right for ControlAccess (Reset Password...), a validated write
        for Self; its name or GUID. Every one of them without it.
    .PARAMETER AppliesTo
        This (this object only, the default), ThisAndDescendants, Descendants, Children (its child
        objects only) or ThisAndChildren.
    .PARAMETER InheritedObjectType
        The class of the descendants it applies to (user, group, computer...): its name or GUID.
    .PARAMETER PassThru
        Gives the entry added, in words.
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
        # The helpdesk resets the passwords of the users of an OU
        Add-PSGPOObjectPermission -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' `
            -Rights ControlAccess -ObjectType 'Reset Password' -AppliesTo Descendants -InheritedObjectType user
    .EXAMPLE
        Add-PSGPOObjectPermission -Identity 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' `
            -Rights CreateChild, DeleteChild -ObjectType computer -AppliesTo ThisAndDescendants -WhatIf
    .OUTPUTS
        GPOToolsPermission
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/add-psgpoobjectpermission/
    .LINK
        Remove-PSGPOObjectPermission
    .LINK
        Get-PSGPOObjectSecurity
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsPermission])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [Parameter(Mandatory)]
        [string]$Principal,

        [Parameter(Mandatory)]
        [ValidateSet('GenericAll', 'FullControl', 'GenericRead', 'GenericWrite', 'CreateChild', 'DeleteChild', 'ListChildren', 'Self', 'ReadProperty', 'WriteProperty',
            'DeleteTree', 'ListObject', 'ControlAccess', 'Delete', 'ReadControl', 'WriteDacl', 'WriteOwner')]
        [string[]]$Rights,

        [ValidateSet('Allow', 'Deny')]
        [string]$Type = 'Allow',

        [string]$ObjectType,

        [ValidateSet('This', 'ThisAndDescendants', 'Descendants', 'Children', 'ThisAndChildren')]
        [string]$AppliesTo = 'This',

        [string]$InheritedObjectType,

        [switch]$PassThru,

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
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
        Use-PSGPODomainConfiguration -Directory $Directory
    }
    process {
        try {
            $item = $Directory.FindObject($Identity)
            $ace = ConvertTo-PSGPOAce -Directory $Directory -Permission @{
                principal = $Principal; type = $Type; rights = $Rights; objectType = $ObjectType; appliesTo = $AppliesTo; inheritedObjectType = $InheritedObjectType
            }
            $names = $Directory.GetSchemaGuids()
            $what = '{0} {1}: {2} ({3})' -f $Type, $Principal, (Get-PSGPOPermissionAccessText -Ace $ace -Names $names), (Get-PSGPOPermissionScopeText -Ace $ace -Names $names)
            if ($PSCmdlet.ShouldProcess($item.DistinguishedName, "Add the permission $what")) {
                if (-not $Directory.AddPermission($item, @($ace))) { Write-Verbose "$($item.Name) already has the permission $what." }
                if ($PassThru) {
                    $security = ConvertTo-PSGPOObjectSecurity -Directory $Directory -DistinguishedName $item.DistinguishedName
                    @($security.Permissions | Where-Object { -not $_.IsInherited -and (Test-PSGPOSameAce -Left $_.Ace -Right $ace) })
                }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOAddObjectPermission', 'WriteError', $Identity))
        }
    }
}
