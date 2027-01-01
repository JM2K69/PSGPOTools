#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The passwords HMAD generates (PSGPOPassword.ps1, New-PSGPOPassword): random passwords and
# passphrases, the word lists written for HMAD, the names of the account left out, the password
# policy of the domain and the PSO of an account (PSGPOTools.PasswordPolicy.tests.ps1 reads them).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    # Evaluated during discovery, here: the variables of BeforeDiscovery are not visible in InModuleScope.
    $WordLists = @(foreach ($Language in 'en-US', 'fr-FR') { @{ Language = $Language; Path = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Resources' 'Words' "$Language.txt" } })

    BeforeAll {
        $WordFolder = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Resources' 'Words'
        $Symbols = [regex]::Escape('!#%&*+-=?@_')
        # The configuration of the domain with the settings of the generator given.
        function Set-TestPasswordSetting {
            param([hashtable]$Password)
            $Settings = @{ Kind = 'Password'; Length = 16; Words = 6; Symbols = $true; ExcludeAmbiguous = $true }
            foreach ($Name in $Password.Keys) { $Settings[$Name] = $Password[$Name] }
            $script:TestPasswordSetting = $Settings
            Mock Get-PSGPOConfigurationData { @{ Password = $script:TestPasswordSetting } }
        }
    }

    Describe 'Password generator' {
        AfterEach { $null = Set-PSGPOLanguage -Language 'en-US' }

        It 'Generates passwords of random characters: 16, one of each class, none that looks alike, each another' {
            $Passwords = @(New-PSGPOPassword -Count 200)
            $Passwords.Count | Should -Be 200
            @($Passwords | Sort-Object -Unique -CaseSensitive).Count | Should -Be 200
            foreach ($Password in $Passwords) {
                $Password.Length | Should -Be 16
                $Password | Should -MatchExactly '[A-Z]'
                $Password | Should -MatchExactly '[a-z]'
                $Password | Should -Match '[0-9]'
                $Password | Should -Match "[$Symbols]"
                $Password | Should -MatchExactly "^[A-Za-z0-9$Symbols]+$"
                $Password | Should -Not -MatchExactly '[O0Il1]'
            }
        }

        It 'Draws every character it may give' {
            $Seen = @{}
            foreach ($Character in (-join @(New-PSGPOPassword -Count 1000)).ToCharArray()) { $Seen["$Character"] = 1 + [int]$Seen["$Character"] }
            $Allowed = (-join $script:PSGPOPasswordCharacters.Values).ToCharArray() | Where-Object { -not $script:PSGPOAmbiguousCharacters.Contains($_) }
            @($Allowed | Where-Object { -not $Seen.ContainsKey("$_") }) | Should -BeNullOrEmpty
            @($Seen.Values | Where-Object { $_ -lt 120 }) | Should -BeNullOrEmpty -Because 'each one about 235 times in 16000 characters'
            Get-PSGPORandomNumber -Maximum 1 | Should -Be 0
        }

        It 'Generates a password of letters and digits only, of the length asked' {
            foreach ($Password in @(New-PSGPOPassword -NoSymbol -Length 10 -Count 50)) {
                $Password | Should -MatchExactly '^[A-Za-z0-9]{10}$'
            }
            { New-PSGPORandomPassword -Length 3 } | Should -Throw '*3 characters cannot hold one of each of its 4 classes*'
        }

        It 'Follows the configuration of the domain: the kind, the length, the symbols, the characters that look alike' {
            Set-TestPasswordSetting @{ Length = 12; Symbols = $false; ExcludeAmbiguous = $false }
            $Passwords = @(New-PSGPOPassword -Count 500)
            @($Passwords | Where-Object { $_ -cnotmatch '^[A-Za-z0-9]{12}$' }) | Should -BeNullOrEmpty
            (-join $Passwords) | Should -MatchExactly '[O0Il1]' -Because 'the characters that look alike are drawn too'
            Set-TestPasswordSetting @{ Kind = 'Passphrase'; Words = 4 }
            New-PSGPOPassword | Should -MatchExactly '^([A-Z][a-z]{3,7}-){3}[A-Z][a-z]{3,7}[2-9]$'
        }

        It 'Generates a passphrase of words of the language of the interface: capitalized, separated by dashes, a digit at the end' {
            $English = [System.IO.File]::ReadAllLines((Join-Path $WordFolder 'en-US.txt'))
            $French = [System.IO.File]::ReadAllLines((Join-Path $WordFolder 'fr-FR.txt'))
            $Passphrase = New-PSGPOPassword -Kind Passphrase
            $Passphrase | Should -MatchExactly '^([A-Z][a-z]{3,7}-){5}[A-Z][a-z]{3,7}[2-9]$'
            foreach ($Word in ($Passphrase -replace '\d$' -split '-')) { $English | Should -Contain $Word.ToLowerInvariant() }
            $null = Set-PSGPOLanguage -Language 'fr-FR'
            foreach ($Word in ((New-PSGPOPassword -Kind Passphrase -WordCount 8) -replace '\d$' -split '-')) { $French | Should -Contain $Word.ToLowerInvariant() }
            foreach ($Word in ((New-PSGPOPassword -Kind Passphrase -Language en-US) -replace '\d$' -split '-')) { $English | Should -Contain $Word.ToLowerInvariant() }
            @(New-PSGPOPassword -Kind Passphrase -Count 50 | Sort-Object -Unique).Count | Should -Be 50
        }

        It 'Has at least the minimum length of the password policy of the domain, and refuses a shorter one' {
            $Directory = [GPOToolsDirectory]::new('hardenbox.labo')
            (Get-PSGPOPasswordPolicyStore -Directory $Directory).DomainPolicy.MinPasswordLength = 20
            (New-PSGPOPassword -Directory $Directory).Length | Should -Be 20
            (New-PSGPOPassword -Directory $Directory -Length 24).Length | Should -Be 24
            { New-PSGPOPassword -Directory $Directory -Length 12 } | Should -Throw "*password policy 'Default domain password policy' of hardenbox.labo asks 20 characters at least, not 12*"
            (Get-PSGPOPasswordPolicyStore -Directory $Directory).DomainPolicy.MinPasswordLength = 70
            (New-PSGPOPassword -Directory $Directory -Kind Passphrase -WordCount 3).Length | Should -BeGreaterOrEqual 70 -Because 'a word more while it is shorter'
            (New-PSGPOPassword).Length | Should -Be 16 -Because 'without a domain, the length of the configuration'
        }

        It 'Has at least the minimum length of the PSO of the account, and none of its names' {
            $Directory = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'PasswordPolicy.sample.json')
            (New-PSGPOPassword -Directory $Directory -Identity 'amartin').Length | Should -Be 20 -Because 'PSO - Tier 0 Admins, through its group'
            (New-PSGPOPassword -Directory $Directory -Identity 'HARDENBOX\svc-backup').Length | Should -Be 24 -Because 'PSO - Backup account, applied to it'
            (New-PSGPOPassword -Directory $Directory -Identity 'jdupont').Length | Should -Be 16 -Because 'the policy of the domain (7) is shorter than the configuration'
            { New-PSGPOPassword -Directory $Directory -Identity 'bdurand' -Length 12 } | Should -Throw "*password policy 'PSO - Tier 1 Admins' of hardenbox.labo asks 16 characters at least, not 12*"
            { New-PSGPOPassword -Identity 'amartin' } | Should -Throw '*give -Directory too*'
            { New-PSGPOPassword -Directory $Directory -Identity 'nobody' } | Should -Throw "*No user or group named 'nobody'*"
            $script:Names = $null
            Mock Get-PSGPOAccountNamePart { $script:Names = $AccountName; , [string[]]@() }
            $null = New-PSGPOPassword -Directory $Directory -Identity 'svc-sql' -AccountName 'SQL Server'
            $script:Names | Should -Be @('SQL Server', 'svc-sql', 'svc-sql') -Because 'the names given, then its account and its name'
        }

        It 'Holds no part of the names of the account' {
            $Parts = Get-PSGPOAccountNamePart -AccountName 'HARDENBOX\amartin', 'Alice Martin', 'a.martin@hardenbox.labo', 'Al'
            @($Parts | Sort-Object { $_ } -Culture 'en-US') | Should -Be @('a.martin', 'Alice', 'Alice Martin', 'amartin', 'Martin') -Because 'the account without its domain, each name and its parts of three characters or more'
            Test-PSGPOPasswordNamePart -Text 'xyMARTIN7!' -NamePart 'Martin' | Should -BeTrue
            Test-PSGPOPasswordNamePart -Text 'xyMart7!' -NamePart 'Martin' | Should -BeFalse
            $script:Draws = [System.Collections.Generic.Queue[string]]::new([string[]]@('Kp7#Martin2@xyzQ', 'Kp7#Wq2@xyzQrstU'))
            Mock New-PSGPORandomPassword { $script:Draws.Dequeue() }
            New-PSGPOPassword -AccountName 'Alice Martin' | Should -Be 'Kp7#Wq2@xyzQrstU' -Because 'drawn again'
            $script:Tries = 0
            Mock New-PSGPORandomPassword { $script:Tries++; 'Kp7#Martin2@xyzQ' }
            { New-PSGPOPassword -AccountName 'Alice Martin' } | Should -Throw '*No password without the names of the account*'
            $script:Tries | Should -Be 100
        }

        It 'Gives the password as a SecureString' {
            $Secure = New-PSGPOPassword -AsSecureString
            $Secure | Should -BeOfType ([securestring])
            $Secure.IsReadOnly() | Should -BeTrue
            (ConvertFrom-SecureString -SecureString $Secure -AsPlainText).Length | Should -Be 16
        }

        It 'Has a list of 2048 words for <Language>: common words of 4 to 8 letters without accents, each once, sorted' -ForEach $WordLists {
            $Words = [System.IO.File]::ReadAllLines($Path)
            $Words.Count | Should -Be 2048
            @($Words | Where-Object { $_ -cnotmatch '^[a-z]{4,8}$' }) | Should -BeNullOrEmpty
            @($Words | Sort-Object -Unique).Count | Should -Be 2048
            $Sorted = [string[]]$Words.Clone()
            [Array]::Sort($Sorted, [System.StringComparer]::Ordinal)
            $Words | Should -Be $Sorted
        }

        It 'Reads the list of English for another language, and refuses a list that is not the one of HMAD' {
            (Get-PSGPOWordList -Language 'de-DE').Count | Should -Be 2048
            (Get-PSGPOWordList -Language 'de-DE')[0] | Should -Be (Get-PSGPOWordList -Language 'en-US')[0]
            @(Compare-Object (Get-PSGPOWordList -Language 'en-US') (Get-PSGPOWordList -Language 'fr-FR') -IncludeEqual -ExcludeDifferent).Count | Should -BeLessThan 400 -Because 'the French words are French'
            Set-Content -LiteralPath (Join-Path $TestDrive 'en-US.txt') -Value @('apple', 'river')
            { Get-PSGPOWordList -Language 'fr-FR' -Folder $TestDrive } | Should -Throw '*word list en-US of the passphrases has 2 words: it is not the one of HMAD*'
        }
    }
}
