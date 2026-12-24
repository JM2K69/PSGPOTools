function Set-PSGPOObjectOwner {
    <#
    .SYNOPSIS
        Gives objects of the directory another owner.
    .DESCRIPTION
        As Owner Change of Advanced Security Settings of Active Directory Users and Computers: the
        owner of the object, the account that may always change its permissions. The domain
        controller decides which owners the account may give: itself or a group it is a member of,
        any account for an administrator of the domain.

        The change is asked first to the add-ons (BeforeChange), then written to the audit log
        (SetOwner), the owner before and after. -WhatIf says what would be changed.
    .PARAMETER Identity
        The objects or containers: their distinguished name, account name or name; the objects of
        Get-PSGPOObject and Find-PSGPOObject, piped.
    .PARAMETER Owner
        The new owner: its name, account name, DOMAIN\name, a well-known name (Domain Admins,
        BUILTIN\Administrators, in English or in French) or a SID.
    .PARAMETER PassThru
        Gives the permissions of the object once changed (Get-PSGPOObjectSecurity).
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
        Set-PSGPOObjectOwner -Identity 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Owner 'Domain Admins'
    .OUTPUTS
        GPOToolsObjectSecurity
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgpoobjectowner/
    .LINK
        Get-PSGPOObjectSecurity
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsObjectSecurity])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [Parameter(Mandatory)]
        [string]$Owner,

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
            $sid = Resolve-PSGPOPrincipalSid -Directory $Directory -Principal $Owner
            if ($PSCmdlet.ShouldProcess($item.DistinguishedName, "Give it the owner $Owner")) {
                $Directory.SetOwner($item, $sid)
                if ($PassThru) { ConvertTo-PSGPOObjectSecurity -Directory $Directory -DistinguishedName $item.DistinguishedName }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetObjectOwner', 'WriteError', $Identity))
        }
    }
}
