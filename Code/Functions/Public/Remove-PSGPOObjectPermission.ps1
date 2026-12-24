function Remove-PSGPOObjectPermission {
    <#
    .SYNOPSIS
        Removes entries set on objects of the directory: the entries Get-PSGPOObjectPermission gives,
        or those of an account.
    .DESCRIPTION
        As Remove of Advanced Security Settings of Active Directory Users and Computers: the entries
        piped from Get-PSGPOObjectPermission, or those of an account set on the object (with
        -Rights, -Type, -ObjectType, -AppliesTo and -InheritedObjectType, only those that match).
        An inherited entry is not removed here: remove it from the container it comes from, or
        disable the inheritance (Disable-PSGPOObjectInheritance). The entry that protects an object
        from accidental deletion removed, it is no longer protected.

        Each change is asked first to the add-ons (BeforeChange), then written to the audit log
        (RemovePermission), the entry in SDDL. -WhatIf says what would be removed.
    .PARAMETER InputObject
        The entries to remove, as Get-PSGPOObjectPermission gives them.
    .PARAMETER Identity
        The objects or containers: their distinguished name, account name or name.
    .PARAMETER Principal
        The account whose entries are removed: its name, account name, DOMAIN\name, a well-known
        name or a SID.
    .PARAMETER Rights
        Only the entries of these rights (all of them, as Add-PSGPOObjectPermission names them).
    .PARAMETER Type
        Only the entries of this type: Allow or Deny.
    .PARAMETER ObjectType
        Only the entries for this class, attribute, property set, extended right or validated write.
    .PARAMETER AppliesTo
        Only the entries that apply to it: This, ThisAndDescendants, Descendants, Children,
        ThisAndChildren.
    .PARAMETER InheritedObjectType
        Only the entries for the descendants of this class.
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
        Get-PSGPOObjectPermission -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -Explicit |
            Remove-PSGPOObjectPermission -WhatIf
    .EXAMPLE
        Remove-PSGPOObjectPermission -Identity 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -ObjectType computer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgpoobjectpermission/
    .LINK
        Add-PSGPOObjectPermission
    .LINK
        Get-PSGPOObjectPermission
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Principal')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'Entry')]
        [GPOToolsPermission]$InputObject,

        [Parameter(Mandatory, Position = 0, ParameterSetName = 'Principal')]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [Parameter(Mandatory, ParameterSetName = 'Principal')]
        [string]$Principal,

        [Parameter(ParameterSetName = 'Principal')]
        [ValidateSet('GenericAll', 'FullControl', 'GenericRead', 'GenericWrite', 'CreateChild', 'DeleteChild', 'ListChildren', 'Self', 'ReadProperty', 'WriteProperty',
            'DeleteTree', 'ListObject', 'ControlAccess', 'Delete', 'ReadControl', 'WriteDacl', 'WriteOwner')]
        [string[]]$Rights,

        [Parameter(ParameterSetName = 'Principal')]
        [ValidateSet('Allow', 'Deny')]
        [string]$Type,

        [Parameter(ParameterSetName = 'Principal')]
        [string]$ObjectType,

        [Parameter(ParameterSetName = 'Principal')]
        [ValidateSet('This', 'ThisAndDescendants', 'Descendants', 'Children', 'ThisAndChildren')]
        [string]$AppliesTo,

        [Parameter(ParameterSetName = 'Principal')]
        [string]$InheritedObjectType,

        [GPOToolsDirectory]$Directory,

        [string]$Server,

        [pscredential]$Credential,

        [switch]$UseSsl
    )

    begin {
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    }
    process {
        Use-PSGPODomainConfiguration -Directory $Directory
        $target = if ($InputObject) { $InputObject.DistinguishedName } else { $Identity }
        try {
            if ($InputObject) {
                if ($InputObject.IsInherited) {
                    throw "The permission $($InputObject.Type) $($InputObject.Principal): $($InputObject.Access) of $($InputObject.DistinguishedName) is inherited$(if ($InputObject.InheritedFrom) { " from $($InputObject.InheritedFrom)" }): remove it there, or disable the inheritance."
                }
                $item = $Directory.FindObject($InputObject.DistinguishedName)
                $entries = @($InputObject)
            } else {
                $item = $Directory.FindObject($Identity)
                $sid = Resolve-PSGPOPrincipalSid -Directory $Directory -Principal $Principal
                # The entry the filters describe, those not given left out of the comparison.
                $reference = ConvertTo-PSGPOAce -Directory $Directory -Permission @{
                    principal = $sid; type = $(if ($Type) { $Type } else { 'Allow' }); rights = $(if ($Rights) { $Rights } else { 'GenericAll' })
                    objectType = $ObjectType; appliesTo = $(if ($AppliesTo) { $AppliesTo } else { 'This' }); inheritedObjectType = $InheritedObjectType
                }
                $security = ConvertTo-PSGPOObjectSecurity -Directory $Directory -DistinguishedName $item.DistinguishedName
                $entries = @($security.Permissions | Where-Object {
                        -not $_.IsInherited -and $_.Sid -eq $sid -and
                        (-not $Type -or $_.Ace.IsDeny() -eq $reference.IsDeny()) -and
                        (-not $Rights -or $_.Ace.Mask -eq $reference.Mask) -and
                        (-not $ObjectType -or $_.Ace.ObjectType -eq $reference.ObjectType) -and
                        (-not $AppliesTo -or ($_.Ace.Flags -band 0x0F) -eq ($reference.Flags -band 0x0F)) -and
                        (-not $InheritedObjectType -or $_.Ace.InheritedObjectType -eq $reference.InheritedObjectType)
                    })
                if (-not $entries.Count) { Write-Warning "$($item.Name) has no permission of $Principal set on it that matches."; return }
            }
            foreach ($entry in $entries) {
                if ($PSCmdlet.ShouldProcess($item.DistinguishedName, "Remove the permission $($entry.Type) $($entry.Principal): $($entry.Access) ($($entry.AppliesTo))")) {
                    $null = $Directory.RemovePermission($item, @($entry.Ace))
                }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveObjectPermission', 'WriteError', $target))
        }
    }
}
