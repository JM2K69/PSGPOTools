#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The status bar of the consoles (Get-PSGPOStatusBarItem, Get-PSGPOVersionStatusItem): this
# computer, its addresses, its domain, the domain controller and the account the directory was
# read with, and the version of HGPM with its dot. The items are classes of the module: no
# Avalonia here.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SambaDc = [GPOToolsPlatform]@{
            ComputerName = 'dc'; OperatingSystem = 'Linux'; OperatingSystemDescription = 'Debian GNU/Linux 13 (trixie)'
            IPAddresses = @('10.0.0.51', '2001:db8::51'); DomainName = 'hardenbox.labo'; IsDomainController = $true; DomainControllerType = 'Samba'
        }
        $Workstation = [GPOToolsPlatform]@{ ComputerName = 'pc'; OperatingSystem = 'Windows'; OperatingSystemDescription = 'Microsoft Windows 10.0.26300' }
        function New-TestLdapDirectory {
            $Directory = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Samba AD')
            $Directory.ContainersRead = $true
            $Directory.Account = 'HARDENBOX\Administrator'
            # Read without its GPOs, as the consoles of the objects read it.
            $Directory.IsGpoSkipped = $true
            $Directory
        }
    }

    Describe 'Status bar' {
        AfterEach { $null = Set-PSGPOLanguage -Language 'en-US' }

        It 'Shows a Samba domain controller reading its own domain, and the account' {
            $Items = @(Get-PSGPOStatusBarItem -Platform $SambaDc -Directory (New-TestLdapDirectory))
            @($Items.Text) | Should -Be @(
                'dc - Debian GNU/Linux 13 (trixie) (Samba domain controller)'
                'IP 10.0.0.51, 2001:db8::51'
                'Domain hardenbox.labo'
                'DC dc.hardenbox.labo (Samba AD)'
                'Connected as HARDENBOX\Administrator')
            $Items[0].ToolTip | Should -Be 'This computer: dc (Linux, Samba domain controller of hardenbox.labo)'
            $Items[3].ToolTip | Should -Be 'Directory read over LDAP from dc.hardenbox.labo (Samba AD)'
            $Items[4].ToolTip | Should -Be 'The directory is read as HARDENBOX\Administrator, an administrator of the domain.'
            $Items | ForEach-Object { $_.IconData | Should -Match '^F1 M' }
            @($Items | Where-Object HasBadge) | Should -BeNullOrEmpty -Because 'only the version has a dot'
        }

        It 'Says what the account can change: <Case>' -ForEach @(
            @{ Case = 'an administrator of the domain'; ReadOnly = $false; Administrator = $true; Text = 'Connected as HARDENBOX\Administrator'; Tip = '*, an administrator of the domain.' }
            @{ Case = 'a delegated account'; ReadOnly = $false; Administrator = $false; Text = 'Connected as HARDENBOX\Administrator'; Tip = '*: it changes what its rights in the domain allow.' }
            @{ Case = 'a directory read only'; ReadOnly = $true; Administrator = $true; Text = 'Connected as HARDENBOX\Administrator (read only)'; Tip = '*: nothing can be changed.' }
        ) {
            $Directory = New-TestLdapDirectory
            $Directory.IsReadOnly = $ReadOnly
            $Directory.IsDomainAdministrator = $Administrator
            $Item = @(Get-PSGPOStatusBarItem -Platform $SambaDc -Directory $Directory)[4]
            $Item.Text | Should -Be $Text
            $Item.ToolTip | Should -BeLike $Tip
        }

        It 'Shows <Case>' -ForEach @(
            @{ Case = 'the demonstration directory'; Demo = $true; Error = $null; Expected = 'No domain controller: demonstration directory' }
            @{ Case = 'an offline directory'; Demo = $false; Error = $null; Expected = 'No domain controller: corp.contoso.com offline' }
            @{ Case = 'a domain that could not be read'; Demo = $null; Error = 'LDAP connection failed'; Expected = 'Domain controller not reached' }
            @{ Case = 'no directory'; Demo = $null; Error = $null; Expected = 'No directory read' }
        ) {
            $Directory = if ($null -ne $Demo) { Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json') }
            if ($Demo) { $Directory.IsDemonstration = $true }
            $Items = @(Get-PSGPOStatusBarItem -Platform $Workstation -Directory $Directory -DirectoryError $Error)
            $Items.Count | Should -Be 4 -Because 'no account without a domain controller'
            $Items[3].Text | Should -Be $Expected
            if ($Error) { $Items[3].ToolTip | Should -Be $Error }
        }

        It 'Shows a computer outside a domain without network address' {
            $Items = @(Get-PSGPOStatusBarItem -Platform $Workstation)
            @($Items.Text) | Should -Be @('pc - Microsoft Windows 10.0.26300', 'No network address', 'Not in a domain', 'No directory read')
        }

        It 'Speaks French' {
            $null = Set-PSGPOLanguage -Language 'fr-FR'
            $Items = @(Get-PSGPOStatusBarItem -Platform $SambaDc -Directory (New-TestLdapDirectory))
            $Items[0].Text | Should -Be ('dc - Debian GNU/Linux 13 (trixie) (contr' + [char]0xF4 + 'leur de domaine Samba)')
            $Items[2].Text | Should -Be 'Domaine hardenbox.labo'
            $Items[4].Text | Should -Be ('Connect' + [char]0xE9 + ' en tant que HARDENBOX\Administrator')
        }
    }

    Describe 'Version of HGPM in the status bar' {
        BeforeEach {
            $script:Latest = [semver]'0.1.6-alpha'
            Mock Get-PSGPOModuleVersion { [pscustomobject]@{ Version = [semver]'0.1.5-alpha'; Path = 'C:\Users\me\Documents\PowerShell\Modules\HGPM\0.1.5' } }
            Mock Get-PSGPOEditionVersion { '0.1.5-alpha' }
            Mock Get-PSGPOPackageAddOn { }
            Mock Get-PSGPOLatestGalleryVersion { $script:Latest }
            Mock Get-InstalledPSResource { [pscustomobject]@{ Name = 'HGPM'; InstalledLocation = 'C:\Users\me\Documents\PowerShell\Modules' } }
            Mock Test-PSGPOUpdateCheckSkipped { $false }
        }

        It 'Shows a newer version with an orange dot, its command in the tooltip' {
            $Item = Get-PSGPOVersionStatusItem
            $Item | Should -BeOfType [AvaloniaStatusItem]
            $Item.Text | Should -Be 'HGPM 0.1.5-alpha: 0.1.6-alpha available'
            $Item.ToolTip | Should -BeLike '*Update-PSResource -Name HGPM -Prerelease*'
            $Item.HasBadge | Should -BeTrue
            $Item.BadgeBrush | Should -Be '#CA5010'
        }

        It 'Shows the latest version with a green dot, and grey when the Gallery is not read' {
            $script:Latest = [semver]'0.1.5-alpha'
            $Item = Get-PSGPOVersionStatusItem
            $Item.Text | Should -Be 'HGPM 0.1.5-alpha'
            $Item.BadgeBrush | Should -Be '#107C10'
            $script:Latest = $null
            (Get-PSGPOVersionStatusItem).BadgeBrush | Should -Be '#8A8886'
            Mock Test-PSGPOUpdateCheckSkipped { $true }
            $script:Latest = [semver]'0.1.6-alpha'
            (Get-PSGPOVersionStatusItem).BadgeBrush | Should -Be '#8A8886'
            Should -Invoke Get-PSGPOLatestGalleryVersion -Times 2 -Exactly -Because 'the Gallery is not read when the check is off'
        }
    }
}
