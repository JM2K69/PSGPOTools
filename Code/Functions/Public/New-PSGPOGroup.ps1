function New-PSGPOGroup {
    <#
    .SYNOPSIS
        Creates a group, as New Group of Active Directory Users and Computers.
    .DESCRIPTION
        Makes a group in a container: its name, its pre-Windows 2000 name (the name by default), its
        scope (Global by default, Domain local or Universal) and its type (Security by default, or
        Distribution). Written to the domain controller the domain is read from, then to the audit
        log; an add-on may refuse it (BeforeChange).
    .PARAMETER Name
        The name of the group: the name of its object (CN) in the container.
    .PARAMETER Path
        The distinguished name of the container.
    .PARAMETER SamAccountName
        Group name (pre-Windows 2000), 256 characters at most; the name by default.
    .PARAMETER GroupScope
        Global (the default), DomainLocal or Universal.
    .PARAMETER GroupCategory
        Security (the default) or Distribution.
    .PARAMETER Description
        Description.
    .PARAMETER EmailAddress
        E-mail.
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
        New-PSGPOGroup -Path "OU=Groups,OU=Paris,$($domain.Domain.DistinguishedName)" -Name 'GL-Paris-Print' -GroupScope DomainLocal
    .OUTPUTS
        GPOToolsGroup
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgpogroup/
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsGroup])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string]$Path,

        [string]$SamAccountName,

        [ValidateSet('Global', 'DomainLocal', 'Universal')]
        [string]$GroupScope = 'Global',

        [ValidateSet('Security', 'Distribution')]
        [string]$GroupCategory = 'Security',

        [string]$Description,
        [string]$EmailAddress,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    Use-PSGPODomainConfiguration -Directory $Directory
    $group = [GPOToolsGroup]@{ Name = $Name.Trim(); ObjectClass = 'group'; SamAccountName = $(if ($SamAccountName) { $SamAccountName } else { $Name.Trim() }); Description = $Description; Mail = $EmailAddress }
    $type = switch ($GroupScope) { 'Global' { 0x2 } 'DomainLocal' { 0x4 } 'Universal' { 0x8 } }
    if ($GroupCategory -eq 'Security') { $type = $type -bor 0x80000000 }
    $group.SetGroupType([int]$type)
    $target = 'CN={0},{1}' -f [GPOToolsDirectory]::EscapeRdnValue($group.Name), $Path
    if (-not $PSCmdlet.ShouldProcess($target, 'Create the group')) { return }
    try {
        $Directory.NewObject($Path, $group, $null, $false)
    } catch {
        $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPONewGroup', 'WriteError', $target))
    }
}
