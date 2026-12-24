<#
    The passwords HGPM gives (New-PSGPOPassword, the reset of a password, a new account): a
    password of random characters, or a passphrase of words; every character and every word drawn
    by the cryptographic random generator of .NET, never Get-Random. A password has at least one
    uppercase letter, one lowercase letter, one digit and one symbol; a passphrase its words
    capitalized, separated by dashes, and a digit: both meet the complexity of a domain. Neither
    holds a part of the name of the account (the complexity of a domain refuses it), and both have
    at least the minimum length of the password policy of the domain.

    The words of a passphrase are those of Resources/Words/<language>.txt, written for HGPM: 2048
    common words a line, 4 to 8 letters without accents (11 bits each).
#>

# The characters of a password, by class; the symbols are those any keyboard types and no shell
# reads as a variable or a quote.
$script:PSGPOPasswordCharacters = [ordered]@{
    Upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
    Lower = 'abcdefghijklmnopqrstuvwxyz'
    Digit = '0123456789'
    Symbol = '!#%&*+-=?@_'
}
# The characters that look alike, left out by default: 0 and O, 1, l and I.
$script:PSGPOAmbiguousCharacters = 'O0Il1'

# The word lists read, by language.
$script:PSGPOWordLists = @{}

# A number from 0 to $Maximum - 1, of the cryptographic random generator.
function Get-PSGPORandomNumber {
    [CmdletBinding()]
    [OutputType([int])]
    param([Parameter(Mandatory)] [ValidateRange(1, [int]::MaxValue)] [int]$Maximum)

    [System.Security.Cryptography.RandomNumberGenerator]::GetInt32($Maximum)
}

# A password of $Length random characters: one of each class first, the others of every class, then
# shuffled.
function New-PSGPORandomPassword {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [int]$Length,
        [switch]$NoSymbol,
        [switch]$AllowAmbiguous
    )

    $classes = @(foreach ($name in $script:PSGPOPasswordCharacters.Keys) {
            if ($NoSymbol -and $name -eq 'Symbol') { continue }
            $characters = $script:PSGPOPasswordCharacters[$name]
            if (-not $AllowAmbiguous) { $characters = -join @($characters.ToCharArray() | Where-Object { -not $script:PSGPOAmbiguousCharacters.Contains($_) }) }
            $characters
        })
    if ($Length -lt $classes.Count) { throw "A password of $Length characters cannot hold one of each of its $($classes.Count) classes of characters." }
    $all = -join $classes
    $password = [char[]]::new($Length)
    for ($i = 0; $i -lt $Length; $i++) {
        $from = if ($i -lt $classes.Count) { $classes[$i] } else { $all }
        $password[$i] = $from[(Get-PSGPORandomNumber -Maximum $from.Length)]
    }
    # Fisher-Yates: the first characters are not always of the same class.
    for ($i = $Length - 1; $i -gt 0; $i--) {
        $j = Get-PSGPORandomNumber -Maximum ($i + 1)
        $kept = $password[$i]; $password[$i] = $password[$j]; $password[$j] = $kept
    }
    -join $password
}

# The words of the passphrases of a language (en-US, fr-FR; English for another one), read once.
# $Folder: the lists of the module (another one for the tests).
function Get-PSGPOWordList {
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [string]$Language = $script:PSGPOLanguage,
        [string]$Folder = (Join-Path $PSScriptRoot 'Resources' 'Words')
    )

    $file = if ($Language -and (Test-Path -LiteralPath (Join-Path $Folder "$Language.txt"))) { $Language } else { 'en-US' }
    $path = Join-Path $Folder "$file.txt"
    if (-not $script:PSGPOWordLists.ContainsKey($path)) {
        $words = @([System.IO.File]::ReadAllLines($path) | Where-Object { $_ -match '^[a-z]+$' })
        if ($words.Count -lt 1024) { throw "The word list $file of the passphrases has $($words.Count) words: it is not the one of HGPM." }
        $script:PSGPOWordLists[$path] = [string[]]$words
    }
    # A comma: the array is given as one.
    , $script:PSGPOWordLists[$path]
}

# A passphrase of $WordCount words drawn from $Word, each capitalized, separated by dashes, a
# random digit at the end: Lampe-Orbite-Tissu-Nuage-Cheval-Pomme7.
function New-PSGPOPassphrase {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [string[]]$Word,
        [Parameter(Mandatory)] [int]$WordCount,
        [switch]$AllowAmbiguous
    )

    $words = for ($i = 0; $i -lt $WordCount; $i++) {
        $drawn = $Word[(Get-PSGPORandomNumber -Maximum $Word.Count)]
        $drawn.Substring(0, 1).ToUpperInvariant() + $drawn.Substring(1)
    }
    $digits = if ($AllowAmbiguous) { '0123456789' } else { '23456789' }
    ($words -join '-') + $digits[(Get-PSGPORandomNumber -Maximum $digits.Length)]
}

# The parts of the names of an account a password must not hold, as the complexity of a domain
# checks them: each name, and each part of three characters or more between , . - _ # and spaces.
function Get-PSGPOAccountNamePart {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([AllowEmptyCollection()] [string[]]$AccountName = @())

    $parts = foreach ($name in @($AccountName | Where-Object { $_ })) {
        # The account without its domain: CORP\amartin, amartin@corp.contoso.com
        $name = ($name -split '\\')[-1] -replace '@.*$', ''
        $name
        $name -split '[,.\-_#\s]+'
    }
    , [string[]]@($parts | Where-Object { $_.Length -ge 3 } | Sort-Object -Unique)
}

# A password drawn ($Text) holds a part of the names of an account (case insensitive).
function Test-PSGPOPasswordNamePart {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] [string]$Text,
        [AllowEmptyCollection()] [string[]]$NamePart = @()
    )

    foreach ($part in $NamePart) {
        if ($Text.IndexOf($part, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) { return $true }
    }
    $false
}
