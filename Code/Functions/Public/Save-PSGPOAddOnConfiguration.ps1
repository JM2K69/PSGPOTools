function Save-PSGPOAddOnConfiguration {
    <#
    .SYNOPSIS
        Writes the settings of an add-on for the domain: AddOns.<name> of the configuration of the domain.
    .DESCRIPTION
        Writes the settings of an add-on of HGPM in the configuration of the domain of -Directory
        (Configuration.psd1 in SYSVOL\<domain>\PSGPOTools), in AddOns.<Name>: every console of the
        domain reads them (Get-PSGPOAddOnConfiguration). The other settings stay as the domain has
        them now, those of the other add-ons too: the configuration is read again first, as another
        console may have changed it.

        Only an administrator of the domain writes the configuration. It is written in the audit
        log, as every configuration saved. $null, or an empty table, removes the settings of the
        add-on. HGPM keeps the settings as they are: the add-on checks its own before it writes
        them.
    .PARAMETER Directory
        Directory of the domain (Get-PSGPODirectory), whose configuration is written.
    .PARAMETER Name
        The name of the add-on in the configuration: letters and digits (Contoso for HGPM.Contoso).
    .PARAMETER Settings
        Its settings, a hashtable of values the configuration can hold (texts, numbers, booleans,
        tables and lists of them); $null removes them.
    .EXAMPLE
        Save-PSGPOAddOnConfiguration -Directory (Get-PSGPODirectory) -Name Contoso -Settings @{ Required = $true; Pattern = '^CHG\d{7}$' }
    .EXAMPLE
        Save-PSGPOAddOnConfiguration -Directory (Get-PSGPODirectory) -Name Contoso -Settings $null -WhatIf
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/save-psgpoaddonconfiguration/
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,

        [Parameter(Mandatory)] [ValidatePattern('^\w+$')] [string]$Name,

        [Parameter(Mandatory)] [AllowNull()] [hashtable]$Settings
    )

    $action = if ($Settings -and $Settings.Count) { "Write the settings of the add-on $Name" } else { "Remove the settings of the add-on $Name" }
    if (-not $PSCmdlet.ShouldProcess("Configuration of the domain $($Directory.DomainName)", $action)) { return }
    # As the domain has it now: another console may have changed it.
    Use-PSGPODomainConfiguration -Directory $Directory -Force
    $state = $script:PSGPOConfigurationState
    if ($state.Problem) { throw "The configuration of the domain $($state.Path) cannot be read, nothing is written: $($state.Problem)" }
    $known = @{}
    foreach ($key in $state.Override.Keys) { if ($key -ne 'AddOns') { $known[$key] = $state.Override[$key] } }
    $addOns = @{}
    if ($state.Override.AddOns -is [hashtable]) { foreach ($key in $state.Override.AddOns.Keys) { $addOns[$key] = $state.Override.AddOns[$key] } }
    if ($Settings -and $Settings.Count) { $addOns[$Name] = $Settings } else { $addOns.Remove($Name) }
    # Confirmed above: not asked again for the configuration.
    Save-PSGPODomainConfiguration -Directory $Directory -Values (ConvertTo-PSGPOFlatConfiguration -Data $known) -AddOns $addOns -Confirm:$false
}
