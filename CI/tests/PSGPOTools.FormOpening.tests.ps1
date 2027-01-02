#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# What Forms.json gives a form before its window is shown: a default, a list. Each window opens with it, and is then
# as if the value had been chosen in it: what depends on a field follows it. What the user chose to open the window
# (a lease, a Starter GPO, the type of a record) stays. Real windows on the sample directories. Skipped when the
# Avalonia runtime is not installed.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    $Rid = Get-PSGPOAvaloniaRid
    $AvaloniaMissing = -not (Get-PSGPOAvaloniaPath -Rid $Rid)

    BeforeAll {
        . (Join-Path $PSScriptRoot 'Fixtures' 'FormWindow.ps1')
        if (Get-PSGPOAvaloniaPath -Rid (Get-PSGPOAvaloniaRid)) { Initialize-PSGPOAvaloniaRuntime }
        $script:Shown = [System.Collections.Generic.List[object]]::new()
        $script:PSGPOFormInline = $true
        $script:GpoSample = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples'

        # The window of each form, as its console makes it. Its controls, its form and its window.
        $script:Maker = @{
            NewUser = { param($Directory) New-PSGPONewObjectWindow -Directory $Directory -Kind User -Container $script:Paris }
            NewGroup = { param($Directory) New-PSGPONewObjectWindow -Directory $Directory -Kind Group -Container $script:Paris }
            NewComputer = { param($Directory) New-PSGPONewObjectWindow -Directory $Directory -Kind Computer -Container $script:Paris }
            NewContact = { param($Directory) New-PSGPONewObjectWindow -Directory $Directory -Kind Contact -Container $script:Paris }
            NewOrganizationalUnit = { param($Directory) New-PSGPONewObjectWindow -Directory $Directory -Kind OrganizationalUnit -Container $script:Paris }
            ResetPassword = { param($Directory) New-PSGPOResetPasswordWindow -Directory $Directory -Account @($Directory.FindObjects('DC=hardenbox,DC=labo', '', @('User'), $false, 500) | Where-Object { $_ -is [GPOToolsUser] })[0] }
            NewDirectoryEntry = { param($Directory) New-PSGPODirectoryEntryWindow -Directory $Directory -Parent $script:Paris -OnCreated {} }
            DelegationRole = { param($Directory) New-PSGPODelegationRoleWindow -Directory $Directory }
            PasswordSettings = { param($Directory) New-PSGPOPasswordPolicyEditorWindow -Store (New-PSGPOMemoryPasswordPolicyStore -Directory $Directory) }
            DnsRecord = { param($Directory) New-PSGPODnsRecordWindow -Directory $Directory -Zone @($Directory.GetDnsZones() | Where-Object Kind -EQ 'Forward')[0] }
            DnsZone = { param($Directory) New-PSGPODnsZoneWindow -Directory $Directory }
            DhcpScope = { param($Directory) New-PSGPODhcpScopeWindow -DhcpServer @(Get-PSGPODhcpServer -Directory $Directory)[0] }
            DhcpReservation = { param($Directory) New-PSGPODhcpReservationWindow -Scope @(@(Get-PSGPODhcpServer -Directory $Directory)[0].GetScopes())[0] }
            DhcpExclusion = { param($Directory) New-PSGPODhcpFieldWindow -Title 'T' -Message 'M' -Field @{ Label = 'First:'; Value = '' }, @{ Label = 'Second:'; Value = '' } -OnAccept {} -FormName 'DhcpExclusion' -Directory $Directory }
            DhcpOption = { param($Directory) New-PSGPODhcpOptionWindow -DhcpServer @(Get-PSGPODhcpServer -Directory $Directory)[0] }
            DhcpPolicy = { param($Directory) $Server = @(Get-PSGPODhcpServer -Directory $Directory)[0]; New-PSGPODhcpPolicyWindow -DhcpServer $Server -Scope @($Server.GetScopes())[0] }
            DhcpClass = { param($Directory) New-PSGPODhcpClassWindow -DhcpServer @(Get-PSGPODhcpServer -Directory $Directory)[0] }
            DhcpDefinition = { param($Directory) New-PSGPODhcpDefinitionWindow -DhcpServer @(Get-PSGPODhcpServer -Directory $Directory)[0] }
            Site = { param($Directory) New-PSGPOSiteObjectWindow -Directory $Directory -Kind Site }
            Subnet = { param($Directory) New-PSGPOSiteObjectWindow -Directory $Directory -Kind Subnet }
            SiteLink = { param($Directory) New-PSGPOSiteObjectWindow -Directory $Directory -Kind SiteLink -Context 'IP' }
        }

        # A window made as its console does, shown; what it throws stops the test.
        function New-TestWindow {
            param($Directory, [string]$Form, [object[]]$Field)
            $Fields = @($Field | ForEach-Object { $_ | ConvertTo-Json -Compress -Depth 5 }) -join ', '
            $Directory.WriteFormFile([System.Text.Encoding]::UTF8.GetBytes("{ `"version`": 1, `"forms`": { `"$Form`": { `"fields`": [ $Fields ] } } }"))
            Clear-PSGPOFormState
            $Window = & $script:Maker[$Form] $Directory
            $script:Shown.Add($Window)
            $Window.Show()
            Invoke-UiLoop -TimeoutMilliseconds 1
            $Window
        }

        # What the window shows of each of its controls. The passwords made at random are left out.
        function Get-TestLook {
            param($Window)
            $Look = [ordered]@{}
            $Ui = if ($Window.Tag.Controls) { $Window.Tag.Controls } else { $Window.Tag.Ui }
            foreach ($Name in $Ui.Keys) {
                $Control = $Ui[$Name]
                if ($Control -isnot [Avalonia.Controls.Control] -or $Control -is [Avalonia.Controls.Window] -or $Name -like '*Password*TextBox' -or $Name -like '*Confirm*TextBox') { continue }
                $Value = if ($Control -is [Avalonia.Controls.NumericUpDown]) { $Control.Value }
                elseif ($Control -is [Avalonia.Controls.Primitives.ToggleButton]) { $Control.IsChecked }
                elseif ($Control -is [Avalonia.Controls.ComboBox]) { "$($Control.SelectedIndex) $($Control.SelectedItem)" }
                elseif ($Control -is [Avalonia.Controls.TextBox] -or $Control -is [Avalonia.Controls.TextBlock]) { $Control.Text }
                $Look[$Name] = "$($Control.IsVisible) $($Control.IsEnabled) [$Value]"
            }
            $Look
        }

        # Other values than the one the field has: those a default can give.
        function Get-TestValue {
            param($Field)
            $Now = Get-PSGPOFormValue -Field $Field
            switch ($Field.Kind) {
                'Check' { -not $Now }
                'Radio' { $Field.Spec.Values | Where-Object { $_ -ne $Now } }
                'Choice' { $Names = Get-PSGPOFormChoiceName -Field $Field; $Names | Where-Object { $_ -ne $Now } | Select-Object -First 8 }
                'Number' { if ("$Now" -eq '3') { 4 } else { 3 } }
                'Text' { '10.9.8.7' }
            }
        }
    }

    AfterAll {
        $script:PSGPOFormInline = $false
        Remove-PSGPOFormWorker
        Clear-PSGPOFormState
    }

    Describe 'A window with a default of Forms.json' -Skip:$AvaloniaMissing {
        AfterEach { Close-TestWindow }

        BeforeDiscovery {
            $Opened = 'NewUser', 'NewGroup', 'NewComputer', 'NewContact', 'NewOrganizationalUnit', 'ResetPassword', 'NewDirectoryEntry', 'DelegationRole', 'PasswordSettings',
            'DnsRecord', 'DnsZone', 'DhcpScope', 'DhcpReservation', 'DhcpExclusion', 'DhcpOption', 'DhcpPolicy', 'DhcpClass', 'DhcpDefinition', 'Site', 'Subnet', 'SiteLink'
        }

        It 'Opens <_> with each default, as if it was chosen there' -ForEach $Opened {
            $Form = $_
            # Nothing is created: one directory for all.
            $Directory = New-TestDirectory
            $First = New-TestWindow -Directory $Directory -Form $Form -Field @{ field = (Get-PSGPOFormCatalog)[$Form].Fields[0].Name; label = 'L' }
            # The texts and the numbers together; the boxes and the choices, which show and hide the others, one at a time.
            $Typed = [ordered]@{}
            # Those of a new object: the other fields are of its properties, and have no default.
            $Cases = @(foreach ($Field in @($First.Tag.Form.Fields.Values | Where-Object { -not $_.Spec.EditOnly })) {
                    if ($Field.Kind -in 'Text', 'Number') { $Typed[$Field.Name] = Get-TestValue -Field $Field; continue }
                    foreach ($Value in @(Get-TestValue -Field $Field)) { @{ Kind = $Field.Kind; Values = [ordered]@{ $Field.Name = $Value } } }
                })
            if ($Typed.Count) { $Cases += @{ Kind = 'Text'; Values = $Typed } }
            $Cases.Count | Should -BeGreaterThan 0
            Close-TestWindow
            foreach ($Case in $Cases) {
                $What = "$Form with $(@($Case.Values.Keys | ForEach-Object { "$_ = $($Case.Values[$_])" }) -join ', ')"
                $Chosen = New-TestWindow -Directory $Directory -Form $Form -Field @($Case.Values.Keys | ForEach-Object { @{ field = $_; label = 'L' } })
                foreach ($Name in $Case.Values.Keys) { Set-PSGPOFormValue -Field $Chosen.Tag.Form.Fields[$Name] -Value $Case.Values[$Name] | Should -BeTrue -Because $What }
                $Expected = Get-TestLook -Window $Chosen
                # With a list too, for a choice.
                foreach ($List in @($false; if ($Case.Kind -eq 'Choice') { $true })) {
                    $Fields = @(foreach ($Name in $Case.Values.Keys) { $Field = @{ field = $Name; label = 'L'; default = $Case.Values[$Name] }; if ($List) { $Field.list = @($Case.Values[$Name]) }; $Field })
                    $Window = try { New-TestWindow -Directory $Directory -Form $Form -Field $Fields } catch { throw "$What does not open: $($_.Exception.Message)" }
                    $Look = Get-TestLook -Window $Window
                    foreach ($Name in $Case.Values.Keys) { Get-PSGPOFormValue -Field $Window.Tag.Form.Fields[$Name] | Should -Be $Case.Values[$Name] -Because $What }
                    @(foreach ($Name in $Expected.Keys) { if ($Look[$Name] -cne $Expected[$Name]) { "$Name is $($Look[$Name]), not $($Expected[$Name])" } }) -join '; ' | Should -BeNullOrEmpty -Because $What
                }
                Close-TestWindow
            }
        }
    }

    Describe 'What the user chose to open a window' -Skip:$AvaloniaMissing {
        AfterEach { Close-TestWindow }

        It 'Keeps the type of New Host and New Alias, which the window does not ask' {
            $Directory = New-TestDirectory -Form 'DnsRecord' -Fields '{ "field": "type", "default": "TXT", "list": [ "TXT", "MX" ] }, { "field": "timeToLive", "default": 300 }'
            $Zone = @($Directory.GetDnsZones() | Where-Object Kind -EQ 'Forward')[0]
            foreach ($Type in 'A', 'CNAME') {
                $Window = New-PSGPODnsRecordWindow -Directory $Directory -Zone $Zone -Type $Type
                $script:Shown.Add($Window)
                $Window.Tag.Type | Should -Be $Type
                $Window.Tag.Ui.recordTypeComboBox.SelectedIndex | Should -Be $script:PSGPODnsWritableType.IndexOf($Type)
                $Window.Tag.Ui.recordTtlUpDown.Value | Should -Be 300
            }
            # Other New Records asks it: the default is chosen, in the list of the domain.
            $Window = New-PSGPODnsRecordWindow -Directory $Directory -Zone $Zone
            $script:Shown.Add($Window)
            $Window.Tag.Type | Should -Be 'TXT'
        }

        It 'Keeps a reverse lookup zone' {
            $Directory = New-TestDirectory -Form 'DnsZone' -Fields '{ "field": "direction", "default": "Forward" }'
            $Window = New-PSGPODnsZoneWindow -Directory $Directory -Reverse
            $script:Shown.Add($Window)
            $Window.Tag.Ui.zoneReverseRadio.IsChecked | Should -BeTrue
            $Window.Tag.Ui.zoneForwardRadio.IsChecked | Should -BeFalse
        }

        It 'Keeps the name and the addresses of a lease, and gives the name it does not have' {
            $Directory = New-TestDirectory -Form 'DhcpReservation' -Fields '
                { "field": "name", "default": { "command": "''PC-'' + $Request.macAddress" } }, { "field": "address", "default": "10.9.8.7", "list": [ "10.9.8.7", "10.9.8.8" ] },
                { "field": "macAddress", "default": "00-00-00-00-00-00" }, { "field": "description", "default": "Made from a lease" }'
            $Scope = @(@(Get-PSGPODhcpServer -Directory $Directory)[0].GetScopes())[0]
            $Lease = [GPOToolsDhcpLease]@{ IPAddress = '192.168.250.42'; HostName = 'pc42.hardenbox.labo'; ClientId = '00-15-5d-01-02-03' }
            $Window = New-PSGPODhcpReservationWindow -Scope $Scope -Lease $Lease
            $script:Shown.Add($Window)
            $Ui = $Window.Tag.Ui
            $Ui.reservationNameTextBox.Text | Should -Be 'pc42'
            $Ui.reservationAddressTextBox.Text | Should -Be '192.168.250.42'
            Get-TestList $Window.Tag.Form.Fields.address | Should -Contain '192.168.250.42' -Because 'it is shown with the values of the list'
            $Window.Tag.Form.Fields.address.Link.Box.SelectedItem | Should -Be '192.168.250.42'
            $Ui.reservationClientTextBox.Text | Should -Be '00-15-5d-01-02-03'
            $Ui.reservationDescriptionTextBox.Text | Should -Be 'Made from a lease'
            $Lease.HostName = ''
            $Window = New-PSGPODhcpReservationWindow -Scope $Scope -Lease $Lease
            $script:Shown.Add($Window)
            $Window.Tag.Ui.reservationNameTextBox.Text | Should -Be 'PC-00-15-5d-01-02-03'
            # Without a lease, the defaults.
            $Window = New-PSGPODhcpReservationWindow -Scope $Scope
            $script:Shown.Add($Window)
            $Window.Tag.Ui.reservationAddressTextBox.Text | Should -Be '10.9.8.7'
            $Window.Tag.Ui.reservationClientTextBox.Text | Should -Be '00-00-00-00-00-00'
        }
    }

    # What a window would write that nobody chose, or that nobody sees.
    Describe 'What a window writes with the lists and the hidden fields of Forms.json' -Skip:$AvaloniaMissing {
        AfterEach { Close-TestWindow }

        It 'Gives the numbers of a password settings object a value of their list, never 0' {
            $Directory = New-TestDirectory
            foreach ($Case in @(
                    @{ Form = 'PasswordSettings'; Read = { param($Window) Get-PSGPOPasswordPolicyEditorPolicy -State $Window.Tag } }
                )) {
                $Window = New-TestWindow -Directory $Directory -Form $Case.Form -Field @(
                    @{ field = 'minimumLength'; list = 12, 14, 16 }, @{ field = 'maximumAge'; list = 90, 180 }, @{ field = 'historyCount'; default = @{ command = 'if ($false) { 5 }' } }
                    @{ field = 'precedence'; list = 10, 20 }, @{ field = 'minimumAge'; list = @{ command = "throw 'No list'" } })
                $Fields = $Window.Tag.Form.Fields
                $Fields.minimumLength.Control.Value | Should -Be 12 -Because $Case.Form
                Get-TestList $Fields.minimumLength | Should -Be @('12', '14', '16') -Because 'no length would be a length of 0'
                $Fields.minimumLength.Link.Box.SelectedIndex | Should -Be 0
                $Fields.maximumAge.Control.Value | Should -Be 90
                $Fields.historyCount.Control.Value | Should -Be 24 -Because 'the command gives nothing: the one of the window'
                # It starts without a precedence: it is chosen.
                $Fields.precedence.Control.Value | Should -BeNullOrEmpty
                Get-TestList $Fields.precedence | Should -Be @('', '10', '20')
                Get-PSGPOFormProblem -Form $Window.Tag.Form | Should -BeLike '*No list' -Because 'no age would be an age of 0'
                if ($Case.Read) {
                    $Policy = & $Case.Read $Window
                    $Policy.MinPasswordLength | Should -Be 12
                    $Policy.MaxPasswordAge.TotalDays | Should -Be 90
                }
                Close-TestWindow
            }
            $Window = New-TestWindow -Directory $Directory -Form 'DnsRecord' -Field @{ field = 'timeToLive'; list = 300, 86400 }
            $Window.Tag.Ui.recordTtlUpDown.Value | Should -Be 300
        }

        It 'Does not keep the number a command gave for another name' {
            $Window = New-TestWindow -Directory (New-TestDirectory) -Form 'DnsRecord' -Field @{ field = 'timeToLive'; readOnly = $true; list = 300, 600, 900; default = @{ command = 'if ($Request.name -eq ''printer'') { 900 }' } }
            $Fields = $Window.Tag.Form.Fields
            foreach ($Case in @('server', 300), @('printer', 900), @('server', 300), @('web', 300)) {
                $Fields.name.Control.Text = $Case[0]
                $Window.Tag.Ui.recordTtlUpDown.Value | Should -Be $Case[1] -Because $Case[0]
            }
            # One that is not in the list is an error, also when another one was chosen before the field is read only.
            $Window = New-TestWindow -Directory (New-TestDirectory) -Form 'DnsRecord' -Field @{ field = 'timeToLive'; readOnly = @{ command = '$Request.name -eq ''printer''' }; list = 300, 600; default = @{ command = 'if ($Request.name -like ''p*'') { 900 }' } }
            $Fields = $Window.Tag.Form.Fields
            $Fields.timeToLive.Link.Box.SelectedIndex = 1
            $Fields.name.Control.Text = 'p'
            $Window.Tag.Ui.recordTtlUpDown.Value | Should -Be 600 -Because 'it was chosen'
            $Fields.name.Control.Text = 'printer'
            Get-PSGPOFormProblem -Form $Window.Tag.Form | Should -BeLike '*does not have the value 900.'
        }

        It 'Gives a number its value back once its list, empty or not read before, has one' {
            $global:PSGPOTestFailure = $true
            try {
                $Form = (New-TestWindow -Directory (New-TestDirectory) -Form 'SiteLink' -Field @(
                        @{ field = 'cost'; list = @{ command = 'if ($Request.description -eq ''WAN'') { 500, 1000 } elseif ($Request.description) { 50, 100 }' } }
                        @{ field = 'replicationInterval'; list = @{ command = 'if ($global:PSGPOTestFailure) { throw ''No server'' }; 60, 180' }; readOnly = @{ command = '$Request.description -eq ''Managed''' } }
                    )).Tag.Form
                $Cost = $Form.Fields.cost
                Get-PSGPOFormProblem -Form $Form | Should -BeLike '* is required.' -Because 'there is nothing to choose'
                $global:PSGPOTestFailure = $false
                Invoke-Click $Form.Fields.replicationInterval.Link.Retry
                $Form.Fields.replicationInterval.Link.Box.SelectedItem | Should -Be '180'
                foreach ($Case in @(@('LAN', '100'), @('WAN', '500'), @('Managed', '100'))) {
                    $Form.Fields.description.Control.Text = $Case[0]
                    $Cost.Link.Box.SelectedItem | Should -Be $Case[1] -Because $Case[0]
                    [string][int]$Cost.Control.Value | Should -Be $Case[1]
                }
                [int]$Form.Fields.replicationInterval.Control.Value | Should -Be 180
                Get-PSGPOFormProblem -Form $Form | Should -BeNullOrEmpty
            } finally { Remove-Variable -Name PSGPOTestFailure -Scope Global }
        }

        It 'Says nothing when the command of a default gives nothing: the list chooses' {
            $Form = (New-TestWindow -Directory (New-TestDirectory) -Form 'DhcpScope' -Field @(
                    @{ field = 'leaseHours'; readOnly = $true; list = @{ command = '1, 12' }; default = @{ command = 'if ($Request.description -eq ''Long'') { 12 } elseif ($Request.description) { 7 }' } }
                )).Tag.Form
            $Hours = $Form.Fields.leaseHours
            [int]$Hours.Control.Value | Should -Be 1
            $Hours.Link.Message.IsVisible | Should -BeFalse
            $Form.Fields.description.Control.Text = 'Long'
            [int]$Hours.Control.Value | Should -Be 12
            # One it gives and the list does not have is still said.
            $Form.Fields.description.Control.Text = 'Other'
            $Hours.Link.MessageText.Text | Should -BeLike '*does not have the value 7.'
        }

        It 'Knows the name of the only choice of a list' {
            $Directory = New-TestDirectory
            $Topology = $Directory.GetReplicationTopology()
            $Server = @($Topology.Servers | Where-Object { $_.IsDomainController })[0]
            $Other = @($Topology.Servers | Where-Object { $_.IsDomainController -and $_.DistinguishedName -ne $Server.DistinguishedName })[0]
            $Name = "$($Other.Name) ($($Other.Site))"
            $Topology.Servers = @($Server, $Other)
            $Directory | Add-Member -MemberType ScriptMethod -Name GetReplicationTopology -Value { $script:TestTopology } -Force
            $script:TestTopology = $Topology
            foreach ($Change in @{ list = @($Name) }, @{ default = $Name }) {
                $Directory.WriteFormFile([System.Text.Encoding]::UTF8.GetBytes((@{ version = 1; forms = @{ SiteConnection = @{ fields = @(@{ field = 'fromServer' } + $Change) } } } | ConvertTo-Json -Depth 8)))
                Clear-PSGPOFormState
                $Window = New-PSGPOSiteObjectWindow -Directory $Directory -Kind Connection -Context $Server
                $script:Shown.Add($Window)
                $Window.Show()
                $Field = $Window.Tag.Form.Fields.fromServer
                @($Field.Control.Items).Count | Should -Be 1
                Get-PSGPOFormValue -Field $Field | Should -Be $Name
                Get-PSGPOFormProblem -Form $Window.Tag.Form | Should -BeNullOrEmpty
                $Field.Link.Message.IsVisible | Should -BeFalse
            }
            # A command reads it whole too: a DHCP server whose options have no vendor class.
            $script:TestDefinition = @(@(Get-PSGPODhcpServer -Directory (New-TestDirectory))[0].ReadOptionDefinitions() | Where-Object { -not $_.VendorClass })
            Mock Get-PSGPOMemoryDhcpOptionDefinition { $script:TestDefinition }
            $Window = New-TestWindow -Directory (New-TestDirectory) -Form 'DhcpOption' -Field @{ field = 'option'; default = @{ command = 'if ($Request.vendorClass -eq ''DHCP Standard Options'') { ''015 DNS Domain Name'' } else { ''006 DNS Servers'' }' } }
            @($Window.Tag.Ui.optionVendorComboBox.Items).Count | Should -Be 1
            Get-PSGPOFormValue -Field $Window.Tag.Form.Fields.option | Should -Be '015 DNS Domain Name'
        }

        It 'Locks and hides both choices of the lockout duration, and gives back the one it started with' {
            $Directory = New-TestDirectory
            foreach ($Form in 'PasswordSettings') {
                $Window = New-TestWindow -Directory $Directory -Form $Form -Field @{ field = 'lockoutDuration'; readOnly = $true; default = 30 }
                $Ui = $Window.Tag.Ui
                $Prefix = if ($Form -eq 'PasswordSettings') { 'editorLock' } else { 'lock' }
                $For = $Ui["$($Prefix)ForDurationRadio"]
                $Until = $Ui["$($Prefix)UntilUnlockRadio"]
                $Lockout = $Window.Tag.Form.Fields.enforceLockout.Control
                $Lockout.IsChecked = $true
                @($For.IsEffectivelyEnabled, $Until.IsEffectivelyEnabled) | Should -Be @($false, $false) -Because $Form
                Close-TestWindow
                $Window = New-TestWindow -Directory $Directory -Form $Form -Field @{ field = 'lockoutDuration'; visible = @{ command = "`$Request.description -ne 'Hide'" } }
                $Ui = $Window.Tag.Ui
                $For = $Ui["$($Prefix)ForDurationRadio"]
                $Until = $Ui["$($Prefix)UntilUnlockRadio"]
                $Until.IsChecked = $true
                $For.IsChecked | Should -BeFalse -Because 'they are still one choice'
                $Window.Tag.Form.Fields.description.Control.Text = 'Hide'
                @($For.IsEffectivelyVisible, $Until.IsEffectivelyVisible) | Should -Be @($false, $false)
                $For.IsChecked | Should -BeTrue
                $Until.IsChecked | Should -BeFalse
                Close-TestWindow
            }
        }

        It 'Gives back the schedule and the sites of a site link that are hidden' {
            $Directory = New-TestDirectory -Form 'SiteLink' -Fields '
                { "field": "schedule", "visible": { "command": "$Request.cost -lt 500" } }, { "field": "sites", "readOnly": { "command": "$Request.cost -ge 500" } }'
            $Link = @($Directory.ReadReplicationTopology().SiteLinks)[0]
            $Window = New-PSGPOSiteObjectWindow -Directory $Directory -Kind SiteLink -Item $Link
            $script:Shown.Add($Window)
            $Window.Show()
            $State = $Window.Tag
            $Schedule = @($State.Fields | Where-Object { $_.Key -eq 'Schedule' })[0]
            $Shown = $Schedule.Summary.Text
            # As the editor of the schedule does: no replication at all.
            $Changed = [GPOToolsReplicationSchedule]::new()
            for ($Hour = 0; $Hour -lt $Changed.Hours.Count; $Hour++) { $Changed.Hours[$Hour] = 0 }
            Set-PSGPOSiteFormSchedule -Field $Schedule -Schedule $Changed
            $Box = @($State.Controls.Site.Tag.Children)[0]
            $Was = $Box.IsChecked
            $Box.IsChecked = -not $Was
            @((Get-PSGPOSiteObjectWindowSetting -State $State).Keys | Sort-Object) | Should -Be @('Schedule', 'Site')
            $State.Controls.Cost.Value = 600
            $Schedule.Summary.Text | Should -Be $Shown
            $Box.IsChecked | Should -Be $Was
            @((Get-PSGPOSiteObjectWindowSetting -State $State).Keys) | Should -Be @('Cost')
        }

        It 'Gives back the operator of a condition that is hidden' {
            $Directory = New-TestDirectory
            $Window = New-TestWindow -Directory $Directory -Form 'DhcpPolicy' -Field @{ field = 'vendorClass'; visible = @{ command = "`$Request.name -ne 'Hide'" } }
            $Ui = $Window.Tag.Ui
            $Ui.policyVendorClassTextBox.Text = 'MSFT 5.0'
            $Ui.policyVendorClassOperatorComboBox.SelectedIndex = 1
            $Ui.policyNameTextBox.Text = 'Hide'
            $Ui.policyVendorClassTextBox.Text | Should -BeNullOrEmpty
            $Ui.policyVendorClassOperatorComboBox.SelectedIndex | Should -Be 0
        }

        It 'Keeps the values the window gives an option a command chose, and the option of the command in another class' {
            $Directory = New-TestDirectory -Form 'DhcpOption' -Fields '
                { "field": "option", "default": { "command": "if ($Request.vendorClass -eq ''Phones'') { ''002 Phone B'' } else { ''006 DNS Servers'' }" } },
                { "field": "value", "readOnly": { "command": "$Request.option -like ''006*''" } }'
            $Server = @(Get-PSGPODhcpServer -Directory $Directory)[0]
            $script:TestDefinition = @($Server.ReadOptionDefinitions()) + @(
                [GPOToolsDhcpOptionDefinition]@{ OptionId = 1; Name = 'Phone A'; Type = 'String'; VendorClass = 'Phones' }
                [GPOToolsDhcpOptionDefinition]@{ OptionId = 2; Name = 'Phone B'; Type = 'String'; VendorClass = 'Phones' })
            Mock Get-PSGPOMemoryDhcpOptionDefinition { $script:TestDefinition }
            $Window = New-PSGPODhcpOptionWindow -DhcpServer $Server -Current @([GPOToolsDhcpOption]@{ OptionId = 6; Name = 'DNS Servers'; Type = 'IPv4Address'; Value = @('10.0.0.10') })
            $script:Shown.Add($Window)
            $Window.Show()
            $Fields = $Window.Tag.Form.Fields
            Get-PSGPOFormValue -Field $Fields.option | Should -Be '006 DNS Servers'
            $Fields.value.ReadOnly | Should -BeTrue
            $Window.Tag.Ui.optionValueTextBox.Text | Should -Be '10.0.0.10'
            # The window chooses the first option of the class itself: nobody chose it.
            $Window.Tag.Ui.optionVendorComboBox.SelectedIndex = [array]::IndexOf($Window.Tag.Ui.optionVendorComboBox.Tag, 'Phones')
            Get-PSGPOFormValue -Field $Fields.option | Should -Be '002 Phone B'
            # One the user chooses stays.
            $Window.Tag.Ui.optionComboBox.SelectedIndex = 0
            $null = Start-PSGPOFormRule -Rule $Fields.option.Rules.default
            Get-PSGPOFormValue -Field $Fields.option | Should -Be '001 Phone A'
        }

        It 'Keeps the option the window chooses in another class, the first one not set, when a command gives none' {
            $Directory = New-TestDirectory -Form 'DhcpOption' -Fields '{ "field": "option", "default": { "command": "if ($Request.vendorClass -ne ''Phones'') { ''006 DNS Servers'' }" } }'
            $Server = @(Get-PSGPODhcpServer -Directory $Directory)[0]
            $script:TestDefinition = @($Server.ReadOptionDefinitions()) + @(
                [GPOToolsDhcpOptionDefinition]@{ OptionId = 1; Name = 'Phone A'; Type = 'String'; VendorClass = 'Phones' }
                [GPOToolsDhcpOptionDefinition]@{ OptionId = 2; Name = 'Phone B'; Type = 'String'; VendorClass = 'Phones' })
            Mock Get-PSGPOMemoryDhcpOptionDefinition { $script:TestDefinition }
            $Window = New-PSGPODhcpOptionWindow -DhcpServer $Server -Current @([GPOToolsDhcpOption]@{ OptionId = 1; Name = 'Phone A'; Type = 'String'; VendorClass = 'Phones'; Value = @('already set') })
            $script:Shown.Add($Window)
            $Window.Show()
            $Option = $Window.Tag.Form.Fields.option
            $Vendor = $Window.Tag.Ui.optionVendorComboBox
            foreach ($Turn in 1, 2) {
                Get-PSGPOFormValue -Field $Option | Should -Be '006 DNS Servers'
                $Vendor.SelectedIndex = [array]::IndexOf($Vendor.Tag, 'Phones')
                Get-PSGPOFormValue -Field $Option | Should -Be '002 Phone B'
                # The command answers after the window has chosen.
                $null = Start-PSGPOFormRule -Rule $Option.Rules.default
                Get-PSGPOFormValue -Field $Option | Should -Be '002 Phone B'
                $Window.Tag.Ui.optionValueTextBox.Text | Should -BeNullOrEmpty
                $Vendor.SelectedIndex = 0
                $null = Start-PSGPOFormRule -Rule $Option.Rules.default
            }
        }

        It 'Leaves no error under an option the command chose, once its class has it' {
            $Directory = New-TestDirectory -Form 'DhcpOption' -Fields '
                { "field": "option", "default": { "command": "''002 Phone B''" }, "readOnly": true }'
            $Server = @(Get-PSGPODhcpServer -Directory $Directory)[0]
            $script:TestDefinition = @($Server.ReadOptionDefinitions()) + @(
                [GPOToolsDhcpOptionDefinition]@{ OptionId = 1; Name = 'Phone A'; Type = 'String'; VendorClass = 'Phones' }
                [GPOToolsDhcpOptionDefinition]@{ OptionId = 2; Name = 'Phone B'; Type = 'String'; VendorClass = 'Phones' })
            Mock Get-PSGPOMemoryDhcpOptionDefinition { $script:TestDefinition }
            $Window = New-PSGPODhcpOptionWindow -DhcpServer $Server -Current @()
            $script:Shown.Add($Window)
            $Window.Show()
            $Option = $Window.Tag.Form.Fields.option
            $Vendor = $Window.Tag.Ui.optionVendorComboBox
            $Option.Link.MessageText.Text | Should -BeLike '*does not have the value 002 Phone B.'
            $Vendor.SelectedIndex = [array]::IndexOf($Vendor.Tag, 'Phones')
            Get-PSGPOFormValue -Field $Option | Should -Be '002 Phone B'
            $Option.Link.Message.IsVisible | Should -BeFalse
            Get-PSGPOFormProblem -Form $Window.Tag.Form | Should -Not -BeLike '*Phone B*'
            # Another class does not have it: an error again.
            $Vendor.SelectedIndex = 0
            $Option.Link.Message.IsVisible | Should -BeTrue
            Get-PSGPOFormProblem -Form $Window.Tag.Form | Should -BeLike '*does not have the value 002 Phone B.'
        }

        It 'Keeps the value of Forms.json for a DHCP option where nobody sees or changes it, whatever the window writes' -ForEach @(
            @{ Key = 'visible'; Value = 'false' }
            @{ Key = 'readOnly'; Value = 'true' }
        ) {
            $Directory = New-TestDirectory -Form 'DhcpOption' -Fields "{ `"field`": `"value`", `"$Key`": $Value, `"default`": `"10.0.0.53`" }"
            $Server = @(Get-PSGPODhcpServer -Directory $Directory)[0]
            $Window = New-PSGPODhcpOptionWindow -DhcpServer $Server -Current @(
                [GPOToolsDhcpOption]@{ OptionId = 6; Name = 'DNS Servers'; Type = 'IPv4Address'; Value = @('10.0.0.10') }
                [GPOToolsDhcpOption]@{ OptionId = 3; Name = 'Router'; Type = 'IPv4Address'; Value = @('10.0.0.1') })
            $script:Shown.Add($Window)
            $Window.Show()
            $Ui = $Window.Tag.Ui
            foreach ($Option in '003*', '006*', '003*') {
                $Ui.optionComboBox.SelectedIndex = [array]::IndexOf([bool[]]@($Ui.optionComboBox.Items | ForEach-Object { $_ -like $Option }), $true)
                $Ui.optionComboBox.SelectedItem | Should -BeLike $Option
                $Ui.optionValueTextBox.Text | Should -Be '10.0.0.53' -Because $Option
            }
        }

        It 'Does not offer another name to a DNS record that exists' {
            $Directory = New-TestDirectory -Form 'DnsRecord' -Fields '{ "field": "name", "list": [ "www", "mail" ] }'
            $Zone = @($Directory.GetDnsZones() | Where-Object Kind -EQ 'Forward')[0]
            $Record = @($Directory.ReadDnsRecords($Zone) | Where-Object { $_.Type -eq 'A' -and $_.Name -ne '@' })[0]
            $Window = New-PSGPODnsRecordWindow -Directory $Directory -Zone $Zone -Record $Record
            $script:Shown.Add($Window)
            $Window.Show()
            $Box = $Window.Tag.Form.Fields.name.Link.Box
            $Box.IsEnabled | Should -BeFalse
            $Box.SelectedItem | Should -Be $Record.Name
            $Window = New-PSGPODnsRecordWindow -Directory $Directory -Zone $Zone -Type A
            $script:Shown.Add($Window)
            $Window.Tag.Form.Fields.name.Link.Box.IsEnabled | Should -BeTrue
        }
    }

    # The forms of the window of Group Policy Management: a panel of one window, which stays.
    Describe 'The forms of Group Policy Management with Forms.json' -Skip:$AvaloniaMissing {
        BeforeAll {
            function Get-DomainNode {
                param($Ui, [string[]]$Path)
                $Node = @($Ui.domainTreeView.ItemsSource)[0]
                foreach ($Header in $Path) {
                    $Node = $Node.Children | Where-Object Header -Like $Header | Select-Object -First 1
                    if (-not $Node) { throw "No node '$Header' in the domain tree: $($Ui.domainTreeView.ItemsSource.Children.Header -join ', ')." }
                }
                $Node
            }
            function Invoke-MenuClick { param($Control) $Control.RaiseEvent([Avalonia.Interactivity.RoutedEventArgs]::new([Avalonia.Controls.MenuItem]::ClickEvent)) }
            function Set-TestForm {
                param($Directory, [string]$Json)
                $Directory.FormBytes = [System.Text.Encoding]::UTF8.GetBytes("{ `"version`": 1, `"forms`": { $Json } }")
                Clear-PSGPOFormState
            }
            function New-TestWorkflow {
                param([switch]$Approver)
                [pscustomobject]@{
                    Enabled = $true; Problem = $null; IsApprover = [bool]$Approver; IsCreator = -not $Approver
                    Approvers = @('Domain Admins'); ApproverSids = @('S-1-5-21-1-2-3-512'); Creators = @('GPO-Tier1-Admins'); CreatorSids = @('S-1-5-21-1-2-3-1123')
                    AccountCreatorSids = @(); ApprovedOwner = 'Domain Admins'; ApprovedOwnerSid = 'S-1-5-21-1-2-3-512'; CreatorRights = 'EditSettings'
                }
            }
        }
        BeforeEach {
            $script:SettingsBefore = $env:PSGPOTOOLS_SETTINGS_PATH
            $env:PSGPOTOOLS_SETTINGS_PATH = Join-Path $TestDrive "settings-$([guid]::NewGuid()).json"
            $script:Backups = Join-Path $TestDrive "backups-$([guid]::NewGuid())"
            Set-PSGPOUserSetting -Values @{ BackupPath = $script:Backups }
            $Directory = Import-PSGPODirectory -Path (Join-Path $script:GpoSample 'Directory.sample.json')
        }
        AfterEach { $env:PSGPOTOOLS_SETTINGS_PATH = $script:SettingsBefore }

        It 'Gives a new GPO its defaults, keeps the Starter GPO it is made from, and makes no group for a creator' {
            Set-TestForm $Directory '"NewGpo": { "fields": [ { "field": "name", "label": "GPO", "default": "C - Forms" }, { "field": "status", "default": "UserOnly" }, { "field": "template", "default": "Empty GPO" }, { "field": "createGroups", "default": true } ] },
                "CopyGpo": { "fields": [ { "field": "permissions", "default": "Preserve" } ] }'
            $null = New-PSGPOStarterGpo -Directory $Directory -Name 'Baseline' -Confirm:$false
            Start-PSGPOManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'Starter GPOs*'
                Invoke-UiLoop -Until { -not $Ui.operationBanner.IsVisible }
                $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'Sites', 'Lyon', 'Users'
                Invoke-MenuClick $Ui.createLinkedGpoMenuItem
                $Ui.newGpoErrorTextBlock.Text | Should -BeNullOrEmpty
                $Ui.newGpoNameTextBox.Text | Should -Be 'C - Forms'
                $Ui.newGpoStatusComboBox.SelectedItem.Tag | Should -Not -Be '0'
                $Ui.newGpoGroupsCheckBox.IsChecked | Should -BeTrue
                $Ui.newGpoGroupsPanel.IsVisible | Should -BeTrue -Because 'the box that opens it is checked'
                $Ui.newGpoGroupsTextBlock.Text | Should -BeLike '*C - Forms*' -Because 'the groups have the name of the default'

                # From a Starter GPO: that one, whatever the default.
                $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'Starter GPOs*', 'Baseline*'
                Invoke-MenuClick $Ui.newGpoFromStarterMenuItem
                $Ui.newGpoTemplateComboBox.SelectedItem | Should -Be 'Starter GPO: Baseline'

                # A creator: no group is made, which the approval does; nor are the permissions of another GPO kept.
                $Ui.Directory.Account = 'HARDENBOX\tech1'
                $Ui.Directory.Workflow = New-TestWorkflow
                $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'Sites', 'Lyon', 'Users'
                Invoke-MenuClick $Ui.createLinkedGpoMenuItem
                $Ui.newGpoGroupsCheckBox.IsVisible | Should -BeFalse
                $Ui.newGpoGroupsPanel.IsVisible | Should -BeFalse
                Invoke-Click $Ui.newGpoCreateButton
                $Ui.Directory.FindGpo('C - Forms').ApprovalState | Should -Be 'Pending'
                $Ui.directoryResultTextBlock.Text | Should -Not -BeLike '*groups*'
                $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'Group Policy Objects', 'U - Lyon - Printers'
                Invoke-MenuClick $Ui.gpoCopyMenuItem
                $Ui.gpoCopyPermissionComboBox.SelectedIndex | Should -Be 0
            }
        }

        It 'Approves a GPO for its own groups, not for the default of the form' {
            Set-TestForm $Directory '"ApproveGpo": { "fields": [ { "field": "applyTo", "default": "Domain Computers" }, { "field": "denyTo", "default": "Domain Guests" }, { "field": "creatorRights", "default": "ReadOnly" } ] }'
            $Gpo = $Directory.FindGpo('C - Servers - Security Baseline')
            $Gpo.ApprovalState = 'Pending'
            $Directory.Workflow = New-TestWorkflow -Approver
            $Directory.Account = 'HARDENBOX\admin'
            # Mocked here: the window calls it from its own scope, where a mock of the block below is not seen.
            $script:TestGroups = [pscustomobject]@{ Apply = $null; Deny = $null; Problem = $null }
            Mock Find-PSGPOFilteringGroup { $script:TestGroups }
            Start-PSGPOManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'Group Policy Objects', 'C - Servers - Security Baseline*'
                Invoke-MenuClick $Ui.approveGpoMenuItem
                $Ui.approveGpoApplyToTextBox.Text | Should -Be 'Domain Computers'
                $Ui.approveGpoDenyToTextBox.Text | Should -Be 'Domain Guests'
                $Ui.approveGpoRightsComboBox.SelectedItem.Tag | Should -Be 'ReadOnly'
                $script:TestGroups = [pscustomobject]@{ Apply = [pscustomobject]@{ Name = 'APPLY_Baseline' }; Deny = $null; Problem = $null }
                Invoke-MenuClick $Ui.approveGpoMenuItem
                $Ui.approveGpoApplyToTextBox.Text | Should -Be 'APPLY_Baseline'
                # A group of its name somebody else made: nothing is proposed.
                $script:TestGroups = [pscustomobject]@{ Apply = $null; Deny = $null; Problem = 'Not made by HMAD.' }
                Invoke-MenuClick $Ui.approveGpoMenuItem
                $Ui.approveGpoApplyToTextBox.Text | Should -BeNullOrEmpty
                $Ui.approveGpoDenyToTextBox.Text | Should -BeNullOrEmpty
                $Ui.approveGpoErrorTextBlock.Text | Should -Be 'Not made by HMAD.'
            }
        }

        It 'Reads the backups of the folder the form gives, a default or a command' {
            $Fixture = (Resolve-Path (Join-Path $PSScriptRoot 'Fixtures' 'GpmcBackup')).Path
            Start-PSGPOManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                foreach ($Default in ($Fixture | ConvertTo-Json), (@{ command = "'$Fixture'" } | ConvertTo-Json -Compress)) {
                    Set-TestForm $Ui.Directory "`"ImportGpo`": { `"fields`": [ { `"field`": `"folder`", `"default`": $Default } ] }"
                    $Ui.importGpoPathTextBox.Text = ''
                    $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'Group Policy Objects'
                    $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'Group Policy Objects', 'U - Lyon - Printers'
                    Invoke-MenuClick $Ui.importGpoMenuItem
                    $Ui.importGpoPathTextBox.Text | Should -Be $Fixture
                    $Ui.importGpoErrorTextBlock.Text | Should -BeNullOrEmpty
                    @($Ui.importGpoSourceComboBox.ItemsSource).Count | Should -Be 4 -Because 'they are the backups of this folder'
                    $Ui.importGpoConfirmButton.IsEnabled | Should -BeTrue
                }
                # A list that does not have the folder of the window: it waits for a choice, without an error.
                Set-TestForm $Ui.Directory "`"ImportGpo`": { `"fields`": [ { `"field`": `"folder`", `"list`": [ $($Fixture | ConvertTo-Json) ] } ] }"
                $Ui.importGpoPathTextBox.Text = ''
                Invoke-MenuClick $Ui.importGpoMenuItem
                $Ui.importGpoErrorTextBlock.Text | Should -BeNullOrEmpty
                $Ui.importGpoConfirmButton.IsEnabled | Should -BeFalse
                $Box = (Get-PSGPOFormLink -Control $Ui.importGpoPathTextBox).Box
                $Box.SelectedIndex = @($Box.ItemsSource).IndexOf($Fixture)
                $Ui.importGpoConfirmButton.IsEnabled | Should -BeTrue
            }
        }

        It 'Makes a GPO in a domain that has nothing to start from' {
            foreach ($Change in '"list": [ "Empty GPO" ]', '"default": "Empty GPO"') {
                Set-TestForm $Directory "`"NewGpo`": { `"fields`": [ { `"field`": `"template`", $Change } ] }"
                Start-PSGPOManagerWindow -Directory $Directory -OnShown {
                    param($Ui)
                    $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'Sites', 'Lyon', 'Users'
                    Invoke-MenuClick $Ui.createLinkedGpoMenuItem
                    $Form = (Get-PSGPOFormLink -Control $Ui.newGpoTemplateComboBox).Field.Form
                    @($Ui.newGpoTemplateComboBox.Items).Count | Should -Be 1
                    Get-PSGPOFormValue -Field $Form.Fields.template | Should -Be 'Empty GPO'
                    $Form.Fields.template.Link.Message.IsVisible | Should -BeFalse
                    $Ui.newGpoNameTextBox.Text = 'C - Alone'
                    Get-PSGPOFormProblem -Form $Form | Should -BeNullOrEmpty
                }
            }
        }

        It 'Imports the WMI filter of the file shown, under the name the form gives' {
            $Directory2 = Import-PSGPODirectory -Path (Join-Path $script:GpoSample 'Directory.sample.json')
            $Files = foreach ($Name in 'Laptops', 'Servers') {
                $Filter = $Directory2.NewWmiFilter($Name, '', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = "SELECT * FROM Win32_$Name" }))
                $File = Join-Path $TestDrive "$Name.mof"
                [System.IO.File]::WriteAllBytes($File, (ConvertTo-PSGPOWmiFilterMofByte -Filter $Filter -Domain 'hardenbox.labo'))
                $File
            }
            $null = $Directory.NewWmiFilter('Laptops', '', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_Battery' }))
            Start-PSGPOManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                Set-TestForm $Ui.Directory "`"ImportWmiFilter`": { `"fields`": [ { `"field`": `"path`", `"list`": $($Files | ConvertTo-Json -Compress) },
                    { `"field`": `"name`", `"readOnly`": true, `"default`": { `"command`": `"if (`$Request.path) { 'T0 - ' + [IO.Path]::GetFileNameWithoutExtension(`$Request.path) }`" } } ] }"
                $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'WMI Filters'
                Invoke-MenuClick $Ui.importWmiFilterMenuItem
                $Ui.importWmiFilterConfirmButton.IsEnabled | Should -BeFalse
                $Box = (Get-PSGPOFormLink -Control $Ui.importWmiFilterPathTextBox).Box
                foreach ($File in $Files) {
                    $Box.SelectedIndex = @($Box.ItemsSource).IndexOf($File)
                    $Ui.importWmiFilterInfoTextBlock.Text | Should -BeLike "*Win32_$([IO.Path]::GetFileNameWithoutExtension($File))"
                    $Ui.importWmiFilterErrorTextBlock.Text | Should -BeNullOrEmpty -Because 'the domain has Laptops, not the name the command gives'
                    Invoke-Click $Ui.importWmiFilterReadButton
                }
                $Ui.importWmiFilterNameTextBox.Text | Should -Be 'T0 - Servers'
                Invoke-Click $Ui.importWmiFilterConfirmButton
                $Ui.importWmiFilterErrorTextBlock.Text | Should -BeNullOrEmpty
                $Ui.Directory.FindWmiFilter('T0 - Servers').GetQueryText() | Should -BeLike '*Win32_Servers'
                # Without Forms.json: another file typed is not the one that was read.
                Set-TestForm $Ui.Directory ''
                $Ui.domainTreeView.SelectedItem = Get-DomainNode $Ui 'WMI Filters'
                Invoke-MenuClick $Ui.importWmiFilterMenuItem
                $Ui.importWmiFilterPathTextBox.Text = $Files[0]
                Invoke-Click $Ui.importWmiFilterReadButton
                $Ui.importWmiFilterErrorTextBlock.Text | Should -BeLike "*'Laptops'*"
                $Ui.importWmiFilterNameTextBox.Text = 'Laptops 2'
                $Ui.importWmiFilterErrorTextBlock.Text | Should -BeNullOrEmpty
                $Ui.importWmiFilterConfirmButton.IsEnabled | Should -BeTrue
                $Ui.importWmiFilterPathTextBox.Text = $Files[1]
                $Ui.importWmiFilterConfirmButton.IsEnabled | Should -BeFalse
                $Ui.importWmiFilterInfoTextBlock.Text | Should -BeNullOrEmpty
            }
        }
    }
}
