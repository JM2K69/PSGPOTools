#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# What a form changed by Forms.json writes (PSGPOFormWindow.ps1, PSGPOFormRule.ps1): the value the window shows, never
# one calculated before the last key, one the list does not have, or one that is not seen. Real windows on the sample
# directory. Skipped when the Avalonia runtime is not installed.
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

    Describe 'The value a command calculates' -Skip:$AvaloniaMissing {
        AfterEach { Close-TestWindow }

        It 'Is not the one of before when the list does not have it: the field is emptied, and OK refused when it is read only' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "department", "label": "Team", "readOnly": true, "list": [ "Sales", "Workshop" ], "default": { "command": "if ($Request.sn -eq ''Paris'') { ''Sales'' } elseif ($Request.sn) { ''Logistics'' }" } },
                { "attribute": "company", "list": { "command": "if ($Request.sn -eq ''Broken'') { throw ''No list today'' }; ''Contoso'', ''Fabrikam''" }, "readOnly": true, "default": { "command": "''Contoso''" } }'
            $State = Show-TestNewObject -Directory $Directory
            $Team = $State.Form.Fields.department
            $State.Ui.newLastNameTextBox.Text = 'Paris'
            $Team.Link.ViewText.Text | Should -Be 'Sales'
            Get-PSGPOFormProblem -Form $State.Form | Should -BeNullOrEmpty
            $State.Ui.newLastNameTextBox.Text = 'Lyon'
            $Team.Link.ViewText.Text | Should -BeNullOrEmpty
            $Team.Link.MessageText.Text | Should -Be 'The value cannot be calculated: Team does not have the value Logistics.'
            (Get-PSGPOFormAttribute -Form $State.Form).Contains('department') | Should -BeFalse
            Get-PSGPOFormProblem -Form $State.Form | Should -Be 'The value of Team cannot be calculated: Team does not have the value Logistics.'
            # The list that cannot be read has no value either.
            $State.Ui.newLastNameTextBox.Text = 'Broken'
            (Get-PSGPOFormAttribute -Form $State.Form).Contains('company') | Should -BeFalse
            $State.Ui.newLastNameTextBox.Text = 'Paris'
            $Team.Link.ViewText.Text | Should -Be 'Sales'
            $Team.Link.Message.IsVisible | Should -BeFalse
            $State.Form.Fields.company.Link.ViewText.Text | Should -Be 'Contoso'
            Get-PSGPOFormProblem -Form $State.Form | Should -BeNullOrEmpty
        }

        It 'Is refused for the buttons the list leaves out' {
            $Directory = New-TestDirectory -Form 'NewGroup' -Fields '{ "field": "groupScope", "list": [ "DomainLocal", "Universal" ], "default": { "command": "''Global''" } }'
            $State = Show-TestNewObject -Directory $Directory -Kind 'Group'
            $State.Ui.newScopeGlobalRadio.IsChecked | Should -BeFalse
            $State.Ui.newScopeDomainLocalRadio.IsChecked | Should -BeTrue
            $State.Form.Fields.groupScope.Link.MessageText.Text | Should -BeLike '*does not have the value Global.'
        }

        It 'Is the only button a list leaves, when the one of the window is not in it' {
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewGroup' -Fields '{ "field": "groupScope", "list": [ "Universal" ], "default": { "command": "if ($Request.description) { $Request.description }" } }') -Kind 'Group'
            $State.Ui.newScopeUniversalRadio.IsChecked | Should -BeTrue
            $State.Form.Fields.groupScope.Link.Message.IsVisible | Should -BeFalse -Because 'the command gave nothing'
            Get-PSGPOFormValue -Field $State.Form.Fields.groupScope | Should -Be 'Universal'
        }

        It 'Is the one of a field that becomes read only, or hidden, not what was typed before' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "l", "list": [ "Free", "Locked", "Hidden" ] },
                { "attribute": "mail", "default": { "command": "\"$($Request.sn)@contoso.com\"" }, "readOnly": { "command": "$Request.l -eq ''Locked''" } },
                { "field": "cn", "visible": { "command": "$Request.l -ne ''Hidden''" } },
                { "field": "sAMAccountName", "readOnly": { "command": "$Request.l -eq ''Locked''" } }'
            $State = Show-TestNewObject -Directory $Directory
            $Fields = $State.Form.Fields
            $State.Ui.newFirstNameTextBox.Text = 'Ann'
            $State.Ui.newLastNameTextBox.Text = 'Doe'
            $State.Ui.newLogonTextBox.Text = 'adoe'
            $Fields.mail.Control.Text = 'typed@contoso.com'
            $Fields.l.Link.Box.SelectedIndex = 2
            $Fields.mail.Link.ViewText.Text | Should -Be 'Doe@contoso.com'
            # Typed with the keyboard.
            foreach ($Name in 'newFullNameTextBox', 'newSamTextBox') { $null = $State.Ui[$Name].Focus(); $State.Ui[$Name].Text = 'Typed' }
            $Fields.cn.Typed | Should -BeTrue
            $null = $State.Ui.newLastNameTextBox.Focus()
            $State.Ui.newLastNameTextBox.Text = 'Lee'
            $State.Ui.newFullNameTextBox.Text | Should -Be 'Typed'
            $Fields.l.Link.Box.SelectedIndex = 3
            $State.Ui.newFullNameTextBox.Text | Should -Be 'Ann Lee' -Because 'the window fills it again'
            $Fields.l.Link.Box.SelectedIndex = 2
            $State.Ui.newSamTextBox.Text | Should -Be 'adoe'
        }

        It 'Does not replace a value chosen in the list of a field the window fills' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '{ "field": "sAMAccountName", "list": { "command": "\"$($Request.sn)\", \"$($Request.sn)2\"" }, "default": { "command": "\"$($Request.sn)\"; $null = $Request.givenName" } }'
            $State = Show-TestNewObject -Directory $Directory
            $State.Ui.newLastNameTextBox.Text = 'doe'
            $State.Ui.newSamTextBox.Text | Should -Be 'doe'
            $Box = $State.Form.Fields.sAMAccountName.Link.Box
            $Box.SelectedIndex = @($Box.ItemsSource).IndexOf('doe2')
            $State.Ui.newFirstNameTextBox.Text = 'Ann'
            $State.Ui.newSamTextBox.Text | Should -Be 'doe2'
            # The list does not have it any more: the command gives one again.
            $State.Ui.newLastNameTextBox.Text = 'lee'
            $State.Ui.newSamTextBox.Text | Should -Be 'lee'
            $State.Ui.newLastNameTextBox.Text = 'kim'
            $State.Ui.newSamTextBox.Text | Should -Be 'kim'
        }

        It 'Stays what the user typed, chose or ticked, even when it is what the command gave before' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "l", "recalculate": true, "list": [ "Paris", "Lyon" ] },
                { "field": "passwordNeverExpires", "default": { "command": "$Request.l -eq ''Paris''" } },
                { "attribute": "displayName", "default": { "command": "\"$($Request.sn) $($Request.givenName)\"" } }'
            $State = Show-TestNewObject -Directory $Directory
            $Fields = $State.Form.Fields
            $State.Ui.newFirstNameTextBox.Text = 'jean'
            $State.Ui.newLastNameTextBox.Text = 'dupont'
            $Fields.l.Link.Box.SelectedIndex = 1
            $Fields.passwordNeverExpires.Control.IsChecked | Should -BeTrue
            $Fields.passwordNeverExpires.Control.IsChecked = $false
            # The capitals are a change.
            $Fields.displayName.Control.Text = 'DUPONT Jean'
            foreach ($Site in 2, 1) { $Fields.l.Link.Box.SelectedIndex = $Site }
            $Fields.passwordNeverExpires.Control.IsChecked | Should -BeFalse
            $Fields.displayName.Control.Text | Should -BeExactly 'DUPONT Jean'
            # Emptied, it follows the command again.
            $Fields.displayName.Control.Text = ''
            $State.Ui.newLastNameTextBox.Text = 'martin'
            $Fields.displayName.Control.Text | Should -Be 'martin jean'
        }

        It 'Is the one of a hidden field, whatever its list had before, and the list is right once it is shown' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "l", "list": [ "Paris", "Lyon" ], "default": "Paris" },
                { "attribute": "department", "visible": { "command": "$Request.l -eq ''Paris''" }, "list": { "command": "if ($Request.l -eq ''Paris'') { ''Sales'', ''Finance'' } else { ''Workshop'' }" },
                    "default": { "command": "if ($Request.l -eq ''Paris'') { ''Sales'' } else { ''Workshop'' }" } },
                { "attribute": "company", "visible": { "command": "$Request.l -eq ''Paris''" }, "list": [ "Contoso", "Fabrikam" ], "default": "Contoso" }'
            $State = Show-TestNewObject -Directory $Directory
            $Fields = $State.Form.Fields
            $Fields.department.Control.Text | Should -Be 'Sales'
            $Fields.company.Link.Box.SelectedIndex = @(Get-TestList $Fields.company).IndexOf('Fabrikam')
            $Fields.l.Link.Box.SelectedIndex = @(Get-TestList $Fields.l).IndexOf('Lyon')
            $Values = Get-PSGPOFormAttribute -Form $State.Form
            $Values['department'] | Should -Be 'Workshop'
            $Values['company'] | Should -Be 'Contoso'
            $Fields.l.Link.Box.SelectedIndex = @(Get-TestList $Fields.l).IndexOf('Paris')
            $Fields.department.Link.Box.SelectedItem | Should -Be 'Sales'
            $Fields.company.Link.Box.SelectedItem | Should -Be 'Contoso'
            Get-PSGPOFormProblem -Form $State.Form | Should -Not -BeLike '*department*'
        }

        It 'Is the default of a field that becomes read only, also when whether it is was not known before' {
            $global:PSGPOTestBroken = $false
            try {
                $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                    { "attribute": "l", "list": [ "Free", "Locked" ] },
                    { "attribute": "company", "default": "Contoso", "readOnly": { "command": "if ($global:PSGPOTestBroken) { throw ''No server'' }; $Request.l -eq ''Locked''" } },
                    { "attribute": "mail", "default": { "command": "''calculated''" }, "readOnly": { "command": "if ($global:PSGPOTestBroken) { throw ''No server'' }; $Request.l -eq ''Locked''" } },
                    { "attribute": "info", "readOnly": { "command": "$Request.l -eq ''Locked''" } }'
                $State = Show-TestNewObject -Directory $Directory
                $Fields = $State.Form.Fields
                foreach ($Broken in $false, $true) {
                    $Fields.l.Link.Box.SelectedIndex = 1
                    foreach ($Name in 'company', 'mail', 'info') { $Fields[$Name].Control.Text = 'typed' }
                    $global:PSGPOTestBroken = $Broken
                    $Fields.l.Link.Box.SelectedIndex = 2
                    if ($Broken) {
                        $Fields.company.ReadOnly | Should -BeTrue
                        $Fields.company.Control.Text | Should -Be 'typed' -Because 'it is not known: it may be typed again'
                        $global:PSGPOTestBroken = $false
                        foreach ($Name in 'company', 'mail') { Invoke-Click $Fields[$Name].Link.Retry }
                    }
                    $Fields.company.Link.ViewText.Text | Should -Be 'Contoso'
                    $Fields.mail.Link.ViewText.Text | Should -Be 'calculated'
                    $Fields.info.Link.ViewText.Text | Should -Be 'typed' -Because 'nothing else gives it a value'
                }
            } finally { Remove-Variable -Name PSGPOTestBroken -Scope Global }
        }

        It 'Waits for the last key: what a command gives for the text of before is not written' {
            $script:PSGPOFormInline = $false
            try {
                $Directory = New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "info", "readOnly": true, "default": { "command": "$Name = $Request.sn; Start-Sleep -Milliseconds 300; \"for $Name\"" } }'
                $State = Show-TestNewObject -Directory $Directory
                $Rule = $State.Form.Fields.info.Rules.default
                Invoke-UiLoop -Until { -not $Rule.Reading } -TimeoutMilliseconds 60000
                $State.Ui.newLastNameTextBox.Text = 'Dup'
                # It runs for Dup when the last letters come.
                Invoke-UiLoop -Until { $script:PSGPOFormRun } -TimeoutMilliseconds 10000
                $script:PSGPOFormRun | Should -Not -BeNullOrEmpty
                $State.Ui.newLastNameTextBox.Text = 'Dupont'
                Invoke-UiLoop -Until { -not $script:PSGPOFormRun } -TimeoutMilliseconds 10000
                Get-PSGPOFormProblem -Form $State.Form | Should -BeLike '*is being calculated: wait for it.'
                $State.Form.Fields.info.Control.Text | Should -Not -Be 'for Dup'
                Invoke-UiLoop -Until { -not $Rule.Reading } -TimeoutMilliseconds 10000
                Get-PSGPOFormProblem -Form $State.Form | Should -BeNullOrEmpty
                $State.Form.Fields.info.Control.Text | Should -Be 'for Dupont'
            } finally { $script:PSGPOFormInline = $true; Remove-PSGPOFormWorker }
        }

        It 'Is an error when a command of HMAD or a program fails: not known, never nothing' {
            $script:PSGPOFormInline = $false
            try {
                $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                    { "attribute": "l", "visible": { "command": "Get-PSGPOForm -Name NothingOfTheKind" } },
                    { "attribute": "info", "readOnly": { "command": "& ([Environment]::ProcessPath) -Version > $null; & ([Environment]::ProcessPath) -NoProfile -Command ''exit 3''" } }'
                $Fields = (Show-TestNewObject -Directory $Directory).Form.Fields
                Invoke-UiLoop -Until { -not $Fields.l.Rules.visible.Reading -and -not $Fields.info.Rules.readOnly.Reading } -TimeoutMilliseconds 60000
                $Fields.l.Rules.visible.Problem | Should -BeLike '*NothingOfTheKind*'
                $Fields.l.Visible | Should -BeTrue
                Test-PSGPOFormLocked -Field $Fields.l | Should -BeTrue
                $Fields.info.Rules.readOnly.Problem | Should -BeLike '*3*'
                Test-PSGPOFormLocked -Field $Fields.info | Should -BeTrue
                # A command of HMAD that looks at the code of a program itself is not stopped by it.
                $Worker = $script:PSGPOFormWorker.Runspace.SessionStateProxy
                $Worker.GetVariable('ErrorActionPreference') | Should -Be 'Stop'
                $Worker.GetVariable('PSNativeCommandUseErrorActionPreference') | Should -Not -BeTrue
            } finally { $script:PSGPOFormInline = $true; Remove-PSGPOFormWorker }
        }

        It 'Is calculated again when another object of the same name is chosen' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "manager" }, { "attribute": "info", "readOnly": true, "default": { "command": "$Request.manager" } }'
            $Fields = (Show-TestNewObject -Directory $Directory).Form.Fields
            foreach ($Unit in 'Paris', 'Lyon') {
                Set-PSGPOFormReference -Edit $Fields.manager.Edit -Value "CN=Jean Martin,OU=$Unit,DC=hardenbox,DC=labo" -Text 'Jean Martin'
                $Fields.info.Control.Text | Should -BeLike "*OU=$Unit,*"
            }
        }
    }

    Describe 'What nobody can change, or has to choose' -Skip:$AvaloniaMissing {
        AfterEach { Close-TestWindow }

        It 'Refuses OK when the list of a choice of the window leaves it without a value' {
            $Type = @(Get-PSGPOPreferenceCatalog | ForEach-Object { $_.Items } | Where-Object { $_.Element -eq 'Drive' })[0]
            $Directory = New-TestDirectory -Form 'PreferenceDrive' -Fields '{ "field": "action", "list": { "command": "throw ''No server''" } }'
            $Made = New-PSGPOPreferenceForm -Type $Type -Scope User -Item $null -Directory $null
            $Form = Initialize-PSGPOForm -Name 'PreferenceDrive' -Directory $Directory -Ui ([hashtable]$Made.Controls)
            & $Made.GetValues | ForEach-Object { $_['action'] } | Should -Be 'U' -Because 'no choice would be read as the last one, Delete'
            Get-PSGPOFormProblem -Form $Form | Should -BeLike '*No server'
            Reset-PSGPOForm -Form $Form
        }

        It 'Keeps the choice of the window when a field without a list is hidden, and refuses it again once shown' {
            $Type = @(Get-PSGPOPreferenceCatalog | ForEach-Object { $_.Items } | Where-Object { $_.Element -eq 'Drive' })[0]
            $Directory = New-TestDirectory -Form 'PreferenceDrive' -Fields '{ "field": "action", "list": { "command": "if ($false) { 1 }" }, "visible": { "command": "$Request.label -ne ''Hide''" } }'
            $Made = New-PSGPOPreferenceForm -Type $Type -Scope User -Item $null -Directory $null
            $Form = Initialize-PSGPOForm -Name 'PreferenceDrive' -Directory $Directory -Ui ([hashtable]$Made.Controls)
            Get-PSGPOFormProblem -Form $Form | Should -BeLike '*is required.'
            $Made.Controls['label'].Text = 'Hide'
            Get-PSGPOFormValue -Field $Form.Fields.action | Should -Be 'Update'
            Get-PSGPOFormProblem -Form $Form | Should -BeNullOrEmpty
            $Made.Controls['label'].Text = 'Show'
            $Form.Fields.action.Link.Box.SelectedIndex | Should -Be -1
            Get-PSGPOFormProblem -Form $Form | Should -BeLike '*is required.'
            Reset-PSGPOForm -Form $Form
        }

        It 'Keeps the choice of the window when a command gives no value, and follows it once it gives one' {
            $Type = @(Get-PSGPOPreferenceCatalog | ForEach-Object { $_.Items } | Where-Object { $_.Element -eq 'Drive' })[0]
            $Made = New-PSGPOPreferenceForm -Type $Type -Scope User -Item $null -Directory $null
            $Directory = New-TestDirectory -Form 'PreferenceDrive' -Fields '
                { "field": "action", "default": { "command": "if ($Request.label) { $Request.label }" } },
                { "field": "letter", "list": { "command": "if ($Request.label -ne ''None'') { ''X'', ''Y'' }" } }'
            $Form = Initialize-PSGPOForm -Name 'PreferenceDrive' -Directory $Directory -Ui ([hashtable]$Made.Controls)
            $Action = { (& $Made.GetValues)['action'] }
            & $Action | Should -Be 'U'
            $Form.Fields.letter.Link.Box.SelectedIndex | Should -Be 0
            $Made.Controls['label'].Text = 'Create'
            & $Action | Should -Be 'C'
            $Made.Controls['label'].Text = ''
            & $Action | Should -Be 'U'
            $Made.Controls['label'].Text = 'Replace'
            & $Action | Should -Be 'R'
            # Its list gives nothing, then something again; None is no action, and Replace is not kept for it.
            $Made.Controls['label'].Text = 'None'
            & $Action | Should -Be 'U'
            Get-PSGPOFormProblem -Form $Form | Should -BeLike '*is required.'
            $Made.Controls['label'].Text = 'Create'
            Get-PSGPOFormValue -Field $Form.Fields.letter | Should -Be 'X'
            & $Action | Should -Be 'C'
            Get-PSGPOFormProblem -Form $Form | Should -BeNullOrEmpty
            Reset-PSGPOForm -Form $Form
        }

        It 'Names the choices of a window the same way in every language' {
            $Type = @(Get-PSGPOPreferenceCatalog | ForEach-Object { $_.Items } | Where-Object { $_.Element -eq 'Registry' })[0]
            $Made = New-PSGPOPreferenceForm -Type $Type -Scope User -Item $null -Directory $null
            # As in French.
            $Combo = $Made.Controls['type']
            $Combo.ItemsSource = [string[]]@('(aucun)'; @($Type.Properties | Where-Object Name -EQ 'type')[0].Choices | Select-Object -Skip 1)
            $Combo.SelectedIndex = 1
            $Form = Initialize-PSGPOForm -Name 'PreferenceRegistry' -Directory (New-TestDirectory -Form 'PreferenceRegistry' -Fields '{ "field": "type", "default": "(none)" }, { "field": "hive", "list": [ "HKEY_CURRENT_USER" ] }') -Ui ([hashtable]$Made.Controls)
            (Get-PSGPOFormChoice -Control $Form.Fields.type.Control)[0] | Should -Be '(aucun)'
            Get-PSGPOFormValue -Field $Form.Fields.type | Should -Be '(none)'
            Get-PSGPOFormValue -Field $Form.Fields.hive | Should -Be 'HKEY_CURRENT_USER'
            Get-PSGPOFormProblem -Form $Form | Should -BeNullOrEmpty
            Reset-PSGPOForm -Form $Form
            (Get-PSGPOForm -Name PreferenceRegistry).Fields.Where({ $_.Name -eq 'type' }).Values | Should -Contain '(none)'
            (ConvertFrom-PSGPOFormJson -Json '{ "version": 1, "forms": { "PreferenceRegistry": { "fields": [ { "field": "hive", "list": [ "HKLM" ] } ] } } }').Problems.PreferenceRegistry | Should -BeLike '*does not take the value*HKLM*'
        }

        It 'Takes the keyboard away from a check box that becomes read only' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '{ "field": "accountDisabled", "readOnly": { "command": "$Request.sn -eq ''Locked''" } }'
            $State = Show-TestNewObject -Directory $Directory
            $null = $State.Ui.newDisabledCheckBox.Focus()
            $State.Ui.newDisabledCheckBox.IsFocused | Should -BeTrue
            $State.Ui.newLastNameTextBox.Text = 'Locked'
            $State.Ui.newDisabledCheckBox.IsFocused | Should -BeFalse
        }

        It 'Names the field of the account, not the domain before it, and hides both' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "sAMAccountName", "label": "Account" }, { "attribute": "userPrincipalName", "visible": false }'
            $State = Show-TestNewObject -Directory $Directory
            $State.Ui.newSamLabel.Text | Should -Be 'Account:'
            $State.Ui.newSamPrefixTextBlock.Text | Should -Be 'HARDENBOX\'
            Test-TestVisible -Control $State.Ui.newSuffixTextBlock | Should -BeFalse
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "sAMAccountName", "visible": false }')
            Test-TestVisible -Control $State.Ui.newSamLabel | Should -BeFalse
            Test-TestVisible -Control $State.Ui.newSamPrefixTextBlock | Should -BeFalse
            Test-TestVisible -Control $State.Ui.newSamTextBox | Should -BeFalse
        }

        It 'Lets the fields be typed when the commands are not run' {
            $script:PSGPOFormCommandMode = 'Never'
            try {
                $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                    { "attribute": "employeeID", "required": true, "readOnly": { "command": "$true" } },
                    { "attribute": "mail", "required": true, "readOnly": true, "default": { "command": "''x''" } }'
                $Fields = (Show-TestNewObject -Directory $Directory).Form.Fields
                foreach ($Name in 'employeeID', 'mail') { Test-PSGPOFormLocked -Field $Fields[$Name] | Should -BeFalse; Test-TestVisible -Control $Fields[$Name].Control | Should -BeTrue }
                # The name a hidden field would calculate.
                $Directory = New-TestDirectory -Form 'NewGroup' -Fields '{ "field": "cn", "visible": false, "default": { "command": "''Made''" } }'
                Test-TestVisible -Control (Show-TestNewObject -Directory $Directory -Kind 'Group').Form.Fields.cn.Control | Should -BeTrue
            } finally { $script:PSGPOFormCommandMode = 'Auto' }
        }

        It 'Does not take the place of what was typed while nobody knows whether the field is <Key>' -ForEach @(
            @{ Key = 'readOnly'; Test = '-eq' }
            @{ Key = 'visible'; Test = '-ne' }
        ) {
            $global:PSGPOTestFailure = $false
            try {
                $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields "
                    { `"attribute`": `"mail`", `"default`": { `"command`": `"\`"`$(`$Request.sn).`$(`$Request.l)@contoso.com\`"`" }, `"$Key`": { `"command`": `"if (`$global:PSGPOTestFailure) { throw 'No server' }; `$Request.l $Test 'Locked'`" } }, { `"attribute`": `"l`" }")
                $Fields = $State.Form.Fields
                $State.Ui.newLastNameTextBox.Text = 'Doe'
                $Fields.mail.Control.Text | Should -Be 'Doe.@contoso.com'
                $Fields.mail.Control.Text = 'typed@contoso.com'
                $global:PSGPOTestFailure = $true
                $Fields.l.Control.Text = 'Paris'
                Test-PSGPOFormLocked -Field $Fields.mail | Should -BeTrue
                $Fields.mail.Control.Text | Should -Be 'typed@contoso.com'
                $global:PSGPOTestFailure = $false
                Invoke-Click $Fields.mail.Link.Retry
                Test-PSGPOFormLocked -Field $Fields.mail | Should -BeFalse
                $State.Ui.newLastNameTextBox.Text = 'Lee'
                $Fields.mail.Control.Text | Should -Be 'typed@contoso.com' -Because 'it was typed'
                # Really read only, or hidden: the calculated one, which it follows from then on.
                $Fields.l.Control.Text = 'Locked'
                $Fields.mail.Control.Text | Should -Be 'Lee.Locked@contoso.com'
                $Fields.l.Control.Text = 'Lyon'
                $State.Ui.newLastNameTextBox.Text = 'Roe'
                $Fields.mail.Control.Text | Should -Be 'Roe.Lyon@contoso.com'
            } finally { Remove-Variable -Name PSGPOTestFailure -Scope Global }
        }

        It 'Takes the place of what was typed in a field that was read only before a failure, and is again after it' {
            $global:PSGPOTestFailure = $false
            try {
                $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '
                    { "attribute": "mail", "default": { "command": "if ($Request.l -ne ''Nice'') { throw ''No address'' }; ''nice@contoso.com''" }, "readOnly": { "command": "if ($global:PSGPOTestFailure) { throw ''No server'' }; $Request.l -in ''Lyon'', ''Nice''" } }, { "attribute": "l" }')
                $Fields = $State.Form.Fields
                $Fields.mail.Control.Text = 'typed@contoso.com'
                $Fields.l.Control.Text = 'Lyon'
                Test-PSGPOFormLocked -Field $Fields.mail | Should -BeTrue
                $global:PSGPOTestFailure = $true
                $Fields.l.Control.Text = 'Nice'
                $Fields.mail.Control.Text | Should -Be 'typed@contoso.com' -Because 'nobody knows whether it can be typed'
                $global:PSGPOTestFailure = $false
                Invoke-Click $Fields.mail.Link.Retry
                Test-PSGPOFormLocked -Field $Fields.mail | Should -BeTrue
                $Fields.mail.Control.Text | Should -Be 'nice@contoso.com'
                $Fields.mail.Link.ViewText.Text | Should -Be 'nice@contoso.com'
            } finally { Remove-Variable -Name PSGPOTestFailure -Scope Global }
        }

        It 'Is an error when its list does not have it, once the field is read only, <Case>' -ForEach @(
            @{ Case = 'after something was chosen'; Failure = $false }
            @{ Case = 'after a failure'; Failure = $true }
        ) {
            $global:PSGPOTestFailure = $false
            try {
                $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '
                    { "attribute": "department", "label": "Team", "list": [ "Sales", "Workshop" ], "default": { "command": "if ($Request.sn -eq ''Doe'') { ''Logistics'' } else { ''Sales'' }" }, "readOnly": { "command": "if ($global:PSGPOTestFailure) { throw ''No server'' }; $Request.l -eq ''Locked''" } },
                    { "attribute": "l" }')
                $Team = $State.Form.Fields.department
                $Team.Link.Box.SelectedIndex = 2
                $State.Ui.newLastNameTextBox.Text = 'Doe'
                Get-PSGPOFormValue -Field $Team | Should -Be 'Workshop' -Because 'it was chosen'
                $global:PSGPOTestFailure = $Failure
                $State.Form.Fields.l.Control.Text = 'Locked'
                if ($Failure) {
                    Get-PSGPOFormValue -Field $Team | Should -Be 'Workshop'
                    $global:PSGPOTestFailure = $false
                    Invoke-Click $Team.Link.Retry
                }
                Test-PSGPOFormLocked -Field $Team | Should -BeTrue
                Get-PSGPOFormValue -Field $Team | Should -BeNullOrEmpty
                $Team.Link.MessageText.Text | Should -Be 'The value cannot be calculated: Team does not have the value Logistics.'
                Get-PSGPOFormProblem -Form $State.Form | Should -Be 'The value of Team cannot be calculated: Team does not have the value Logistics.'
                # One the list has: no error is left.
                $State.Ui.newLastNameTextBox.Text = 'Lee'
                Get-PSGPOFormValue -Field $Team | Should -Be 'Sales'
                $Team.Link.Message.IsVisible | Should -BeFalse
                Get-PSGPOFormProblem -Form $State.Form | Should -Not -BeLike '*Team*'
            } finally { Remove-Variable -Name PSGPOTestFailure -Scope Global }
        }

        It 'Is an error for buttons the list leaves out, once they are read only' {
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewGroup' -Fields '
                { "field": "groupScope", "list": [ "DomainLocal", "Global" ], "default": { "command": "if ($Request.description) { ''Universal'' }" }, "readOnly": { "command": "$Request.info -eq ''Locked''" } }, { "attribute": "description" }, { "attribute": "info" }') -Kind 'Group'
            $Fields = $State.Form.Fields
            $State.Ui.newScopeDomainLocalRadio.IsChecked = $true
            $Fields.description.Control.Text = 'x'
            Get-PSGPOFormValue -Field $Fields.groupScope | Should -Be 'DomainLocal' -Because 'it was chosen'
            $Fields.info.Control.Text = 'Locked'
            $Fields.groupScope.Link.MessageText.Text | Should -BeLike '*does not have the value Universal.'
            Get-PSGPOFormProblem -Form $State.Form | Should -BeLike '*does not have the value Universal.'
            # It can be chosen again: no error is left under it.
            $Fields.info.Control.Text = ''
            $State.Ui.newScopeDomainLocalRadio.IsChecked = $true
            $Fields.groupScope.Link.Message.IsVisible | Should -BeFalse
            Get-PSGPOFormValue -Field $Fields.groupScope | Should -Be 'DomainLocal'
            $Fields.info.Control.Text = 'Locked'
            $Fields.groupScope.Link.Message.IsVisible | Should -BeTrue
            $Fields.description.Control.Text = ''
            Get-PSGPOFormValue -Field $Fields.groupScope | Should -Be 'Global'
            $Fields.groupScope.Link.Message.IsVisible | Should -BeFalse
        }

        It 'Is an error for buttons the list leaves out, once they are shown' {
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewGroup' -Fields '
                { "field": "groupScope", "list": [ "DomainLocal", "Global" ], "default": { "command": "if ($Request.description) { $Request.description } else { ''Universal'' }" }, "visible": { "command": "$Request.info -eq ''Show''" } }, { "attribute": "description" }, { "attribute": "info" }') -Kind 'Group'
            $Fields = $State.Form.Fields
            $Scope = $Fields.groupScope
            Get-PSGPOFormValue -Field $Scope | Should -Be 'Universal' -Because 'the list of a hidden field is not looked at'
            Get-PSGPOFormProblem -Form $State.Form | Should -Not -BeLike '*Universal*'
            foreach ($Turn in 1, 2) {
                $Fields.info.Control.Text = 'Show'
                Get-PSGPOFormValue -Field $Scope | Should -Be 'Global' -Because "nobody sees Universal (turn $Turn)"
                $State.Ui.newScopeGlobalRadio.IsChecked | Should -BeTrue
                $Scope.Link.MessageText.Text | Should -BeLike '*does not have the value Universal.'
                $Fields.info.Control.Text = ''
                Get-PSGPOFormValue -Field $Scope | Should -Be 'Universal'
            }
            $Fields.description.Control.Text = 'DomainLocal'
            $Fields.info.Control.Text = 'Show'
            Get-PSGPOFormValue -Field $Scope | Should -Be 'DomainLocal'
            $Scope.Link.Message.IsVisible | Should -BeFalse
        }

        It 'Is not the one of before when the command fails, whatever its list has since (<Case>)' -ForEach @(
            @{ Case = 'chosen, then read only'; Lock = '{ "command": "$Request.l -eq ''Locked''" }' }
            @{ Case = 'always read only'; Lock = 'true' }
        ) {
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields "
                { `"attribute`": `"department`", `"label`": `"Team`", `"list`": { `"command`": `"if (`$Request.title -ne 'Small') { 'Sales' }; 'Workshop'`" }, `"default`": { `"command`": `"if (`$Request.sn -eq 'Bad') { throw 'No server' }; 'Sales'`" }, `"readOnly`": $Lock },
                { `"attribute`": `"l`" }, { `"attribute`": `"title`" }")
            $Fields = $State.Form.Fields
            $Team = $Fields.department
            if ($Lock -ne 'true') { $Team.Link.Box.SelectedIndex = 2 }
            $State.Ui.newLastNameTextBox.Text = 'Bad'
            $Team.Rules.default.Problem | Should -Be 'No server'
            $Fields.title.Control.Text = 'Small'
            $Fields.l.Control.Text = 'Locked'
            $Team.Rules.default.Problem | Should -Be 'No server'
            $Fields.title.Control.Text = 'Full'
            $Team.Link.MessageText.Text | Should -Be 'The value cannot be calculated: No server'
            Get-PSGPOFormProblem -Form $State.Form | Should -Be 'The value of Team cannot be calculated: No server'
            # Calculated again: its own value, and no error.
            $State.Ui.newLastNameTextBox.Text = 'Doe'
            Get-PSGPOFormValue -Field $Team | Should -Be 'Sales'
            $Team.Link.Message.IsVisible | Should -BeFalse
        }

        It 'Keeps what was typed while the command that failed is asked again' {
            $env:PSGPOTestDown = ''
            $script:PSGPOFormInline = $false
            try {
                $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '
                    { "attribute": "mail", "default": { "command": "if ($Request.sn) { Start-Sleep -Milliseconds 1500 }; \"$($Request.sn)@contoso.com\"" }, "readOnly": { "command": "if ($env:PSGPOTestDown) { throw ''No server'' }; $Request.l -eq ''Locked''" } }, { "attribute": "l" }')
                $Fields = $State.Form.Fields
                $Mail = $Fields.mail
                $Busy = { @($Mail.Rules.Values | Where-Object { $_.Reading }).Count }
                Invoke-UiLoop -Until { -not (& $Busy) } -TimeoutMilliseconds 60000
                $Mail.Control.Text = 'typed@contoso.com'
                $env:PSGPOTestDown = '1'
                $Fields.l.Control.Text = 'Paris'
                Invoke-UiLoop -Until { -not (& $Busy) } -TimeoutMilliseconds 30000
                $Mail.Rules.readOnly.Problem | Should -Be 'No server'
                $env:PSGPOTestDown = ''
                # The default runs; the other one waits behind it, its error cleared.
                $State.Ui.newLastNameTextBox.Text = 'Lee'
                Invoke-UiLoop -Until { $script:PSGPOFormRun -and $script:PSGPOFormRun.Rule.Type -eq 'default' } -TimeoutMilliseconds 30000
                Invoke-Click $Mail.Link.Retry
                $Mail.Rules.readOnly.Problem | Should -BeNullOrEmpty
                Invoke-UiLoop -Until { -not $Mail.Rules.default.Reading } -TimeoutMilliseconds 30000
                $Mail.Rules.readOnly.Reading | Should -BeTrue -Because 'the default ended first'
                $Mail.Control.Text | Should -Be 'typed@contoso.com'
                Invoke-UiLoop -Until { -not (& $Busy) } -TimeoutMilliseconds 30000
                $Mail.Computed.Value | Should -Be 'Lee@contoso.com'
                Test-PSGPOFormLocked -Field $Mail | Should -BeFalse
                $Mail.Control.Text | Should -Be 'typed@contoso.com'
            } finally { $script:PSGPOFormInline = $true; Remove-Item -Path Env:PSGPOTestDown -ErrorAction Ignore }
        }

        It 'Is not the one of before when the command gives nothing: the first one of the list, for the buttons and a choice' {
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewGroup' -Fields '{ "field": "groupScope", "readOnly": true, "list": [ "DomainLocal", "Universal" ], "default": { "command": "if ($Request.description -eq ''all'') { ''Universal'' }" } }, { "attribute": "description" }') -Kind 'Group'
            $Fields = $State.Form.Fields
            foreach ($Case in @('', 'DomainLocal'), @('all', 'Universal'), @('x', 'DomainLocal'), @('all', 'Universal'), @('', 'DomainLocal')) {
                $Fields.description.Control.Text = $Case[0]
                Get-PSGPOFormValue -Field $Fields.groupScope | Should -Be $Case[1] -Because "the description is '$($Case[0])'"
            }
            $Type = @(Get-PSGPOPreferenceCatalog | ForEach-Object { $_.Items } | Where-Object { $_.Element -eq 'Drive' })[0]
            $Made = New-PSGPOPreferenceForm -Type $Type -Scope User -Item $null -Directory $null
            $Directory = New-TestDirectory -Form 'PreferenceDrive' -Fields '{ "field": "action", "list": [ "Create", "Replace" ], "default": { "command": "if ($Request.label -eq ''Rep'') { ''Replace'' }" } }'
            $Form = Initialize-PSGPOForm -Name 'PreferenceDrive' -Directory $Directory -Ui ([hashtable]$Made.Controls)
            (& $Made.GetValues)['action'] | Should -Be 'C'
            foreach ($Case in @('a', 'C'), @('Rep', 'R'), @('x', 'C'), @('y', 'C'), @('Rep', 'R'), @('', 'C')) {
                $Made.Controls['label'].Text = $Case[0]
                (& $Made.GetValues)['action'] | Should -Be $Case[1] -Because "the label is '$($Case[0])'"
            }
            Reset-PSGPOForm -Form $Form
        }

        It 'Keeps a name changed with the menu of its box' {
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "cn", "default": { "command": "if ($Request.sn) { \"$($Request.sn) $($Request.givenName)\".Trim() }" } }')
            $Box = $State.Ui.newFullNameTextBox
            $State.Ui.newLastNameTextBox.Text = 'Doe'
            $Box.Text | Should -Be 'Doe'
            $null = $Box.Focus()
            $Box.Text = 'Typed By Hand'
            $Box.ContextFlyout.ShowAt($Box)
            Invoke-UiLoop -TimeoutMilliseconds 50
            $Box.ContextFlyout.IsOpen | Should -BeTrue
            $Box.IsKeyboardFocusWithin | Should -BeFalse -Because 'the menu has the keyboard'
            $Box.Text = 'By Hand'
            $Box.ContextFlyout.Hide()
            $State.Ui.newFirstNameTextBox.Text = 'Ann'
            $Box.Text | Should -Be 'By Hand'
        }

        It 'Keeps the value of Forms.json in a field the window fills, where nobody sees or changes it' {
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "cn", "readOnly": true, "default": "From the file" }, { "attribute": "sAMAccountName", "visible": false, "default": "fromfile" }')
            $State.Ui.newFirstNameTextBox.Text = 'Ann'
            $State.Ui.newLastNameTextBox.Text = 'Lee'
            $State.Ui.newLogonTextBox.Text = 'ann.lee'
            $State.Ui.newFullNameTextBox.Text | Should -Be 'From the file'
            $State.Ui.newSamTextBox.Text | Should -Be 'fromfile'
            # Without a value of the file, the window fills them as it does.
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "cn", "readOnly": true }, { "attribute": "sAMAccountName", "visible": false }')
            $State.Ui.newFirstNameTextBox.Text = 'Ann'
            $State.Ui.newLastNameTextBox.Text = 'Lee'
            $State.Ui.newLogonTextBox.Text = 'ann.lee'
            $State.Ui.newFullNameTextBox.Text | Should -Be 'Ann Lee'
            $State.Ui.newSamTextBox.Text | Should -Be 'ann.lee'
        }

        It 'Writes yes or no as the directory does' {
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "msTSAllowLogon", "default": true }')
            $State.Form.Fields.msTSAllowLogon.Link.Box.SelectedItem | Should -Be 'Yes'
            (Get-PSGPOFormAttribute -Form $State.Form)['msTSAllowLogon'] | Should -Be 'TRUE'
        }

        It 'Shows a hidden field its command would fill when the commands are not run' {
            $script:PSGPOFormCommandMode = 'Never'
            try {
                $Directory = New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "employeeID", "required": true, "visible": false, "default": { "command": "''7''" } }, { "attribute": "info", "visible": false, "default": "HMAD" }'
                $State = Show-TestNewObject -Directory $Directory
                Test-TestVisible -Control $State.Form.Fields.employeeID.Control | Should -BeTrue
                Test-TestVisible -Control $State.Form.Fields.info.Control | Should -BeFalse
                Get-PSGPOFormProblem -Form $State.Form | Should -Be 'employeeID is required.'
            } finally { $script:PSGPOFormCommandMode = 'Auto' }
        }

        It 'Takes one value for the description, as the directory does' {
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "description" }, { "attribute": "otherTelephone" }')
            $State.Form.Fields.description.Kind | Should -Be 'Text'
            $State.Form.Fields.description.Control.AcceptsReturn | Should -BeFalse
            $State.Form.Fields.otherTelephone.Kind | Should -Be 'Values'
            # One that has several already keeps them.
            Get-PSGPOFormAttributeKind -Schema @{ Name = 'description'; IsSingleValued = $false; Syntax = '2.5.5.12' } -Count 2 | Should -Be 'Values'
        }

        It 'Takes no place in the window without a file, and names its lists for a screen reader' {
            $State = Show-TestNewObject -Directory (New-TestDirectory)
            $State.Ui.newFormPanel.Parent.IsVisible | Should -BeFalse
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "l", "label": "Site", "list": [ "Paris" ] }, { "attribute": "department", "list": [ "IT" ] }')
            Test-TestVisible -Control $State.Form.Fields.l.Link.Box | Should -BeTrue
            [Avalonia.Automation.AutomationProperties]::GetName($State.Form.Fields.l.Link.Box) | Should -Be 'Site'
            [Avalonia.Automation.AutomationProperties]::GetName($State.Form.Fields.department.Link.Box) | Should -Be 'department'
        }

        It 'Changes an account that never expires when the expiration is required' {
            $Directory = New-TestDirectory -Form 'UserProperties' -Fields '{ "attribute": "accountExpires", "required": true }'
            $User = @($Directory.GetObjects($script:Paris, $false) | Where-Object { $_.ObjectClass -eq 'user' })[0]
            $Window = New-PSGPOPropertiesWindow -Sheet (New-PSGPOPropertySheet -Directory $Directory -DistinguishedName $User.DistinguishedName) -Directory $Directory
            $script:Shown.Add($Window)
            $Window.Tag.Form.Fields.accountExpires.Control.Text | Should -Be 'Never'
            $Window.Tag.Form.Fields.telephoneNumber.Control.Text = '+33 1 23'
            Invoke-PSGPOPropertiesApply -State $Window.Tag | Should -BeTrue
        }
    }
}
