function Register-PSGPOAddOn {
    <#
    .SYNOPSIS
        Registers an add-on of HGPM: called by the add-on itself when it is imported, with the contract of the add-on points it was built for and its hooks.
    .DESCRIPTION
        An add-on of HGPM is a module named HGPM.<name>, tagged HGPMAddOn in its manifest
        (PrivateData.PSData.Tags), that requires HGPM (RequiredModules). HGPM loads the add-ons
        installed the first time a console, a report or the status bar needs them, in each
        process; the add-on then calls this command from its module, once.

        How the manifest requires HGPM says how both are updated. A minimum version (ModuleVersion):
        the add-on follows the PowerShell Gallery, and the update of HGPM updates it too. One
        version only (RequiredVersion): the package of the add-on brings that HGPM, and HGPM no
        longer offers the updates of the Gallery. An add-on that does not take the HGPM loaded is
        refused before it is imported, so that PowerShell never loads a second HGPM for it.

        -Contract is the version of the add-on points the add-on was built for. An add-on built
        for another contract than the one of this version of HGPM is refused: the command throws,
        its import fails, the technical log says why, and the consoles open without it.

        The hooks of the contract 1, each called in a try: an error, or nothing returned, leaves
        what HGPM does as it is.
        - WindowLogo, param($Kind): the path of the image of the windows, Icon (their icon, in
          the title bar and the task bar) or Header (the image of their header, shown in 44 x 44).
        - ReportHtml, param($Html): the HTML report changed, returned. Its markers say where to
          add: <!-- hgpm:head --> before </head>, <!-- hgpm:body-start --> after <body>,
          <!-- hgpm:body-end --> before </body>.
        - ReportFormat (HGPM 0.3.2): formats of file the reports are saved in besides HTML and
          XML: Save report... of the console offers them, and Get-PSGPOReport -ReportType Html
          writes in one when -Path has its extension. Each one a hashtable: Name, Extension,
          TypeName (the type of file of the save dialog: a text, or a text per language) and
          Save, param($Html, $Path), which writes the HTML report (ReportHtml applied) to $Path
          in that format; its error is the one of the save. A format that does not fit stops the
          registration: the add-on is not loaded, and the technical log says why.
        - BeforeChange (HGPM 0.3.2), param($Directory): called before each change of the
          directory (GPOs, links, WMI filters, permissions, settings, the configuration). Its
          error refuses the change, its message said to the account: nothing is written.
        - AuditEntry (HGPM 0.3.2), param($Entry): the line of the audit log before it is
          written; what the add-on knows of the change goes in $Entry.Details.
        - ConsoleField (HGPM 0.3.2): fields of the header of the HGPM window, shown for every tool,
          each a hashtable: Name, Label, ToolTip and Placeholder (a text, or a text per language),
          Width (80 to 400 pixels), Get (its value) and Set, param($Value) (the value typed: its
          error is said).
        - AuditColumn (HGPM 0.3.2): columns of the audit log window, each a hashtable: Name,
          Header (a text, or a text per language), Width (60 to 400 pixels), Get, param($Entry)
          (its value for a line of the log), and Filter: a list of its values beside the search
          filters the lines, All (a text, or a text per language) its first item. Three columns
          of add-ons at most.
        - ApprovalNote (HGPM 0.3.2), param($Directory, $Gpo): lines of text the approval form of
          a pending GPO shows the approver, below what it approves.
        - BeforeApproval (HGPM 0.3.2), param($Directory, $Gpo): called before a pending GPO is
          approved, by the console and Approve-PSGPO. Its error refuses the approval, its
          message said to the account: nothing is written.
        The settings of an add-on for the domain are in AddOns.<name> of the configuration of the
        domain (the name of the add-on without HGPM.), kept as they are by HGPM.
        A hook added to the contract keeps it: an add-on built before it works as it did.
        With an add-on loaded, the consoles and the reports show its version beside that of HGPM
        (HGPM 0.3.0 + Contoso 0.3.0.1), and the updates of the PowerShell Gallery are not
        proposed: HGPM is updated with the package of the add-on.
    .PARAMETER Name
        The name of the module of the add-on (HGPM.Contoso).
    .PARAMETER Version
        Its version; by default, the one of its manifest (the module being imported has none yet).
    .PARAMETER Contract
        The version of the add-on points it was built for.
    .PARAMETER Edition
        The name the consoles and the reports show after that of HGPM (Contoso): HGPM 0.3.0 +
        Contoso 0.3.0.1. The name of the module by default.
    .PARAMETER WindowLogo
        The hook that gives the image of the windows: param($Kind), Icon or Header; a path.
    .PARAMETER ReportHtml
        The hook that changes the HTML reports: param($Html); the HTML returned.
    .PARAMETER ReportFormat
        The formats of file of the reports the add-on gives: hashtables Name, Extension, TypeName,
        Save (param($Html, $Path)).
    .PARAMETER BeforeChange
        The hook called before each change of the directory: param($Directory); an error refuses it.
    .PARAMETER AuditEntry
        The hook that completes a line of the audit log: param($Entry), in $Entry.Details.
    .PARAMETER ConsoleField
        The fields of the header of the HGPM window the add-on gives, shown for every tool:
        hashtables Name, Label, ToolTip, Placeholder, Width, Get, Set (param($Value)).
    .PARAMETER AuditColumn
        The columns of the audit log window the add-on gives: hashtables Name, Header, Width, Get
        (param($Entry)), Filter, All.
    .PARAMETER ApprovalNote
        The hook that tells the approver of a pending GPO: param($Directory, $Gpo); lines of text.
    .PARAMETER BeforeApproval
        The hook called before a pending GPO is approved: param($Directory, $Gpo); an error refuses it.
    .EXAMPLE
        # In the module of the add-on (HGPM.Contoso.psm1):
        Register-PSGPOAddOn -Name 'HGPM.Contoso' -Contract 1 -Edition 'Contoso' -WindowLogo { param($Kind) Join-Path $PSScriptRoot "$Kind.png" }
    .EXAMPLE
        # A format of report: Save report... offers it, Get-PSGPOReport -Path ./gpo.txt uses it.
        Register-PSGPOAddOn -Name 'HGPM.Contoso' -Contract 1 -ReportFormat @{
            Name = 'Text'; Extension = 'txt'; TypeName = @{ 'en-US' = 'Text file'; 'fr-FR' = 'Fichier texte' }
            Save = { param($Html, $Path) Set-Content -LiteralPath $Path -Value ($Html -replace '<[^>]+>', '') }
        }
    .EXAMPLE
        # A value typed in the console, written in the audit log, needed before each change.
        Register-PSGPOAddOn -Name 'HGPM.Contoso' -Contract 1 -ConsoleField @{
            Name = 'Ticket'; Label = @{ 'en-US' = 'Ticket'; 'fr-FR' = 'Ticket' }
            Get = { $env:CONTOSO_TICKET }; Set = { param($Value) $env:CONTOSO_TICKET = $Value }
        } -BeforeChange {
            param($Directory)
            if (-not $env:CONTOSO_TICKET) { throw 'Type the ticket of the change first.' }
        } -AuditEntry {
            param($Entry)
            $Entry.Details['Ticket'] = $env:CONTOSO_TICKET
        }
    .EXAMPLE
        # The ticket in a column of the audit log window, its values in a list that filters it,
        # and the approval of a GPO refused without a ticket.
        Register-PSGPOAddOn -Name 'HGPM.Contoso' -Contract 1 -AuditColumn @{
            Name = 'Ticket'; Header = 'Ticket'; Width = 120; Filter = $true; All = @{ 'en-US' = 'All the tickets'; 'fr-FR' = 'Tous les tickets' }
            Get = { param($Entry) $Entry.Details.Ticket }
        } -ApprovalNote {
            param($Directory, $Gpo)
            "Ticket of this session: $env:CONTOSO_TICKET"
        } -BeforeApproval {
            param($Directory, $Gpo)
            if (-not $env:CONTOSO_TICKET) { throw "Type the ticket that allows the GPO '$($Gpo.DisplayName)' first." }
        }
    .OUTPUTS
        PSGPOTools.AddOn
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/register-psgpoaddon/
    #>
    [CmdletBinding()]
    [OutputType('PSGPOTools.AddOn')]
    param(
        [Parameter(Mandatory)] [ValidatePattern('^HGPM\.\w+$')] [string]$Name,
        [version]$Version,
        [Parameter(Mandatory)] [int]$Contract,
        [string]$Edition,
        [scriptblock]$WindowLogo,
        [scriptblock]$ReportHtml,
        [object[]]$ReportFormat = @(),
        [scriptblock]$BeforeChange,
        [scriptblock]$AuditEntry,
        [object[]]$ConsoleField = @(),
        [object[]]$AuditColumn = @(),
        [scriptblock]$ApprovalNote,
        [scriptblock]$BeforeApproval
    )

    $core = (Get-PSGPOModuleVersion).Version
    # The add-on calls it from its own module: where it is installed, and its manifest.
    $path = if ($PSCmdlet.SessionState.Module) { $PSCmdlet.SessionState.Module.ModuleBase }
    if (-not $Version -and $path) {
        $manifest = Join-Path $path "$Name.psd1"
        if (Test-Path -LiteralPath $manifest -PathType Leaf) { $Version = (Import-PowerShellDataFile -LiteralPath $manifest).ModuleVersion }
    }
    if ($Contract -ne $script:PSGPOAddOnContract) {
        $reason = "$Name $Version is built for the contract $Contract of the add-on points, HGPM $core gives the contract $($script:PSGPOAddOnContract): install the package of $(if ($Edition) { $Edition } else { $Name }) made for HGPM $core, or the HGPM it was made with."
        Add-PSGPOAddOnItem -Name $Name -Version $Version -Edition $Edition -Contract $Contract -State Refused -Reason $reason -Path $path
        throw $reason
    }
    # Its formats of report checked before it is loaded: one that does not fit is said, not used.
    $formats = @(foreach ($format in @($ReportFormat)) { ConvertTo-PSGPOAddOnReportFormat -Format $format })
    $extensions = @($formats.Extension)
    $twice = @($extensions | Group-Object | Where-Object Count -GT 1 | ForEach-Object { $_.Name })
    if ($twice.Count) { throw "ReportFormat: $Name gives the extension .$($twice[0]) twice." }
    # Its fields of the console checked the same way.
    $fields = @(foreach ($field in @($ConsoleField)) { ConvertTo-PSGPOAddOnConsoleField -Field $field })
    $twice = @($fields.Name | Group-Object | Where-Object Count -GT 1 | ForEach-Object { $_.Name })
    if ($twice.Count) { throw "ConsoleField: $Name gives the field $($twice[0]) twice." }
    # Its columns of the audit log window as well.
    $columns = @(foreach ($column in @($AuditColumn)) { ConvertTo-PSGPOAddOnAuditColumn -Column $column })
    $twice = @($columns.Name | Group-Object | Where-Object Count -GT 1 | ForEach-Object { $_.Name })
    if ($twice.Count) { throw "AuditColumn: $Name gives the column $($twice[0]) twice." }
    $item = @{
        Name = $Name; Version = $Version; Edition = $Edition; Contract = $Contract; State = 'Loaded'; Path = $path
        WindowLogo = $WindowLogo; ReportHtml = $ReportHtml; ReportFormat = $formats; BeforeChange = $BeforeChange; AuditEntry = $AuditEntry
        ConsoleField = $fields; AuditColumn = $columns; ApprovalNote = $ApprovalNote; BeforeApproval = $BeforeApproval
    }
    Add-PSGPOAddOnItem @item
    Write-PSGPOLogEntry -Level Verbose -Source 'Add-ons' -Message "The add-on $Name $Version is loaded (contract $Contract)."
    @($script:PSGPOAddOn.Items | Where-Object Name -EQ $Name)[0]
}
