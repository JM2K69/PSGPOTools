function New-PSGPOPassword {
    <#
    .SYNOPSIS
        Generates a password or a passphrase.
    .DESCRIPTION
        Gives a password of random characters, or a passphrase of words, as the reset of a password
        and a new account of the console do. Every character and every word is drawn by the
        cryptographic random generator of .NET.

        - A password has at least one uppercase letter, one lowercase letter, one digit and one
          symbol (!#%&*+-=?@_; none with -NoSymbol), 16 characters by default.
        - A passphrase has words of the language of the interface (English or French), capitalized,
          separated by dashes, and a digit at the end: Lampe-Orbite-Tissu-Nuage-Cheval-Pomme7. Six
          words by default, each of a list of 2048 (11 bits a word).

        Both meet the complexity of a domain, and leave out the characters that look alike (0 and O,
        1, l and I). With -AccountName, the password holds no part of the names of the account, as
        the complexity of a domain asks. With -Directory, it has at least the minimum length of the
        password policy of the domain; with -Identity too, the minimum length of the fine-grained
        password policy (PSO) that applies to the account (Get-PSGPOResultantPasswordPolicy), and
        none of its names.

        The defaults come from the configuration of the domain (Password.Kind, Password.Length,
        Password.Words, Password.Symbols, Password.ExcludeAmbiguous).
    .PARAMETER Kind
        Password (random characters) or Passphrase (words). By default, Password.Kind of the
        configuration: Password.
    .PARAMETER Length
        Characters of a password. By default, Password.Length of the configuration (16), or the
        minimum length of the policy of the account or of the domain (-Directory) when it asks
        more.
    .PARAMETER WordCount
        Words of a passphrase. By default, Password.Words of the configuration (6).
    .PARAMETER NoSymbol
        A password of letters and digits only.
    .PARAMETER AccountName
        The names of the account the password is for (its account, its name, its display name):
        the password holds none of them, nor any part of three characters or more.
    .PARAMETER Language
        Language of the words of a passphrase: en-US or fr-FR. By default, the language of the
        interface.
    .PARAMETER Count
        Number of passwords to generate.
    .PARAMETER AsSecureString
        Gives the password as a SecureString, for a command that asks one.
    .PARAMETER Identity
        The user the password is for: account name (DOMAIN\name too), name or distinguished name.
        The password has at least the minimum length of the policy that applies to it (its PSO, else
        the password policy of the domain), and none of its names. Needs -Directory.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory): the password has at least the
        minimum length of its password policy.
    .EXAMPLE
        New-PSGPOPassword
    .EXAMPLE
        New-PSGPOPassword -Kind Passphrase -Language fr-FR
    .EXAMPLE
        # Ten passwords for new accounts, as the policy of the domain asks
        New-PSGPOPassword -Directory (Get-PSGPODirectory) -Count 10
    .EXAMPLE
        # As long as the PSO of the account asks
        New-PSGPOPassword -Directory $domain -Identity 'adm-t0-amartin'
    .EXAMPLE
        New-PSGPOPassword -AccountName 'amartin', 'Alice Martin' -AsSecureString
    .OUTPUTS
        System.String
        System.Security.SecureString
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgpopassword/
    .LINK
        Get-PSGPOResultantPasswordPolicy
    .LINK
        Get-PSGPOConfiguration
    #>
    [CmdletBinding()]
    [OutputType([string], [securestring])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'It generates a text and changes nothing.')]
    param(
        [ValidateSet('Password', 'Passphrase')]
        [string]$Kind,

        [ValidateRange(4, 256)]
        [int]$Length,

        [ValidateRange(3, 20)]
        [int]$WordCount,

        [switch]$NoSymbol,

        [string[]]$AccountName,

        [ValidateSet('en-US', 'fr-FR')]
        [string]$Language,

        [ValidateRange(1, 1000)]
        [int]$Count = 1,

        [switch]$AsSecureString,

        [string]$Identity,

        [GPOToolsDirectory]$Directory
    )

    if ($Identity -and -not $Directory) { throw 'The policy of an account (-Identity) is the one of a domain: give -Directory too.' }
    $minimum = 0
    $names = @($AccountName)
    if ($Directory) {
        Use-PSGPODomainConfiguration -Directory $Directory
        $store = Get-PSGPOPasswordPolicyStore -Directory $Directory
        $policy = $store.DomainPolicy
        if ($Identity) {
            $account = $store.ResolveAccount($Identity)
            $names += @($account.SamAccountName, $account.Name)
            $resultant = Resolve-PSGPOPasswordPolicy -Store $store -Account $account
            if ($resultant.Settings) { $policy = $resultant.Settings }
            else { Write-Warning "The password policy '$($resultant.AppliedPolicy)' of $Identity cannot be read: the length of the policy of the domain is used." }
        }
        $minimum = $policy.MinPasswordLength
    }
    $settings = (Get-PSGPOConfigurationData).Password
    if (-not $Kind) { $Kind = $settings.Kind }
    if ($PSBoundParameters.ContainsKey('Length')) {
        if ($Length -lt $minimum) { throw "The password policy '$($policy.Name)' of $($Directory.DomainName) asks $minimum characters at least, not $Length." }
    } else {
        $Length = [Math]::Max([int]$settings.Length, $minimum)
    }
    if (-not $WordCount) { $WordCount = [int]$settings.Words }
    $noSymbols = $NoSymbol -or -not $settings.Symbols
    $ambiguous = -not $settings.ExcludeAmbiguous
    $parts = Get-PSGPOAccountNamePart -AccountName $names
    $words = if ($Kind -eq 'Passphrase') { Get-PSGPOWordList -Language $(if ($Language) { $Language } else { $script:PSGPOLanguage }) }

    for ($n = 0; $n -lt $Count; $n++) {
        $password = $null
        # Drawn again while it holds a name of the account: rare, but the domain would refuse it.
        for ($try = 0; $try -lt 100 -and -not $password; $try++) {
            $drawn = if ($Kind -eq 'Passphrase') {
                $passphrase = New-PSGPOPassphrase -Word $words -WordCount $WordCount -AllowAmbiguous:$ambiguous
                # A word more while the policy of the domain asks longer.
                for ($more = $WordCount + 1; $passphrase.Length -lt $minimum; $more++) { $passphrase = New-PSGPOPassphrase -Word $words -WordCount $more -AllowAmbiguous:$ambiguous }
                $passphrase
            } else {
                New-PSGPORandomPassword -Length $Length -NoSymbol:$noSymbols -AllowAmbiguous:$ambiguous
            }
            if (-not (Test-PSGPOPasswordNamePart -Text $drawn -NamePart $parts)) { $password = $drawn }
        }
        if (-not $password) { throw "No password without the names of the account was found: give a longer password, or fewer names." }
        if ($AsSecureString) {
            $secure = [securestring]::new()
            foreach ($character in $password.ToCharArray()) { $secure.AppendChar($character) }
            $secure.MakeReadOnly()
            $secure
        } else {
            $password
        }
    }
}
