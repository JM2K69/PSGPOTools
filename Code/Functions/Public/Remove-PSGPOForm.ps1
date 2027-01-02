function Remove-PSGPOForm {
    <#
    .SYNOPSIS
        Removes the Forms.json of the domain: its forms are those of HMAD again.
    .DESCRIPTION
        Deletes SYSVOL\<domain>\PSGPOTools\Forms.json on the domain controller of -Directory. The change is in the
        audit log (SaveForms). Export-PSGPOForm -Directory saves the file first.
    .PARAMETER Directory
        Directory of the domain (Get-PSGPODirectory).
    .EXAMPLE
        Remove-PSGPOForm -Directory (Get-PSGPODirectory)
    .LINK
        https://jm2k69.github.io/HMAD/en/reference/commands/remove-psgpoform/
    .LINK
        Import-PSGPOForm
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param([Parameter(Mandatory, Position = 0)] [GPOToolsDirectory]$Directory)

    if ($null -eq $Directory.ReadFormFile()) { Write-Verbose "The domain $($Directory.DomainName) has no Forms.json."; return }
    if (-not $PSCmdlet.ShouldProcess($Directory.GetFormPath(), 'Remove the forms of the domain')) { return }
    $Directory.WriteFormFile($null)
    Clear-PSGPOFormState
}
