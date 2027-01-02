#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The catalog of the forms (PSGPOFormCatalog.ps1) against the windows: each field of each form has its control
# and a label of its own, which Forms.json renames, hides and locks. Skipped when the Avalonia runtime is
# not installed.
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
        # The sample directory has no schema.
        Mock Get-PSGPOActiveDirectorySchema {
            foreach ($Each in $Name) {
                if ($Each -eq 'noSuchAttribute') { continue }
                @{ Name = $Each; IsSingleValued = $Each -notin 'otherTelephone', 'description'; Syntax = $(switch ($Each) { 'manager' { '2.5.5.1' } 'msTSAllowLogon' { '2.5.5.8' } default { '2.5.5.12' } }); SystemOnly = $false }
            }
        }
    }

    AfterAll {
        $script:PSGPOFormInline = $false
        Remove-PSGPOFormWorker
        Clear-PSGPOFormState
    }

    Describe 'Every form of the catalog in its window' -Skip:$AvaloniaMissing {
        BeforeDiscovery {
            # The windows of a XAML of their own, and the panels of Group Policy Management; the others are made
            # by code, below.
            $Xaml = @{
                ResetPassword = 'Get-PSGPOResetPasswordWindowXaml'; RenameObject = 'Get-PSGPOObjectActionWindowXaml'; NewDirectoryEntry = 'Get-PSGPODirectoryEntryWindowXaml'
                DelegationRole = 'Get-PSGPODelegationRoleWindowXaml'; PasswordSettings = 'Get-PSGPOPasswordPolicyEditorXaml'
                DnsRecord = 'Get-PSGPODnsRecordWindowXaml'; DnsZone = 'Get-PSGPODnsZoneWindowXaml'
                DhcpScope = 'Get-PSGPODhcpScopeWindowXaml'; DhcpReservation = 'Get-PSGPODhcpReservationWindowXaml'; DhcpExclusion = 'Get-PSGPODhcpFieldWindowXaml'; DhcpServer = 'Get-PSGPODhcpFieldWindowXaml'
                DhcpOption = 'Get-PSGPODhcpOptionWindowXaml'; DhcpClass = 'Get-PSGPODhcpClassWindowXaml'; DhcpDefinition = 'Get-PSGPODhcpDefinitionWindowXaml'
            }
            foreach ($Name in 'NewUser', 'NewGroup', 'NewComputer', 'NewContact', 'NewOrganizationalUnit') { $Xaml[$Name] = 'Get-PSGPONewObjectWindowXaml' }
            foreach ($Name in 'NewGpo', 'ApproveGpo', 'RenameGpo', 'CopyGpo', 'ImportGpo', 'NewStarterGpo', 'NewWmiFilter', 'ImportWmiFilter', 'ExportWmiFilter', 'GpoScript') { $Xaml[$Name] = 'Get-PSGPOManagerWindowXaml' }
            $XamlForms = @($Xaml.Keys | Sort-Object | ForEach-Object { @{ Form = $_; Xaml = $Xaml[$_] } })
            $SiteForms = @{ Site = 'Site'; Subnet = 'Subnet'; SiteLink = 'SiteLink'; SiteLinkBridge = 'SiteLinkBridge'; SiteTransport = 'Transport'; SiteSettings = 'SiteSettings'; SiteServer = 'Server'; SiteServerSettings = 'NtdsSettings'; SiteConnection = 'Connection' }
            $SiteForms = @($SiteForms.Keys | Sort-Object | ForEach-Object { @{ Form = $_; Kind = $SiteForms[$_] } })
        }

        BeforeAll {
            # The same form with another label for each field, required and read only where it can be.
            function Get-TestChange {
                param([string]$Form, [switch]$ReadOnly, [switch]$Hidden)
                $Spec = (Get-PSGPOFormCatalog)[$Form]
                @(foreach ($Field in $Spec.Fields) {
                        $Entry = [ordered]@{ field = $Field.Name }
                        if ($Hidden) {
                            if ($Field.Needed) { continue }
                            $Entry.visible = $false
                        } else {
                            $Entry.label = "L $($Field.Name)"
                            if ($ReadOnly -and $Field.Kind -ne 'Password' -and ($Spec.Mode -eq 'Edit' -or -not $Field.Needed)) { $Entry.readOnly = $true }
                        }
                        $Entry | ConvertTo-Json -Compress
                    }) -join ', '
            }
            # Each field is there, with a label of its own that has its new text.
            function Assert-TestLabel {
                param($Form, [string]$Name, [string[]]$Except = @())
                $Form | Should -Not -BeNullOrEmpty
                $Labels = [System.Collections.Generic.List[object]]::new()
                foreach ($Spec in (Get-PSGPOFormCatalog)[$Name].Fields) {
                    if ($Spec.Name -in $Except) { continue }
                    $Form.Fields.Contains($Spec.Name) | Should -BeTrue -Because "$Name.$($Spec.Name) has its control"
                    $Field = $Form.Fields[$Spec.Name]
                    $Field.Label | Should -Not -BeNullOrEmpty -Because "$Name.$($Spec.Name) has a label"
                    # Before it is renamed: what the catalog, and the file of Export-PSGPOForm, say of it.
                    # (A label without text: its window writes it, and is not the one of this test.)
                    $Caption = "$((Get-PSGPOFormLink -Control $Field.Label).Caption)"
                    if ($Caption -and $Spec.Label -and -not $Spec.LabelVaries) { $Caption | Should -BeLike "$([WildcardPattern]::Escape($Spec.Label))*" -Because "$Name.$($Spec.Name) is the field of this label" }
                    (Get-PSGPOFormCaptionText -Label $Field.Label) | Should -BeLike "L $($Spec.Name)*" -Because "$Name.$($Spec.Name) has its own label"
                    @($Labels | Where-Object { [object]::ReferenceEquals($_, $Field.Label) }).Count | Should -Be 0
                    $Labels.Add($Field.Label)
                }
            }
            function Assert-TestHidden {
                param($Form)
                foreach ($Field in $Form.Fields.Values) {
                    if ($Field.Visible) { continue }
                    $Field.Link.Holder.IsVisible | Should -BeFalse -Because "$($Form.Name).$($Field.Name) is hidden"
                    if ($Field.Label -and -not [object]::ReferenceEquals($Field.Label, $Field.Control)) { (Get-PSGPOFormLink -Control $Field.Label).Holder.IsVisible | Should -BeFalse -Because "the label of $($Form.Name).$($Field.Name) is hidden" }
                }
            }
        }

        It 'Has a test for each form' {
            $Tested = @($XamlForms.Form) + @($SiteForms.Form) + 'DhcpPolicy' + @((Get-PSGPOFormCatalog).Keys | Where-Object { $_ -like 'Preference*' -or $_ -like '*Properties' })
            @((Get-PSGPOFormCatalog).Keys | Where-Object { $_ -notin $Tested }) | Should -BeNullOrEmpty
        } -TestCases @{ XamlForms = $XamlForms; SiteForms = $SiteForms }

        It 'Finds the fields and the labels of <Form>, hides them, and puts the panel back' -ForEach $XamlForms {
            $Source = & $Xaml
            $Window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse($Source)
            $Ui = Get-PSGPOAvaloniaNamedControl -Root $Window -Xaml $Source
            $First = Initialize-PSGPOForm -Name $Form -Directory (New-TestDirectory -Form $Form -Fields (Get-TestChange -Form $Form -ReadOnly)) -Ui $Ui -Action $(if ((Get-PSGPOFormCatalog)[$Form].Mode -eq 'Edit') { 'Edit' } else { 'New' })
            Assert-TestLabel -Form $First -Name $Form
            foreach ($Brush in 'ReadOnlyBrush', 'ReadOnlyBorderBrush') {
                $Found = $null
                [Avalonia.Controls.ResourceNodeExtensions]::TryFindResource($Window, $Brush, [Avalonia.Styling.ThemeVariant]::Dark, [ref]$Found) | Should -BeTrue -Because "the window of $Form has the colour of what is read only"
            }
            foreach ($Field in $First.Fields.Values) { if ($Field.ReadOnly) { Test-PSGPOFormLocked -Field $Field | Should -BeTrue } }
            # Applied again to the same controls, as a panel that stays.
            Reset-PSGPOForm -Form $First
            foreach ($Field in $First.Fields.Values) { (Get-PSGPOFormCaptionText -Label $Field.Label) | Should -Not -BeLike 'L *' }
            $Hidden = Get-TestChange -Form $Form -Hidden
            if ($Hidden) {
                $Second = Initialize-PSGPOForm -Name $Form -Directory (New-TestDirectory -Form $Form -Fields $Hidden) -Ui $Ui -Action $First.Action
                Assert-TestHidden -Form $Second
                Reset-PSGPOForm -Form $Second
            }
            $Third = Initialize-PSGPOForm -Name $Form -Directory (New-TestDirectory -Form $Form -Fields (Get-TestChange -Form $Form)) -Ui $Ui -Action $First.Action
            Assert-TestLabel -Form $Third -Name $Form
            foreach ($Field in $Third.Fields.Values) {
                Test-PSGPOFormLocked -Field $Field | Should -BeFalse
                if ($Field.Link.Inner) { $Field.Link.Inner.IsVisible | Should -BeTrue -Because "$Form.$($Field.Name) is shown again" }
            }
            Reset-PSGPOForm -Form $Third
        }

        It 'Finds the fields and the labels of <Form>' -ForEach $SiteForms {
            $Directory = New-TestDirectory -Form $Form -Fields (Get-TestChange -Form $Form)
            $Topology = $Directory.GetReplicationTopology()
            $Site = @($Topology.Sites)[0]
            $Server = @($Topology.Servers)[0]
            $Item = switch ($Kind) {
                'Transport' { @($Topology.Transports)[0] } 'SiteSettings' { $Site } { $_ -in 'Server', 'NtdsSettings' } { $Server } default { $null }
            }
            $Context = switch ($Kind) { { $_ -in 'SiteLink', 'SiteLinkBridge' } { 'IP' } 'Connection' { $Server } default { $null } }
            $Window = New-PSGPOSiteObjectWindow -Directory $Directory -Kind $Kind -Item $Item -Context $Context
            $script:Shown.Add($Window)
            $Window.Tag.Ui.siteObjectErrorTextBlock.Text | Should -BeNullOrEmpty
            # A new connection has its source and its name; the others are those of one that exists, below.
            Assert-TestLabel -Form $Window.Tag.Form -Name $Form -Except @(if ($Kind -eq 'Connection') { (Get-PSGPOFormCatalog)[$Form].Fields.Name | Where-Object { -not $Window.Tag.Form.Fields.Contains($_) } })
        }

        It 'Finds the fields and the labels of a connection that exists: with those of a new one, all of them' {
            $Directory = New-TestDirectory -Form 'SiteConnection' -Fields (Get-TestChange -Form 'SiteConnection')
            $Topology = $Directory.GetReplicationTopology()
            $Connection = @($Topology.Connections)[0]
            $Server = @($Topology.Servers)[0]
            $Found = foreach ($Item in $null, $Connection) {
                $Window = New-PSGPOSiteObjectWindow -Directory $Directory -Kind Connection -Item $Item -Context $Server
                $script:Shown.Add($Window)
                $Window.Tag.Form.Fields.Keys
                if ($Item) { Assert-TestLabel -Form $Window.Tag.Form -Name 'SiteConnection' -Except @((Get-PSGPOFormCatalog)['SiteConnection'].Fields.Name | Where-Object { -not $Window.Tag.Form.Fields.Contains($_) }) }
            }
            @((Get-PSGPOFormCatalog)['SiteConnection'].Fields.Name | Where-Object { $_ -notin $Found }) | Should -BeNullOrEmpty
        }

        It 'Finds the fields and the labels of DhcpPolicy' {
            $Directory = New-TestDirectory -Form 'DhcpPolicy' -Fields (Get-TestChange -Form 'DhcpPolicy')
            $Window = New-PSGPODhcpPolicyWindow -DhcpServer @(Get-PSGPODhcpServer -Directory $Directory)[0]
            $script:Shown.Add($Window)
            # The range of a policy is the one of a scope.
            Assert-TestLabel -Form $Window.Tag.Form -Name 'DhcpPolicy'
        }

        It 'Finds the fields and the labels of the items of the preferences' {
            $Types = @(Get-PSGPOPreferenceCatalog | ForEach-Object { $_.Items } | Where-Object { $_.Properties -and -not $_.IsCollection })
            $Seen = @{}
            foreach ($Type in $Types) {
                if ($Seen[$Type.Element]) { continue }
                $Seen[$Type.Element] = $true
                $Name = "Preference$($Type.Element)"
                $Directory = New-TestDirectory -Form $Name -Fields (Get-TestChange -Form $Name)
                $Made = New-PSGPOPreferenceForm -Type $Type -Scope Machine -Item $null -Directory $null
                $Form = Initialize-PSGPOForm -Name $Name -Directory $Directory -Ui ([hashtable]$Made.Controls)
                Assert-TestLabel -Form $Form -Name $Name
            }
            $Seen.Count | Should -BeGreaterThan 30
        }

        It 'Finds the fields and the labels of <_>Properties' -ForEach @('User', 'Group', 'Computer', 'Contact', 'OrganizationalUnit') {
            $Name = "${_}Properties"
            $Directory = New-TestDirectory -Form $Name -Fields (Get-TestChange -Form $Name)
            $Class = (Get-PSGPOFormCatalog)[$Name].Class
            $Object = if ($Class -eq 'organizationalUnit') { $Directory.FindObject('OU=Paris,OU=Sites,DC=hardenbox,DC=labo') } else { @($Directory.FindObjects('DC=hardenbox,DC=labo', '', @($_), $false, 500))[0] }
            $Window = New-PSGPOPropertiesWindow -Sheet (New-PSGPOPropertySheet -Directory $Directory -DistinguishedName $Object.DistinguishedName) -Directory $Directory
            $script:Shown.Add($Window)
            $Form = $Window.Tag.Form
            # Unlock is there when the account is locked out only.
            Assert-TestLabel -Form $Form -Name $Name -Except @((Get-PSGPOFormCatalog)[$Name].Fields.Name | Where-Object { -not $Form.Fields.Contains($_) -and $_ -eq 'unlockAccount' })
        }
    }
}
