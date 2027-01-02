function Test-PSGPOForm {
    <#
    .SYNOPSIS
        Says whether a Forms.json can be used, form by form.
    .DESCRIPTION
        Reads a Forms.json as HMAD does and gives one object by form of the file: its name, whether it is
        valid, and its first problem. A file that cannot be read at all gives one object, without a name.

        -Directory checks the attributes added to the forms with the schema of its forest too.

        The commands of the file are read, never run: Start-HMAD -FormPath tries them in the
        windows.
    .PARAMETER Path
        The file.
    .PARAMETER Directory
        Directory of the domain (Get-PSGPODirectory) whose schema has the attributes.
    .EXAMPLE
        Test-PSGPOForm -Path ./Forms.json
    .EXAMPLE
        Test-PSGPOForm -Path ./Forms.json -Directory (Get-PSGPODirectory) | Where-Object IsValid -EQ $false
    .LINK
        https://jm2k69.github.io/HMAD/en/reference/commands/test-psgpoform/
    .LINK
        Import-PSGPOForm
    #>
    [CmdletBinding()]
    [OutputType('PSGPOTools.FormTest')]
    param(
        [Parameter(Mandatory, Position = 0)] [string]$Path,

        [GPOToolsDirectory]$Directory
    )

    $file = Get-PSGPOFormFile -Path $Path
    Test-PSGPOFormByte -Bytes ([System.IO.File]::ReadAllBytes($file)) -Directory $Directory
}
