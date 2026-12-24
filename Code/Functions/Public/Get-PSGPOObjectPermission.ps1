function Get-PSGPOObjectPermission {
    <#
    .SYNOPSIS
        The permission entries of objects of the directory, in words: who may do what on them.
    .DESCRIPTION
        The entries of the DACL of each object, as Get-PSGPOObjectSecurity gives them in its
        Permissions: the account, Allow or Deny, the access in words, what it applies to, and for an
        inherited entry the container it comes from. -Principal keeps those of an account, -Explicit
        those set on the object itself (not inherited).
    .PARAMETER Identity
        The objects or containers: their distinguished name, account name or name; the objects of
        Get-PSGPOObject and Find-PSGPOObject, piped.
    .PARAMETER Principal
        Only the entries of these accounts: their name as the entries give it (CORP\Helpdesk, with
        wildcards), their account name (Helpdesk) or their SID.
    .PARAMETER Explicit
        Only the entries set on the object itself, not those it inherits.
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
        Get-PSGPOObjectPermission -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Explicit
    .EXAMPLE
        Get-PSGPOObject -Container 'OU=Sites,DC=corp,DC=contoso,DC=com' -Type OrganizationalUnit |
            Get-PSGPOObjectPermission -Principal 'GG-Helpdesk' | Format-Table Access, AppliesTo
    .OUTPUTS
        GPOToolsPermission
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpoobjectpermission/
    .LINK
        Get-PSGPOObjectSecurity
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsPermission])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [string[]]$Principal,

        [switch]$Explicit,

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
            $security = ConvertTo-PSGPOObjectSecurity -Directory $Directory -DistinguishedName $item.DistinguishedName -Source:(-not $Explicit)
            foreach ($permission in $security.Permissions) {
                if ($Explicit -and $permission.IsInherited) { continue }
                if ($Principal) {
                    $account = ($permission.Principal -split '\\')[-1]
                    $wanted = @($Principal | Where-Object { $permission.Principal -like $_ -or $account -like $_ -or $permission.Sid -eq $_ })
                    if (-not $wanted.Count) { continue }
                }
                $permission
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOGetObjectPermission', 'ReadError', $Identity))
        }
    }
}
