function Show-DnsManagerAvalonia {
    <#
    .SYNOPSIS
        Opens the console of the DNS of a domain, as the DNS Manager of Windows, on Windows and Linux.
    .DESCRIPTION
        The zones of the domain integrated in Active Directory and their records, read over LDAP
        for Windows and Samba AD domains alike: the tree of the domain (its forward and reverse
        lookup zones, the folders of a zone as the DNS Manager shows them: _msdcs, _sites, _tcp...)
        and the list of the node selected (the zones of a group, the folders and records of a zone:
        Name, Type, Data, Timestamp; a double-click on a zone or a folder opens it). The line under
        the name of a zone says its type, to which DNS servers it is replicated, its dynamic updates
        and the aging of its records.

        Refresh (F5) reads the domain again. When the computer is in no domain and no -Server is
        given, the sample domain of HGPM is shown, as a demonstration.

        Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

        Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the
        window is closed.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Zone
        A zone to open on, by its name.
    .PARAMETER Language
        Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the
        language of the session, English when the module has no translation for it.
    .EXAMPLE
        Show-DnsManagerAvalonia
    .EXAMPLE
        # Linux, Samba AD: a Kerberos ticket first
        kinit administrator@HARDENBOX.LABO
        Show-DnsManagerAvalonia -Server dc.hardenbox.labo -Zone hardenbox.labo
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/show-dnsmanageravalonia/
    .LINK
        Get-PSGPODnsZone
    .LINK
        Get-PSGPODnsRecord
    .LINK
        Start-HGPM
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    param(
        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [string]$Zone,

        [string]$Language = [cultureinfo]::CurrentUICulture.Name
    )

    $Language = Set-PSGPOLanguage -Language $Language
    $parameters = @{}
    foreach ($name in 'Server', 'Credential', 'UseSsl') { if ($PSBoundParameters.ContainsKey($name)) { $parameters[$name] = $PSBoundParameters[$name] } }
    $window = @{ Language = $Language; DomainParameters = $parameters }
    if ($Zone) { $window.Zone = $Zone }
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
    Open-PSGPOConsole -Name 'Start-PSGPODnsManagerWindow' -Parameter $window
}
