function Import-PSGPOForm {
    <#
    .SYNOPSIS
        Gives a Forms.json to the domain: every HMAD of the domain uses its forms.
    .DESCRIPTION
        Checks the file (Test-PSGPOForm, with the schema of the forest), then writes it in
        SYSVOL\<domain>\PSGPOTools\Forms.json on the domain controller of -Directory, instead of the one the
        domain had. Nothing is written when one form of the file is not valid. The change is in the
        audit log (SaveForms).

        Only an administrator of the domain can write there. The commands of the file then run in the
        session of every administrator who opens a form, with their account: import only a file you
        have read, as you would a logon script.

        A console that is open uses the new forms after F5 or once it is opened again. Samba does not
        replicate SYSVOL by itself: the other domain controllers have the file when your replication
        of SYSVOL has copied it.
    .PARAMETER Path
        The file.
    .PARAMETER Directory
        Directory of the domain (Get-PSGPODirectory).
    .EXAMPLE
        Import-PSGPOForm -Path ./Forms.json -Directory (Get-PSGPODirectory)
    .LINK
        https://jm2k69.github.io/HMAD/en/reference/commands/import-psgpoform/
    .LINK
        Export-PSGPOForm
    .LINK
        Remove-PSGPOForm
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory, Position = 0)] [string]$Path,

        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory
    )

    $file = Get-PSGPOFormFile -Path $Path
    $bytes = [System.IO.File]::ReadAllBytes($file)
    $wrong = @(Test-PSGPOFormByte -Bytes $bytes -Directory $Directory | Where-Object { -not $_.IsValid })
    if ($wrong.Count) { throw "Nothing is written, '$file' is not valid: $(@($wrong | ForEach-Object { if ($_.Name) { "$($_.Name): $($_.Problem)" } else { $_.Problem } }) -join ' ')" }
    if (-not $PSCmdlet.ShouldProcess($Directory.GetFormPath(), 'Write the forms of the domain, whose commands run in the session of each administrator')) { return }
    $Directory.WriteFormFile($bytes)
    Clear-PSGPOFormState
}
