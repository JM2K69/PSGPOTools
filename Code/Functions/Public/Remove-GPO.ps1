Function Remove-GPO {
    <#
    .SYNOPSIS
        Deletes a GPO of the domain, and its links.
    .DESCRIPTION
        Same name and parameters as Remove-GPO of the GroupPolicy module of Microsoft: the links of the
        GPO in its domain are deleted, then its container in the directory and its folder in SYSVOL.
        A link the account has no right to delete remains, with a warning, and the GPO is deleted all
        the same.

        As with Microsoft's command the GPO is not backed up first: Remove-PSGPO does it, and lets the
        GPO be created again.

        No confirmation is asked, as with Microsoft's command: use -WhatIf or -Confirm.

        What differs: the links of the GPO to the sites of the forest are deleted too, when the account
        can; those in the other domains remain, as with Microsoft's command. The Default Domain Policy
        and the Default Domain Controllers Policy are never deleted.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER KeepLinks
        Deletes the GPO only: its links remain, to a GPO that does not exist anymore.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Remove-GPO -Name 'Test'
    .EXAMPLE
        Get-GPO -All | Where-Object DisplayName -Like 'Test *' | Remove-GPO -WhatIf

        Says which GPOs would be deleted.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-gpo/
    .LINK
        Remove-PSGPO
    #>
    [CmdletBinding(DefaultParameterSetName = 'ByGUID', SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(ParameterSetName = 'ByGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id', 'GPOID')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'ByName', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server,

        [switch]$KeepLinks
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $gpo = Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name
        if (-not $gpo) { return }
        try {
            $links = @($directory.FindLinksOf($gpo)).Count
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'RemoveGpoFailed' -Target $gpo.DisplayName))
            return
        }
        $what = if ($KeepLinks) { 'Delete it, but not its links' } else { "Delete it and its $links link$(if ($links -ne 1) { 's' })" }
        if (-not $PSCmdlet.ShouldProcess("GPO '$($gpo.DisplayName)' of $($directory.DomainName)", $what)) { return }
        try {
            $left = @(Remove-PSGPOGpoObject -Directory $directory -Gpo $gpo -KeepLinks:$KeepLinks)
            if ($left.Count -and -not $KeepLinks) { Write-Warning "The GPO '$($gpo.DisplayName)' is deleted, but the account cannot delete its links to $($left -join ', ')." }
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'RemoveGpoFailed' -Target $gpo.DisplayName))
        }
    }
}
