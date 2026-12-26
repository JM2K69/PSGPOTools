function Show-SitesAndServicesAvalonia {
    <#
    .SYNOPSIS
        Opens the console of the sites of a forest, as Active Directory Sites and Services, on
        Windows and Linux.
    .DESCRIPTION
        The topology of the replication of the forest, read over LDAP from CN=Sites of its
        configuration partition for Windows and Samba AD forests alike: the tree (Sites, its
        Inter-Site Transports IP and SMTP, its Subnets, each site, its Servers, each server and its
        NTDS Settings) and the list of the node selected (the sites, the site links and bridges of a
        transport with their sites, cost and interval, the subnets and their site, the servers of a
        site, the connections of a domain controller with the server they replicate from and their
        schedule; a double-click on a folder, a site, a transport or a server opens it). The schedules
        are in UTC, as the directory keeps them.

        Refresh (F5) reads the forest again. When the computer is in no domain and no -Server is
        given, the sample domain of HGPM is shown, as a demonstration.

        Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

        Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the
        window is closed.
    .PARAMETER Server
        Domain controller to read the forest from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the forest with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Site
        A site to open on, by its name.
    .PARAMETER Language
        Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the
        language of the session, English when the module has no translation for it.
    .EXAMPLE
        Show-SitesAndServicesAvalonia
    .EXAMPLE
        # Linux, Samba AD: a Kerberos ticket first
        kinit administrator@HARDENBOX.LABO
        Show-SitesAndServicesAvalonia -Server dc.hardenbox.labo -Site Default-First-Site-Name
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/show-sitesandservicesavalonia/
    .LINK
        Get-PSGPOReplicationSite
    .LINK
        Get-PSGPOReplicationSiteLink
    .LINK
        Start-HGPM
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'The name of the console of Windows: Sites and Services')]
    param(
        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [string]$Site,

        [string]$Language = [cultureinfo]::CurrentUICulture.Name
    )

    $Language = Set-PSGPOLanguage -Language $Language
    $parameters = @{}
    foreach ($name in 'Server', 'Credential', 'UseSsl') { if ($PSBoundParameters.ContainsKey($name)) { $parameters[$name] = $PSBoundParameters[$name] } }
    $window = @{ Language = $Language; DomainParameters = $parameters }
    if ($Site) { $window.Site = $Site }
    if ($Directory) {
        $window.Directory = $Directory
    } elseif ($Server -or (Get-PSGPOPlatform).DomainName) {
        try {
            $window.Directory = Get-PSGPODirectory @parameters -SkipGpo -ErrorAction Stop
        } catch {
            $window.DirectoryError = $_.Exception.GetBaseException().Message
        }
    } else {
        # No domain: the sample of HGPM, as a demonstration.
        $sample = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot 'Samples' 'UsersAndComputers.sample.json')
        $sample.IsDemonstration = $true
        $window.Directory = $sample
    }
    Open-PSGPOConsole -Name 'Start-PSGPOSitesWindow' -Parameter $window
}
