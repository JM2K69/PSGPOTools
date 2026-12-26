#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The commands named as those of the GroupPolicy module of Microsoft, for the registry values of a
# GPO: Get-, Set- and Remove-GPRegistryValue (Registry.pol), Get-, Set- and Remove-GPPrefRegistryValue
# (the Registry preferences). On the sample directory changed in memory.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'Directory.sample.json'
        # A command that must fail without stopping: its errors.
        function Get-CommandError {
            param([scriptblock]$Script)
            # A test stops at its errors: the commands obey the preference of what calls them.
            $ErrorActionPreference = 'Continue'
            @(& $Script 2>&1 | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] })
        }
        # The Registry.pol of a GPO, one text per entry.
        function Get-PolText {
            param([string]$Name = $Kiosks, [string]$Scope = 'Machine')
            @([GPOToolsRegistryPol]::Parse($script:TestDirectory.ReadPolicyFile($script:TestDirectory.FindGpo($Name), $Scope)).Entries | ForEach-Object { "$($_.Key -replace '^Software\\Policies\\Contoso', '~'):$($_.ValueName)=$($_.Type):$(@($_.GetValue()) -join '|')" })
        }
        # The Registry preferences of a GPO, its <Registry> elements.
        function Get-PrefElement {
            param([string]$Name = $Kiosks, [string]$Scope = 'Machine')
            $Bytes = $script:TestDirectory.ReadPreferenceFile($script:TestDirectory.FindGpo($Name), $Scope, 'Registry\Registry.xml')
            if ($Bytes) { @([GPOToolsPreferenceFile]::Parse($Bytes).Document.SelectNodes('//Registry')) }
        }
        function Set-PrefXml {
            param([string]$Xml, [string]$Name = $Kiosks)
            $Extension = Get-PSGPOPreferenceExtension -Id Registry
            $script:TestDirectory.WritePreferenceFile($script:TestDirectory.FindGpo($Name), 'Machine', $Extension.Path, [System.Text.Encoding]::UTF8.GetBytes($Xml), $Extension.Cse, $Extension.Tool)
        }
        $Kiosks = 'C - Kiosks - Assigned Access'
        $Edge = 'TEST - Edge Policies'
        $Policies = 'HKLM\Software\Policies\Contoso'
        $Settings = 'HKLM\Software\Contoso'
        # As GPMC writes it: an item, a disabled collection with one, the default value of a key.
        $GpmcXml = '<?xml version="1.0" encoding="utf-8"?><RegistrySettings clsid="{A3CCFC41-DFDB-43a5-8D26-0FE8B954DA51}">' +
            '<Registry clsid="{9CD4B2F4-923D-47f5-A062-E897DD1DAD50}" name="Mode" status="Mode" image="12" changed="2026-04-20 14:12:33" uid="{D5F1A6A4-2A9C-4D3F-9C3C-6A1E2B3C4D5E}" bypassErrors="1"><Properties action="U" displayDecimal="1" default="0" hive="HKEY_LOCAL_MACHINE" key="SOFTWARE\Contoso" name="Mode" type="REG_DWORD" value="0000001F"/><Filters><FilterGroup bool="AND" not="0" name="CONTOSO\Servers" sid="S-1-5-21-1-2-3-1104"/></Filters></Registry>' +
            '<Collection clsid="{53B533F5-224C-47e3-B01B-CA3B3F3FF4BF}" name="Proxy" disabled="1"><Registry clsid="{9CD4B2F4-923D-47f5-A062-E897DD1DAD50}" name="Server" status="Server" image="7" uid="{0A1B2C3D-4E5F-4061-8273-9485A6B7C8D9}"><Properties action="R" hive="HKEY_LOCAL_MACHINE" key="SOFTWARE\Contoso\Proxy" name="Server" type="REG_SZ" value="proxy:8080"/></Registry></Collection>' +
            '<Registry clsid="{9CD4B2F4-923D-47f5-A062-E897DD1DAD50}" name="(Default)" status="(Default)" image="7" uid="{1A1B2C3D-4E5F-4061-8273-9485A6B7C8D9}"><Properties action="C" displayDecimal="0" default="1" hive="HKEY_LOCAL_MACHINE" key="SOFTWARE\Contoso" name="" type="REG_SZ" value="first"/></Registry></RegistrySettings>'
    }

    Describe 'The registry values of a GPO, on a directory in memory' {
        BeforeEach {
            $script:TestDirectory = Import-PSGPODirectory -Path $SamplePath
            $script:TestDirectory.IsReadOnly = $false
            $Directory = $script:TestDirectory
            Mock Get-PSGPOGpoDirectory { $script:TestDirectory }
        }

        Describe 'The key, the names and the data' {
            It 'Reads the key <Key>' -ForEach @(
                @{ Key = 'HKLM\Software\A'; Hive = 'LocalMachine'; Path = 'Software\A' }
                @{ Key = 'hkey_local_machine\Software\A\'; Hive = 'LocalMachine'; Path = 'Software\A' }
                @{ Key = 'HKCU:\Software\\A'; Hive = 'CurrentUser'; Path = 'Software\A' }
                @{ Key = 'Registry::HKEY_CURRENT_USER\Software\A'; Hive = 'CurrentUser'; Path = 'Software\A' }
                @{ Key = 'HKU\.DEFAULT\Software'; Hive = 'Users'; Path = '.DEFAULT\Software' }
            ) {
                $Read = ConvertTo-PSGPORegistryKey -Key $Key
                $Read.Hive | Should -Be $Hive
                $Read.KeyPath | Should -Be $Path
            }

            It 'Refuses the key <Key> of a policy' -ForEach @(@{ Key = 'HKCR\.txt' }, @{ Key = 'Software\A' }, @{ Key = 'HKLM\' }) {
                { ConvertTo-PSGPORegistryKey -Key $Key -PolicyOnly } | Should -Throw
            }

            It 'Takes <Value> as a <Type>: <Expected>' -ForEach @(
                @{ Value = 1; Type = 'DWord'; Expected = 1 }
                @{ Value = '10'; Type = 'DWord'; Expected = 10 }
                @{ Value = '0x1F'; Type = 'DWord'; Expected = 31 }
                @{ Value = -1; Type = 'DWord'; Expected = 4294967295 }
                @{ Value = 4294967295; Type = 'DWord'; Expected = 4294967295 }
                @{ Value = $true; Type = 'DWord'; Expected = 1 }
                @{ Value = -1; Type = 'QWord'; Expected = [uint64]::MaxValue }
                @{ Value = '0xFFFFFFFFFFFFFFFF'; Type = 'QWord'; Expected = [uint64]::MaxValue }
                @{ Value = 5; Type = 'String'; Expected = '5' }
            ) {
                ConvertTo-PSGPORegistryData -Value $Value -Type $Type | Should -Be $Expected
            }

            It 'Takes bytes for a Binary, or their hexadecimal digits' {
                foreach ($Given in [byte[]](1, 255), @(1, 255), '01,FF') {
                    $Data = ConvertTo-PSGPORegistryData -Value $Given -Type Binary
                    , $Data | Should -BeOfType [byte[]]
                    "$Data" | Should -Be '1 255'
                }
            }

            It 'Refuses <Value> as a <Type>' -ForEach @(
                @{ Value = 'x'; Type = 'DWord' }, @{ Value = 4294967296; Type = 'DWord' }, @{ Value = -2147483649; Type = 'DWord' }, @{ Value = @(1, 2); Type = 'DWord' }
                @{ Value = $null; Type = 'DWord' }, @{ Value = 256; Type = 'Binary' }, @{ Value = 'zz'; Type = 'Binary' }, @{ Value = 'a'; Type = 'Unknown' }
            ) {
                { ConvertTo-PSGPORegistryData -Value $Value -Type $Type } | Should -Throw
            }
        }

        Describe 'Set-GPRegistryValue' {
            It 'Sets a value, gives the GPO back, and its version and its extension follow' {
                $Before = $Directory.FindGpo($Kiosks).GetComputerVersion()
                $Gpo = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Kiosk" -ValueName Clock -Type DWord -Value 1
                $Gpo.DisplayName | Should -Be $Kiosks
                $Gpo.Computer.DSVersion | Should -Be ($Before + 1)
                Get-PolText | Should -Be @('~\Kiosk:Clock=DWord:1')
                $Directory.FindGpo($Kiosks).MachineExtensionNames | Should -BeLike '*35378EAC-683F-11D2-A89A-00C04FBBCFA2*'
                Get-PolText -Scope User | Should -BeNullOrEmpty
            }

            It 'Writes HKCU in the user configuration' {
                $null = Get-GPO -Name $Kiosks | Set-GPRegistryValue -Key 'HKCU\Software\Policies\Contoso' -ValueName A -Type String -Value x
                Get-PolText -Scope User | Should -Be @('~:A=String:x')
                Get-PolText | Should -BeNullOrEmpty
            }

            It 'Writes the type <Type>' -ForEach @(
                @{ Type = 'String'; Value = 'text'; Text = 'String:text' }
                @{ Type = 'ExpandString'; Value = '%TEMP%'; Text = 'ExpandString:%TEMP%' }
                @{ Type = 'MultiString'; Value = 'a', 'b'; Text = 'MultiString:a|b' }
                @{ Type = 'MultiString'; Value = 'alone'; Text = 'MultiString:alone' }
                @{ Type = 'DWord'; Value = -1; Text = 'DWord:4294967295' }
                @{ Type = 'QWord'; Value = 5000000000; Text = 'QWord:5000000000' }
                @{ Type = 'Binary'; Value = [byte[]](1, 2, 255); Text = 'Binary:1|2|255' }
                @{ Type = 'String'; Value = ''; Text = 'String:' }
            ) {
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName V -Type $Type -Value $Value
                Get-PolText | Should -Be @("~:V=$Text")
            }

            It 'Changes a value in its place, whatever the case of its key and its name' {
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName A, B -Type String -Value 1, 2
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies.ToUpper() -ValueName a -Type DWord -Value 3
                @(Get-PolText) | Should -HaveCount 2
                (Get-PolText)[0] | Should -Match ':a=DWord:3$'
                (Get-PolText)[1] | Should -Be '~:B=String:2'
            }

            It 'Sets the default value of the key with <Name>' -ForEach @(@{ Name = '' }, @{ Name = '(default)' }) {
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName $Name -Type String -Value x
                Get-PolText | Should -Be @('~:=String:x')
            }

            It 'Sets a list named by a prefix: the clients delete the other values first' {
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Sites" -ValuePrefix Site -Type String -Value a, b, c
                Get-PolText | Should -Be @('~\Sites:**delvals.=String: ', '~\Sites:Site1=String:a', '~\Sites:Site2=String:b', '~\Sites:Site3=String:c')
                # A shorter list replaces it.
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Sites" -ValuePrefix Site -Type String -Value z
                Get-PolText | Should -Be @('~\Sites:**delvals.=String: ', '~\Sites:Site1=String:z')
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Sites" -ValuePrefix Site -Type String -Value z, y -Additive
                Get-PolText | Should -Be @('~\Sites:Site1=String:z', '~\Sites:Site2=String:y')
            }

            It 'Sets a list named by its own values, or by their number' {
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Sites" -Type String -Value a, b -Additive
                Get-PolText | Should -Be @('~\Sites:a=String:a', '~\Sites:b=String:b')
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Numbers" -ValuePrefix '' -Type String -Value a, b -Additive
                @(Get-PolText)[2..3] | Should -Be @('~\Numbers:1=String:a', '~\Numbers:2=String:b')
            }

            It 'Keeps the values of the key that are not of the list' {
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName Enabled -Type DWord -Value 1
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValuePrefix P -Type String -Value a
                Get-PolText | Should -Be @('~:**delvals.=String: ', '~:Enabled=DWord:1', '~:P1=String:a')
            }

            It 'Makes the clients delete values, or all those of a key' {
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName A, B -Type String -Value 1, 2
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Sub" -ValueName C -Type String -Value 3
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName A -Disable
                Get-PolText | Should -Be @('~:**del.A=String: ', '~:B=String:2', '~\Sub:C=String:3')
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -Disable
                @(Get-PolText | Sort-Object) | Should -Be @(@('~:**delvals.=String: ', '~\Sub:C=String:3') | Sort-Object)
                # Set again, it is not deleted anymore.
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName A -Type String -Value 1
                Get-PolText | Should -Contain '~:A=String:1'
            }

            It 'Copies the settings of a key to another GPO, set and deleted' {
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValuePrefix P -Type String -Value a, b
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName Mode -Type DWord -Value 7
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName Old -Disable
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Sub" -ValueName C -Type String -Value 3
                # The subkey is not a setting: an error, the others are copied.
                $Problem = Get-CommandError { Get-GPRegistryValue -Name $Kiosks -Key $Policies | Set-GPRegistryValue -Name $Edge }
                $Problem.Count | Should -Be 1
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryValueNotValid*'
                Get-PolText -Name $Edge | Should -Be @(Get-PolText | Where-Object { $_ -notlike '*Sub:*' })
            }

            It 'Refuses <Why>, and writes nothing' -ForEach @(
                @{ Why = 'a value without a type'; With = @{ ValueName = 'A'; Value = 1 } }
                @{ Why = 'a type without a value'; With = @{ ValueName = 'A'; Type = 'DWord' } }
                @{ Why = 'a key alone'; With = @{} }
                @{ Why = 'a number without a name'; With = @{ Type = 'DWord'; Value = 1 } }
                @{ Why = 'as many names as values'; With = @{ ValueName = 'A', 'B'; Type = 'String'; Value = 'a' } }
                @{ Why = 'several numbers'; With = @{ ValueName = 'A', 'B'; Type = 'DWord'; Value = 1, 2 } }
                @{ Why = 'a name and a prefix'; With = @{ ValueName = 'A'; ValuePrefix = 'P'; Type = 'String'; Value = 'a' } }
                @{ Why = '-Disable with a name that is $null'; With = @{ ValueName = $null; Disable = $true } }
                @{ Why = '-Disable with a value'; With = @{ ValueName = 'A'; Type = 'String'; Value = 'a'; Disable = $true } }
                @{ Why = '-Disable with -Additive'; With = @{ Additive = $true; Disable = $true } }
                @{ Why = 'a value of another type'; With = @{ ValueName = 'A'; Type = 'DWord'; Value = 'x' } }
                @{ Why = 'the type Unknown'; With = @{ ValueName = 'A'; Type = 'Unknown'; Value = 'x' } }
                @{ Why = 'another hive'; With = @{ Key = 'HKCR\.txt'; ValueName = 'A'; Type = 'String'; Value = 'x' } }
            ) {
                $All = @{ Name = $Kiosks; Key = $Policies }
                foreach ($One in $With.Keys) { $All[$One] = $With[$One] }
                $Problem = Get-CommandError { Set-GPRegistryValue @All }
                $Problem.Count | Should -Be 1
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryValueNotValid*'
                Get-PolText | Should -BeNullOrEmpty
            }

            It 'Writes nothing with -WhatIf, nor in a GPO that does not exist' {
                Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName A -Type DWord -Value 1 -WhatIf | Should -BeNullOrEmpty
                Get-PolText | Should -BeNullOrEmpty
                (Get-CommandError { Set-GPRegistryValue -Name 'Nope' -Key $Policies -ValueName A -Type DWord -Value 1 })[0].FullyQualifiedErrorId | Should -BeLike 'GpoWithNameNotFound*'
            }
        }

        Describe 'Get-GPRegistryValue' {
            BeforeEach {
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName Mode -Type DWord -Value -2
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName Old -Disable
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Sub\Deep" -ValueName C -Type MultiString -Value a, b
            }

            It 'Gives a value with the properties of Microsoft' {
                $Value = Get-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName mode
                $Value.KeyPath | Should -Be 'Software\Policies\Contoso'
                $Value.FullKeyPath | Should -Be 'HKEY_LOCAL_MACHINE\Software\Policies\Contoso'
                "$($Value.Hive)" | Should -Be 'LocalMachine'
                $Value.PolicyState | Should -Be 'Set'
                $Value.Value | Should -Be -2
                $Value.Value | Should -BeOfType [int]
                $Value.Type | Should -Be ([Microsoft.Win32.RegistryValueKind]::DWord)
                $Value.ValueName | Should -Be 'Mode'
                $Value.HasValue | Should -BeTrue
                $Value.PSObject.TypeNames | Should -Contain 'Microsoft.GroupPolicy.PolicyRegistrySetting'
            }

            It 'Gives the values of a key, those it deletes, then its subkeys to go down with' {
                $All = @(Get-GPRegistryValue -Guid $Directory.FindGpo($Kiosks).Id -Key $Policies)
                @($All | ForEach-Object { "$($_.ValueName)/$($_.PolicyState)/$($_.KeyPath)" }) | Should -Be @(
                    'Mode/Set/Software\Policies\Contoso', 'Old/Delete/Software\Policies\Contoso', '//Software\Policies\Contoso\Sub')
                $All[2].PSObject.Properties.Name | Should -Be @('KeyPath', 'FullKeyPath', 'Hive')
                $Deep = Get-GPRegistryValue -Name $Kiosks -Key $Policies | Where-Object { -not $_.PolicyState } | Get-GPRegistryValue -Name $Kiosks | Get-GPRegistryValue -Name $Kiosks
                $Deep.Value | Should -Be @('a', 'b')
                (Get-GPRegistryValue -Name $Kiosks -Key HKLM).KeyPath | Should -Be 'Software'
            }

            It 'Says that a value, a key or a file is not there' {
                foreach ($Ask in @{ Key = $Policies; ValueName = 'Nope' }, @{ Key = "$Policies\Nope" }, @{ Key = 'HKCU\Software' }) {
                    $Problem = Get-CommandError { Get-GPRegistryValue -Name $Kiosks @Ask }
                    $Problem.Count | Should -Be 1
                    $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryValueNotFound*'
                    $Problem[0].CategoryInfo.Category | Should -Be 'ObjectNotFound'
                }
                # Not a subkey: another key that begins the same.
                (Get-CommandError { Get-GPRegistryValue -Name $Kiosks -Key 'HKLM\Software\Policies\Cont' }).Count | Should -Be 1
            }
        }

        Describe 'Remove-GPRegistryValue' {
            BeforeEach {
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValuePrefix P -Type String -Value a, b
                $null = Set-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName Old -Disable
            }

            It 'Removes a value, one the GPO deletes too, and gives the GPO back' {
                (Remove-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName P1 -Confirm:$false).DisplayName | Should -Be $Kiosks
                $null = Remove-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName Old -Confirm:$false
                Get-PolText | Should -Be @('~:**delvals.=String: ', '~:P2=String:b')
            }

            It 'Removes all the values of a key, but not when it has subkeys' {
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Sub" -ValueName C -Type String -Value 3
                $Problem = Get-CommandError { Remove-GPRegistryValue -Name $Kiosks -Key $Policies -Confirm:$false }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryKeyHasSubKeys*'
                @(Get-PolText).Count | Should -Be 5
                $null = Remove-GPRegistryValue -Name $Kiosks -Key "$Policies\Sub" -Confirm:$false
                $null = Remove-GPRegistryValue $Kiosks $Policies -Confirm:$false
                Get-PolText | Should -BeNullOrEmpty
            }

            It 'Refuses a key with subkeys under -WhatIf too' {
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Sub" -ValueName C -Type String -Value 3
                $Problem = Get-CommandError { Remove-GPRegistryValue -Name $Kiosks -Key $Policies -WhatIf }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryKeyHasSubKeys*'
            }

            It 'Removes the settings given by the pipeline, one by one' {
                $null = Get-GPRegistryValue -Name $Kiosks -Key $Policies | Where-Object ValueName -NE 'P1' | Remove-GPRegistryValue -Name $Kiosks -Confirm:$false
                Get-PolText | Should -Be @('~:P1=String:a')
            }

            It 'Refuses a subkey given by the pipeline' {
                $null = Set-GPRegistryValue -Name $Kiosks -Key "$Policies\Sub" -ValueName C -Type String -Value 3
                $Problem = Get-CommandError { Get-GPRegistryValue -Name $Kiosks -Key $Policies | Where-Object { -not $_.PolicyState } | Remove-GPRegistryValue -Name $Kiosks -Confirm:$false }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryKeyNotValid*'
                Get-PolText | Should -Contain '~\Sub:C=String:3'
            }

            It 'Says that there is nothing to remove, and removes nothing with -WhatIf' {
                (Get-CommandError { Remove-GPRegistryValue -Name $Kiosks -Key $Policies -ValueName Nope -Confirm:$false })[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryValueNotFound*'
                Remove-GPRegistryValue -Name $Kiosks -Key $Policies -WhatIf | Should -BeNullOrEmpty
                @(Get-PolText).Count | Should -Be 4
            }
        }

        Describe 'Set-GPPrefRegistryValue' {
            It 'Adds an item as GPMC writes it, and gives the GPO back' {
                $Gpo = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Update -Key $Settings -ValueName Mode -Type DWord -Value 258
                $Gpo.DisplayName | Should -Be $Kiosks
                $Element = @(Get-PrefElement)[0]
                $Element.GetAttribute('clsid') | Should -Be '{9CD4B2F4-923D-47f5-A062-E897DD1DAD50}'
                $Element.Properties.action | Should -Be 'U'
                $Element.Properties.hive | Should -Be 'HKEY_LOCAL_MACHINE'
                $Element.Properties.key | Should -Be 'Software\Contoso'
                $Element.Properties.name | Should -Be 'Mode'
                $Element.Properties.type | Should -Be 'REG_DWORD'
                $Element.Properties.value | Should -Be '00000102'
                $Names = $Directory.FindGpo($Kiosks).MachineExtensionNames
                $Names | Should -BeLike '*B087BE9D-ED37-454F-AF9C-04291E351182*BEE07A6A-EC9F-4659-B8C9-0B1937907C83*'
                Get-PrefElement -Scope User | Should -BeNullOrEmpty
            }

            It 'Writes the type <Type> as <Written>' -ForEach @(
                @{ Type = 'String'; Value = 'text'; Written = 'REG_SZ/text' }
                @{ Type = 'ExpandString'; Value = '%TEMP%'; Written = 'REG_EXPAND_SZ/%TEMP%' }
                @{ Type = 'QWord'; Value = 5000000000; Written = 'REG_QWORD/000000012A05F200' }
                @{ Type = 'DWord'; Value = -1; Written = 'REG_DWORD/FFFFFFFF' }
                @{ Type = 'Binary'; Value = [byte[]](1, 255); Written = 'REG_BINARY/01FF' }
                @{ Type = 'MultiString'; Value = 'a', 'b'; Written = 'REG_MULTI_SZ/a b' }
            ) {
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Create -Key $Settings -ValueName V -Type $Type -Value $Value
                $Properties = @(Get-PrefElement)[0].Properties
                "$($Properties.type)/$($Properties.GetAttribute('value'))" | Should -Be $Written
                # And reads it back as it was given.
                $Read = Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings -ValueName V
                $Read.Value | Should -Be $Value
                "$($Read.Type)" | Should -Be $Type
            }

            It 'Keeps the values of a REG_MULTI_SZ apart, whatever their spaces' {
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context User -Action Create -Key 'HKCU\Software\Contoso' -ValueName V -Type MultiString -Value 'a b', 'c'
                @(@(Get-PrefElement -Scope User)[0].SelectNodes('Properties/Values/Value') | ForEach-Object InnerText) | Should -Be @('a b', 'c')
                (Get-GPPrefRegistryValue -Name $Kiosks -Context User -Key 'HKCU\Software\Contoso' -ValueName V).Value | Should -Be @('a b', 'c')
            }

            It 'Adds an item for the key only, and one for its default value' {
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Create -Key $Settings
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Create -Key $Settings -ValueName '' -Type String -Value x
                $Elements = @(Get-PrefElement)
                "$($Elements[0].Properties.GetAttribute('type'))/$($Elements[0].Properties.GetAttribute('default'))" | Should -Be '/0'
                "$($Elements[1].Properties.GetAttribute('type'))/$($Elements[1].Properties.GetAttribute('default'))/$($Elements[1].GetAttribute('name'))" | Should -Be 'REG_SZ/1/(Default)'
                $Read = @(Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings)
                $Read[0].HasValue | Should -BeFalse
                $Read[0].PSObject.Properties.Name | Should -Not -Contain 'ValueName'
                $Read[1].ValueName | Should -Be ''
                $Read[1].Value | Should -Be 'x'
            }

            It 'Never changes an item: it adds one, last or at -Order' {
                foreach ($Number in 1..3) { $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Update -Key $Settings -ValueName Mode -Type DWord -Value $Number }
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Update -Key $Settings -ValueName Mode -Type DWord -Value 4 -Order 2
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Update -Key $Settings -ValueName Mode -Type DWord -Value 5 -Order 99
                @(Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings -ValueName Mode | ForEach-Object { "$($_.Order):$($_.Value)" }) | Should -Be @('1:1', '2:4', '3:2', '4:3', '5:5')
            }

            It 'Puts an item before a collection, never in it' {
                Set-PrefXml $GpmcXml
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Update -Key $Settings -ValueName New -Type DWord -Value 4 -Order 2
                $Elements = @(Get-PrefElement)
                @($Elements | ForEach-Object { $_.Properties.name }) | Should -Be @('Mode', 'New', 'Server', '')
                $Elements[1].ParentNode.LocalName | Should -Be 'RegistrySettings'
                # The targeting of the other items is kept.
                $Elements[0].SelectSingleNode('Filters/FilterGroup').GetAttribute('name') | Should -Be 'CONTOSO\Servers'
            }

            It 'Adds a disabled item, and copies one as it is' {
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Update -Key $Settings -ValueName Mode -Type DWord -Value 1 -Disable
                @(Get-PrefElement)[0].GetAttribute('disabled') | Should -Be '1'
                $Items = Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings
                $null = $Items | Set-GPPrefRegistryValue -Name $Edge -Context User
                (Get-GPPrefRegistryValue -Name $Edge -Context User -Key $Settings).DisabledDirectly | Should -BeTrue
                $null = $Items | Set-GPPrefRegistryValue -Name $Edge -Context User -Disable:$false -Order 1
                @((Get-GPPrefRegistryValue -Name $Edge -Context User -Key $Settings).DisabledDirectly) | Should -Be @($false, $true)
            }

            It 'Copies the items of a key: its subkeys, which are none, give an error each' {
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Create -Key $Settings
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Replace -Key $Settings -ValueName Mode -Type DWord -Value 1
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Delete -Key "$Settings\Sub" -ValueName Old
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Create -Key $Settings
                $Problem = Get-CommandError { Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings | Set-GPPrefRegistryValue -Name $Edge -Context User }
                $Problem.Count | Should -Be 1
                @(Get-PrefElement -Name $Edge -Scope User | ForEach-Object { "$($_.Properties.action):$($_.Properties.name):$($_.Properties.type)" }) | Should -Be @('C::', 'R:Mode:REG_DWORD', 'C::')
            }

            It 'Refuses <Why>, and writes nothing' -ForEach @(
                @{ Why = 'a name without a value'; With = @{ ValueName = 'A' } }
                @{ Why = 'a value without a name'; With = @{ Type = 'String'; Value = 'a' } }
                @{ Why = 'a value of another type'; With = @{ ValueName = 'A'; Type = 'DWord'; Value = 'x' } }
                @{ Why = 'the type None'; With = @{ ValueName = 'A'; Type = 'None'; Value = 'x' } }
            ) {
                $Problem = Get-CommandError { Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Update -Key $Settings @With }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryValueNotValid*'
                Get-PrefElement | Should -BeNullOrEmpty
            }

            It 'Adds nothing with -WhatIf' {
                Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Update -Key $Settings -ValueName Mode -Type DWord -Value 1 -WhatIf | Should -BeNullOrEmpty
                Get-PrefElement | Should -BeNullOrEmpty
            }
        }

        Describe 'Get-GPPrefRegistryValue' {
            BeforeEach { Set-PrefXml $GpmcXml }

            It 'Reads the items GPMC wrote, with the properties of Microsoft' {
                $Item = Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings -ValueName Mode
                $Item.KeyPath | Should -Be 'SOFTWARE\Contoso'
                $Item.FullKeyPath | Should -Be 'HKEY_LOCAL_MACHINE\SOFTWARE\Contoso'
                $Item.Action | Should -Be 'Update'
                $Item.Order | Should -Be 1
                $Item.DisabledDirectly | Should -BeFalse
                $Item.DisabledByAncestor | Should -BeFalse
                $Item.Value | Should -Be 31
                $Item.HasValue | Should -BeTrue
                $Item.PSObject.TypeNames | Should -Contain 'Microsoft.GroupPolicy.PreferenceRegistrySetting'
            }

            It 'Says that the collection of an item is disabled' {
                $Item = Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key "$Settings\Proxy"
                $Item.Order | Should -Be 2
                $Item.DisabledDirectly | Should -BeFalse
                $Item.DisabledByAncestor | Should -BeTrue
            }

            It 'Gives the items of a key, then its subkeys' {
                $All = @(Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings)
                @($All | ForEach-Object { "$($_.Order)|$($_.ValueName)|$($_.KeyPath)" }) | Should -Be @('1|Mode|SOFTWARE\Contoso', '3||SOFTWARE\Contoso', '||SOFTWARE\Contoso\Proxy')
                (Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings -Order 3).Value | Should -Be 'first'
                (Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key HKLM).KeyPath | Should -Be 'SOFTWARE'
            }

            It 'Says that there is none: <Why>' -ForEach @(
                @{ Why = 'the value'; With = @{ Context = 'Computer'; Key = 'HKLM\Software\Contoso'; ValueName = 'Nope' } }
                @{ Why = 'the configuration'; With = @{ Context = 'User'; Key = 'HKLM\Software\Contoso' } }
                @{ Why = 'the hive'; With = @{ Context = 'Computer'; Key = 'HKCU\Software\Contoso' } }
            ) {
                $Problem = Get-CommandError { Get-GPPrefRegistryValue -Name $Kiosks @With }
                $Problem.Count | Should -Be 1
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryValueNotFound*'
            }
        }

        Describe 'Remove-GPPrefRegistryValue' {
            It 'Removes all the items of a value, or of a key and its values, not those of its subkeys' {
                Set-PrefXml $GpmcXml
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Delete -Key $Settings -ValueName Mode
                (Remove-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings -ValueName mode -Confirm:$false).DisplayName | Should -Be $Kiosks
                @(Get-PrefElement | ForEach-Object { $_.Properties.name }) | Should -Be @('Server', '')
                $null = Remove-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings -Confirm:$false
                @(Get-PrefElement | ForEach-Object { $_.Properties.name }) | Should -Be @('Server')
            }

            It 'Removes the item given by the pipeline, not the others of the same value' {
                foreach ($Number in 1..3) { $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Update -Key $Settings -ValueName Mode -Type DWord -Value $Number }
                $null = Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings | Where-Object Value -NE 2 | Remove-GPPrefRegistryValue -Name $Kiosks -Context Computer -Confirm:$false
                (Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings).Value | Should -Be 2
            }

            It 'Removes the item of -Order only' {
                foreach ($Number in 1..3) { $null = Set-GPPrefRegistryValue -Name $Kiosks -Context Computer -Action Update -Key $Settings -ValueName Mode -Type DWord -Value $Number }
                $null = Remove-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings -ValueName Mode -Order 2 -Confirm:$false
                @((Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings).Value) | Should -Be @(1, 3)
            }

            It 'Gives back the GPOs that had an item only: the pipeline goes on with them' {
                $null = Set-GPPrefRegistryValue -Name $Kiosks -Context User -Action Update -Key $Settings -ValueName Mode -Type DWord -Value 1
                $Changed = Get-GPO -All | Remove-GPPrefRegistryValue -Context User -Key $Settings -ValueName Mode -ErrorAction SilentlyContinue -Confirm:$false |
                    Set-GPPrefRegistryValue -Context User -Action Replace -Key $Settings -ValueName Mode -Type DWord -Value 2
                @($Changed.DisplayName) | Should -Be @($Kiosks)
                (Get-GPPrefRegistryValue -Name $Kiosks -Context User -Key $Settings).Action | Should -Be 'Replace'
            }

            It 'Says that there is no item, refuses a subkey, and removes nothing with -WhatIf' {
                Set-PrefXml $GpmcXml
                (Get-CommandError { Remove-GPPrefRegistryValue -Name $Kiosks -Context User -Key $Settings -Confirm:$false })[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryValueNotFound*'
                $SubKey = Get-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings | Where-Object { -not $_.Action }
                (Get-CommandError { $SubKey | Remove-GPPrefRegistryValue -Name $Kiosks -Context Computer -Confirm:$false })[0].FullyQualifiedErrorId | Should -BeLike 'GpoRegistryKeyNotValid*'
                Remove-GPPrefRegistryValue -Name $Kiosks -Context Computer -Key $Settings -WhatIf | Should -BeNullOrEmpty
                @(Get-PrefElement).Count | Should -Be 3
            }
        }
    }
}
