#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# Forms.json in the windows (PSGPOFormWindow.ps1, PSGPOFormRule.ps1): each test gives a file to the sample
# directory, opens a real window and drives its controls. Skipped when the Avalonia runtime is not
# installed.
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

    Describe 'Forms.json in a new object' -Skip:$AvaloniaMissing {
        AfterEach { Close-TestWindow }

        It 'Changes nothing without a file' {
            $State = Show-TestNewObject -Directory (New-TestDirectory)
            $State.Form | Should -BeNullOrEmpty
            $State.Ui.newFormPanel.Children.Count | Should -Be 0
            (Get-PSGPOFormLink -Control $State.Ui.newFirstNameTextBox).Holder | Should -BeNullOrEmpty
            $State.Ui.newErrorTextBlock.IsVisible | Should -BeFalse
        }

        It 'Names, requires and hides the fields, adds attributes and writes them with the object' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "field": "givenName", "label": { "en": "Given name", "fr": "Prénom" }, "required": true },
                { "field": "passwordNeverExpires", "visible": false },
                { "attribute": "employeeID", "label": "Employee number", "required": true },
                { "attribute": "otherTelephone" },
                { "attribute": "company", "default": "Contoso" }'
            $State = Show-TestNewObject -Directory $Directory
            $Form = $State.Form
            (Get-PSGPOFormCaptionText -Label $Form.Fields.givenName.Label) | Should -Be 'Given name: *'
            Test-TestVisible -Control $State.Ui.newNeverExpiresCheckBox | Should -BeFalse
            Test-TestVisible -Control $State.Ui.newMustChangeCheckBox | Should -BeTrue
            (Get-PSGPOFormCaptionText -Label $Form.Fields.employeeID.Label) | Should -Be 'Employee number: *'
            $Form.Fields.company.Control.Text | Should -Be 'Contoso'
            $Form.Fields.otherTelephone.Kind | Should -Be 'Values'

            $State.Ui.newLastNameTextBox.Text = 'Forms'
            $State.Ui.newLogonTextBox.Text = 'aforms'
            Invoke-Click $State.Ui.newOkButton
            $State.Done | Should -BeFalse
            $State.Ui.newErrorTextBlock.Text | Should -Be 'Given name is required.'
            $State.Ui.newFirstNameTextBox.Text = 'Alice'
            Invoke-Click $State.Ui.newOkButton
            $State.Ui.newErrorTextBlock.Text | Should -Be 'Employee number is required.'
            $Form.Fields.employeeID.Control.Text = '1042'
            $Form.Fields.otherTelephone.Control.Text = "+33 1`n+33 2"
            Invoke-Click $State.Ui.newOkButton
            $State.Ui.newErrorTextBlock.IsVisible | Should -BeFalse
            $State.Done | Should -BeTrue
            $Values = $Directory.ReadAttributes($State.Made.DistinguishedName)
            $Values['employeeID'] | Should -Be '1042'
            $Values['company'] | Should -Be 'Contoso'
            $Values['otherTelephone'] | Should -Be @('+33 1', '+33 2')
        }

        It 'Shows a list, its labels and its default, and asks a command that reads another field' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "l", "label": "Site", "list": [ "Paris", { "value": "LYS", "label": "Lyon" } ], "default": "LYS" },
                { "attribute": "department", "list": { "command": "if ($Request.l -eq ''Paris'') { ''Sales'', ''IT'' } else { [pscustomobject]@{ Value = ''R&D''; Label = ''Research'' } }" } }'
            $Form = (Show-TestNewObject -Directory $Directory).Form
            Get-TestList -Field $Form.Fields.l | Should -Be @('', 'Paris', 'Lyon')
            $Form.Fields.l.Link.Box.SelectedIndex | Should -Be 2
            $Form.Fields.l.Control.Text | Should -Be 'LYS'
            Get-TestList -Field $Form.Fields.department | Should -Be @('', 'Research')
            $Form.Fields.department.Link.Box.SelectedIndex = 1
            (Get-PSGPOFormAttribute -Form $Form)['department'] | Should -Be 'R&D'
            # Another site: its own departments, and the one of the other site is forgotten.
            $Form.Fields.l.Link.Box.SelectedIndex = 1
            Get-TestList -Field $Form.Fields.department | Should -Be @('', 'Sales', 'IT')
            (Get-PSGPOFormAttribute -Form $Form).Contains('department') | Should -BeFalse
        }

        It 'Gives the form to a command: its values, its name, never the password' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "info", "readOnly": true, "default": { "command": "$Request | ConvertTo-Json -Compress -Depth 3" } },
                { "attribute": "comment", "readOnly": true, "default": { "command": "param($Form) \"$($Form.givenName)-$($Form.Form)-$($Form.Action)-$($Form.Domain)\"", "dependsOn": [ "givenName" ] } }'
            $State = Show-TestNewObject -Directory $Directory
            $State.Ui.newPasswordTextBox.Text = 'Sup3rSecret!'
            $State.Ui.newFirstNameTextBox.Text = 'Zoe'
            $State.Form.Fields.comment.Control.Text | Should -Be 'Zoe-NewUser-New-hardenbox.labo'
            $State.Form.Fields.info.Control.Text | Should -Not -BeLike '*Sup3r*'
            $Request = $State.Form.Fields.info.Control.Text | ConvertFrom-Json
            $Request.Values.givenName | Should -Be 'Zoe'
            $Request.mustChangePassword | Should -BeTrue
            $Request.Container | Should -Be $script:Paris
        }

        It 'Says a command that fails under its field, and reads it again' {
            $global:PSGPOTestFailure = $true
            try {
                $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                    { "attribute": "l", "required": true, "list": { "command": "if ($global:PSGPOTestFailure) { throw ''No site today'' }; ''Paris''" } },
                    { "field": "givenName", "visible": { "command": "Get-NothingOfTheKind" } }'
                $State = Show-TestNewObject -Directory $Directory
                $Field = $State.Form.Fields.l
                $Field.Link.Message.IsVisible | Should -BeTrue
                $Field.Link.MessageText.Text | Should -Be 'The list cannot be read: No site today'
                # Not known: shown, and read only.
                $State.Form.Fields.givenName.Visible | Should -BeTrue
                Test-PSGPOFormLocked -Field $State.Form.Fields.givenName | Should -BeTrue
                $State.Form.Fields.givenName.Link.MessageText.Text | Should -BeLike 'Whether this field is shown cannot be calculated:*Get-NothingOfTheKind*'
                Get-PSGPOFormProblem -Form $State.Form | Should -BeLike '*required, and its list cannot be read: No site today'
                $global:PSGPOTestFailure = $false
                Invoke-Click $Field.Link.Retry
                $Field.Link.Message.IsVisible | Should -BeFalse
                Get-TestList -Field $Field | Should -Be 'Paris'
            } finally { Remove-Variable -Name PSGPOTestFailure -Scope Global }
        }

        It 'Leaves out an attribute the forest does not have, and a form that is wrong, and says it' {
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "noSuchAttribute" }, { "attribute": "company" }')
            $State.Ui.newErrorTextBlock.Text | Should -BeLike '*noSuchAttribute*'
            $State.Form.Fields.Contains('company') | Should -BeTrue
            $State = Show-TestNewObject -Directory (New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "l", "color": "red" }')
            $State.Form | Should -BeNullOrEmpty
            $State.Ui.newErrorTextBlock.Text | Should -BeLike '*color*'
        }

        It 'Takes a logon name with another suffix' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '{ "field": "userPrincipalName", "default": { "command": "if ($Request.sn) { \"$($Request.sn)@contoso.net\".ToLower() }" }, "readOnly": true }'
            $State = Show-TestNewObject -Directory $Directory
            $State.Ui.newLastNameTextBox.Text = 'Martin'
            $State.Ui.newLogonTextBox.Text | Should -Be 'martin@contoso.net'
            $State.Ui.newSamTextBox.Text | Should -Be 'martin'
            Invoke-Click $State.Ui.newOkButton
            $State.Ui.newErrorTextBlock.Text | Should -BeNullOrEmpty
            $State.Made.UserPrincipalName | Should -Be 'martin@contoso.net'
        }

        It 'Keeps the choices of the buttons: the group scope' {
            $Directory = New-TestDirectory -Form 'NewGroup' -Fields '
                { "field": "groupScope", "list": [ { "value": "DomainLocal", "label": "Local" }, "Universal" ], "default": "Universal" },
                { "field": "groupType", "readOnly": true }'
            $State = Show-TestNewObject -Directory $Directory -Kind 'Group'
            $State.Ui.newScopeUniversalRadio.IsChecked | Should -BeTrue
            $State.Ui.newScopeGlobalRadio.IsChecked | Should -BeFalse
            Test-TestVisible -Control $State.Ui.newScopeGlobalRadio | Should -BeFalse
            $State.Ui.newScopeDomainLocalRadio.Content | Should -Be 'Local'
            (Get-PSGPOFormLink -Control $State.Ui.newTypeSecurityRadio).Inner.IsHitTestVisible | Should -BeFalse
            (Get-PSGPOFormLink -Control $State.Ui.newTypeDistributionRadio).Inner.IsHitTestVisible | Should -BeFalse
            $State.Ui.newScopeDomainLocalRadio.IsChecked = $true
            $State.Ui.newScopeUniversalRadio.IsChecked | Should -BeFalse
            $State.Ui.newTypeSecurityRadio.IsChecked | Should -BeTrue
        }
    }

    Describe 'Read only, shown or not, calculated again' -Skip:$AvaloniaMissing {
        AfterEach { Close-TestWindow }

        It 'Shows a field read only on its colour, with the value a command gives' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "mail", "label": "Mail", "readOnly": true, "default": { "command": "if ($Request.givenName) { \"$($Request.givenName).$($Request.sn)@contoso.com\".ToLower() }" } },
                { "field": "mustChangePassword", "readOnly": true }'
            $State = Show-TestNewObject -Directory $Directory
            $Mail = $State.Form.Fields.mail
            $State.Ui.newFirstNameTextBox.Text = 'Jean'
            $State.Ui.newLastNameTextBox.Text = 'Dupont'
            Test-TestVisible -Control $Mail.Control | Should -BeFalse
            Test-TestVisible -Control $Mail.Link.View | Should -BeTrue
            $Mail.Link.ViewText.Text | Should -Be 'jean.dupont@contoso.com'
            $Mail.Link.View.Background | Should -Not -BeNullOrEmpty
            "$($Mail.Link.View.Background.Color)" | Should -Not -Be "$($State.Window.Background.Color)"
            # A check box: on the same colour, it does not answer.
            $Link = (Get-PSGPOFormLink -Control $State.Ui.newMustChangeCheckBox)
            "$($Link.Inner.Background.Color)" | Should -Be "$($Mail.Link.View.Background.Color)"
            $Link.Inner.IsHitTestVisible | Should -BeFalse
            $State.Ui.newMustChangeCheckBox.Focusable | Should -BeFalse
            $State.Ui.newLogonTextBox.Text = 'jdupont'
            Invoke-Click $State.Ui.newOkButton
            $State.Ui.newErrorTextBlock.Text | Should -BeNullOrEmpty
            $State.Made.Mail | Should -Be 'jean.dupont@contoso.com'
        }

        It 'Is read only when a command says it, and can be changed again' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "company", "readOnly": { "command": "$Request.sn -eq ''Locked''" }, "default": "Contoso" },
                { "attribute": "l", "list": [ "Paris", "Lyon" ], "readOnly": { "command": "$Request.sn -eq ''Locked''" } },
                { "field": "accountDisabled", "readOnly": { "command": "$Request.sn -eq ''Locked''" } }'
            $State = Show-TestNewObject -Directory $Directory
            $Fields = $State.Form.Fields
            Test-TestVisible -Control $Fields.company.Control | Should -BeTrue
            Test-TestVisible -Control $Fields.l.Link.Box | Should -BeTrue
            $Fields.l.Link.Box.SelectedIndex = 1
            $State.Ui.newLastNameTextBox.Text = 'Locked'
            Test-TestVisible -Control $Fields.company.Control | Should -BeFalse
            $Fields.company.Link.ViewText.Text | Should -Be 'Contoso'
            Test-TestVisible -Control $Fields.l.Link.Box | Should -BeFalse
            $Fields.l.Link.ViewText.Text | Should -Be 'Paris'
            $Fields.accountDisabled.Link.Inner.Background | Should -Not -BeNullOrEmpty
            $State.Ui.newLastNameTextBox.Text = 'Free'
            Test-TestVisible -Control $Fields.company.Control | Should -BeTrue
            Test-TestVisible -Control $Fields.company.Link.View | Should -BeFalse
            Test-TestVisible -Control $Fields.l.Link.Box | Should -BeTrue
            $Fields.accountDisabled.Link.Inner.Background | Should -BeNullOrEmpty
            $Fields.accountDisabled.Link.Inner.IsHitTestVisible | Should -BeTrue
            $State.Ui.newDisabledCheckBox.Focusable | Should -BeTrue
        }

        It 'Is shown when a command says it; hidden, its label is too and what was typed is forgotten' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "l", "list": [ "Paris", "Lyon" ] },
                { "attribute": "employeeType", "label": "Contract", "required": true, "visible": { "command": "$Request.l -eq ''Paris''" }, "list": { "command": "''Internal'', ''External''" } },
                { "field": "givenName", "visible": { "command": "$Request.l -ne ''Lyon''" } }'
            $State = Show-TestNewObject -Directory $Directory
            $Fields = $State.Form.Fields
            Test-TestVisible -Control $Fields.employeeType.Link.Holder | Should -BeFalse
            Test-TestVisible -Control $Fields.employeeType.Label | Should -BeFalse
            # Hidden: its list is not read, and it is not required.
            $Fields.employeeType.Rules.list.Known | Should -BeFalse
            Get-PSGPOFormProblem -Form $State.Form | Should -BeNullOrEmpty
            $Fields.l.Link.Box.SelectedIndex = 1
            Test-TestVisible -Control $Fields.employeeType.Link.Box | Should -BeTrue
            Test-TestVisible -Control $Fields.employeeType.Label | Should -BeTrue
            Get-TestList -Field $Fields.employeeType | Should -Be @('Internal', 'External')
            Get-PSGPOFormProblem -Form $State.Form | Should -Be 'Contract is required.'
            $Fields.employeeType.Link.Box.SelectedIndex = 1
            $State.Ui.newFirstNameTextBox.Text = 'Typed'
            $Fields.l.Link.Box.SelectedIndex = 2
            Test-TestVisible -Control $Fields.employeeType.Link.Holder | Should -BeFalse
            (Get-PSGPOFormAttribute -Form $State.Form).Contains('employeeType') | Should -BeFalse
            Test-TestVisible -Control $State.Ui.newFirstNameTextBox | Should -BeFalse
            $State.Ui.newFirstNameTextBox.Text | Should -BeNullOrEmpty
            $Fields.l.Link.Box.SelectedIndex = 1
            Test-TestVisible -Control $State.Ui.newFirstNameTextBox | Should -BeTrue
            $Fields.employeeType.Link.Box.SelectedIndex | Should -Be -1
        }

        It 'Calculates every other field again when it says it, none when it says not' {
            $global:PSGPOTestCount = @{ info = 0; comment = 0; l = 0 }
            try {
                $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                    { "attribute": "l", "recalculate": true, "list": { "command": "$global:PSGPOTestCount.l++; ''Paris'', ''Lyon''" } },
                    { "attribute": "info", "readOnly": true, "default": { "command": "$global:PSGPOTestCount.info++; \"$($global:PSGPOTestCount.info)\"" } },
                    { "attribute": "comment", "list": { "command": "$global:PSGPOTestCount.comment++; $Request.givenName; ''Other''" } },
                    { "field": "givenName", "recalculate": false }'
                $State = Show-TestNewObject -Directory $Directory
                $Count = $global:PSGPOTestCount
                @($Count.info, $Count.comment, $Count.l) | Should -Be @(1, 1, 1)
                # Its own rule is not calculated again; those of the others, which do not read it, are.
                $State.Form.Fields.l.Link.Box.SelectedIndex = 1
                @($Count.info, $Count.comment, $Count.l) | Should -Be @(2, 2, 1)
                $State.Form.Fields.info.Link.ViewText.Text | Should -Be '2'
                # comment reads givenName, which says false.
                $State.Ui.newFirstNameTextBox.Text = 'Ana'
                @($Count.info, $Count.comment, $Count.l) | Should -Be @(2, 2, 1)
                # A field that says nothing: those that read it only.
                $State.Ui.newLastNameTextBox.Text = 'Lee'
                @($Count.info, $Count.comment, $Count.l) | Should -Be @(2, 2, 1)
            } finally { Remove-Variable -Name PSGPOTestCount -Scope Global }
        }

        It 'Keeps what is typed over a calculated value, and ends when two fields never agree' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "info", "default": { "command": "\"Hello $($Request.givenName)\"" } },
                { "attribute": "l", "readOnly": true, "default": { "command": "\"$($Request.c)1\"" } },
                { "attribute": "c", "readOnly": true, "default": { "command": "\"$($Request.l)2\"" } }'
            $State = Show-TestNewObject -Directory $Directory
            $State.Ui.newFirstNameTextBox.Text = 'Ana'
            $State.Form.Fields.info.Control.Text | Should -Be 'Hello Ana'
            $State.Form.Fields.info.Control.Text = 'Mine'
            $State.Ui.newFirstNameTextBox.Text = 'Bob'
            $State.Form.Fields.info.Control.Text | Should -Be 'Mine'
            $State.Form.Fields.l.Control.Text.Length | Should -BeLessThan 40
        }

        It 'Refuses OK when the value of a field nobody can type is not known' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "employeeID", "label": "Number", "visible": false, "default": { "command": "throw ''No number''" } }'
            $State = Show-TestNewObject -Directory $Directory
            $State.Ui.newLastNameTextBox.Text = 'Martin'
            $State.Ui.newLogonTextBox.Text = 'martin'
            Invoke-Click $State.Ui.newOkButton
            $State.Done | Should -BeFalse
            $State.Ui.newErrorTextBlock.Text | Should -Be 'The value of Number cannot be calculated: No number'
        }

        It 'Does not run the commands of a domain that is not the one of the computer' {
            $script:PSGPOFormCommandMode = 'Never'
            try {
                $Directory = New-TestDirectory -Form 'NewUser' -Fields '{ "attribute": "l", "label": "Site", "list": { "command": "throw 1" }, "visible": { "command": "$false" } }'
                $State = Show-TestNewObject -Directory $Directory
                $State.Form.Fields.l.Rules.Count | Should -Be 0
                Test-TestVisible -Control $State.Form.Fields.l.Control | Should -BeTrue
                $State.Ui.newErrorTextBlock.Text | Should -BeLike 'The commands of this form are not run*'
            } finally { $script:PSGPOFormCommandMode = 'Auto' }
        }
    }

    Describe 'Rules calculated by the worker' -Skip:$AvaloniaMissing {
        AfterEach { Close-TestWindow }

        BeforeAll { $script:PSGPOFormInline = $false }
        AfterAll { $script:PSGPOFormInline = $true; Remove-PSGPOFormWorker }

        It 'Runs the commands beside the window, stops one that is too long, and goes on' {
            $Directory = New-TestDirectory -Form 'NewUser' -Fields '
                { "attribute": "l", "list": { "command": "''Paris'', ''Lyon''" } },
                { "attribute": "info", "default": { "command": "Start-Sleep -Seconds 60; ''never''", "timeout": 1 } },
                { "attribute": "department", "list": { "command": "if ($Request.l) { \"$($Request.l) 1\", \"$($Request.l) 2\" }" } },
                { "attribute": "comment", "readOnly": { "command": "$Request.l -eq ''Lyon''" } },
                { "attribute": "company", "list": { "command": "(Get-Command -Name Get-PSGPOForm).Name" } }'
            $State = Show-TestNewObject -Directory $Directory
            $Fields = $State.Form.Fields
            # Not known yet: read only, and OK waits.
            Test-PSGPOFormLocked -Field $Fields.comment | Should -BeTrue
            Get-PSGPOFormProblem -Form $State.Form | Should -BeLike '*is being calculated: wait for it.'
            $Busy = { @($State.Form.Fields.Values | ForEach-Object { $_.Rules.Values } | Where-Object { $_.Reading }).Count }
            Invoke-UiLoop -Until { -not (& $Busy) } -TimeoutMilliseconds 60000
            & $Busy | Should -Be 0
            Get-TestList -Field $Fields.l | Should -Be @('', 'Paris', 'Lyon')
            $Fields.info.Rules.default.Problem | Should -Be 'The command takes more than 1 seconds.'
            Get-TestList -Field $Fields.company | Should -Be @('', 'Get-PSGPOForm')
            Test-PSGPOFormLocked -Field $Fields.comment | Should -BeFalse
            $Fields.department.Link.Box.PlaceholderText | Should -Be 'No value to choose'
            $Fields.l.Link.Box.SelectedIndex = 2
            & $Busy | Should -BeGreaterThan 0
            Invoke-UiLoop -Until { -not (& $Busy) } -TimeoutMilliseconds 30000
            Get-TestList -Field $Fields.department | Should -Be @('', 'Lyon 1', 'Lyon 2')
            Test-PSGPOFormLocked -Field $Fields.comment | Should -BeTrue
            $script:PSGPOFormWorker | Should -Not -BeNullOrEmpty
            $State.Window.Close()
            $State.Form.Closed | Should -BeTrue
        }
    }

    Describe 'Forms.json in the properties of an object' -Skip:$AvaloniaMissing {
        AfterEach { Close-TestWindow }

        BeforeAll {
            function Show-TestProperty {
                param($Directory)
                $User = @($Directory.GetObjects($script:Paris, $false) | Where-Object { $_.ObjectClass -eq 'user' })[0]
                $Window = New-PSGPOPropertiesWindow -Sheet (New-PSGPOPropertySheet -Directory $Directory -DistinguishedName $User.DistinguishedName) -Directory $Directory
                $Window.Show()
                Invoke-UiLoop -TimeoutMilliseconds 30
                $script:Shown.Add($Window)
                $Window.Tag
            }
            function Select-TestPage {
                param($State, [string]$Name)
                $State.Ui.propertyTabs.SelectedItem = @($State.Ui.propertyTabs.Items | Where-Object { $_.Tag.Name -eq $Name })[0]
                Invoke-UiLoop -TimeoutMilliseconds 30
            }
        }

        It 'Names, locks and hides the fields, adds an attribute on its page, writes what changed' {
            $Directory = New-TestDirectory -Form 'UserProperties' -Fields '
                { "attribute": "department", "label": "Team", "list": [ "Sales", "IT" ] },
                { "attribute": "title", "readOnly": true },
                { "attribute": "employeeType", "label": "Contract", "page": "Organization" },
                { "attribute": "employeeID", "page": "Numbers", "required": true }'
            $State = Show-TestProperty -Directory $Directory
            $Fields = $State.Form.Fields
            @($State.Ui.propertyTabs.Items | ForEach-Object { $_.Tag.Name }) | Should -Contain 'Numbers'
            Select-TestPage -State $State -Name 'Organization'
            (Get-PSGPOFormCaptionText -Label $Fields.department.Label) | Should -Be 'Team:'
            Test-TestVisible -Control $Fields.title.Control | Should -BeFalse
            Test-TestVisible -Control $Fields.title.Link.View | Should -BeTrue
            $Fields.title.Link.ViewText.Text | Should -Be $Fields.title.Control.Text
            # A number the object never had does not stop another change.
            $Fields.employeeType.Control.Text = 'External'
            $Fields.department.Link.Box.SelectedIndex = @(Get-TestList -Field $Fields.department).IndexOf('IT')
            Invoke-PSGPOPropertiesApply -State $State | Should -BeTrue
            $Values = $Directory.ReadAttributes($State.DistinguishedName)
            $Values['department'] | Should -Be 'IT'
            $Values['employeeType'] | Should -Be 'External'
            # Once it has one, it keeps one.
            $Fields.employeeID.Control.Text = '7'
            Invoke-PSGPOPropertiesApply -State $State | Should -BeTrue
            $Fields.employeeID.Control.Text = ''
            Invoke-PSGPOPropertiesApply -State $State | Should -BeFalse
            $State.Ui.propertiesErrorTextBlock.Text | Should -Be 'employeeID is required.'
        }

        It 'Keeps the value of the object, not the one chosen in the list of another site, nor typed before it is read only' {
            $Directory = New-TestDirectory -Form 'UserProperties' -Fields '
                { "attribute": "l", "list": [ "Paris", "Lyon" ] },
                { "attribute": "department", "list": { "command": "if ($Request.l -eq ''Lyon'') { ''Workshop'' } else { ''Finance'', ''IT'' }" } },
                { "attribute": "title", "readOnly": { "command": "$Request.l -eq ''Paris''" } }'
            $User = @($Directory.GetObjects($script:Paris, $false) | Where-Object { $_.ObjectClass -eq 'user' })[0]
            $Directory.SetAttributes($User, @{ department = 'Direction'; title = 'Buyer' }, @{}, @{})
            $State = Show-TestProperty -Directory $Directory
            $Fields = $State.Form.Fields
            $Site = { param($Name) $Fields.l.Link.Box.SelectedIndex = @(Get-TestList $Fields.l).IndexOf($Name) }
            & $Site 'Lyon'
            Get-TestList $Fields.department | Should -Be @('Direction', '', 'Workshop')
            $Fields.department.Link.Box.SelectedIndex = 2
            $Fields.title.Control.Text = 'Typed'
            & $Site 'Paris'
            Get-TestList $Fields.department | Should -Be @('Direction', '', 'Finance', 'IT')
            $Fields.department.Control.Text | Should -Be 'Direction'
            $Fields.title.Link.ViewText.Text | Should -Be 'Buyer'
        }

        It 'Keeps the value the directory has now, when somebody else changed it meanwhile to one the list does not have' {
            $Directory = New-TestDirectory -Form 'UserProperties' -Fields '{ "attribute": "department", "list": [ "Finance", "IT" ] }, { "attribute": "manager", "list": [ "CN=Nobody,DC=hardenbox,DC=labo" ] }'
            $User = @($Directory.GetObjects($script:Paris, $false) | Where-Object { $_.ObjectClass -eq 'user' })[0]
            $Chief = @($Directory.GetObjects($script:Paris, $false) | Where-Object { $_.ObjectClass -eq 'user' })[1]
            $Directory.SetAttributes($User, @{ department = 'Direction' }, @{}, @{})
            $State = Show-TestProperty -Directory $Directory
            $Department = $State.Form.Fields.department
            $Department.Control.Text | Should -Be 'Direction'
            $Directory.SetAttributes($User, @{ department = 'Legal'; manager = $Chief.DistinguishedName }, @{}, @{})
            Update-PSGPOPropertiesValue -State $State
            $Department.Control.Text | Should -Be 'Legal'
            Get-TestList $Department | Should -Be @('Legal', '', 'Finance', 'IT')
            $State.Form.Fields.manager.Edit.Pending | Should -Be $Chief.DistinguishedName
            (Get-PSGPOPropertiesChange -State $State).Count | Should -Be 0 -Because 'nobody changed anything in this window'
        }

        It 'Keeps the value chosen while its list cannot be read, and gives it up once the list does not have it' {
            $global:PSGPOTestFailure = $false
            try {
                $Directory = New-TestDirectory -Form 'UserProperties' -Fields '
                    { "attribute": "department", "list": { "command": "if ($global:PSGPOTestFailure) { throw ''No server'' }; if ($Request.l -eq ''Nantes'') { ''Workshop'' } else { ''Finance'', ''IT'' }" } }'
                $User = @($Directory.GetObjects($script:Paris, $false) | Where-Object { $_.ObjectClass -eq 'user' })[0]
                $Directory.SetAttributes($User, @{ department = 'Finance' }, @{}, @{})
                $Fields = (Show-TestProperty -Directory $Directory).Form.Fields
                $Fields.department.Link.Box.SelectedIndex = @(Get-TestList $Fields.department).IndexOf('IT')
                $global:PSGPOTestFailure = $true
                $Fields.l.Control.Text = 'Lyon'
                $Fields.department.Link.MessageText.Text | Should -BeLike '*No server'
                $Fields.department.Control.Text | Should -Be 'IT'
                $global:PSGPOTestFailure = $false
                Invoke-Click $Fields.department.Link.Retry
                $Fields.department.Control.Text | Should -Be 'IT'
                $Fields.department.Link.Box.SelectedItem | Should -Be 'IT'
                $Fields.l.Control.Text = 'Nantes'
                $Fields.department.Control.Text | Should -Be 'Finance'
            } finally { Remove-Variable -Name PSGPOTestFailure -Scope Global }
        }

        It 'Shows and hides a field and its page as a command says it, and gives back the value of the object' {
            $Directory = New-TestDirectory -Form 'UserProperties' -Fields '
                { "attribute": "employeeType", "page": "Contract", "visible": { "command": "$Request.company -eq ''Contoso''" } }'
            $State = Show-TestProperty -Directory $Directory
            $Fields = $State.Form.Fields
            $Tab = @($State.Ui.propertyTabs.Items | Where-Object { $_.Tag.Name -eq 'Contract' })[0]
            $Fields.company.Control.Text = 'Contoso'
            $Tab.IsVisible | Should -BeTrue
            $Fields.employeeType.Control.Text = 'Typed'
            $Fields.company.Control.Text = 'Fabrikam'
            $Tab.IsVisible | Should -BeFalse
            $Fields.employeeType.Control.Text | Should -BeNullOrEmpty
        }
    }
}
