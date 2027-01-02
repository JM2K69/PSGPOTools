function Export-PSGPOForm {
    <#
    .SYNOPSIS
        Writes a Forms.json to change: the forms of HMAD as they are, or those of the domain.
    .DESCRIPTION
        With -Name, a file to start from: each form with every field it has, its label in each language of
        the interface, visible, not read only and not required. Change what you want and remove the rest:
        a field that is not in the file stays as HMAD makes it.

        With -Directory, the Forms.json the domain has now, as it is.

        Test-PSGPOForm checks the file, Start-HMAD -FormPath tries it, Import-PSGPOForm gives it to the
        domain.
    .PARAMETER Path
        The file to write.
    .PARAMETER Name
        The names of the forms; * and ? make a pattern (Get-PSGPOForm gives them).
    .PARAMETER Directory
        Directory of the domain (Get-PSGPODirectory) whose Forms.json is saved.
    .PARAMETER Force
        Replaces a file that exists.
    .EXAMPLE
        Export-PSGPOForm -Name NewUser, UserProperties -Path ./Forms.json
    .EXAMPLE
        Export-PSGPOForm -Directory (Get-PSGPODirectory) -Path ./Forms.json -Force

        Saves the forms of the domain, before another file replaces them.
    .LINK
        https://jm2k69.github.io/HMAD/en/reference/commands/export-psgpoform/
    .LINK
        Import-PSGPOForm
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Name')]
    [OutputType([System.IO.FileInfo])]
    param(
        [Parameter(Mandatory, Position = 0)] [string]$Path,

        [Parameter(Mandatory, ParameterSetName = 'Name')] [SupportsWildcards()] [string[]]$Name,

        [Parameter(Mandatory, ParameterSetName = 'Directory')] [GPOToolsDirectory]$Directory,

        [switch]$Force
    )

    $target = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path)
    if ((Test-Path -LiteralPath $target) -and -not $Force) { throw "The file '$target' exists: -Force replaces it." }
    if ($Directory) {
        $bytes = $Directory.ReadFormFile()
        if ($null -eq $bytes) { throw "The domain $($Directory.DomainName) has no Forms.json: its forms are those of HMAD." }
    } else {
        $forms = @(Get-PSGPOForm -Name $Name -ErrorAction Stop)
        if (-not $forms.Count) { throw "HMAD has no form $($Name -join ', ')." }
        $bytes = [System.Text.UTF8Encoding]::new($false).GetBytes((ConvertTo-PSGPOFormJson -Form $forms))
    }
    if (-not $PSCmdlet.ShouldProcess($target, 'Write the forms')) { return }
    [System.IO.File]::WriteAllBytes($target, $bytes)
    Get-Item -LiteralPath $target
}
