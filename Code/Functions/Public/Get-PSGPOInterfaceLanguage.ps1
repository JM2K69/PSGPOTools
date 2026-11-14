function Get-PSGPOInterfaceLanguage {
    <#
    .SYNOPSIS
        Gives the language of the interface of the consoles: en-US, or that of a translation of HGPM (fr-FR).
    .DESCRIPTION
        A console shows its texts in the language it was given (-Language), by default the
        language of the session, when HGPM has a translation for it, in English otherwise. An
        add-on gives its texts in that language: the lines of ApprovalNote, the message of the
        error of BeforeChange or BeforeApproval, which the console shows.

        Outside a console, the commands, their messages and their errors stay in English, as those
        of PowerShell: en-US, unless a console of this process set another language.

        -ListAvailable gives the languages HGPM has: en-US, and one per translation.
    .PARAMETER ListAvailable
        Gives the languages HGPM has, instead of the one in use.
    .EXAMPLE
        Get-PSGPOInterfaceLanguage
    .EXAMPLE
        # In a hook of an add-on: its text in the language of the console.
        $Texts = @{ 'en-US' = 'The GPO is linked nowhere.'; 'fr-FR' = 'La GPO n''est liee nulle part.' }
        $Text = $Texts[(Get-PSGPOInterfaceLanguage)]
        if (-not $Text) { $Text = $Texts['en-US'] }
    .EXAMPLE
        Get-PSGPOInterfaceLanguage -ListAvailable
    .OUTPUTS
        System.String
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpointerfacelanguage/
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param([switch]$ListAvailable)

    if ($ListAvailable) { return Get-PSGPOLanguage }
    $script:PSGPOLanguage
}
