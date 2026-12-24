function Disable-PSGPOObjectInheritance {
    <#
    .SYNOPSIS
        Stops objects of the directory from inheriting the permissions of their container.
    .DESCRIPTION
        As Disable inheritance of Advanced Security Settings of Active Directory Users and
        Computers: the entries of the containers above no longer apply to the object. With
        -KeepInherited, those it inherits now become its own ("Convert inherited permissions into
        explicit permissions on this object"); without it, they are removed ("Remove all inherited
        permissions from this object"): only the entries set on it are left. An object whose
        inheritance is already disabled is left as it is.

        The change is asked first to the add-ons (BeforeChange), then written to the audit log
        (SetInheritance). -WhatIf says what would be changed.
    .PARAMETER Identity
        The objects or containers: their distinguished name, account name or name; the objects of
        Get-PSGPOObject and Find-PSGPOObject, piped.
    .PARAMETER KeepInherited
        The entries it inherits now become its own.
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
        Disable-PSGPOObjectInheritance -Identity 'OU=Tier 1,DC=corp,DC=contoso,DC=com' -KeepInherited -WhatIf
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/disable-psgpoobjectinheritance/
    .LINK
        Enable-PSGPOObjectInheritance
    .LINK
        Get-PSGPOObjectSecurity
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [switch]$KeepInherited,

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
            $what = if ($KeepInherited) { 'Disable the inheritance of the permissions, its inherited entries kept as its own' } else { 'Disable the inheritance of the permissions, its inherited entries removed' }
            if ($PSCmdlet.ShouldProcess($item.DistinguishedName, $what)) { $Directory.SetInheritance($item, $false, [bool]$KeepInherited) }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPODisableObjectInheritance', 'WriteError', $Identity))
        }
    }
}
