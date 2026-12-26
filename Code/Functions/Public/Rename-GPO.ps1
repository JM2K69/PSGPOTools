Function Rename-GPO {
    <#
    .SYNOPSIS
        Gives a GPO another display name.
    .DESCRIPTION
        Same name, parameters and output as Rename-GPO of the GroupPolicy module of Microsoft. The GUID
        of the GPO does not change, so neither do its folder in SYSVOL, its links and its backups.

        What differs: a name another GPO of the domain has already is refused.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER TargetName
        Its new name.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Rename-GPO -Name 'Test' -TargetName 'Workstations - Test'
    .EXAMPLE
        Get-GPO -Name 'Test' | Rename-GPO -TargetName 'Workstations - Test'
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/rename-gpo/
    .LINK
        Set-PSGPO
    #>
    [CmdletBinding(DefaultParameterSetName = 'RenameByGUID', SupportsShouldProcess)]
    [OutputType('PSGPOGpo')]
    param(
        [Parameter(ParameterSetName = 'RenameByGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'RenameByName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$TargetName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $gpo = Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name
        if (-not $gpo) { return }
        $title = $TargetName.Trim()
        $other = $directory.FindGpo($title)
        if ($other -and $other.Id -ne $gpo.Id) {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message "A GPO named '$title' already exists in the domain $($directory.DomainName)." -Id 'GpoAlreadyExists' -Category ResourceExists -Target $title))
            return
        }
        if (-not $PSCmdlet.ShouldProcess("GPO '$($gpo.DisplayName)' of $($directory.DomainName)", "Rename it to '$title'")) { return }
        try {
            $directory.RenameGpo($gpo, $title)
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'RenameGpoFailed' -Target $gpo.DisplayName))
            return
        }
        ConvertTo-PSGPOGpo -Directory $directory -Gpo $gpo
    }
}
