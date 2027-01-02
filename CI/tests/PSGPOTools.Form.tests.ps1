#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# Forms.json without a window: what it can say (PSGPOForm.ps1), the catalog of the forms
# (PSGPOFormCatalog.ps1), and the commands on it.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'UsersAndComputers.sample.json'

        # The fields of a form as Forms.json says them, read; a problem is thrown.
        function Read-TestField {
            param([string]$Form, [string]$Fields)
            $Read = ConvertFrom-PSGPOFormJson -Json "{ `"version`": 1, `"forms`": { `"$Form`": { `"fields`": [ $Fields ] } } }"
            if ($Read.Problem) { throw $Read.Problem }
            if ($Read.Problems.Count) { throw $Read.Problems[0] }
            $Read.Forms[$Form].Fields
        }
    }

    AfterAll { Clear-PSGPOFormState }

    BeforeAll {
        # The sample directory has no schema: every attribute but one.
        Mock Get-PSGPOActiveDirectorySchema { foreach ($Each in $Name) { if ($Each -ne 'noSuchAttribute') { @{ Name = $Each; IsSingleValued = $true; Syntax = '2.5.5.12'; SystemOnly = $false } } } }
    }

    Describe 'Forms.json' {
        It 'Reads a label by language, a list of values and labels, comments and a last comma' {
            $Fields = Read-TestField -Form 'NewUser' -Fields '{ "attribute": "l", "label": { "en": "Site", "fr": "Lieu" }, "required": true, // where
                "list": [ "Paris", { "value": "LYS", "label": "Lyon" }, 7 ], }, '
            $Fields.l.IsAdded | Should -BeTrue
            $Fields.l.Required | Should -BeTrue
            $Fields.l.List.Items.Value | Should -Be @('Paris', 'LYS', '7')
            @($Fields.l.List.Items | ForEach-Object { if ($_.Label -is [hashtable]) { Select-PSGPOFormLabel -Label $_.Label } else { $_.Label } }) | Should -Be @('Paris', 'Lyon', '7')
            $Before = $script:PSGPOLanguage
            try {
                $script:PSGPOLanguage = 'fr-FR'
                Select-PSGPOFormLabel -Label $Fields.l.Label | Should -Be 'Lieu'
                $script:PSGPOLanguage = 'en-US'
                Select-PSGPOFormLabel -Label $Fields.l.Label | Should -Be 'Site'
            } finally { $script:PSGPOLanguage = $Before }
        }

        It 'Keeps a date as the text it is' {
            (Read-TestField -Form 'NewUser' -Fields '{ "attribute": "info", "default": "2027-01-01T08:00:00Z" }').info.Default | Should -BeExactly '2027-01-01T08:00:00Z'
        }

        It 'Finds what a command reads in $Request: <Command>' -ForEach @(
            @{ Command = 'Get-Dept -Site $Request.l -Of $Request.Values.company'; Names = @('company', 'l'); All = $false }
            @{ Command = '$Request | ConvertTo-Json'; Names = @(); All = $true }
            @{ Command = "'a', 'b'"; Names = @(); All = $false }
        ) {
            $List = (Read-TestField -Form 'NewUser' -Fields "{ `"attribute`": `"department`", `"list`": { `"command`": $($Command | ConvertTo-Json) } }").department.List
            $List.DependsOn | Should -Be $Names
            $List.DependsOnAll | Should -Be $All
            $List.Timeout | Should -Be 30
        }

        It 'Takes a command of several lines, its timeout and what it depends on' {
            $List = (Read-TestField -Form 'NewUser' -Fields '{ "attribute": "department", "list": { "command": [ "param($Request)", "Get-Dept $Request" ], "timeout": 5, "dependsOn": [ "givenName" ] } }').department.List
            $List.Command | Should -Be "param(`$Request)`nGet-Dept `$Request"
            $List.Timeout | Should -Be 5
            $List.DependsOn | Should -Be 'givenName'
            $List.DependsOnAll | Should -BeFalse
        }

        It 'Takes visible and readOnly as a value or as a command, recalculate, and a default that is calculated' {
            $Fields = Read-TestField -Form 'NewUser' -Fields '
                { "attribute": "l", "recalculate": true },
                { "attribute": "employeeType", "visible": { "command": "$Request.l -eq ''Paris''", "timeout": 3 } },
                { "attribute": "employeeID", "readOnly": { "command": "$true" } },
                { "attribute": "mail", "readOnly": true, "default": { "command": "$Request.givenName" }, "recalculate": false },
                { "field": "passwordNeverExpires", "visible": false }'
            $Fields.l.Recalculate | Should -BeTrue
            $Fields.employeeType.Recalculate | Should -BeNullOrEmpty
            $Fields.employeeType.Rules.visible.DependsOn | Should -Be 'l'
            $Fields.employeeType.Rules.visible.Timeout | Should -Be 3
            $Fields.employeeID.Rules.Keys | Should -Be 'readOnly'
            $Fields.mail.ReadOnly | Should -BeTrue
            $Fields.mail.Recalculate | Should -BeFalse
            $Fields.mail.Rules.default.DependsOn | Should -Be 'givenName'
            $Fields.passwordNeverExpires.Visible | Should -BeFalse
        }

        It 'Refuses <Name>' -ForEach @(
            @{ Name = 'a key it does not know'; Form = 'NewUser'; Fields = '{ "attribute": "l", "lable": "Site" }'; Like = '*lable*' }
            @{ Name = 'a field the form does not have'; Form = 'NewUser'; Fields = '{ "field": "nothing" }'; Like = '*nothing*' }
            @{ Name = 'a field twice'; Form = 'NewUser'; Fields = '{ "attribute": "l" }, { "attribute": "L" }'; Like = '*twice*' }
            @{ Name = 'a key twice'; Form = 'NewUser'; Fields = '{ "attribute": "l", "attribute": "c" }'; Like = '*twice*' }
            @{ Name = 'a command that is not PowerShell'; Form = 'NewUser'; Fields = '{ "attribute": "l", "list": { "command": "Get-X (" } }'; Like = '*not PowerShell*' }
            @{ Name = 'an empty list'; Form = 'NewUser'; Fields = '{ "attribute": "l", "list": [] }'; Like = '*must hold values*' }
            @{ Name = 'a default that is not in the list'; Form = 'NewUser'; Fields = '{ "attribute": "l", "list": [ "Paris" ], "default": "Rome" }'; Like = '*not in its list*' }
            @{ Name = 'visible as a text'; Form = 'NewUser'; Fields = '{ "attribute": "l", "visible": "no" }'; Like = '*true, false, or a command*' }
            @{ Name = 'a timeout without a command'; Form = 'NewUser'; Fields = '{ "attribute": "l", "readOnly": { "timeout": 3 } }'; Like = '*no command*' }
            @{ Name = 'a timeout of an hour'; Form = 'NewUser'; Fields = '{ "attribute": "l", "readOnly": { "command": "1", "timeout": 3600 } }'; Like = '*1 to 300*' }
            @{ Name = 'a password read only'; Form = 'NewUser'; Fields = '{ "field": "password", "readOnly": true }'; Like = '*cannot be read only*' }
            @{ Name = 'a default for a password'; Form = 'NewUser'; Fields = '{ "field": "password", "default": "Secret" }'; Like = '*cannot have a default*' }
            @{ Name = 'a password that calculates the others'; Form = 'NewUser'; Fields = '{ "field": "password", "recalculate": true }'; Like = '*do not get its value*' }
            @{ Name = 'a required field nobody can fill: hidden'; Form = 'NewUser'; Fields = '{ "field": "givenName", "visible": false, "required": true }'; Like = '*required and hidden*' }
            @{ Name = 'a required field nobody can fill: read only'; Form = 'NewUser'; Fields = '{ "field": "givenName", "readOnly": true, "required": true }'; Like = '*required and read only*' }
            @{ Name = 'an attribute added, read only, without a value'; Form = 'NewUser'; Fields = '{ "attribute": "mail", "readOnly": true }'; Like = '*give it a default*' }
            @{ Name = 'a name the form needs, hidden'; Form = 'NewGroup'; Fields = '{ "field": "cn", "visible": false }'; Like = '*cannot do without it*' }
            @{ Name = 'a name the form needs, hidden by a command'; Form = 'NewGroup'; Fields = '{ "field": "cn", "visible": { "command": "$false" } }'; Like = '*cannot do without it*' }
            @{ Name = 'a default in the properties of an object'; Form = 'UserProperties'; Fields = '{ "attribute": "mail", "default": "x" }'; Like = '*has no default*' }
            @{ Name = 'a default for a new zone, which has no such field'; Form = 'DnsZone'; Fields = '{ "field": "aging", "default": true }'; Like = '*has no default: only the properties of the object have this field*' }
            @{ Name = 'a default for a new connection, which has no such field'; Form = 'SiteConnection'; Fields = '{ "field": "description", "default": "x" }'; Like = '*has no default: only the properties*' }
            @{ Name = 'the precedence of a password settings object, hidden'; Form = 'PasswordSettings'; Fields = '{ "field": "precedence", "visible": false }'; Like = '*cannot do without it*' }
            @{ Name = 'the name of a scope, read only'; Form = 'DhcpScope'; Fields = '{ "field": "name", "readOnly": true }'; Like = '*cannot do without it*' }
            @{ Name = 'a page in a new object'; Form = 'NewUser'; Fields = '{ "attribute": "mail", "page": "General" }'; Like = "*'page'*" }
            @{ Name = 'an attribute in a form without one'; Form = 'NewGpo'; Fields = '{ "attribute": "description" }'; Like = '*description*' }
            @{ Name = 'a dependsOn of nothing'; Form = 'NewUser'; Fields = '{ "attribute": "l", "list": { "command": "1", "dependsOn": [ "ghost" ] } }'; Like = '*ghost*' }
            @{ Name = 'an attribute the system keeps'; Form = 'NewUser'; Fields = '{ "attribute": "memberOf" }'; Like = '*memberOf*' }
        ) {
            { Read-TestField -Form $Form -Fields $Fields } | Should -Throw $Like
        }

        It 'Accepts a name the form fills itself, hidden or read only, and two lists that read each other' {
            (Read-TestField -Form 'NewUser' -Fields '{ "field": "sAMAccountName", "visible": false }, { "field": "cn", "readOnly": true }').Count | Should -Be 2
            (Read-TestField -Form 'NewUser' -Fields '{ "attribute": "l", "list": { "command": "$Request.co" } }, { "attribute": "co", "list": { "command": "$Request.l" } }').Count | Should -Be 2
            (Read-TestField -Form 'ResetPassword' -Fields '{ "field": "mustChangePassword", "default": false, "readOnly": true }').mustChangePassword.Default | Should -BeFalse
        }

        It 'Leaves out the form that is wrong only' {
            $Read = ConvertFrom-PSGPOFormJson -Json '{ "version": 1, "forms": { "NewUser": { "fields": [ { "attribute": "l" } ] }, "NewGroup": { "fields": [ { "x": 1 } ] }, "Nope": { "fields": [] } } }'
            $Read.Problem | Should -BeNullOrEmpty
            $Read.Forms.Keys | Should -Be 'NewUser'
            $Read.Problems.Keys | Should -Be @('NewGroup', 'Nope')
        }

        It 'Uses nothing of a file that is <Name>' -ForEach @(
            @{ Name = 'not JSON'; Json = '{ "version": 1, '; Like = '*not JSON*' }
            @{ Name = 'of a later version'; Json = '{ "version": 2, "forms": {} }'; Like = '*version 2*' }
            @{ Name = 'without a version'; Json = '{ "forms": {} }'; Like = '*no version*' }
            @{ Name = 'an array'; Json = '[]'; Like = '*Forms.json*' }
        ) {
            (ConvertFrom-PSGPOFormJson -Json $Json).Problem | Should -BeLike $Like
        }
    }

    Describe 'Catalog of the forms' {
        It 'Names each field and each control of a form once, and the values of its buttons' {
            foreach ($Form in (Get-PSGPOFormCatalog).Values) {
                $Form.Title | Should -Not -BeNullOrEmpty
                $Form.Mode | Should -BeIn @('New', 'Edit', 'Both', 'Action')
                @($Form.Fields | Group-Object -Property { $_.Name } | Where-Object Count -GT 1).Name | Should -BeNullOrEmpty -Because $Form.Name
                @($Form.Fields | Where-Object { $_.Control } | Group-Object -Property { $_.Control } | Where-Object Count -GT 1).Name | Should -BeNullOrEmpty -Because $Form.Name
                foreach ($Field in $Form.Fields) {
                    if ($Field.Kind -eq 'Radio') {
                        $Field.Buttons.Count | Should -Be $Field.Values.Count -Because "$($Form.Name).$($Field.Name)"
                        $Field.Buttons | Should -Contain $Field.Control
                    }
                }
            }
        }

        It 'Has the keys of the schema of the JSON' {
            $Schema = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Resources' 'Forms.schema.json') -Raw | ConvertFrom-Json -AsHashtable
            $Schema.properties.Keys | Sort-Object | Should -Be ($script:PSGPOFormKey.File | Sort-Object)
            $Schema.definitions.field.properties.Keys | Sort-Object | Should -Be ($script:PSGPOFormKey.Field | Sort-Object)
            $Schema.definitions.command.properties.Keys | Sort-Object | Should -Be ($script:PSGPOFormKey.Command | Sort-Object)
        }

        It 'Accepts the example of the documentation: <_>' -ForEach @('en', 'fr') {
            $Page = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..' '..' 'docs' $_ 'features' 'forms.md') -Raw
            $Examples = [regex]::Matches($Page, '(?s)```json\r?\n(.+?)```')
            $Examples.Count | Should -BeGreaterThan 3
            $Whole = 0
            foreach ($Example in $Examples) {
                $Text = $Example.Groups[1].Value
                if ($Text -notmatch '"version"') { $Text = "{ `"version`": 1, `"forms`": { `"NewUser`": { `"fields`": [ $Text ] } } }" } else { $Whole++ }
                $Read = ConvertFrom-PSGPOFormJson -Json $Text
                $Read.Problem | Should -BeNullOrEmpty
                $Read.Problems.Values | Should -BeNullOrEmpty -Because $Text
            }
            $Whole | Should -BeGreaterThan 0
        }
    }

    Describe 'Commands on Forms.json' {
        BeforeAll {
            $script:FormFile = Join-Path $TestDrive 'Forms.json'
            '{ "version": 1, "forms": { "NewUser": { "fields": [ { "attribute": "l", "label": "Site", "visible": { "command": "$true" } } ] } } }' | Set-Content -LiteralPath $script:FormFile
        }

        It 'Get-PSGPOForm gives the forms, their fields, and what a file changes' {
            $Forms = @(Get-PSGPOForm)
            $Forms.Count | Should -Be (Get-PSGPOFormCatalog).Count
            (Get-PSGPOForm -Name NewUser).Fields.Name | Should -Contain 'givenName'
            @(Get-PSGPOForm -Name 'New*').Count | Should -BeLessThan $Forms.Count
            $Changed = @(Get-PSGPOForm -Path $script:FormFile | Where-Object IsChanged)
            $Changed.Name | Should -Be 'NewUser'
            $Added = $Changed.Fields | Where-Object IsAdded
            $Added.Name | Should -Be 'l'
            $Added.Change.Label | Should -Be 'Site'
            $Added.Change.Visible | Should -Be '$true'
            { Get-PSGPOForm -Name Nothing -ErrorAction Stop } | Should -Throw '*Nothing*'
        }

        It 'Test-PSGPOForm says what is wrong, with the attributes of the forest' {
            (Test-PSGPOForm -Path $script:FormFile).IsValid | Should -BeTrue
            $Wrong = Join-Path $TestDrive 'Wrong.json'
            '{ "version": 1, "forms": { "NewUser": { "fields": [ { "attribute": "noSuchAttribute" } ] }, "NewGroup": { "fields": [ { "attribute": "l", "color": 1 } ] } } }' | Set-Content -LiteralPath $Wrong
            $Results = @(Test-PSGPOForm -Path $Wrong)
            ($Results | Where-Object Name -EQ 'NewUser').IsValid | Should -BeTrue
            ($Results | Where-Object Name -EQ 'NewGroup').Problem | Should -BeLike '*color*'
            (Test-PSGPOForm -Path $Wrong -Directory (Import-PSGPODirectory -Path $SamplePath) | Where-Object Name -EQ 'NewUser').Problem | Should -BeLike '*noSuchAttribute*'
            { Test-PSGPOForm -Path (Join-Path $TestDrive 'None.json') } | Should -Throw '*no file*'
        }

        It 'Export-PSGPOForm writes every form as a file that is valid' {
            $Path = Join-Path $TestDrive 'Every.json'
            Export-PSGPOForm -Name * -Path $Path | Should -Not -BeNullOrEmpty
            $Results = @(Test-PSGPOForm -Path $Path)
            $Results.Count | Should -Be (Get-PSGPOFormCatalog).Count
            @($Results | Where-Object { -not $_.IsValid } | ForEach-Object { "$($_.Name): $($_.Problem)" }) | Should -BeNullOrEmpty
            { Export-PSGPOForm -Name NewUser -Path $Path } | Should -Throw '*-Force*'
            (Get-Content -LiteralPath $Path -Raw) | Should -BeLike '*"fr": "Prénom"*'
        }

        It 'Import-PSGPOForm gives the file to the domain, Export-PSGPOForm saves it, Remove-PSGPOForm removes it' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            { Export-PSGPOForm -Directory $Directory -Path (Join-Path $TestDrive 'Domain.json') } | Should -Throw '*no Forms.json*'
            Import-PSGPOForm -Path $script:FormFile -Directory $Directory -WhatIf
            $Directory.ReadFormFile() | Should -BeNullOrEmpty
            Import-PSGPOForm -Path $script:FormFile -Directory $Directory -Confirm:$false
            (Get-PSGPOFormState -Directory $Directory).Forms.Keys | Should -Be 'NewUser'
            $Saved = Export-PSGPOForm -Directory $Directory -Path (Join-Path $TestDrive 'Domain.json')
            (Get-FileHash -LiteralPath $Saved.FullName).Hash | Should -Be (Get-FileHash -LiteralPath $script:FormFile).Hash
            Remove-PSGPOForm -Directory $Directory -Confirm:$false
            $Directory.ReadFormFile() | Should -BeNullOrEmpty
            (Get-PSGPOFormState -Directory $Directory).Forms.Count | Should -Be 0
        }

        It 'Import-PSGPOForm writes nothing when a form is not valid' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Wrong = Join-Path $TestDrive 'Refused.json'
            '{ "version": 1, "forms": { "NewUser": { "fields": [ { "attribute": "noSuchAttribute" } ] } } }' | Set-Content -LiteralPath $Wrong
            { Import-PSGPOForm -Path $Wrong -Directory $Directory -Confirm:$false } | Should -Throw '*Nothing is written*noSuchAttribute*'
            $Directory.ReadFormFile() | Should -BeNullOrEmpty
        }
    }

    Describe 'Commands of the forms and the domain they come from' {
        BeforeAll {
            $script:Platform = Get-PSGPOPlatform
            $script:PlatformDomain = $script:Platform.DomainName
        }
        AfterAll {
            $script:Platform.DomainName = $script:PlatformDomain
            $script:PSGPOFormCommandMode = 'Auto'
            $script:PSGPOFormPath = ''
        }

        It 'Run for the domain of the computer, and for another one only when Start-HMAD says it' {
            $script:Platform.DomainName = 'hardenbox.labo'
            $Own = [GPOToolsLdapDirectory]::new('HARDENBOX.labo', 'DC=hardenbox,DC=labo', 'dc1.hardenbox.labo', 'Samba')
            $Other = [GPOToolsLdapDirectory]::new('fabrikam.com', 'DC=fabrikam,DC=com', 'dc1.fabrikam.com', 'Samba')
            $script:PSGPOFormCommandMode = 'Auto'
            Test-PSGPOFormCommandAllowed -Directory $Own | Should -BeTrue
            Test-PSGPOFormCommandAllowed -Directory $Other | Should -BeFalse
            # A server of another domain that says it is of this one: its name is not.
            foreach ($Server in 'dc1.fabrikam.com', '10.0.0.1', 'fabrikam\share\x.hardenbox.labo', 'dc1.child.hardenbox.labo', 'hardenbox.labo', '') {
                Test-PSGPOFormCommandAllowed -Directory ([GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', $Server, 'Samba')) | Should -BeFalse -Because $Server
            }
            $script:PSGPOFormPath = 'Forms.json'
            Test-PSGPOFormCommandAllowed -Directory $Other | Should -BeTrue
            $script:PSGPOFormPath = ''
            $script:PSGPOFormCommandMode = 'Always'
            Test-PSGPOFormCommandAllowed -Directory $Other | Should -BeTrue
            $script:PSGPOFormCommandMode = 'Never'
            Test-PSGPOFormCommandAllowed -Directory $Own | Should -BeFalse
        }

        It 'Runs the commands of the domain of the Kerberos ticket' -Skip:$IsWindows {
            $script:PSGPOFormCommandMode = 'Auto'
            $script:Platform.DomainName = 'hardenbox.labo'
            Mock Get-Command { [pscustomobject]@{ Source = '/usr/bin/klist' } } -ParameterFilter { $Name -eq 'klist' }
            $Directory = [GPOToolsLdapDirectory]::new('fabrikam.com', 'DC=fabrikam,DC=com', 'dc1.fabrikam.com', 'Samba')
            foreach ($Case in @(
                    @{ Code = 0; Output = 'Ticket cache: FILE:/tmp/krb5cc', 'Default principal: admin@FABRIKAM.COM', ''; Allowed = $true }
                    @{ Code = 0; Output = 'Credentials cache: API:1', '        Principal: admin@FABRIKAM.COM'; Allowed = $true }
                    @{ Code = 0; Output = 'Default principal: first last@FABRIKAM.COM'; Allowed = $true }
                    @{ Code = 0; Output = 'Default principal: first last\@FABRIKAM.COM@OTHER.COM'; Allowed = $false }
                    @{ Code = 0; Output = 'Default principal: admin@OTHER.COM', '01/01/27 krbtgt/FABRIKAM.COM@OTHER.COM'; Allowed = $false }
                    @{ Code = 1; Output = 'klist: No credentials cache found'; Allowed = $false }
                )) {
                $script:TestTicket = $Case
                Mock Invoke-PSGPONativeCommand { [pscustomobject]@{ ExitCode = $script:TestTicket.Code; Output = $script:TestTicket.Output; Error = '' } }
                Test-PSGPOFormCommandAllowed -Directory $Directory | Should -Be $Case.Allowed -Because "$($Case.Output)"
            }
        }

        It 'Adds the fields of dependsOn to those it sees in the command' {
            $Fields = Read-TestField -Form 'NewUser' -Fields '
                { "attribute": "l" }, { "attribute": "company" },
                { "attribute": "department", "list": { "command": "Get-MyDepartment -Site $Request.l -Server $Request.Server", "dependsOn": [ "company" ] } },
                { "attribute": "info", "default": { "command": "Get-MyText $Request", "dependsOn": [ "l" ] } }'
            $Fields.department.List.DependsOn | Should -Be @('company', 'l', 'Server')
            $Fields.info.Rules.default.DependsOn | Should -Be 'l'
            $Fields.info.Rules.default.DependsOnAll | Should -BeFalse
        }

        It 'Refuses an attribute the class does not have, and a value the attribute refuses' {
            Mock Get-PSGPOActiveDirectorySchema {
                foreach ($Each in $Name) { @{ Name = $Each; IsSingleValued = $true; SystemOnly = $false; Syntax = $(switch ($Each) { 'msTSAllowLogon' { '2.5.5.8' } 'countryCode' { '2.5.5.9' } default { '2.5.5.12' } }) } }
            }
            $Directory = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc1.hardenbox.labo', 'Samba')
            $script:TestClass = @{
                group = @{ systemMayContain = 'mail', 'info'; subClassOf = 'top'; systemAuxiliaryClass = 'mailRecipient' }
                mailRecipient = @{ mayContain = 'telephoneAssistant'; subClassOf = 'top' }
                user = @{ mayContain = 'msTSAllowLogon', 'countryCode', 'department'; subClassOf = 'top' }
                top = @{ systemMayContain = 'description'; subClassOf = 'top' }
            }
            $Directory | Add-Member -MemberType ScriptMethod -Name GetNamingContexts -Value { @{ Schema = 'CN=Schema,CN=Configuration,DC=hardenbox,DC=labo' } } -Force
            $Directory | Add-Member -MemberType ScriptMethod -Name SearchEntries -Force -Value {
                param($Base, $Scope, $Filter)
                if ($script:TestClass.Broken) { throw 'No server' }
                $Class = $script:TestClass[([regex]'lDAPDisplayName=([^)]+)').Match($Filter).Groups[1].Value]
                if (-not $Class) { return }
                $Entry = [pscustomobject]@{ Class = $Class }
                $Entry | Add-Member -MemberType ScriptMethod -Name GetValues -Value { param($Attribute) $this.Class[$Attribute] } -PassThru
            }
            $Test = { param([string]$Form, [string]$Fields) (Test-PSGPOFormByte -Bytes ([System.Text.Encoding]::UTF8.GetBytes("{ `"version`": 1, `"forms`": { `"$Form`": { `"fields`": [ $Fields ] } } }")) -Directory $Directory).Problem }
            foreach ($Attribute in 'description', 'info', 'telephoneAssistant') { & $Test 'NewGroup' "{ `"attribute`": `"$Attribute`" }" | Should -BeNullOrEmpty -Because $Attribute }
            & $Test 'NewGroup' '{ "attribute": "department", "default": "IT", "readOnly": true }' | Should -Be "an object of this form (New Object - Group) cannot have the attribute 'department'."
            & $Test 'NewUser' '{ "attribute": "msTSAllowLogon", "visible": false, "default": "Yes" }' | Should -Be "The value of msTSAllowLogon is TRUE or FALSE, not 'Yes'."
            & $Test 'NewUser' '{ "attribute": "msTSAllowLogon", "visible": false, "default": true }' | Should -BeNullOrEmpty
            & $Test 'NewUser' '{ "attribute": "countryCode", "list": [ 250, "France" ] }' | Should -Be "The value of countryCode is a number, not 'France'."
            # A schema that is not read refuses nothing.
            $script:TestClass.Broken = $true
            & $Test 'NewGroup' '{ "attribute": "department" }' | Should -BeNullOrEmpty
        }

        It 'Reads again a file it could not read, and keeps one it could' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.WriteFormFile([System.Text.Encoding]::UTF8.GetBytes('{ "version": 1,'))
            $State = Get-PSGPOFormState -Directory $Directory
            $State.Problem | Should -BeLike '*not JSON*'
            [object]::ReferenceEquals((Get-PSGPOFormState -Directory $Directory), $State) | Should -BeTrue
            $State.Until = [datetime]::UtcNow.AddSeconds(-1)
            $Directory.WriteFormFile([System.Text.Encoding]::UTF8.GetBytes('{ "version": 1, "forms": {} }'))
            $Again = Get-PSGPOFormState -Directory $Directory
            $Again.Problem | Should -BeNullOrEmpty
            $Again.Until = [datetime]::UtcNow.AddSeconds(-1)
            [object]::ReferenceEquals((Get-PSGPOFormState -Directory $Directory), $Again) | Should -BeTrue
        }

        It 'Refuses bytes that are not UTF-8' {
            $Bytes = [System.Text.Encoding]::Latin1.GetBytes("{ `"version`": 1, `"forms`": { `"NewUser`": { `"fields`": [ { `"attribute`": `"l`", `"list`": [ `"Orl$([char]0xE9)ans`" ] } ] } } }")
            (Test-PSGPOFormByte -Bytes $Bytes).Problem | Should -BeLike '*not in UTF-8*'
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.WriteFormFile($Bytes)
            (Get-PSGPOFormState -Directory $Directory).Problem | Should -BeLike '*not in UTF-8*'
        }

        It 'Refuses <Case>' -ForEach @(
            @{ Case = 'a text in the list of a number'; Form = 'DnsRecord'; Field = '{ "field": "timeToLive", "list": [ "one hour", 300 ] }'; Message = "*is a number: its list has 'one hour'*" }
            @{ Case = 'a default number that is not in the list'; Form = 'DnsRecord'; Field = '{ "field": "timeToLive", "list": [ 300, 7200 ], "default": 3600 }'; Message = '*is not in its list*' }
            @{ Case = 'a name of the request that hides a field'; Form = 'PreferenceDrive'; Field = '{ "field": "label", "visible": { "command": "$Request.action -ne ''Delete''" } }'; Message = '*write $Request.Values.action*' }
        ) {
            $Read = ConvertFrom-PSGPOFormJson -Json "{ `"version`": 1, `"forms`": { `"$Form`": { `"fields`": [ $Field ] } } }"
            $Read.Problems[$Form] | Should -BeLike $Message
        }

        It 'Takes <Field>' -ForEach @(
            @{ Form = 'DnsRecord'; Field = '{ "field": "timeToLive", "list": [ 300.0, { "value": 3600, "label": "One hour" } ], "default": 300 }' }
            @{ Form = 'PreferenceDrive'; Field = '{ "field": "label", "visible": { "command": "$Request.Values.action -ne ''Delete''" } }' }
            @{ Form = 'PreferenceDrive'; Field = '{ "field": "label", "readOnly": { "command": "$Request.Action -eq ''Edit''", "timeout": 10.0 } }' }
            @{ Form = 'NewUser'; Field = '{ "field": "sn", "visible": { "command": "$Request.Action -eq ''New''" } , "default": "x" }' }
        ) {
            (ConvertFrom-PSGPOFormJson -Json "{ `"version`": 1, `"forms`": { `"$Form`": { `"fields`": [ $Field ] } } }").Problems.Count | Should -Be 0
        }

        It 'Runs <Command> again at each change' -ForEach @(
            @{ Command = '($Request.PSObject.Properties[''sn'']).Value' }
            @{ Command = '$Request.Values.PSObject.Properties | ForEach-Object Value' }
            @{ Command = 'param($Form) $Form.sn' }
            @{ Command = 'Get-Nothing $Request' }
        ) { (Get-PSGPOFormCommandUse -Command $Command).All | Should -BeTrue }

        It 'Exports no label for a text the window writes by what is chosen' {
            $Data = ConvertTo-PSGPOFormJson -Form @(Get-PSGPOForm -Name DnsRecord) | ConvertFrom-Json
            $Fields = $Data.forms.DnsRecord.fields
            ($Fields | Where-Object field -EQ 'data').PSObject.Properties.Name | Should -Not -Contain 'label'
            ($Fields | Where-Object field -EQ 'priority').PSObject.Properties.Name | Should -Contain 'label'
        }

        It 'Reads the forms again with the directory of the Group Policy, which stays the same object' {
            Mock Use-PSGPODomainConfiguration { }
            $Ldap, $Read = foreach ($Server in 'dc1', 'dc2') { [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', "$Server.contoso.com", 'Samba AD') }
            $script:PSGPOFormStateTable.AddOrUpdate($Ldap, (New-PSGPOFormState))
            $Kept = $null
            $script:PSGPOFormStateTable.TryGetValue($Ldap, [ref]$Kept) | Should -BeTrue
            Update-PSGPODirectoryFromDomain -Directory $Ldap -Read $Read
            $script:PSGPOFormStateTable.TryGetValue($Ldap, [ref]$Kept) | Should -BeFalse
        }

        It 'Says once that SYSVOL cannot be read, each time when the domain had forms' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory | Add-Member -MemberType ScriptMethod -Name ReadFormFile -Value { throw 'No SMB here.' } -Force
            $Block = [pscustomobject]@{ Text = ''; IsVisible = $false }
            Initialize-PSGPOForm -Name NewUser -Directory $Directory -ErrorBlock $Block | Should -BeNullOrEmpty
            $Block.Text | Should -BeLike '*No SMB here.*'
            $State = Get-PSGPOFormState -Directory $Directory
            $State.Until | Should -BeGreaterThan ([datetime]::UtcNow.AddMinutes(5)) -Because 'each try can hold the window'
            foreach ($Each in 1, 2) {
                $Block = [pscustomobject]@{ Text = ''; IsVisible = $false }
                $null = Initialize-PSGPOForm -Name NewUser -Directory $Directory -ErrorBlock $Block
                $Block.Text | Should -BeNullOrEmpty
                # The second time, it is read again.
                (Get-PSGPOFormState -Directory $Directory).Until = [datetime]::UtcNow.AddSeconds(-1)
            }
            $State = Get-PSGPOFormState -Directory $Directory
            $State.Exists = $true
            $State.Until = [datetime]::UtcNow.AddSeconds(-1)
            foreach ($Each in 1, 2) {
                $Block = [pscustomobject]@{ Text = ''; IsVisible = $false }
                $null = Initialize-PSGPOForm -Name NewUser -Directory $Directory -ErrorBlock $Block
                $Block.Text | Should -BeLike '*No SMB here.*'
            }
        }
    }
}
