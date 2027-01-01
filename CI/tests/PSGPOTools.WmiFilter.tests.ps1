#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# WMI filters: the queries of msWMI-Parm2, the link of a GPO (gPCWQLFilter), the commands, and
# the WMI filter in the backups, the drift and the restore; on a directory in memory.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'Directory.sample.json'
    }

    Describe 'msWMI-Parm2 and gPCWQLFilter' {
        It 'Reads the queries GPMC writes, a semicolon in a query included' {
            $Text = '2;3;10;57;WQL;root\CIMv2;SELECT * FROM Win32_OperatingSystem WHERE ProductType = 1;3;10;46;WQL;root\CIMv2;SELECT * FROM Win32_Service WHERE Name = "a;b";'
            $Queries = @(ConvertFrom-PSGPOWmiQueryText -Text $Text)
            $Queries.Count | Should -Be 2
            $Queries[0].Namespace | Should -Be 'root\CIMv2'
            $Queries[0].Query | Should -Be 'SELECT * FROM Win32_OperatingSystem WHERE ProductType = 1'
            $Queries[1].Query | Should -Be 'SELECT * FROM Win32_Service WHERE Name = "a;b"'
            ConvertTo-PSGPOWmiQueryText -Query $Queries | Should -BeExactly $Text
        }

        It 'Refuses what is not a list of queries' {
            { ConvertFrom-PSGPOWmiQueryText -Text '1;3;10;99;WQL;root\CIMv2;SELECT;' } | Should -Throw -ExpectedMessage 'Not the queries of a WMI filter*'
        }

        It 'Reads the filter a GPO is linked to' {
            ConvertFrom-PSGPOWqlFilterLink -Value '[contoso.com;{6C5B8B5E-3F5A-4C3E-9D4B-2A1B3C4D5E6F};0]' | Should -Be ([guid]'6c5b8b5e-3f5a-4c3e-9d4b-2a1b3c4d5e6f')
            ConvertFrom-PSGPOWqlFilterLink -Value '' | Should -BeNullOrEmpty
            ConvertFrom-PSGPOWqlFilterLink -Value 'garbage' | Should -BeNullOrEmpty
        }
    }

    Describe 'WMI filters of a directory in memory' {
        BeforeEach {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Gpo = $Directory.FindGpo('C - Laptops - Power Management')
        }

        It 'Creates a filter, links a GPO to it, and shows it in the details' {
            $Filter = New-PSGPOWmiFilter -Directory $Directory -Name 'Laptops' -Query 'SELECT * FROM Win32_Battery' -Description 'Computers with a battery'
            $Filter.Queries | Should -Be 'root\CIMv2: SELECT * FROM Win32_Battery'
            (Set-PSGPO -Directory $Directory -Name $Gpo.DisplayName -WmiFilter 'Laptops').WmiFilterId | Should -Be $Filter.Id
            @((Get-PSGPOWmiFilter -Directory $Directory -Name 'Laptops').Gpos) | Should -Be @('C - Laptops - Power Management')
            $Detail = Get-PSGPODirectoryDetail -Directory $Directory -Item $Gpo
            ($Detail.Properties | Where-Object Key -EQ 'WMI filter').Value | Should -Be 'Laptops (root\CIMv2: SELECT * FROM Win32_Battery)'
            { New-PSGPOWmiFilter -Directory $Directory -Name 'laptops' -Query 'SELECT * FROM Win32_Battery' } | Should -Throw -ExpectedMessage '*already exists*'
        }

        It 'Does not delete a filter a GPO uses, then deletes it once unlinked' {
            $null = New-PSGPOWmiFilter -Directory $Directory -Name 'Laptops' -Query 'SELECT * FROM Win32_Battery'
            $null = Set-PSGPO -Directory $Directory -Name $Gpo.DisplayName -WmiFilter 'Laptops'
            Remove-PSGPOWmiFilter -Directory $Directory -Name 'Laptops' -Confirm:$false -ErrorVariable Problem -ErrorAction SilentlyContinue
            "$Problem" | Should -BeLike '*is used by C - Laptops - Power Management*'
            $null = Set-PSGPO -Directory $Directory -Name $Gpo.DisplayName -NoWmiFilter
            $Gpo.WmiFilterId | Should -BeNullOrEmpty
            Remove-PSGPOWmiFilter -Directory $Directory -Name 'Laptops' -Confirm:$false
            $Directory.WmiFilters.Count | Should -Be 0
        }

        It 'Changes the name, description and queries of a filter, the GPO linked to it keeping it' {
            $Filter = $Directory.NewWmiFilter('Laptops', 'Computers with a battery', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_Battery' }))
            $Directory.SetWmiFilter($Gpo, $Filter)
            $null = New-PSGPOWmiFilter -Directory $Directory -Name 'Workstations' -Query 'SELECT * FROM Win32_OperatingSystem WHERE ProductType = 1'

            $Result = Set-PSGPOWmiFilter -Directory $Directory -Name 'Laptops' -NewName 'Portables' -Query 'SELECT * FROM Win32_Battery', 'SELECT * FROM Win32_PortableBattery'
            $Result.Name | Should -Be 'Portables'
            $Result.Queries | Should -Be 'root\CIMv2: SELECT * FROM Win32_Battery; root\CIMv2: SELECT * FROM Win32_PortableBattery'
            $Result.Description | Should -Be 'Computers with a battery' -Because 'what is not given does not change'
            @($Result.Gpos) | Should -Be @('C - Laptops - Power Management')
            $Gpo.WmiFilterId | Should -Be $Filter.Id
            @($Directory.WmiFilters.Name) | Should -Be @('Portables', 'Workstations') -Because 'the filters stay sorted by name'

            $Result = Set-PSGPOWmiFilter -Directory $Directory -Name 'Portables' -Description '' -Namespace 'root\cimv2'
            $Result.Description | Should -BeNullOrEmpty
            $Result.Queries | Should -BeLike 'root\cimv2: *; root\cimv2: *'

            { Set-PSGPOWmiFilter -Directory $Directory -Name 'Portables' -NewName 'workstations' } | Should -Throw -ExpectedMessage "*'workstations' already exists*"
            { Set-PSGPOWmiFilter -Directory $Directory -Name 'Portables' } | Should -Throw -ExpectedMessage '*what changes*'
            { Set-PSGPOWmiFilter -Directory $Directory -Name 'Nothing' -Description '' } | Should -Throw -ExpectedMessage "*No WMI filter named 'Nothing'*"
            { $Directory.EditWmiFilter($Filter, 'Portables', '', @()) } | Should -Throw -ExpectedMessage '*at least one query*'
            # A name that only changes its case is the same filter.
            (Set-PSGPOWmiFilter -Directory $Directory -Name 'Portables' -NewName 'PORTABLES').Name | Should -Be 'PORTABLES'
        }

        It 'Shows WMI Filters and each filter, with its queries and the GPOs using it' {
            $Filter = $Directory.NewWmiFilter('Laptops', 'Computers with a battery', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_Battery' }))
            $Directory.SetWmiFilter($Gpo, $Filter)
            $Node = (New-PSGPODirectoryTree -Directory $Directory)[0].Children | Where-Object Header -EQ 'WMI Filters'
            @($Node.Children.Tag) | Should -Be @($Filter)
            $Detail = Get-PSGPODirectoryDetail -Directory $Directory -Item 'WmiFilters'
            ($Detail.Properties | Where-Object Key -EQ 'Laptops').Value | Should -Be 'root\CIMv2: SELECT * FROM Win32_Battery'
            $Detail = Get-PSGPODirectoryDetail -Directory $Directory -Item $Filter
            $Detail.Title | Should -Be 'Laptops'
            ($Detail.Properties | Where-Object Key -EQ 'Query').Value | Should -Be 'root\CIMv2: SELECT * FROM Win32_Battery'
            ($Detail.Properties | Where-Object Key -EQ 'GPOs using it').Value | Should -Be 'C - Laptops - Power Management'
            ($Detail.Properties | Where-Object Key -EQ 'Description').Value | Should -Be 'Computers with a battery'
        }

        It 'Says a filter is not in the domain anymore' {
            $Gpo.WmiFilterId = [guid]::NewGuid()
            $Detail = Get-PSGPODirectoryDetail -Directory $Directory -Item $Gpo
            ($Detail.Properties | Where-Object Key -EQ 'WMI filter').Value | Should -BeLike '*not in the domain anymore*'
        }

        It 'Refuses an unknown filter and a call that changes nothing' {
            { Set-PSGPO -Directory $Directory -Name $Gpo.DisplayName -WmiFilter 'Nothing' } | Should -Throw -ExpectedMessage "*No WMI filter named 'Nothing'*"
            { Set-PSGPO -Directory $Directory -Name $Gpo.DisplayName } | Should -Throw -ExpectedMessage '*what changes*'
        }

        It 'Backs up the filter of a GPO, shows when it changed, and links it again at the restore' {
            $Root = Join-Path $TestDrive "wmi-$([guid]::NewGuid())"
            $Filter = $Directory.NewWmiFilter('Laptops', '', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_Battery' }))
            $Directory.SetWmiFilter($Gpo, $Filter)
            $With = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            $With.WmiFilter.Name | Should -Be 'Laptops'
            $With.HasWmiFilter | Should -BeTrue

            $Directory.SetWmiFilter($Gpo, $null)
            $Without = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            $Without.Result | Should -Be 'Created' -Because 'the GPO changed: its WMI filter'
            $Change = @(Compare-PSGPOBackup -ReferenceBackup $With -DifferenceBackup $Without) | Where-Object Name -EQ 'WMI filter'
            $Change.Change | Should -Be 'Removed'

            $Result = Restore-PSGPO -Backup $With -Directory $Directory -Confirm:$false
            $Gpo.WmiFilterId | Should -Be $Filter.Id -Because 'the restore links it again'
            $Result.Problems | Should -BeNullOrEmpty

            # A filter deleted since: the restore says so.
            $Directory.SetWmiFilter($Gpo, $null)
            $Directory.RemoveWmiFilter($Filter)
            $Result = Restore-PSGPO -Backup $With -Directory $Directory -Confirm:$false
            "$($Result.Problems)" | Should -BeLike "*WMI filter 'Laptops' is not in the domain anymore*"
        }
    }

    Describe 'Delegation of the WMI filters, as GPMC writes and shows it' {
        BeforeAll {
            # A descriptor of ACEs: Sid, Mask, Flags (CI container inherit, IO inherit only, ID inherited).
            function New-TestDescriptor {
                param([object[]]$Ace)
                $Descriptor = [GPOToolsSecurityDescriptor]::new()
                $Descriptor.Dacl = [System.Collections.Generic.List[GPOToolsAce]]::new()
                foreach ($Item in $Ace) {
                    $Flags = 0
                    if ($Item[2] -match 'CI') { $Flags = $Flags -bor [GPOToolsAce]::ContainerInherit }
                    if ($Item[2] -match 'IO') { $Flags = $Flags -bor [GPOToolsAce]::InheritOnly }
                    if ($Item[2] -match 'ID') { $Flags = $Flags -bor [GPOToolsAce]::Inherited }
                    $Descriptor.Dacl.Add([GPOToolsAce]::new([GPOToolsAce]::AccessAllowed, $Flags, [uint32]$Item[1], $Item[0], [guid]::Empty))
                }
                $Descriptor
            }
            $Full = 0x000F01FF
            $All = 0x100F01FF
        }
        BeforeEach {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Filter = $Directory.NewWmiFilter('Laptops', '', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_Battery' }))
        }

        It 'Reads the container of a Windows domain as GPMC shows it, Domain Users given Creator owner by GPMC' {
            # CN=SOM,CN=WMIPolicy of powershell.labo, read on the domain controller.
            $Container = New-TestDescriptor @(
                @('S-1-3-0', $All, 'CIIO'), @('S-1-5-11', 0x00020094, 'CI'), @('S-1-5-18', 0x00020094, 'CI'), @('S-1-5-32-544', 0x000200BD, '')
                @('DA', $All, 'CIIO'), @('DA', $Full, ''), @('EA', $All, 'CIIO'), @('EA', $Full, ''), @('PA', 0x000200BD, ''), @('DU', 0x00020035, ''))
            $Rows = @(Get-PSGPOWmiFilterPermissionFromDescriptor -Descriptor $Container -Container)
            @($Rows | ForEach-Object { "$($_.Sid)=$($_.Permission)" }) | Should -Be @('S-1-5-32-544=WmiCreate', 'DA=WmiFullControl', 'EA=WmiFullControl', 'PA=WmiCreate', 'DU=WmiCreate')
            # GPMC Full control: create and delete filters, and full control on each one.
            $Container.Dacl.Add([GPOToolsAce]::new([GPOToolsAce]::AccessAllowed, [GPOToolsAce]::ContainerInherit -bor [GPOToolsAce]::InheritOnly, $All, 'DU', [guid]::Empty))
            (@(Get-PSGPOWmiFilterPermissionFromDescriptor -Descriptor $Container -Container) | Where-Object Sid -EQ 'DU').Permission | Should -Be 'WmiFullControl'
        }

        It 'Reads a filter of a Windows domain as GPMC shows it: one row for each account, its highest level' {
            $Descriptor = New-TestDescriptor @(
                @('S-1-5-11', 0x00020094, ''), @('S-1-5-18', $Full, ''), @('DA', 0x000E01BF, ''), @('PA', 0x1, ''), @('DU', 0x00020034, '')
                @('DA', $Full, 'ID'), @('DA', $All, 'CIIOID'), @('EA', $Full, 'ID'), @('S-1-5-11', 0x00020094, 'CIID'), @('S-1-3-0', $All, 'CIIOID'))
            $Rows = @(Get-PSGPOWmiFilterPermissionFromDescriptor -Descriptor $Descriptor)
            @($Rows | ForEach-Object { "$($_.Sid)=$($_.Permission)$(if ($_.Inherited) { ' inherited' })" }) | Should -Be @('S-1-5-18=WmiFullControl', 'DU=WmiEdit', 'DA=WmiFullControl inherited', 'EA=WmiFullControl inherited')
            ($Rows | Where-Object Sid -EQ 'DA').Explicit | Should -BeTrue -Because 'it has an ACE of its own there too'
            $Descriptor.Dacl[4].Mask = 0x00070074
            (@(Get-PSGPOWmiFilterPermissionFromDescriptor -Descriptor $Descriptor) | Where-Object Sid -EQ 'DU').Permission | Should -Be 'WmiFullControl'
            $Descriptor.Dacl[4].Mask = 0x00000020
            (@(Get-PSGPOWmiFilterPermissionFromDescriptor -Descriptor $Descriptor) | Where-Object Sid -EQ 'DU').Permission | Should -Be 'WmiCustom'
        }

        It 'Writes the ACEs of GPMC, in place of those the account had' {
            $Descriptor = New-TestDescriptor @(@('DU', 0x00020034, ''), @('DU', 0x00020094, 'CIID'))
            Set-PSGPOWmiFilterPermissionAce -Descriptor $Descriptor -Sid 'DU' -Permission 'WmiFullControl'
            @($Descriptor.Dacl | ForEach-Object { '{0}:{1:X8}:{2}' -f $_.Sid, $_.Mask, $_.Flags }) | Should -Be @('DU:00070074:0', 'DU:00020094:18') -Because 'the inherited ACE stays, after the explicit ones'
            Set-PSGPOWmiFilterPermissionAce -Descriptor $Descriptor -Sid 'DU' -Permission 'None'
            @($Descriptor.Dacl).Count | Should -Be 1
            # One ACE: the comma keeps it a list of one.
            $Container = New-TestDescriptor @(, @('DU', 0x00020035, ''))
            Set-PSGPOWmiFilterPermissionAce -Descriptor $Container -Sid 'DU' -Permission 'WmiFullControl' -Container
            @($Container.Dacl | ForEach-Object { '{0:X8}:{1}' -f $_.Mask, $_.Flags }) | Should -Be @('00020037:0', '100F01FF:10')
            Set-PSGPOWmiFilterPermissionAce -Descriptor $Container -Sid 'DU' -Permission 'WmiCreate' -Container
            @($Container.Dacl | ForEach-Object { '{0:X8}:{1}' -f $_.Mask, $_.Flags }) | Should -Be @('00020035:0') -Because 'its inherit-only ACE is its own: replaced too'
            { Set-PSGPOWmiFilterPermissionAce -Descriptor $Container -Sid 'DU' -Permission 'WmiEdit' -Container } | Should -Throw -ExpectedMessage '*Unknown permission on the WMI Filters container*'
        }

        It 'Delegates the creation of the filters and the change of one; the filters inherit the full control of the container' {
            @(Get-PSGPOWmiFilterPermission -Directory $Directory | ForEach-Object { "$($_.Trustee)=$($_.Permission)" }) |
                Should -Be @('Domain Admins=WmiFullControl', 'Enterprise Admins=WmiFullControl', 'Administrators=WmiCreate', 'Group Policy Creator Owners=WmiCreate')
            $Row = Set-PSGPOWmiFilterPermission -Directory $Directory -Account 'GPO-Tier1-Admins' -Permission WmiCreate
            $Row.Permission | Should -Be 'WmiCreate'
            $Row.WmiFilter | Should -BeNullOrEmpty
            (Get-PSGPOWmiFilterPermission -Directory $Directory -Name 'Laptops' | Where-Object Trustee -EQ 'GPO-Tier1-Admins') | Should -BeNullOrEmpty -Because 'Creator owner changes the filters it creates only'
            $null = Set-PSGPOWmiFilterPermission -Directory $Directory -Account 'GPO-Tier1-Admins' -Permission WmiFullControl
            $Inherited = Get-PSGPOWmiFilterPermission -Directory $Directory -Name 'Laptops' | Where-Object Trustee -EQ 'GPO-Tier1-Admins'
            "$($Inherited.Permission) $($Inherited.Inherited)" | Should -Be 'WmiFullControl True'

            $Row = Set-PSGPOWmiFilterPermission -Directory $Directory -Name 'Lap*' -Account 'GPO-Tier2-Admins' -Permission WmiEdit
            "$($Row.WmiFilter) $($Row.Permission) $($Row.Inherited)" | Should -Be 'Laptops WmiEdit False'
            $null = Set-PSGPOWmiFilterPermission -Directory $Directory -Name 'Laptops' -Account 'GPO-Tier2-Admins' -Permission None
            Get-PSGPOWmiFilterPermission -Directory $Directory -Name 'Laptops' | Where-Object Trustee -EQ 'GPO-Tier2-Admins' | Should -BeNullOrEmpty
            Set-PSGPOWmiFilterPermission -Directory $Directory -Name 'Laptops' -Account 'GPO-Tier2-Admins' -Permission WmiEdit -WhatIf
            Get-PSGPOWmiFilterPermission -Directory $Directory -Name 'Laptops' | Where-Object Trustee -EQ 'GPO-Tier2-Admins' | Should -BeNullOrEmpty

            { Set-PSGPOWmiFilterPermission -Directory $Directory -Name 'Laptops' -Account 'GPO-Tier2-Admins' -Permission WmiCreate } | Should -Throw -ExpectedMessage '*WmiCreate is a permission of WMI Filters*'
            { Set-PSGPOWmiFilterPermission -Directory $Directory -Account 'GPO-Tier2-Admins' -Permission WmiEdit } | Should -Throw -ExpectedMessage '*WmiEdit is a permission of a filter*'
            $Filter.CanEdit = $false
            { $Directory.SetWmiFilterPermission($Filter, 'GPO-Tier2-Admins', 'WmiEdit') } | Should -Throw -ExpectedMessage "*cannot change the permissions of the WMI filter 'Laptops'*"
        }
    }

    Describe 'WMI filters in .mof files, as GPMC exports and imports them' {
        BeforeAll {
            # The text Windows gives for a WMI filter of powershell.labo (root\policy, MSFT_SomFilter):
            # what GPMC exports.
            $WindowsMof = Join-Path $PSScriptRoot 'Fixtures' 'WmiFilter' 'windows-export.mof'
        }
        BeforeEach {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.Account = 'HARDENBOX\bob'
            $Root = Join-Path $TestDrive "mof-$([guid]::NewGuid())"
        }

        It 'Reads the file of Windows: its filter, escapes and two namespaces included' {
            $Read = @(ConvertFrom-PSGPOWmiFilterMof -Bytes ([System.IO.File]::ReadAllBytes($WindowsMof)))
            $Read.Count | Should -Be 1
            $Read[0].Name | Should -Be 'HMAD - MOF reference'
            $Read[0].Description | Should -Be 'Workstations "Windows 11" \ not servers'
            $Read[0].Author | Should -Be 'POWERSHELL\Administrator'
            $Read[0].Domain | Should -Be 'powershell.labo'
            $Read[0].Id | Should -Be ([guid]'cc133ed0-fa13-4196-841e-a087fe197f36')
            $Read[0].CreationDate | Should -Be '20261023183621.776344-000'
            @($Read[0].Queries.Namespace) | Should -Be @('root\CIMv2', 'root\StandardCimv2')
            $Read[0].Queries[0].Query | Should -Be "SELECT * FROM Win32_OperatingSystem WHERE Version LIKE '10.0.2%' AND Caption LIKE ""%Windows%"""
        }

        It 'Writes the text Windows writes for the same filter, in UTF-16 with its BOM' {
            $Source = ConvertFrom-PSGPOWmiFilterMof -Bytes ([System.IO.File]::ReadAllBytes($WindowsMof))
            $Filter = [GPOToolsWmiFilter]::new()
            foreach ($Name in 'Id', 'Name', 'Description', 'Author', 'CreationDate', 'ChangeDate', 'Queries') { $Filter.$Name = $Source.$Name }
            $Bytes = ConvertTo-PSGPOWmiFilterMofByte -Filter $Filter -Domain 'powershell.labo'
            @($Bytes[0..1]) | Should -Be @(0xFF, 0xFE)
            $Windows = ConvertFrom-PSGPOMofByte -Bytes ([System.IO.File]::ReadAllBytes($WindowsMof))
            # Windows gives the text with LF; the file has CRLF, as the files of Windows.
            ((ConvertFrom-PSGPOMofByte -Bytes $Bytes) -replace "`r`n", "`n") | Should -BeExactly $Windows
        }

        It 'Exports filters to a folder, and imports them again under a new Id' {
            $Laptops = $Directory.NewWmiFilter('Laptops: battery', 'Computers with a battery', @(
                    [pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_Battery' }
                    [pscustomobject]@{ Namespace = 'root\WMI'; Query = 'SELECT * FROM BatteryStatus WHERE Voltage > 0' }))
            $null = $Directory.NewWmiFilter('Workstations', '', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_OperatingSystem WHERE ProductType = 1' }))
            $Files = @(Export-PSGPOWmiFilter -Directory $Directory -Name '*' -Path $Root)
            @($Files.Name) | Should -Be @('Laptops_ battery.mof', 'Workstations.mof')
            { Export-PSGPOWmiFilter -Directory $Directory -Name '*' -Path (Join-Path $Root 'one.mof') } | Should -Throw -ExpectedMessage '*give a folder for the 2 WMI filters*'
            Export-PSGPOWmiFilter -Directory $Directory -Name 'Workstations' -Path $Root -ErrorVariable Problem -ErrorAction SilentlyContinue
            "$Problem" | Should -BeLike '*exists*-Force replaces it*'
            (Export-PSGPOWmiFilter -Directory $Directory -Name 'Workstations' -Path (Join-Path $Root 'Workstations.mof') -Force).Name | Should -Be 'Workstations.mof'

            # Into another domain: the same filters.
            $Other = Import-PSGPODirectory -Path $SamplePath
            $Imported = @($Files | Import-PSGPOWmiFilter -Directory $Other)
            @($Imported.Name) | Should -Be @('Laptops: battery', 'Workstations')
            $Copy = $Other.FindWmiFilter('Laptops: battery')
            $Copy.Description | Should -Be 'Computers with a battery'
            $Copy.GetQueryText() | Should -Be $Laptops.GetQueryText()
            $Copy.Id | Should -Not -Be $Laptops.Id -Because 'an imported filter gets a new Id'

            # Into the same domain: refused under the same name, imported under another one.
            Import-PSGPOWmiFilter -Directory $Directory -Path $Files[0].FullName -ErrorVariable Problem -ErrorAction SilentlyContinue
            "$Problem" | Should -BeLike "*'Laptops: battery' already exists*Give it another name with -Name.*"
            (Import-PSGPOWmiFilter -Directory $Directory -Path $Files[0].FullName -Name 'Laptops (copy)').Queries | Should -Be $Laptops.GetQueryText()
            Import-PSGPOWmiFilter -Directory $Directory -Path $Files[1].FullName -WhatIf
            @($Directory.WmiFilters.Name) | Should -Be @('Laptops (copy)', 'Laptops: battery', 'Workstations')
        }

        It 'Reads MOF as other tools write it: UTF-8, comments, #pragma, any order, strings put together, dates without quotes' {
            $Text = @'
#pragma namespace("\\\\.\\root\\policy")
// Exported by a script
/* two filters */
instance of MSFT_SomFilter
{
    Name = "Windows " "11";
    Domain = "domain.tld";
    ChangeDate = 20230309091810.376970+060;
    Rules = { instance of MSFT_Rule { TargetNameSpace = "root\\CIMv2"; QueryLanguage = "WQL"; Query = "SELECT * FROM Win32_OperatingSystem WHERE Version LIKE \"10.0.2%\""; } };
};
instance of MSFT_SomFilter { ID = "{D8D7BCE7-71A4-4BB9-9F4C-6322B132BF43}"; Name = "Servers"; Rules = { instance of MSFT_Rule { Query = "SELECT * FROM Win32_OperatingSystem WHERE ProductType <> 1"; } }; };
'@
            $Read = @(ConvertFrom-PSGPOWmiFilterMof -Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text)))
            @($Read.Name) | Should -Be @('Windows 11', 'Servers')
            $Read[0].ChangeDate | Should -Be '20230309091810.376970+060'
            $Read[0].Queries[0].Query | Should -Be 'SELECT * FROM Win32_OperatingSystem WHERE Version LIKE "10.0.2%"'
            $Read[1].Queries[0].Namespace | Should -Be 'root\CIMv2' -Because 'the namespace of a rule without one'
        }

        It 'Refuses what is not a WMI filter' {
            { ConvertFrom-PSGPOWmiFilterMof -Text 'instance of Win32_Service { Name = "x"; };' } | Should -Throw -ExpectedMessage '*instance of Win32_Service, not of MSFT_SomFilter*'
            { ConvertFrom-PSGPOWmiFilterMof -Text 'instance of MSFT_SomFilter { Name = "x"; Rules = {}; };' } | Should -Throw -ExpectedMessage "*'x' of the MOF text has no query*"
            { ConvertFrom-PSGPOWmiFilterMof -Text 'instance of MSFT_SomFilter { Name = "x"; Rules = { instance of MSFT_Rule { QueryLanguage = "CQL"; Query = "q"; } }; };' } | Should -Throw -ExpectedMessage '*rule in CQL*'
            { ConvertFrom-PSGPOWmiFilterMof -Text 'instance of MSFT_SomFilter { Name = "x;' } | Should -Throw -ExpectedMessage '*string is not closed*'
            { ConvertFrom-PSGPOWmiFilterMof -Text '' } | Should -Throw -ExpectedMessage '*no instance of MSFT_SomFilter*'
            $Bad = Join-Path $TestDrive 'bad.mof'
            Set-Content -LiteralPath $Bad -Value 'class Something { };'
            Import-PSGPOWmiFilter -Directory $Directory -Path $Bad -ErrorVariable Problem -ErrorAction SilentlyContinue
            "$Problem" | Should -BeLike '*bad.mof is not imported*'
        }
    }

    Describe 'WMI filter creator: ready-made queries, WQL, test and export without a domain' {
        It 'Has ready-made queries that are valid WQL, each with its category, source and parameters filled' {
            $Templates = @(Get-PSGPOWmiQueryTemplate)
            $Templates.Count | Should -BeGreaterThan 60
            @($Templates.Id | Select-Object -Unique).Count | Should -Be $Templates.Count -Because 'an Id names one query'
            $Classes = @((Get-PSGPOWmiCatalog).Classes.Name)
            $Namespaces = @((Get-PSGPOWmiCatalog).Namespaces)
            foreach ($Template in $Templates) {
                $Check = Test-PSGPOWqlSyntax -Query $Template.Query -Namespace $Template.Namespace
                $Check.IsValid | Should -BeTrue -Because "$($Template.Id): $($Check.Error)"
                $Check.Class | Should -BeIn $Classes -Because "the builder knows the class of $($Template.Id)"
                $Template.Namespace | Should -BeIn $Namespaces
                $Template.Query | Should -Not -Match '\{\w+\}' -Because "the parameters of $($Template.Id) are filled"
                $Template.Category | Should -Not -BeNullOrEmpty
                $Template.Source | Should -Match '^https://'
            }
        }

        It 'Fills the parameters of a query: a number times its multiplier, a choice by its value or text, a text escaped' {
            (Get-PSGPOWmiQueryTemplate -Id Memory -Value @{ Memory = '16' }).Query | Should -Be 'SELECT * FROM Win32_ComputerSystem WHERE TotalPhysicalMemory >= 16000000000'
            (Get-PSGPOWmiQueryTemplate -Id FreeSpace -Value @{ Free = '1,5' }).Query | Should -Be "SELECT * FROM Win32_LogicalDisk WHERE DeviceID = 'C:' AND FreeSpace >= 1610612736"
            (Get-PSGPOWmiQueryTemplate -Id WindowsServerVersion -Value @{ Build = 'Windows Server 2022 (20348)' }).Query | Should -BeLike "*BuildNumber = '20348'*"
            (Get-PSGPOWmiQueryTemplate -Id FolderExists -Value @{ Path = "C:\O'Neil" }).Query | Should -Be "SELECT * FROM Win32_Directory WHERE Name = 'C:\\O\'Neil'"
            { Get-PSGPOWmiQueryTemplate -Id Memory -Value @{ Memory = 'lots' } } | Should -Throw -ExpectedMessage 'Memory (GB) is a number: lots is not one.'
            { Get-PSGPOWmiQueryTemplate -Id Edition -Value @{ Sku = 'Home' } } | Should -Throw -ExpectedMessage 'Home is not a choice of Edition.'
            { Get-PSGPOWmiQueryTemplate -Id Nothing } | Should -Throw -ExpectedMessage "No ready-made WMI query 'Nothing'*"
            @(Get-PSGPOWmiQueryTemplate -Category 'Virtual*').Id | Should -Contain 'VMwareGuest'
        }

        It 'Checks the syntax of WQL and says where it is wrong: <Query>' -ForEach @(
            @{ Query = 'SELECT * FROM Win32_OperatingSystem WHERE ProductType = 1'; Problem = $null }
            @{ Query = "select Name, Domain from Win32_ComputerSystem where 1 = DomainRole and not (Name IS NULL or Name like 'PC%')"; Problem = $null }
            @{ Query = 'SELECT * FROM Win32_Battery'; Problem = $null }
            @{ Query = ''; Problem = 'The query is empty.' }
            @{ Query = 'SELECT * FROM'; Problem = 'A class expected, not the end of the query.' }
            @{ Query = 'SELECT * FROM Win32_Service WHERE'; Problem = 'A condition expected, not the end of the query.' }
            @{ Query = "SELECT * FROM Win32_Service WHERE Name = 'Spooler"; Problem = 'The string at position 42 is not closed.' }
            @{ Query = 'SELECT * FROM Win32_Service WHERE (Name = 1'; Problem = ') expected, not the end of the query.' }
            @{ Query = 'SELECT * FROM Win32_Service WHERE Name = State'; Problem = 'A condition compares a property with a value: Name = State.' }
            @{ Query = 'SELECT * FROM Win32_Service WHERE Name LIKE 3'; Problem = "A string expected after LIKE, not '3' at position 45." }
            @{ Query = 'SELECT * FROM Win32_Service WHERE Name = 1 garbage'; Problem = "The query should end before 'garbage' at position 44." }
            @{ Query = 'DELETE FROM Win32_Service'; Problem = "SELECT expected, not 'DELETE' at position 1." }
            @{ Query = 'SELECT * FROM Win32_Service WHERE Name ~ 1'; Problem = "The character '~' at position 40 has no meaning in WQL." }
        ) {
            $Check = Test-PSGPOWqlSyntax -Query $Query
            $Check.IsValid | Should -Be (-not $Problem)
            $Check.Error | Should -Be $Problem
        }

        It 'Warns about a slow class, a class of another namespace, and does not check ASSOCIATORS OF' {
            (Test-PSGPOWqlSyntax -Query "SELECT * FROM Win32_Product WHERE Name LIKE '%7-Zip%'").Warning | Should -BeLike 'Win32_Product checks and repairs*'
            (Test-PSGPOWqlSyntax -Query 'SELECT * FROM Win32_Tpm' -Namespace 'root\CIMv2').Warning | Should -Be 'The class Win32_Tpm is in the namespace root\CIMv2\Security\MicrosoftTpm, not root\CIMv2.'
            $Check = Test-PSGPOWqlSyntax -Query "ASSOCIATORS OF {Win32_Service.Name='Spooler'}"
            $Check.IsValid | Should -BeTrue
            $Check.Warning | Should -BeLike 'ASSOCIATORS OF and REFERENCES OF queries are not checked*'
        }

        It 'Writes the conditions of the builder as their type wants them' {
            New-PSGPOWqlCondition -Property Name -Operator '=' -Value "O'Neil\x" | Should -Be "Name = 'O\'Neil\\x'"
            New-PSGPOWqlCondition -Property Model -Operator 'NOT LIKE' -Value '%Virtual%' | Should -Be "NOT Model LIKE '%Virtual%'"
            New-PSGPOWqlCondition -Property ProductType -Type Number -Operator '<>' -Value '1' | Should -Be 'ProductType <> 1'
            New-PSGPOWqlCondition -Property PartOfDomain -Type Boolean -Operator '=' -Value 'true' | Should -Be 'PartOfDomain = TRUE'
            New-PSGPOWqlCondition -Property Domain -Operator 'IS NOT NULL' | Should -Be 'Domain IS NOT NULL'
            { New-PSGPOWqlCondition -Property Bias -Type Number -Operator '=' -Value 'one' } | Should -Throw -ExpectedMessage 'Bias is a number: one is not one.'
            (Test-PSGPOWqlSyntax -Query "SELECT * FROM X WHERE $(New-PSGPOWqlCondition -Property Model -Operator 'NOT LIKE' -Value 'a')").IsValid | Should -BeTrue
        }

        It 'Exports a filter written without a domain, as GPMC reads it, and refuses a query that is not valid' {
            $Root = Join-Path $TestDrive 'creator'
            $Query = Get-PSGPOWmiQueryTemplate -Id Laptops, Os64
            $File = [pscustomobject]@{ Name = 'Laptops 64'; Description = 'Created offline'; Queries = $Query } | Export-PSGPOWmiFilter -Path $Root -Domain 'contoso.com'
            $File.Name | Should -Be 'Laptops 64.mof'
            $Read = ConvertFrom-PSGPOWmiFilterMof -Bytes ([System.IO.File]::ReadAllBytes($File.FullName))
            $Read.Name | Should -Be 'Laptops 64'
            $Read.Domain | Should -Be 'contoso.com'
            @($Read.Queries.Query) | Should -Be @($Query.Query)
            $Read.Id | Should -Not -Be ([guid]::Empty)
            { [pscustomobject]@{ Name = 'Bad'; Queries = @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM' }) } | Export-PSGPOWmiFilter -Path $Root } |
                Should -Throw -ExpectedMessage "The query 'SELECT * FROM' of the WMI filter 'Bad' is not valid WQL*"
            # A domain imports it as a file of GPMC.
            $Directory = Import-PSGPODirectory -Path $SamplePath
            (Import-PSGPOWmiFilter -Directory $Directory -Path $File.FullName).Name | Should -Be 'Laptops 64'
        }

        It 'Tests a filter on this computer, as Windows evaluates it' -Skip:(-not $IsWindows) {
            $Result = Test-PSGPOWmiFilter -Query 'SELECT * FROM Win32_OperatingSystem', "SELECT * FROM Win32_Service WHERE Name = 'No service has this name'"
            $Result.Applies | Should -BeFalse -Because 'a query returns nothing'
            @($Result.Queries.Result) | Should -Be @('Match', 'NoMatch')
            $Failed = Test-PSGPOWmiFilter -Query 'SELECT * FROM Win32_Nothing'
            $Failed.Queries[0].Result | Should -Be 'Error'
            $Failed.Applies | Should -BeFalse
            (Get-PSGPOWmiQueryTemplate -Id Workstations, Servers | Test-PSGPOWmiFilter).Applies | Should -BeFalse -Because 'a computer is not both'
            { Test-PSGPOWmiFilter -Query 'SELECT * FROM' } | Should -Throw -ExpectedMessage "The query 'SELECT * FROM' is not valid WQL*"
        }

        It 'Refuses to test a filter elsewhere than on Windows' -Skip:$IsWindows {
            { Test-PSGPOWmiFilter -Query 'SELECT * FROM Win32_OperatingSystem' } | Should -Throw -ExpectedMessage 'WMI is a service of Windows*'
        }
    }
}
