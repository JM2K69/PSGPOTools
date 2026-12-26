Function Get-GPOReport {
    <#
    .SYNOPSIS
        Makes the report of a GPO, or of every GPO of the domain, in XML or in HTML.
    .DESCRIPTION
        Same name, parameters and output as Get-GPOReport of the GroupPolicy module of Microsoft: the
        text of the report, or a file with -Path and no output.

        The XML report follows the schema of GPMC: GPO.Name, GPO.Identifier, GPO.LinksTo.SOMPath,
        GPO.Computer.Enabled, GPO.Computer.ExtensionData, GPO.SecurityDescriptor, GPO.FilterName... With
        -All, the GPOs are the elements GPO of the root element report. The Administrative Templates are
        named by the ADMX files the console loads, once in the session (the central store of the domain
        first; Initialize-PSGPOAdmx loads others); without them, they are registry values.

        What differs: the extensions of the report are the Administrative Templates, the security
        settings, the advanced audit policy, the scripts and the preferences. The other ones are not
        written as GPMC does: the Windows Firewall, AppLocker, the certificates and the name resolution
        policy are registry values of the extension Registry; the software installation, the folder
        redirection and the wireless policies are left out. The HTML report is the one of HGPM.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER All
        One report for every GPO of the domain.
    .PARAMETER ReportType
        Xml or Html.
    .PARAMETER Path
        File to write the report in; the text is returned without it.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Get-GPOReport -Name 'Workstations' -ReportType Html -Path ./workstations.html
    .EXAMPLE
        ([xml](Get-GPOReport -Name 'Workstations' -ReportType Xml)).GPO.LinksTo.SOMPath

        Where a GPO is linked.
    .EXAMPLE
        Get-GPO -All | Where-Object { -not ([xml]$($_.GenerateReport('Xml'))).GPO.LinksTo }

        The GPOs linked nowhere.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-gporeport/
    .LINK
        Get-PSGPOReport
    #>
    [CmdletBinding(DefaultParameterSetName = 'ByGUID')]
    [OutputType([string])]
    param(
        [Parameter(ParameterSetName = 'ByGUID', Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'ByName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory, Position = 1)]
        [ValidateSet('Xml', 'Html')]
        [string]$ReportType,

        [Parameter(Position = 2)]
        [string]$Path,

        [Parameter(Position = 3, ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Parameter(Position = 4)]
        [Alias('DC')]
        [string]$Server,

        [Parameter(ParameterSetName = 'ReportAll', Position = 5)]
        [switch]$All
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $gpos = @(if ($All) { $directory.Gpos } else { Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name })
        if (-not $gpos.Count) { return }
        try {
            $text = New-PSGPOGpoReport -Directory $directory -Gpo $gpos -ReportType $ReportType -All:$All
            if ($Path) { Save-PSGPOGpoReport -Text $text -ReportType $ReportType -Path $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path) } else { $text }
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'GpoReportFailed' -Target $(if ($All) { $directory.DomainName } else { $gpos[0].DisplayName })))
        }
    }
}
