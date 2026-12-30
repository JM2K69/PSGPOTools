#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The commands of the ActiveDirectory module over those of HGPM (Get-ADUser, New-ADGroup,
# Move-ADObject...): their parameters and their errors as Microsoft's; what they read and change in
# memory on the sample; the LDAP requests they send, to a domain controller made for the tests
# (Fixtures/LdapServer.ps1). Nothing here needs a domain. The -Filter language has its own
# tests (PSGPOTools.ActiveDirectoryFilter.tests.ps1).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeDiscovery {
        $Commands = @(
            'Get-ADUser', 'New-ADUser', 'Set-ADUser', 'Remove-ADUser', 'Get-ADGroup', 'New-ADGroup', 'Set-ADGroup', 'Remove-ADGroup', 'Get-ADComputer', 'New-ADComputer', 'Set-ADComputer', 'Remove-ADComputer',
            'Get-ADOrganizationalUnit', 'New-ADOrganizationalUnit', 'Set-ADOrganizationalUnit', 'Remove-ADOrganizationalUnit', 'Get-ADObject', 'New-ADObject', 'Set-ADObject', 'Remove-ADObject', 'Rename-ADObject', 'Move-ADObject',
            'Enable-ADAccount', 'Disable-ADAccount', 'Unlock-ADAccount', 'Set-ADAccountPassword', 'Set-ADAccountControl', 'Set-ADAccountExpiration', 'Clear-ADAccountExpiration', 'Search-ADAccount',
            'Add-ADGroupMember', 'Remove-ADGroupMember', 'Get-ADGroupMember', 'Get-ADPrincipalGroupMembership', 'Add-ADPrincipalGroupMembership', 'Remove-ADPrincipalGroupMembership',
            'Get-ADRootDSE', 'Get-ADDomain', 'Get-ADForest', 'Get-ADDomainController',
            'Get-ADFineGrainedPasswordPolicy', 'New-ADFineGrainedPasswordPolicy', 'Set-ADFineGrainedPasswordPolicy', 'Remove-ADFineGrainedPasswordPolicy',
            'Get-ADFineGrainedPasswordPolicySubject', 'Add-ADFineGrainedPasswordPolicySubject', 'Remove-ADFineGrainedPasswordPolicySubject',
            'Get-ADDefaultDomainPasswordPolicy', 'Set-ADDefaultDomainPasswordPolicy', 'Get-ADUserResultantPasswordPolicy',
            'Get-ADReplicationSite', 'New-ADReplicationSite', 'Set-ADReplicationSite', 'Remove-ADReplicationSite', 'Get-ADReplicationSubnet', 'New-ADReplicationSubnet', 'Set-ADReplicationSubnet', 'Remove-ADReplicationSubnet',
            'Get-ADReplicationSiteLink', 'New-ADReplicationSiteLink', 'Set-ADReplicationSiteLink', 'Remove-ADReplicationSiteLink',
            'Get-ADReplicationSiteLinkBridge', 'New-ADReplicationSiteLinkBridge', 'Set-ADReplicationSiteLinkBridge', 'Remove-ADReplicationSiteLinkBridge',
            'Get-ADReplicationConnection', 'Set-ADReplicationConnection', 'Move-ADDirectoryServer', 'Get-ADReplicationPartnerMetadata', 'Get-ADReplicationUpToDatenessVectorTable', 'Sync-ADObject',
            'Get-ADOptionalFeature', 'Get-ADServiceAccount', 'Get-ADComputerServiceAccount', 'Get-ADTrust', 'Get-ADAccountAuthorizationGroup', 'Get-ADDomainControllerPasswordReplicationPolicy'
        ) | ForEach-Object { @{ Command = $_ } }
        # The commands of Microsoft's module and their parameters, from its documentation: name ([] when
        # it takes several values), sets (position, mandatory, pipeline, by property name), aliases,
        # accepted values. "notWritten" are those HGPM does not have (docs/en/reference/compatibility-activedirectory.md).
        $Microsoft = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Fixtures' 'ActiveDirectoryParameters.json') -Raw | ConvertFrom-Json -AsHashtable
        $Documented = $Microsoft.written.Keys | Sort-Object | ForEach-Object { @{ Command = $_; Expected = $Microsoft.written[$_] } }
    }

    BeforeAll {
        . (Join-Path $PSScriptRoot 'Fixtures' 'LdapServer.ps1')
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'
        $Domain = 'DC=corp,DC=contoso,DC=com'
        function ConvertTo-TestSecureString {
            param([string]$Text)
            $Secure = [securestring]::new()
            foreach ($Character in $Text.ToCharArray()) { $Secure.AppendChar($Character) }
            $Secure
        }
        $Password = ConvertTo-TestSecureString 'Kp7#Wq2@xyzQ'
        # The error a block throws
        function Get-TestError {
            param([scriptblock]$Block)
            try { $null = & $Block } catch { return $_ }
            $null
        }
        # No test reaches a domain, writes an audit log or reads a configuration.
        Mock Get-PSGPODirectory { throw 'No directory was given to this test.' }
        Mock New-PSGPODirectoryConnection { throw 'No connection was given to this test.' }
        Mock Use-PSGPODomainConfiguration { }
        Mock Write-PSGPOLogEntry { }
    }

    Describe 'The commands' {
        It '<Command> is a command of HGPM, with its help and the parameters of the connection' -ForEach $Commands {
            $Found = Get-Command -Name $Command -Module HGPM
            $Found.CommandType | Should -Be 'Function'
            # The commands that ask several domain controllers have -EnumerationServer, as Microsoft's;
            # the one that replicates to a domain controller, -Destination (its alias is -Server).
            $ServerParameter = switch -Regex ($Command) { 'PartnerMetadata|UpToDateness' { 'EnumerationServer' } '^Sync-' { 'Destination' } default { 'Server' } }
            foreach ($Name in $ServerParameter, 'Credential', 'AuthType') { $Found.Parameters.ContainsKey($Name) | Should -BeTrue -Because "scripts pass -$Name" }
            # Read in its source: Get-Help takes seconds in a module of this size.
            $Source = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot '..' '..' 'Code' 'Functions' 'Public' "$Command.ps1"), [ref]$null, [ref]$null)
            $Help = $Source.EndBlock.Statements[0].GetHelpContent()
            $Help.Synopsis | Should -Not -BeNullOrEmpty
            $Help.Description | Should -Not -BeNullOrEmpty
            $Help.Examples.Count | Should -BeGreaterOrEqual 2
            $Help.Links[0].Trim() | Should -BeLike "https://jm2k69.github.io/PSGPOTools/en/reference/commands/$($Command.ToLowerInvariant())/"
            $Skipped = [System.Management.Automation.Cmdlet]::CommonParameters + 'WhatIf' + 'Confirm'
            foreach ($Name in $Found.Parameters.Keys) {
                if ($Name -in $Skipped) { continue }
                $Help.Parameters[$Name.ToUpperInvariant()] | Should -Not -BeNullOrEmpty -Because "the help says what -$Name is"
            }
        }

        It 'Has the commands of Microsoft''s module that the table says, and no other' {
            $Table = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Fixtures' 'ActiveDirectoryParameters.json') -Raw | ConvertFrom-Json -AsHashtable
            $Written = @(Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot '..' '..' 'Code' 'Functions' 'Public') -Filter '*-AD*.ps1' | ForEach-Object BaseName | Sort-Object)
            $Written | Should -Be @($Table.written.Keys | Sort-Object)
            @($Table.notWritten | Where-Object { $_ -in $Written }) | Should -BeNullOrEmpty
            foreach ($Name in $Table.notWritten) { Get-Command -Name $Name -Module HGPM -ErrorAction SilentlyContinue | Should -BeNullOrEmpty }
            foreach ($Language in 'en', 'fr') {
                $Page = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..' '..' 'docs' $Language 'reference' 'compatibility-activedirectory.md') -Raw
                foreach ($Name in @($Written) + $Table.notWritten) { [regex]::Matches($Page, "(?m)^\| ``$Name`` \|").Count | Should -Be 1 -Because "the page $Language says once what becomes of $Name" }
            }
        }

        It '<Command> has the parameters that Microsoft documents: sets, positions, pipeline, aliases, values' -ForEach $Documented {
            # What HGPM takes and Microsoft's module does not: nothing that a script of Microsoft's passes.
            $Wider = @{ 'Get-ADDomainController' = @('Server', 'Credential') }
            $Found = Get-Command -Name $Command -Module HGPM
            # The documentation counts the positions from 0 or from 1: only their order matters.
            $Order = {
                param([string[]]$Position)
                $Ranks = @{}
                foreach ($Each in $Position | Where-Object { $_ -ne '' } | ForEach-Object { [int]$_ } | Sort-Object -Unique) { $Ranks[$Each] = $Ranks.Count }
                $Ranks
            }
            $DocumentedOrder = & $Order @($Expected | ForEach-Object { [regex]::Matches("$(($_ -split '\|')[1])", ' (\d+)') } | ForEach-Object { $_.Groups[1].Value })
            $GivenOrder = & $Order @($Found.Parameters.Values | ForEach-Object { $_.ParameterSets.Values } | Where-Object { $_.Position -ge 0 } | ForEach-Object Position)
            $Names = [System.Collections.Generic.List[string]]::new()
            $Problems = foreach ($Line in $Expected) {
                $Text, $Sets, $Aliases, $Values = $Line -split '\|'
                $Name = $Text.TrimEnd('[', ']')
                $Names.Add($Name)
                $Parameter = $Found.Parameters[$Name]
                if (-not $Parameter) { "-$Name is missing"; continue }
                if ($Name -in 'WhatIf', 'Confirm' -or $Name -in $Wider[$Command]) { continue }
                $Sets = [regex]::Replace("$Sets", ' (\d+)', { param($Match) " $($DocumentedOrder[[int]$Match.Groups[1].Value])" })
                $IsList = $Parameter.ParameterType.IsArray -or $Parameter.ParameterType -eq [object]
                if ($Text.EndsWith('[]') -and -not $IsList) { "-$Name takes one value" }
                $Given = foreach ($Set in $Parameter.ParameterSets.Keys | Sort-Object) {
                    $One = $Parameter.ParameterSets[$Set]
                    "$(if ($Set -eq '__AllParameterSets') { '*' } else { $Set })$(if ($One.Position -ge 0) { " $($GivenOrder[$One.Position])" })$(if ($One.IsMandatory) { ' mandatory' })$(if ($One.ValueFromPipeline) { ' pipeline' })$(if ($One.ValueFromPipelineByPropertyName) { ' name' })"
                }
                if ((@($Given) -join ';') -cne $Sets) { "-$Name is '$(@($Given) -join ';')', not '$Sets'" }
                foreach ($Alias in "$Aliases" -split ',' | Where-Object { $_ }) { if ($Alias -notin $Parameter.Aliases) { "-$Name has no alias $Alias" } }
                $Accepted = @($Parameter.Attributes | Where-Object { $_ -is [ValidateSet] } | ForEach-Object ValidValues)
                foreach ($Value in "$Values" -split ',' | Where-Object { $_ }) { if ($Accepted.Count -and $Value -notin $Accepted) { "-$Name does not take $Value" } }
            }
            $Common = [System.Management.Automation.Cmdlet]::CommonParameters
            $Problems = @($Problems) + @($Found.Parameters.Keys | Where-Object { $_ -notin $Names -and $_ -notin $Common } | ForEach-Object { "-$_ is not a parameter of Microsoft's" })
            @($Problems | Where-Object { $_ }) | Should -BeNullOrEmpty
        }

        # Sync-ADObject changes nothing of the directory: Microsoft's has neither -WhatIf nor -Confirm.
        It '<Command> asks before it changes something: -WhatIf, -Confirm' -ForEach ($Commands | Where-Object { $_.Command -notmatch '^(Get|Search|Sync)-' }) {
            (Get-Command -Name $Command -Module HGPM).Parameters.Keys | Should -Contain 'WhatIf'
            $Impact = [regex]::Match((Get-Command -Name $Command -Module HGPM).Definition, "ConfirmImpact = '(\w+)'").Groups[1].Value
            $Impact | Should -Be $(if ($Command -like 'Remove-*') { 'High' } else { '' }) -Because 'as Microsoft''s module'
        }

        It '<Command> obeys the preferences of the script that calls it, and forgets the object before' -ForEach ($Commands | Where-Object { $_.Command -notmatch '^(Get|Search)-' }) {
            $Definition = (Get-Command -Name $Command -Module HGPM).Definition
            $Definition | Should -Match 'process \{\s+Use-PSGPOActiveDirectoryCallerPreference -Cmdlet \$PSCmdlet'
            if ($Definition -match 'ValueFromPipelineByPropertyName') { $Definition | Should -Match 'Clear-PSGPOPipelineParameter -BoundParameters \$PSBoundParameters -Keep \$commandLine\s+\}\s*$' }
        }
    }

    Describe 'The sources' {
        It 'Has no ForEach-Object with the name of a member: it does nothing under -WhatIf, and asks under -Confirm' {
            $Sources = Get-ChildItem -Path (Join-Path $PSScriptRoot '..' '..' 'Code') -Recurse -Filter '*.ps1' | Where-Object { $_.Name -match 'PSGPOActiveDirectory|-AD[A-Z]' }
            $Sources.Count | Should -BeGreaterThan 80
            $Sources | Select-String -Pattern 'ForEach-Object\s+[A-Za-z]' | Should -BeNullOrEmpty
        }
    }

    Describe 'Reading in memory' {
        BeforeAll {
            $Sample = Import-PSGPODirectory -Path $SamplePath
            Mock Get-PSGPODirectory { $Sample }
            Clear-PSGPOActiveDirectoryCache
        }
        AfterAll { Clear-PSGPOActiveDirectoryCache }

        It 'Gives a user with the default properties of Microsoft''s module, and its type name' {
            $User = Get-ADUser -Identity amartin
            @($User.PSObject.Properties.Name) | Should -Be @('DistinguishedName', 'Enabled', 'GivenName', 'Name', 'ObjectClass', 'ObjectGUID', 'SamAccountName', 'SID', 'Surname', 'UserPrincipalName')
            $User.PSObject.TypeNames[0] | Should -Be 'Microsoft.ActiveDirectory.Management.ADUser'
            $User.PSObject.TypeNames | Should -Contain 'Microsoft.ActiveDirectory.Management.ADAccount'
            $User.Enabled | Should -BeOfType [bool]
            $User.ObjectGUID | Should -BeOfType [guid]
            $User.SID.Value | Should -Be 'S-1-5-21-1004336348-1177238915-682003330-1301'
            $User.SID.AccountDomainSid.Value | Should -Be 'S-1-5-21-1004336348-1177238915-682003330'
            "$User" | Should -Be $User.DistinguishedName -Because 'an object is its DN where a text is expected'
        }

        It 'Finds an object by its DN, its GUID, its SID, its account name, or the object itself' {
            $User = Get-ADUser -Identity amartin
            foreach ($Identity in $User, $User.DistinguishedName, $User.ObjectGUID, "$($User.ObjectGUID)", $User.SID, $User.SID.Value, 'AMARTIN', 'CORP\amartin') { (Get-ADUser -Identity $Identity).DistinguishedName | Should -Be $User.DistinguishedName }
            (Get-ADComputer -Identity DC01).SamAccountName | Should -Be 'DC01$'
            (Get-ADComputer -Identity 'DC01$').SamAccountName | Should -Be 'DC01$'
            'amartin', 'bdurand' | Get-ADUser | ForEach-Object SamAccountName | Should -Be @('amartin', 'bdurand')
        }

        It 'Does not find an account by a part of its name, its display name, or its class' {
            foreach ($Identity in 'amart', 'Alice Martin', 'amartin*', 'DC01$', 'Administrators') { Get-ADUser -Identity $Identity -ErrorAction SilentlyContinue | Should -BeNullOrEmpty }
            Get-ADObject -Identity amartin -ErrorAction SilentlyContinue | Should -BeNullOrEmpty -Because 'an object has no account name'
        }

        It 'Gives the properties asked, by their friendly or LDAP names, and all of them with *' {
            $User = Get-ADUser -Identity amartin -Properties EmailAddress, mail, MemberOf, LastLogonDate
            $User.EmailAddress | Should -Be 'alice.martin@contoso.com'
            $User.mail | Should -Be 'alice.martin@contoso.com'
            , $User.MemberOf | Should -BeOfType [array]
            $User.PSObject.Properties.Name | Should -Contain 'LastLogonDate' -Because 'a property without a value is there'
            $All = Get-ADUser -Identity amartin -Properties *
            foreach ($Name in 'PasswordNeverExpires', 'LockedOut', 'CannotChangePassword', 'Office', 'CanonicalName', 'userAccountControl') { $All.PSObject.Properties.Name | Should -Contain $Name }
            $All.CanonicalName | Should -Be 'corp.contoso.com/Sites/Paris/Users/Alice Martin'
        }

        It 'Searches by a filter, in a container, with a scope and a limit' {
            $Paris = "OU=Users,OU=Paris,OU=Sites,$Domain"
            @(Get-ADUser -Filter * -SearchBase $Paris).Count | Should -Be 3
            @(Get-ADUser -Filter * -SearchBase "OU=Sites,$Domain" -SearchScope OneLevel).Count | Should -Be 0
            @(Get-ADUser -Filter * -SearchBase $Paris -SearchScope 1).Count | Should -Be 3
            @(Get-ADUser -Filter * -ResultSetSize 2).Count | Should -Be 2
            @(Get-ADUser -Filter * -ResultSetSize $null).Count | Should -BeGreaterThan 3
            @(Get-ADUser -LDAPFilter '(sAMAccountName=amartin)').Name | Should -Be 'Alice Martin'
            $Wanted = 'amartin'
            @(Get-ADUser -Filter { SamAccountName -eq $Wanted }).Name | Should -Be 'Alice Martin'
            Get-ADUser -Filter 'Name -eq "nobody"' | Should -BeNullOrEmpty -Because 'a filter that finds nothing is not an error'
            @(Get-ADUser -Filter *).SamAccountName | Should -Not -Contain 'DC01$' -Because 'a computer is not a user here'
        }

        It 'Finds no account with the empty cell of a file: an error, not every account without a value' {
            $Rows = "SamAccountName,EmployeeID`na,no-such-id`nb," | ConvertFrom-Csv
            $Row = $Rows[0]
            Get-ADUser -Filter "EmployeeID -eq '$($Row.EmployeeID)'" | Should -BeNullOrEmpty
            $Row = $Rows[1]
            { Get-ADUser -Filter "EmployeeID -eq '$($Row.EmployeeID)'" } | Should -Throw '*is compared with an empty text by -eq*'
            { Get-ADUser -Filter { EmployeeID -eq $Row.EmployeeID } } | Should -Throw '*EmployeeID*has no value*'
            $Empty = ''
            { Get-ADUser -Filter { EmployeeID -eq $Empty } } | Should -Throw '*is compared with an empty text by -eq*'
            @(Get-ADUser -Filter 'EmployeeID -eq $null').Count | Should -Be @(Get-ADUser -Filter *).Count
        }

        It 'Gives objects that differ by their DN: Select-Object -Unique, Sort-Object -Unique, Get-Unique, Group-Object' {
            $Users = @(Get-ADUser -Filter *)
            $Twice = $Users + @(Get-ADUser -Filter *)
            $Users.Count | Should -BeGreaterThan 3
            @($Twice | Select-Object -Unique).Count | Should -Be $Users.Count
            @($Twice | Sort-Object -Unique).Count | Should -Be $Users.Count
            @($Twice | Sort-Object | Get-Unique).Count | Should -Be $Users.Count
            @($Twice | Group-Object).Count | Should -Be $Users.Count
            "$($Users[0])" | Should -BeExactly $Users[0].DistinguishedName
            @(Compare-Object $Users $Twice[$Users.Count..($Twice.Count - 1)]) | Should -BeNullOrEmpty
            # From another runspace, which the objects do not wait for.
            $Users[0..1] | ForEach-Object -Parallel { "$_" } | Sort-Object | Should -Be @($Users[0..1].DistinguishedName | Sort-Object)
            # Their properties, and nothing else, for what writes them.
            ($Users[0] | ConvertTo-Json | ConvertFrom-Json).PSObject.Properties.Name | Should -Be @($Users[0].PSObject.Properties.Name)
            ($Users[0] | ConvertTo-Csv | ConvertFrom-Csv).SamAccountName | Should -Be $Users[0].SamAccountName
            "$(Get-ADDomain)" | Should -Be $Domain
        }

        It 'Gives the scope and the category of a group, the protection of an organizational unit' {
            $Group = Get-ADGroup -Identity Administrators
            $Group.GroupScope | Should -Be 'DomainLocal'
            $Group.GroupCategory | Should -Be 'Security'
            (Get-ADOrganizationalUnit -Identity "OU=Sites,$Domain" -Properties ProtectedFromAccidentalDeletion).ProtectedFromAccidentalDeletion | Should -BeOfType [bool]
        }
    }

    Describe 'Errors' {
        BeforeAll {
            $Sample = Import-PSGPODirectory -Path $SamplePath
            Mock Get-PSGPODirectory { $Sample }
            Clear-PSGPOActiveDirectoryCache
        }
        AfterAll { Clear-PSGPOActiveDirectoryCache }

        It 'Says that an object is not there as Microsoft''s module does' {
            $Problem = Get-TestError { Get-ADUser -Identity nobody }
            $Problem.FullyQualifiedErrorId | Should -Be 'ActiveDirectoryCmdlet:Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException,Get-ADUser'
            $Problem.CategoryInfo.Category | Should -Be 'ObjectNotFound'
            $Problem.TargetObject | Should -Be 'nobody'
            $Problem.Exception.GetType().FullName | Should -Be 'Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException'
            $Problem.Exception.Message | Should -Be "Cannot find an object with identity: 'nobody' under: '$Domain'."
        }

        It 'Is caught by the type of the exception, with -ErrorAction Stop or without it' {
            $Caught = [scriptblock]::Create('param($More) try { Get-ADUser -Identity nobody @More } catch [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException] { "typed" } catch { "other" }')
            & $Caught @{} | Should -Be 'typed'
            & $Caught @{ ErrorAction = 'Stop' } | Should -Be 'typed'
        }

        It 'Gives nothing with -ErrorAction SilentlyContinue, and goes on with the next object' {
            Get-ADUser -Identity nobody -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Get-ADUser -Identity nobody -ErrorAction Ignore | Should -BeNullOrEmpty
            'nobody', 'amartin' | Get-ADUser -ErrorAction SilentlyContinue | ForEach-Object SamAccountName | Should -Be 'amartin'
            $Found = 'nobody', 'amartin' | Get-ADUser -ErrorAction Continue 2>$null -ErrorVariable Problem
            $Found.SamAccountName | Should -Be 'amartin'
            @($Problem | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] }).Count | Should -Be 1
        }

        It 'Refuses <Name>' -ForEach @(
            @{ Name = 'a search base that is not there'; Block = { Get-ADUser -Filter * -SearchBase 'OU=nowhere,DC=corp,DC=contoso,DC=com' }; Id = 'Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException' }
            @{ Name = 'an empty search base'; Block = { Get-ADUser -Filter * -SearchBase '' }; Id = 'System.ArgumentException' }
            @{ Name = 'a filter that is not one'; Block = { Get-ADUser -Filter 'Name -is "x"' }; Id = 'Microsoft.ActiveDirectory.Management.ADFilterParsingException' }
            @{ Name = 'the port of ADWS'; Block = { Get-ADUser -Filter * -Server 'dc1.corp.contoso.com:9389' }; Id = 'Microsoft.ActiveDirectory.Management.ADException' }
            @{ Name = 'a basic connection without an account'; Block = { Get-ADUser -Filter * -AuthType Basic }; Id = 'Microsoft.ActiveDirectory.Management.ADException' }
            @{ Name = 'a temporary member'; Block = { Add-ADGroupMember -Identity Administrators -Members amartin -MemberTimeToLive ([timespan]::FromHours(1)) }; Id = 'Microsoft.ActiveDirectory.Management.ADInvalidOperationException' }
            @{ Name = 'the time left to the members'; Block = { Get-ADGroup -Identity Administrators -ShowMemberTimeToLive }; Id = 'Microsoft.ActiveDirectory.Management.ADInvalidOperationException' }
            @{ Name = 'a move to another domain'; Block = { Move-ADObject -Identity 'CN=Users,DC=corp,DC=contoso,DC=com' -TargetPath 'DC=other' -TargetServer dc.other }; Id = 'Microsoft.ActiveDirectory.Management.ADInvalidOperationException' }
            @{ Name = 'to delete a deleted object for good'; Block = { Remove-ADObject -Identity 'CN=x' -IncludeDeletedObjects -Confirm:$false }; Id = 'Microsoft.ActiveDirectory.Management.ADInvalidOperationException' }
            @{ Name = 'a password without what to do with it'; Block = { Set-ADAccountPassword -Identity amartin -NewPassword $Password }; Id = 'System.ArgumentException' }
            @{ Name = 'a password that is not given'; Block = { Set-ADAccountPassword -Identity amartin -Reset }; Id = 'System.ArgumentException' }
            @{ Name = 'an expiration without a time'; Block = { Set-ADAccountExpiration -Identity amartin }; Id = 'System.ArgumentException' }
            @{ Name = 'a password to change that never expires'; Block = { Set-ADUser -Identity amartin -ChangePasswordAtLogon $true -PasswordNeverExpires $true }; Id = 'System.ArgumentException' }
            @{ Name = 'an -Instance that no command returned'; Block = { Set-ADUser -Instance ([pscustomobject]@{ DistinguishedName = 'CN=Alice Martin,OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' }) }; Id = 'System.ArgumentException' }
        ) {
            $Problem = Get-TestError $Block
            $Problem | Should -Not -BeNullOrEmpty
            $Problem.FullyQualifiedErrorId | Should -BeLike "ActiveDirectoryCmdlet:$Id,*"
        }

        It 'Says that the domain controller is not reached, and does not keep the directory' {
            Mock Get-PSGPODirectory { throw 'LDAP connection to dc9 failed.' }
            $Problem = Get-TestError { Get-ADUser -Filter * -Server dc9 }
            $Problem.FullyQualifiedErrorId | Should -Be 'ActiveDirectoryCmdlet:Microsoft.ActiveDirectory.Management.ADServerDownException,Get-ADUser'
            $Problem.CategoryInfo.Category | Should -Be 'ResourceUnavailable'
            Mock Get-PSGPODirectory { $Sample }
            Get-ADUser -Identity amartin -Server dc9 | Should -Not -BeNullOrEmpty
        }
    }

    Describe 'The directory of a command' {
        BeforeEach {
            Clear-PSGPOActiveDirectoryCache
            $Sample = Import-PSGPODirectory -Path $SamplePath
            Mock Get-PSGPODirectory { $Sample }
        }
        AfterAll { Clear-PSGPOActiveDirectoryCache }

        It 'Is read once for a server and an account, and again for others' {
            1..3 | ForEach-Object { $null = Get-ADUser -Identity amartin }
            Should -Invoke Get-PSGPODirectory -Times 1 -Exactly
            $null = Get-ADUser -Identity amartin -Server dc2.corp.contoso.com
            Should -Invoke Get-PSGPODirectory -Times 1 -Exactly -ParameterFilter { $Server -eq 'dc2.corp.contoso.com' }
            $null = Get-ADUser -Identity amartin -Credential ([pscredential]::new('CORP\one', (ConvertTo-TestSecureString 'a')))
            $null = Get-ADUser -Identity amartin -Credential ([pscredential]::new('CORP\one', (ConvertTo-TestSecureString 'b')))
            Should -Invoke Get-PSGPODirectory -Times 2 -Exactly -ParameterFilter { $Credential.UserName -eq 'CORP\one' } -Because 'another password is another account'
            Should -Invoke Get-PSGPODirectory -Times 4 -Exactly
        }

        It 'Is read again for another Kerberos principal' -Skip:$IsWindows {
            # The start of a file of tickets: its format, its header, then the principal.
            $Write = {
                param([string]$Name)
                $Bytes = [System.Collections.Generic.List[byte]]::new([byte[]](5, 4, 0, 0, 0, 0, 0, 1, 0, 0, 0, 1))
                foreach ($Part in 'EXAMPLE.COM', $Name) { $Bytes.AddRange([byte[]](0, 0, 0, $Part.Length)); $Bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes($Part)) }
                [System.IO.File]::WriteAllBytes((Join-Path $TestDrive 'tickets'), $Bytes.ToArray())
            }
            & $Write 'one'
            Get-PSGPOKerberosPrincipal -CacheName "FILE:$(Join-Path $TestDrive 'tickets')" | Should -Be 'one@EXAMPLE.COM'
            $Before = $env:KRB5CCNAME
            try {
                $env:KRB5CCNAME = "FILE:$(Join-Path $TestDrive 'tickets')"
                $null = Get-ADUser -Identity amartin
                & $Write 'two'
                $null = Get-ADUser -Identity amartin
            } finally { $env:KRB5CCNAME = $Before }
            Should -Invoke Get-PSGPODirectory -Times 2 -Exactly
        }

        It 'Is read again after a few minutes' {
            $null = Get-ADUser -Identity amartin
            foreach ($Known in $script:PSGPOActiveDirectoryCache.Values) { $Known.Read = [datetime]::UtcNow.AddMinutes(-($script:PSGPOActiveDirectoryCacheMinutes + 1)) }
            $null = Get-ADUser -Identity amartin
            Should -Invoke Get-PSGPODirectory -Times 2 -Exactly
        }

        It 'Takes a port and LDAPS from -Server, and a password over LDAPS only outside Windows' {
            $null = Get-ADUser -Identity amartin -Server 'dc1.corp.contoso.com:636'
            Should -Invoke Get-PSGPODirectory -Times 1 -Exactly -ParameterFilter { $Server -eq 'dc1.corp.contoso.com' -and $Port -eq 636 -and $UseSsl }
            $null = Get-ADUser -Identity amartin -Credential ([pscredential]::new('one', (ConvertTo-TestSecureString 'a')))
            Should -Invoke Get-PSGPODirectory -Times 1 -Exactly -ParameterFilter { $Credential -and [bool]$UseSsl -eq (-not $IsWindows) }
        }

        It 'Gives what the directory has now, not what it had when it was read' {
            $null = Get-ADUser -Identity amartin
            Set-PSGPOObject -Identity amartin -Replace @{ displayName = 'Changed by another' } -Directory $Sample -Confirm:$false
            (Get-ADUser -Identity amartin -Properties DisplayName).DisplayName | Should -Be 'Changed by another'
        }
    }

    Describe 'Changes in memory' {
        BeforeEach {
            Clear-PSGPOActiveDirectoryCache
            $Sample = Import-PSGPODirectory -Path $SamplePath
            Mock Get-PSGPODirectory { $Sample }
            Mock Write-PSGPOAuditEntry { }
            $Paris = "OU=Users,OU=Paris,OU=Sites,$Domain"
        }
        AfterAll { Clear-PSGPOActiveDirectoryCache }

        It 'Makes a user with its attributes, its flags and its password' {
            $Made = New-ADUser -Name 'Zoe Martin' -SamAccountName zmartin -Path $Paris -AccountPassword $Password -Enabled $true -GivenName Zoe -Surname Martin -Department IT -Office P1 -Manager amartin -PasswordNeverExpires $true -CannotChangePassword $true `
                -EmailAddress zoe@contoso.com -UserPrincipalName zmartin@corp.contoso.com -OtherAttributes @{ extensionAttribute1 = 'a'; otherTelephone = '1', '2' } -PassThru
            $Made.DistinguishedName | Should -Be "CN=Zoe Martin,$Paris"
            $Made.Enabled | Should -BeTrue
            $User = Get-ADUser -Identity zmartin -Properties Department, Office, Manager, PasswordNeverExpires, CannotChangePassword, EmailAddress, extensionAttribute1, otherTelephone
            $User.Department | Should -Be 'IT'
            $User.Office | Should -Be 'P1'
            $User.Manager | Should -Be "CN=Alice Martin,$Paris"
            $User.PasswordNeverExpires | Should -BeTrue
            $User.CannotChangePassword | Should -BeTrue
            $User.EmailAddress | Should -Be 'zoe@contoso.com'
            $User.extensionAttribute1 | Should -Be 'a'
            $User.otherTelephone | Should -Be @('1', '2')
        }

        It 'Makes a user with its name only: disabled, its account name from its name, in Users, nothing returned' {
            New-ADUser -Name zminimal | Should -BeNullOrEmpty
            $User = Get-ADUser -Identity zminimal
            $User.Enabled | Should -BeFalse
            $User.DistinguishedName | Should -Be "CN=zminimal,CN=Users,$Domain"
        }

        It 'Makes the users of the lines of a file, by the names of the columns' {
            [pscustomobject]@{ Name = 'csv1'; City = 'Lyon'; Department = '' }, [pscustomobject]@{ Name = 'csv2'; City = 'Nice'; Department = 'IT' } | New-ADUser -Path $Paris
            @(Get-ADUser -Filter 'Name -like "csv*"' -Properties City | Sort-Object Name).City | Should -Be @('Lyon', 'Nice')
        }

        It 'Gives a new object nothing of the one before it in the pipeline' {
            [pscustomobject]@{ Name = 'pipe1'; Department = 'IT'; Title = 'Lead' }, [pscustomobject]@{ Name = 'pipe2'; Title = 'Clerk' }, [pscustomobject]@{ Name = 'pipe3' } | New-ADUser -Path $Paris -City Lyon
            $Users = @(Get-ADUser -Filter 'Name -like "pipe*"' -Properties City, Department, Title | Sort-Object Name)
            $Users.City | Should -Be @('Lyon', 'Lyon', 'Lyon') -Because 'the command line is for all of them'
            "$($Users[1].Department)|$($Users[1].Title)" | Should -Be '|Clerk'
            "$($Users[2].Department)|$($Users[2].Title)" | Should -Be '|'
        }

        It 'Makes nothing when the user is there, is enabled without a password, or has one the policy refuses' {
            (Get-TestError { New-ADUser -Name x -SamAccountName amartin }).FullyQualifiedErrorId | Should -BeLike '*ADIdentityAlreadyExistsException*'
            (Get-TestError { New-ADUser -Name x -Enabled $true }).FullyQualifiedErrorId | Should -BeLike '*ADPasswordComplexityException*'
            (Get-TestError { New-ADUser -Name x -Enabled $true -AccountPassword (ConvertTo-TestSecureString 'abc') }).FullyQualifiedErrorId | Should -BeLike '*ADPasswordComplexityException*'
            (Get-TestError { New-ADUser -Name x -Path "OU=nowhere,$Domain" }).FullyQualifiedErrorId | Should -BeLike '*ADIdentityNotFoundException*'
            (Get-TestError { New-ADUser -Name x -Manager nobody }).FullyQualifiedErrorId | Should -BeLike '*ADIdentityNotFoundException*'
            Get-ADUser -Identity x -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It 'Makes a user of a template, without its names' {
            Set-ADUser -Identity amartin -Department IT -Company Contoso
            New-ADUser -Name fromtemplate -Instance (Get-ADUser -Identity amartin -Properties Department, Company) -Company Fabrikam
            $User = Get-ADUser -Identity fromtemplate -Properties Department, Company
            $User.Department | Should -Be 'IT'
            $User.Company | Should -Be 'Fabrikam' -Because 'a parameter comes before the template'
            $User.UserPrincipalName | Should -BeNullOrEmpty
        }

        It 'Makes groups of each scope and category, with a name of more than 20 characters' {
            New-ADGroup -Name 'L-S-T0_Logon-a-long-name' -GroupScope DomainLocal -Path $Paris -Description 'Tier 0'
            $Group = Get-ADGroup -Identity 'L-S-T0_Logon-a-long-name' -Properties Description, groupType
            $Group.GroupScope | Should -Be 'DomainLocal'
            $Group.GroupCategory | Should -Be 'Security' -Because 'the default of Microsoft''s module'
            $Group.groupType | Should -Be -2147483644
            $Group.Description | Should -Be 'Tier 0'
            (New-ADGroup News Universal -GroupCategory Distribution -PassThru).GroupCategory | Should -Be 'Distribution'
            (New-ADGroup g3 1 -GroupCategory 1 -PassThru).GroupScope | Should -Be 'Global' -Because 'the numbers of the enumeration are taken'
        }

        It 'Makes a computer: enabled, its account name with a $' {
            $Computer = New-ADComputer -Name SRV9 -ServicePrincipalNames 'HTTP/a', 'HTTP/b' -OperatingSystem Linux -PassThru
            $Computer.SamAccountName | Should -Be 'SRV9$'
            $Computer.Enabled | Should -BeTrue
            (Get-ADComputer -Identity SRV9 -Properties ServicePrincipalNames).ServicePrincipalNames | Should -Be @('HTTP/a', 'HTTP/b')
            (New-ADComputer -Name SRV10 -Enabled $false -PassThru).Enabled | Should -BeFalse
            (Get-ADComputer -Identity SRV9 -Properties userAccountControl).userAccountControl | Should -Be 4096 -Because 'the account needs a password, as with Microsoft''s module'
            (Get-ADComputer -Identity SRV10 -Properties userAccountControl).userAccountControl | Should -Be 4098
            $null = New-ADComputer -Name SRV11 -PasswordNotRequired $true
            (Get-ADComputer -Identity SRV11 -Properties PasswordNotRequired).PasswordNotRequired | Should -BeTrue -Because 'it was asked for'
        }

        It 'Protects a new organizational unit unless it is told not to, and deletes it only then' {
            New-ADOrganizationalUnit -Name Test -City Paris
            $Unit = Get-ADOrganizationalUnit -Identity "OU=Test,$Domain" -Properties ProtectedFromAccidentalDeletion
            $Unit.City | Should -Be 'Paris'
            $Unit.ProtectedFromAccidentalDeletion | Should -BeTrue
            (Get-TestError { Remove-ADOrganizationalUnit -Identity $Unit -Confirm:$false }).CategoryInfo.Category | Should -Be 'PermissionDenied'
            New-ADOrganizationalUnit -Name Below -Path $Unit -ProtectedFromAccidentalDeletion $false
            Set-ADOrganizationalUnit -Identity $Unit -ProtectedFromAccidentalDeletion $false
            { Remove-ADOrganizationalUnit -Identity $Unit -Confirm:$false } | Should -Throw '*contains other objects*'
            Remove-ADOrganizationalUnit -Identity $Unit -Recursive -Confirm:$false
            Get-ADOrganizationalUnit -Filter 'Name -eq "Test" -or Name -eq "Below"' | Should -BeNullOrEmpty
        }

        It 'Makes the objects of other classes: a contact, a container, a group' {
            New-ADObject -Name 'Ann Lee' -Type contact -Path $Paris -OtherAttributes @{ mail = 'ann@fabrikam.com'; telephoneNumber = '1' }
            (Get-ADObject -Identity "CN=Ann Lee,$Paris" -Properties mail).mail | Should -Be 'ann@fabrikam.com'
            (New-ADObject -Name Box -Type container -PassThru).ObjectClass | Should -Be 'container'
            $null = New-ADObject -Name og1 -Type group
            (Get-ADGroup -Identity og1).GroupScope | Should -Be 'Global'
        }

        It 'Changes the attributes of a user, and empties them' {
            Set-ADUser -Identity amartin -Department IT -Title Engineer -Manager bdurand -Add @{ otherTelephone = '1', '2' } -Replace @{ extensionAttribute1 = 'x' } -TrustedForDelegation $true
            $User = Get-ADUser -Identity amartin -Properties Department, Title, Manager, otherTelephone, extensionAttribute1, TrustedForDelegation
            $User.Department | Should -Be 'IT'
            $User.Manager | Should -Be "CN=Bob Durand,$Paris"
            $User.otherTelephone | Should -Be @('1', '2')
            $User.TrustedForDelegation | Should -BeTrue
            Set-ADUser -Identity amartin -Department $null -Title '' -Clear manager -Remove @{ otherTelephone = '1' } -TrustedForDelegation $false
            $User = Get-ADUser -Identity amartin -Properties Department, Title, Manager, otherTelephone, TrustedForDelegation
            $User.Department | Should -BeNullOrEmpty
            $User.Title | Should -BeNullOrEmpty
            $User.Manager | Should -BeNullOrEmpty
            $User.otherTelephone | Should -Be '2'
            $User.TrustedForDelegation | Should -BeFalse
        }

        It 'Writes what was changed in an object (-Instance), and nothing else' {
            $User = Get-ADUser -Identity amartin -Properties Title, extensionAttribute1, Department
            $User.Title = 'Engineer'
            $User.extensionAttribute1 = 'y'
            Set-ADUser -Identity amartin -Department 'Changed since'
            Set-ADUser -Instance $User
            $Now = Get-ADUser -Identity amartin -Properties Title, extensionAttribute1, Department
            $Now.Title | Should -Be 'Engineer'
            $Now.extensionAttribute1 | Should -Be 'y'
            $Now.Department | Should -Be 'Changed since'
            $User.SID = 'S-1-5-32-544'
            { Set-ADUser -Instance $User } | Should -Throw '*SID*is not changed*'
        }

        It 'Writes a property put back to what it was in the same object (-Instance)' {
            Set-ADUser -Identity amartin -Description 'Office 12' -Replace @{ otherTelephone = '111', '222' }
            $User = Get-ADUser -Identity amartin -Properties Description, otherTelephone
            $User.Enabled | Should -BeTrue
            $User.Enabled = $false
            $User.Description = 'Migration in progress'
            Set-ADUser -Instance $User -WhatIf 6>$null
            (Get-ADUser -Identity amartin).Enabled | Should -BeTrue
            Set-ADUser -Instance $User
            (Get-ADUser -Identity amartin).Enabled | Should -BeFalse
            $User.Enabled = $true
            $User.Description = 'Office 12'
            Set-ADUser -Instance $User
            $Now = Get-ADUser -Identity amartin -Properties Description
            $Now.Enabled | Should -BeTrue
            $Now.Description | Should -Be 'Office 12'
            # A value of a list changed in place
            $User.otherTelephone[0] = '999'
            Set-ADUser -Instance $User
            (Get-ADUser -Identity amartin -Properties otherTelephone).otherTelephone | Sort-Object | Should -Be @('222', '999')
            # A list a script gave, and the lists Import-Clixml makes, changed in place after a first write
            $File = Join-Path $TestDrive 'instance.xml'
            Get-ADUser -Identity amartin -Properties otherTelephone | Export-Clixml -LiteralPath $File
            $User.otherTelephone = [System.Collections.Generic.List[string]]@('1', '2')
            Set-ADUser -Instance $User
            $User.otherTelephone.Add('3')
            Set-ADUser -Instance $User
            (Get-ADUser -Identity amartin -Properties otherTelephone).otherTelephone | Sort-Object | Should -Be @('1', '2', '3')
            $Unit = New-ADOrganizationalUnit -Name 'Instance' -Path $Domain -ProtectedFromAccidentalDeletion $false -PassThru
            $Unit = Get-ADOrganizationalUnit -Identity $Unit -Properties ProtectedFromAccidentalDeletion
            foreach ($Wanted in $true, $false) {
                $Unit.ProtectedFromAccidentalDeletion = $Wanted
                Set-ADOrganizationalUnit -Instance $Unit
                (Get-ADOrganizationalUnit -Identity $Unit -Properties ProtectedFromAccidentalDeletion).ProtectedFromAccidentalDeletion | Should -Be $Wanted
            }
            Remove-ADOrganizationalUnit -Identity $Unit -Confirm:$false
        }

        It 'Writes the properties again after a write that stopped half-way (-Instance)' {
            Set-ADUser -Identity amartin -Description 'Office 12' -Clear title
            $User = Get-ADUser -Identity amartin -Properties Description, Title
            $User.Title | Should -BeNullOrEmpty
            $User.Description = 'Migration in progress'
            $User.Title = 'Moving'
            $User.Enabled = $false
            Mock Disable-PSGPOAccount { throw 'Refused by an add-on.' }
            { Set-ADUser -Instance $User -ErrorAction Stop } | Should -Throw '*Refused by an add-on*'
            (Get-ADUser -Identity amartin -Properties Description).Description | Should -Be 'Migration in progress' -Because 'the description was written before'
            $User.Description = 'Office 12'
            $User.Title = $null
            $User.Enabled = $true
            Set-ADUser -Instance $User
            $Now = Get-ADUser -Identity amartin -Properties Description, Title
            $Now.Description | Should -Be 'Office 12'
            $Now.Title | Should -BeNullOrEmpty -Because 'an empty value is put back too'
            $Now.Enabled | Should -BeTrue
        }

        It 'Keeps the SID of an object made in another runspace' {
            $Module = (Get-Module HGPM).Path -replace 'psm1$', 'psd1'
            $Made = 1 | ForEach-Object -Parallel {
                Import-Module $using:Module 3>$null 6>$null
                & (Get-Module HGPM) { ConvertTo-PSGPOSecurityIdentifier -Sid 'S-1-5-21-1-2-3-500' }
            }
            "$Made" | Should -Be 'S-1-5-21-1-2-3-500'
            $Made.CompareTo('S-1-5-21-1-2-3-500') | Should -Be 0
            $Bytes = [byte[]]::new($Made.BinaryLength)
            $Made.GetBinaryForm($Bytes, 0)
            $Bytes | Should -Be ([GPOToolsSecurityDescriptor]::ConvertSidToBytes('S-1-5-21-1-2-3-500'))
        }

        It 'Keeps the bytes of an attribute whole' {
            Set-ADUser -Identity amartin -Replace @{ thumbnailPhoto = [byte[]](1, 2, 3) }
            [byte[]](Get-ADUser -Identity amartin -Properties thumbnailPhoto).thumbnailPhoto | Should -Be ([byte[]](1, 2, 3))
        }

        It 'Adds and removes the service principal names, the encryption types, the delegation to an account' {
            Set-ADUser -Identity amartin -ServicePrincipalNames @{ Add = 'HTTP/a', 'HTTP/b' } -KerberosEncryptionType AES128, AES256 -CompoundIdentitySupported $true
            Set-ADUser -Identity amartin -ServicePrincipalNames @{ Remove = 'HTTP/a' }
            $User = Get-ADUser -Identity amartin -Properties ServicePrincipalNames, KerberosEncryptionType, CompoundIdentitySupported
            $User.ServicePrincipalNames | Should -Be 'HTTP/b'
            $User.KerberosEncryptionType | Should -BeExactly 'AES128, AES256' -Because 'Microsoft''s module gives one value'
            Set-ADUser -Identity amartin -KerberosEncryptionType 'RC4, AES256'
            (Get-ADUser -Identity amartin -Properties KerberosEncryptionType).KerberosEncryptionType | Should -BeExactly 'RC4, AES256' -Because 'the module of Microsoft reads them in one text too'
            (Get-ADUser -Identity bdurand -Properties CompoundIdentitySupported).CompoundIdentitySupported | Should -BeNullOrEmpty -Because 'nothing says it'
            { Set-ADUser -Identity amartin -KerberosEncryptionType 'AES128, AES512' } | Should -Throw '*AES512*'
            Set-ADUser -Identity amartin -KerberosEncryptionType AES128, AES256
            $User.CompoundIdentitySupported | Should -BeTrue
            Set-ADUser -Identity amartin -ServicePrincipalNames $null
            (Get-ADUser -Identity amartin -Properties ServicePrincipalNames).ServicePrincipalNames.Count | Should -Be 0
            Set-ADComputer -Identity DC01 -PrincipalsAllowedToDelegateToAccount amartin, 'DC02$'
            (Get-ADComputer -Identity DC01 -Properties PrincipalsAllowedToDelegateToAccount).PrincipalsAllowedToDelegateToAccount | Should -Be @("CN=Alice Martin,$Paris", "CN=DC02,OU=Domain Controllers,$Domain")
        }

        It 'Enables, disables, unlocks accounts, and sets their options' {
            Disable-ADAccount -Identity amartin
            (Get-ADUser -Identity amartin).Enabled | Should -BeFalse
            (Enable-ADAccount -Identity amartin -PassThru).Enabled | Should -BeTrue
            Set-ADAccountControl -Identity amartin -CannotChangePassword $true -DoesNotRequirePreAuth $true
            $User = Get-ADUser -Identity amartin -Properties CannotChangePassword, DoesNotRequirePreAuth
            $User.CannotChangePassword | Should -BeTrue
            $User.DoesNotRequirePreAuth | Should -BeTrue
            $Locked = @(Search-ADAccount -LockedOut)
            $Locked.Count | Should -BeGreaterThan 0
            $Locked | Unlock-ADAccount
            Search-ADAccount -LockedOut | Should -BeNullOrEmpty
        }

        It 'Sets when an account expires, in local time, and removes it' {
            Set-ADAccountExpiration -Identity amartin -DateTime '2030-01-02'
            (Get-ADUser -Identity amartin -Properties AccountExpirationDate).AccountExpirationDate | Should -Be ([datetime]::new(2030, 1, 2))
            Set-ADAccountExpiration -Identity amartin -TimeSpan 5.00:00:00
            (Search-ADAccount -AccountExpiring).SamAccountName | Should -Be 'amartin'
            Search-ADAccount -AccountExpiring -TimeSpan 2.00:00:00 | Should -BeNullOrEmpty
            Clear-ADAccountExpiration -Identity amartin
            (Get-ADUser -Identity amartin -Properties accountExpires).accountExpires | Should -Be ([long]::MaxValue) -Because 'Microsoft''s module writes it, not 0'
            (Get-ADUser -Identity amartin -Properties AccountExpirationDate).AccountExpirationDate | Should -BeNullOrEmpty
        }

        It 'Denies the change of the password in place of allowing it, and allows it again' {
            $Read = {
                $Security = $Sample.ReadSecurityDescriptor((Get-ADUser -Identity amartin).DistinguishedName)
                $Aces = $Security.Dacl | Where-Object { $_.ObjectType -eq [guid]'ab721a53-1e2f-11d0-9819-00aa0040529b' -and $_.Sid -in 'S-1-1-0', 'S-1-5-10' }
                @($Aces | ForEach-Object { "$(if ($_.IsDeny()) { 'deny' } else { 'allow' }) $($_.Sid)" } | Sort-Object)
            }
            Set-ADUser -Identity amartin -CannotChangePassword $true
            & $Read | Should -Be @('deny S-1-1-0', 'deny S-1-5-10')
            Set-ADUser -Identity amartin -CannotChangePassword $false
            & $Read | Should -Be @('allow S-1-1-0', 'allow S-1-5-10')
            Set-ADUser -Identity amartin -CannotChangePassword $false
            @(& $Read).Count | Should -Be 2
        }

        It 'Searches the accounts by their state, the users or the computers only' {
            Disable-ADAccount -Identity 'DC02$'
            (Search-ADAccount -AccountDisabled -ComputersOnly).SamAccountName | Should -Contain 'DC02$'
            (Search-ADAccount -AccountDisabled -ComputersOnly).ObjectClass | Select-Object -Unique | Should -Be 'computer'
            (Search-ADAccount -AccountDisabled -UsersOnly).SamAccountName | Should -Not -Contain 'DC02$'
            @(Search-ADAccount -AccountDisabled -ResultSetSize 1).Count | Should -Be 1
            (Search-ADAccount -AccountInactive).Count | Should -BeGreaterThan 1 -Because 'one that never logged on is inactive'
        }

        It 'Resets a password the policy takes, and refuses the others' {
            Set-ADAccountPassword -Identity amartin -Reset -NewPassword $Password
            (Get-TestError { Set-ADAccountPassword -Identity amartin -Reset -NewPassword (ConvertTo-TestSecureString 'a') }).FullyQualifiedErrorId | Should -BeLike '*ADPasswordComplexityException*'
        }

        It 'Adds the members of a group, reads them, and removes them' {
            New-ADGroup -Name g1 -GroupScope Global
            New-ADGroup -Name g2 -GroupScope Global
            Add-ADGroupMember -Identity g1 -Members amartin, (Get-ADUser -Identity bdurand), 'DC01$'
            Add-ADGroupMember -Identity g2 -Members g1
            (Get-ADGroupMember -Identity g1).Name | Sort-Object | Should -Be @('Alice Martin', 'Bob Durand', 'DC01')
            (Get-ADGroupMember -Identity g2).Name | Should -Be 'g1'
            (Get-ADGroupMember -Identity g2 -Recursive).Name | Sort-Object | Should -Be @('Alice Martin', 'Bob Durand', 'DC01')
            (Get-ADPrincipalGroupMembership -Identity amartin).Name | Should -Contain 'g1'
            (Get-ADPrincipalGroupMembership -Identity amartin).Name | Should -Contain 'Domain Users' -Because 'the primary group is one of them'
            { Add-ADGroupMember -Identity g1 -Members amartin } | Should -Not -Throw -Because 'one already there is left'
            { Add-ADGroupMember -Identity g1 -Members amartin -DisablePermissiveModify } | Should -Throw '*already a member*'
            Remove-ADGroupMember -Identity g1 -Members amartin -Confirm:$false
            (Get-ADGroupMember -Identity g1).Name | Should -Not -Contain 'Alice Martin'
            Add-ADPrincipalGroupMembership -Identity amartin -MemberOf g1, g2
            Remove-ADPrincipalGroupMembership -Identity amartin -MemberOf g2 -Confirm:$false
            (Get-ADPrincipalGroupMembership -Identity amartin).Name | Should -Contain 'g1'
            (Get-ADPrincipalGroupMembership -Identity amartin).Name | Should -Not -Contain 'g2'
        }

        It 'Adds no member when one of them is not found' {
            New-ADGroup -Name g1 -GroupScope Global
            (Get-TestError { Add-ADGroupMember -Identity g1 -Members amartin, nobody }).TargetObject | Should -Be 'nobody'
            Get-ADGroupMember -Identity g1 | Should -BeNullOrEmpty
        }

        It 'Renames an object, moves it, and deletes it' {
            (Get-ADUser -Identity amartin | Rename-ADObject -NewName 'Martin, Alice' -PassThru).DistinguishedName | Should -Be "CN=Martin\, Alice,$Paris"
            Move-ADObject -Identity (Get-ADUser -Identity amartin) -TargetPath "CN=Users,$Domain"
            (Get-ADUser -Identity amartin).DistinguishedName | Should -Be "CN=Martin\, Alice,CN=Users,$Domain"
            Remove-ADUser -Identity amartin -Confirm:$false
            Get-ADUser -Identity amartin -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It 'Changes nothing with -WhatIf' {
            $Before = ConvertTo-Json (Get-ADUser -Identity amartin -Properties *)
            Set-ADUser -Identity amartin -Department X -WhatIf
            Disable-ADAccount -Identity amartin -WhatIf
            Rename-ADObject -Identity (Get-ADUser -Identity amartin) -NewName Y -WhatIf
            Move-ADObject -Identity (Get-ADUser -Identity amartin) -TargetPath $Domain -WhatIf
            Set-ADAccountPassword -Identity amartin -Reset -NewPassword $Password -WhatIf
            Remove-ADUser -Identity amartin -WhatIf
            New-ADUser -Name whatif -WhatIf
            New-ADOrganizationalUnit -Name whatif -WhatIf
            Add-ADGroupMember -Identity Administrators -Members amartin -WhatIf
            ConvertTo-Json (Get-ADUser -Identity amartin -Properties *) | Should -Be $Before
            Get-ADObject -Filter 'Name -eq "whatif"' | Should -BeNullOrEmpty
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Changes nothing in a script run with -WhatIf, which still reads' {
            $Script = New-Module {
                function Invoke-TestScript {
                    [CmdletBinding(SupportsShouldProcess)]
                    param([string]$Path)
                    New-ADOrganizationalUnit -Name whatif -Path $Path
                    Get-ADUser -Identity amartin | Set-ADUser -Department X
                    Get-ADUser -Identity amartin | Remove-ADUser
                    (Get-ADUser -Identity amartin -Properties Department).Name
                    (Get-ADDomain).NetBIOSName
                    if ($WhatIfPreference) { New-ADGroup -Name whatif -GroupScope Global -Path $Path -WhatIf:$false }
                }
            }
            & $Script { param($Path) Invoke-TestScript -Path $Path -WhatIf } $Paris | Should -Be @('Alice Martin', 'CORP')
            (Get-ADObject -Filter 'Name -eq "whatif"').ObjectClass | Should -Be 'group' -Because '-WhatIf:$false of a command wins'
        }

        It 'Goes on with -WhatIf when the container would have been made before' {
            { New-ADUser -Name whatif -Path "OU=nowhere,$Domain" -WhatIf } | Should -Not -Throw
            { New-ADUser -Name whatif -Path "OU=nowhere,$Domain" } | Should -Throw '*is not in the directory*'
            Get-ADObject -Filter 'Name -eq "whatif"' | Should -BeNullOrEmpty
        }

        It 'Asks nothing in a script run with -Confirm:$false' {
            $Script = New-Module {
                function Invoke-TestScript {
                    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
                    param()
                    Remove-ADUser -Identity amartin
                }
            }
            & $Script { Invoke-TestScript -Confirm:$false }
            Get-ADUser -Identity amartin -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }
    }

    Describe 'Requests to a domain controller' {
        BeforeEach {
            Clear-PSGPOActiveDirectoryCache
            $Fake = New-TestLdapServer
            $Ldap = Get-TestLdapDirectory $Fake
            Mock Get-PSGPODirectory { $Ldap }
            Mock New-PSGPODirectoryConnection { New-TestLdapConnection $Fake }
            Mock Write-PSGPOAuditEntry { }
            $Paris = "OU=Paris,OU=Sites,$Domain"
        }
        AfterAll { Clear-PSGPOActiveDirectoryCache }

        It 'Writes the account name given beside the object of -Instance' {
            $User = Get-ADUser -Identity amartin -Properties Title
            $User.Title = 'Engineer'
            Set-ADUser -Instance $User -SamAccountName alice
            $Fake.Requests.Count | Should -Be 1
            @($Fake.Requests[0].Attribute.Keys | Sort-Object) | Should -Be @('sAMAccountName', 'title')
        }

        It 'Takes the name of a computer without its $ for a command of computers only' {
            (Get-ADComputer -Identity PC1).SamAccountName | Should -Be 'PC1$'
            foreach ($Block in { Disable-ADAccount -Identity PC1 }, { Set-ADAccountPassword -Identity PC1 -Reset -NewPassword $Password }, { Remove-ADGroupMember -Identity Everybody -Members PC1 -Confirm:$false }) {
                (Get-TestError $Block).FullyQualifiedErrorId | Should -BeLike '*ADIdentityNotFoundException*' -Because 'PC1 may be a user that is gone'
            }
            $Fake.Requests.Count | Should -Be 0
            Disable-ADAccount -Identity 'PC1$'
            $Fake.Requests.Count | Should -Be 1
        }

        It 'Keeps the containers it knows with -WhatIf' {
            New-ADOrganizationalUnit -Name Lyon -Path "OU=Sites,$Domain"
            $Sent = $Fake.Requests.Count
            New-ADOrganizationalUnit -Name Nice -Path "OU=Sites,$Domain" -WhatIf
            $Ldap.FindContainer("OU=Lyon,OU=Sites,$Domain") | Should -Not -BeNullOrEmpty
            $Fake.Requests.Count | Should -Be $Sent
        }

        It 'Leaves no error behind a command that worked' {
            Get-ADUser -Identity amartin -Properties * -ErrorVariable Problem | Should -Not -BeNullOrEmpty
            $Problem | Should -BeNullOrEmpty
        }

        It 'Refuses the password of a new object (<Type>) that would go to the audit log' -ForEach @{ Type = 'contact' }, @{ Type = 'applicationEntity' } {
            Add-TestLdapEntry $Fake "CN=unicodePwd,CN=Schema,$($Fake.Configuration)" @{ objectClass = 'attributeSchema'; lDAPDisplayName = 'unicodePwd'; isSingleValued = 'TRUE'; attributeSyntax = '2.5.5.12'; systemOnly = 'FALSE' }
            $Problem = Get-TestError { New-ADObject -Name secret -Type $Type -Path $Paris -OtherAttributes @{ unicodePwd = 'Kp7#Wq2' } }
            $Problem.Exception.Message | Should -BeLike "'unicodePwd' is a password*"
            $Fake.Requests.Count | Should -Be 0
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Reads the objects page by page, and stops when it has enough' {
            @(Get-ADUser -Filter * -ResultPageSize 1).Count | Should -Be 2
            $Fake.Searches.Clear()
            @(Get-ADObject -Filter * -ResultPageSize 2 -ResultSetSize 3).Count | Should -Be 3
            @($Fake.Searches | Where-Object Scope -EQ 'Subtree').Count | Should -Be 2
        }

        It 'Says that a DN is not there as another -Identity' {
            $Missing = "CN=nobody,$Paris"
            Get-ADUser -Identity $Missing -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            (Get-TestError { Get-ADUser -Identity $Missing }).Exception.Message | Should -Be "Cannot find an object with identity: '$Missing' under: '$Domain'."
            (Get-TestError { Remove-ADObject -Identity $Missing -Confirm:$false }).CategoryInfo.Category | Should -Be 'ObjectNotFound'
            $Fake.Requests.Count | Should -Be 0
        }

        It 'Asks for the attributes it returns only' {
            $null = Get-ADUser -Filter *
            $Search = @($Fake.Searches | Where-Object Scope -EQ 'Subtree')[-1]
            $Search.Filter | Should -Be '(&(objectClass=user)(!(objectClass=computer)))'
            $Search.Attribute | Should -Not -Contain 'nTSecurityDescriptor'
            $Search.Attribute | Should -Not -Contain '*'
            $null = Get-ADUser -Filter * -Properties *
            $Search = @($Fake.Searches | Where-Object Filter -EQ '(&(objectClass=user)(!(objectClass=computer)))')[-1]
            foreach ($Name in '*', 'createTimeStamp', 'modifyTimeStamp', 'sDRightsEffective') { $Search.Attribute | Should -Contain $Name -Because 'the domain controller does not give it with *' }
        }

        It 'Gives a security descriptor as the class of .NET on Windows, where a script reads its Access and its Owner' {
            $Descriptor = (Get-ADUser -Identity amartin -Properties nTSecurityDescriptor).nTSecurityDescriptor
            if ($IsWindows) {
                $Descriptor | Should -BeOfType ([System.DirectoryServices.ActiveDirectorySecurity])
                @($Descriptor.Access).Count | Should -BeGreaterThan 0
                $Descriptor.GetOwner([System.Security.Principal.SecurityIdentifier]).Value | Should -BeLike 'S-1-*'
            } else { $Descriptor | Should -BeOfType ([GPOToolsSecurityDescriptor]) }
        }

        It 'Asks for the objects of a class named in ObjectCategory as the script names it' {
            $null = Get-ADObject -Filter 'ObjectCategory -eq "person" -and ObjectClass -eq "user"'
            @($Fake.Searches | Where-Object Scope -EQ 'Subtree')[-1].Filter | Should -BeLike '*(&(objectCategory=person)(objectClass=user))*'
        }

        It 'Types the values as Microsoft''s module: SID, GUID, dates, flags' {
            $User = Get-ADUser -Identity amartin -Properties LastLogonDate, PasswordLastSet, AccountExpirationDate, whenCreated, MemberOf, accountExpires
            $User.SID.Value | Should -Match '^S-1-5-21-1-2-3-\d+$'
            (Get-ADUser -Identity $User.SID).Name | Should -Be 'Alice Martin'
            (Get-ADUser -Identity $User.ObjectGUID).Name | Should -Be 'Alice Martin'
            $User.LastLogonDate | Should -Be ([datetime]::FromFileTimeUtc(134117966450000000).ToLocalTime())
            $User.LastLogonDate.Kind | Should -Be 'Local'
            $User.AccountExpirationDate | Should -BeNullOrEmpty -Because 'the largest number is never'
            $User.accountExpires | Should -Be ([long]::MaxValue)
            $User.whenCreated | Should -Be ([datetime]::new(2026, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc).ToLocalTime())
            $User.MemberOf | Should -Be "CN=Staff,$Paris"
            (Get-ADUser -Identity bdurand -Properties LockedOut).LockedOut | Should -BeTrue -Because 'the domain controller computes it'
        }

        It 'Makes a user in the container the domain says, disabled until it has its password' {
            New-ADUser -Name zoe -AccountPassword $Password -Enabled $true -Department IT
            @($Fake.Requests.Kind) | Should -Be @('Add', 'Modify', 'Modify')
            $Fake.Requests[0].DistinguishedName | Should -Be "CN=zoe,OU=New Users,$Domain" -Because 'wellKnownObjects'
            $Fake.Requests[0].Attribute.userAccountControl | Should -Be '514'
            $Fake.Requests[1].Attribute.unicodePwd.Count | Should -Be 1
            $Fake.Requests[1].Attribute.userAccountControl | Should -Be '512'
            $Fake.Requests[2].Attribute.department | Should -Be 'IT'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'NewUser' -and (ConvertTo-Json $Details -Compress) -notmatch 'Kp7' }
        }

        It 'Makes a computer with a random password, then an account that needs one' {
            New-ADComputer -Name SRV9 -Path $Paris
            @($Fake.Requests.Kind) | Should -Be @('Add', 'Modify', 'Modify')
            $Fake.Requests[0].Attribute.userAccountControl | Should -Be '4128'
            $Fake.Requests[1].Attribute.unicodePwd[0].Length | Should -BeGreaterThan 60
            $Fake.Requests[2].Attribute.userAccountControl | Should -Be '4096'
        }

        It 'Deletes the object again when one of its attributes is refused' {
            $Fake.Refuse = @{ Modify = 'ConstraintViolation' }
            { New-ADGroup -Name g1 -GroupScope Global -Path $Paris -OtherAttributes @{ info = 'x' } } | Should -Throw '*was refused*'
            @($Fake.Requests.Kind) | Should -Be @('Add', 'Modify', 'Delete')
            $Fake.Requests[2].DistinguishedName | Should -Be "CN=g1,$Paris"
        }

        It 'Sends nothing when an attribute is not one of the schema' {
            { New-ADUser -Name x -OtherAttributes @{ noSuchAttribute = 1 } } | Should -Throw '*noSuchAttribute is not an attribute of the schema*'
            { Get-ADUser -Identity amartin -Properties noSuchAttribute } | Should -Throw '*One or more properties are invalid: noSuchAttribute*'
            { Set-ADUser -Identity amartin -Replace @{ noSuchAttribute = 1 } } | Should -Throw '*noSuchAttribute is not an attribute of the schema*'
            $Fake.Requests.Count | Should -Be 0
        }

        It 'Changes the attributes and the flags of an account in one request' {
            Set-ADUser -Identity amartin -Department Sales -Clear mail -Add @{ otherTelephone = '1', '2' } -PasswordNeverExpires $true
            $Fake.Requests.Count | Should -Be 1
            $Request = $Fake.Requests[0]
            $Request.Attribute.department | Should -Be 'Sales'
            $Request.Attribute.mail.Count | Should -Be 0
            $Request.Operation.mail | Should -Be 'Replace'
            $Request.Attribute.otherTelephone | Should -Be @('1', '2')
            $Request.Operation.otherTelephone | Should -Be 'Add'
            $Request.Attribute.userAccountControl | Should -Be '66048'
        }

        It 'Sends the bytes of a picture and of a security descriptor as one value each' {
            Set-ADUser -Identity amartin -Replace @{ thumbnailPhoto = [byte[]](1, 2, 3) }
            $Fake.Requests[0].Attribute.thumbnailPhoto.Count | Should -Be 1
            $Fake.Requests[0].Attribute.thumbnailPhoto[0] | Should -Be ([byte[]](1, 2, 3))
            Set-ADComputer -Identity PC1 -PrincipalsAllowedToDelegateToAccount amartin
            $Fake.Requests[1].Attribute['msDS-AllowedToActOnBehalfOfOtherIdentity'].Count | Should -Be 1
            (Get-ADComputer -Identity PC1 -Properties PrincipalsAllowedToDelegateToAccount).PrincipalsAllowedToDelegateToAccount | Should -Be "CN=Alice Martin,$Paris"
        }

        It 'Changes a password from the old one in one request, the old value removed and the new one added' {
            Set-ADAccountPassword -Identity amartin -OldPassword (ConvertTo-TestSecureString 'Old#1') -NewPassword $Password
            $Fake.Requests.Count | Should -Be 1
            $Fake.Requests[0].Operation.unicodePwd | Should -Be 'DeleteAdd'
            Set-ADAccountPassword -Identity 'PC1$' -Reset -NewPassword $Password
            $Fake.Requests[1].Operation.unicodePwd | Should -Be 'Replace'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'ChangePassword' -and -not $Details }
        }

        It 'Knows the containers made since the directory was read, and forgets the deleted ones' {
            $Ldap.FindContainer("OU=Sites,$Domain") | Should -BeNullOrEmpty -Because 'the directory was read before'
            New-ADOrganizationalUnit -Name Lyon -Path "OU=Sites,$Domain" -ProtectedFromAccidentalDeletion $false
            $Fake.Entries.Contains("OU=Lyon,OU=Sites,$Domain") | Should -BeTrue
            # Deleted, and made again, by another session.
            $Fake.Entries.Remove("OU=Lyon,OU=Sites,$Domain")
            { New-ADOrganizationalUnit -Name Lyon -Path "OU=Sites,$Domain" -ProtectedFromAccidentalDeletion $false } | Should -Not -Throw
            Move-ADObject -Identity (Get-ADUser -Identity amartin) -TargetPath "OU=Lyon,OU=Sites,$Domain"
            (Get-ADUser -Identity amartin).DistinguishedName | Should -Be "CN=Alice Martin,OU=Lyon,OU=Sites,$Domain"
        }

        It 'Reads the members of a group, the primary group included, at any depth, but the contacts' {
            (Get-ADGroupMember -Identity Staff).Name | Should -Be 'Alice Martin' -Because 'a contact is not an account'
            (Get-ADGroup -Identity Staff -Properties Members).Members.Count | Should -Be 2
            (Get-ADGroupMember -Identity Everybody -Recursive).Name | Sort-Object | Should -Be @('Alice Martin', 'PC1')
            (Get-ADGroupMember -Identity 'Domain Users').Name | Sort-Object | Should -Be @('Alice Martin', 'Bob Durand')
            (Get-ADPrincipalGroupMembership -Identity amartin).Name | Sort-Object | Should -Be @('Domain Users', 'Staff')
        }

        It 'Reads a group in a circle once' {
            $Fake.Entries["CN=Staff,$Paris"]['member'] = [object[]]@("CN=Alice Martin,$Paris", "CN=Everybody,$Paris")
            (Get-ADGroupMember -Identity Everybody -Recursive).Name | Sort-Object | Should -Be @('Alice Martin', 'PC1')
        }
    }

    Describe 'The domain, the forest and the domain controllers' {
        BeforeAll {
            Clear-PSGPOActiveDirectoryCache
            $Fake = New-TestLdapServer
            $Ldap = Get-TestLdapDirectory $Fake
            Mock Get-PSGPODirectory { $Ldap }
            Mock New-PSGPODirectoryConnection { New-TestLdapConnection $Fake }
            Mock Resolve-PSGPOHostAddress { if ($Family -ne 'InterNetworkV6') { '192.0.2.1' } }
        }
        AfterAll { Clear-PSGPOActiveDirectoryCache }

        It 'Gives the domain, its containers, its masters and its domain controllers' {
            $Found = Get-ADDomain
            $Found.DNSRoot | Should -Be 'corp.contoso.com'
            $Found.NetBIOSName | Should -Be 'CORP'
            $Found.DomainSID.Value | Should -Be 'S-1-5-21-1-2-3'
            $Found.DomainMode | Should -Be 'Windows2016Domain'
            $Found.UsersContainer | Should -Be "OU=New Users,$Domain"
            $Found.PDCEmulator | Should -Be 'dc1.corp.contoso.com'
            $Found.ReplicaDirectoryServers | Sort-Object | Should -Be @('dc1.corp.contoso.com', 'dc2.corp.contoso.com')
            "$Found" | Should -Be $Domain
            foreach ($Identity in 'corp.contoso.com', 'CORP', $Domain, 'S-1-5-21-1-2-3', $Found.ObjectGUID) { (Get-ADDomain -Identity $Identity).DNSRoot | Should -Be 'corp.contoso.com' }
            (Get-ADDomain -Current LoggedOnUser).DNSRoot | Should -Be 'corp.contoso.com'
            Get-ADDomain -Identity OTHER -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It 'Gives the forest' {
            $Found = Get-ADForest
            $Found.Name | Should -Be 'corp.contoso.com'
            $Found.ForestMode | Should -Be 'Windows2016Forest'
            $Found.Domains | Should -Be 'corp.contoso.com'
            $Found.GlobalCatalogs | Should -Be 'dc1.corp.contoso.com'
            $Found.Sites | Should -Be 'Paris'
            $Found.UPNSuffixes | Should -Be 'contoso.com'
            $Found.ApplicationPartitions | Should -Be "DC=DomainDnsZones,$Domain"
        }

        It 'Gives the root of the directory with the names of Microsoft, whatever the case of the server' {
            $Found = Get-ADRootDSE
            $Found.PSObject.Properties.Name | Should -Contain 'dnsHostName'
            @($Found.PSObject.Properties.Name) -ccontains 'dnsHostName' | Should -BeTrue
            $Found.defaultNamingContext | Should -Be $Domain
            $Found.domainFunctionality | Should -Be 'Windows2016Domain'
            $Found.domainControllerFunctionality | Should -Be 'Windows2025'
            $Found.namingContexts.Count | Should -Be 4
            $Found.isSynchronized | Should -BeTrue
        }

        It 'Gives the domain controllers: all, one, the one that is asked for' {
            (Get-ADDomainController -Filter *).Name | Sort-Object | Should -Be @('DC1', 'DC2')
            (Get-ADDomainController -Filter 'IsGlobalCatalog -eq $false').Name | Should -Be 'DC2'
            (Get-ADDomainController).Name | Should -Be 'DC1' -Because 'the one HGPM works with'
            foreach ($Identity in 'DC2', 'dc2.corp.contoso.com', "CN=DC2,OU=Sites,$Domain") { (Get-ADDomainController -Identity $Identity).Name | Should -Be 'DC2' }
            $Found = Get-ADDomainController -Discover -Service PrimaryDC, GlobalCatalog
            $Found.HostName | Should -Be 'dc1.corp.contoso.com'
            $Found.Site | Should -Be 'Paris'
            $Found.IPv4Address | Should -Be '192.0.2.1'
            $Found.OperationMasterRoles | Should -Contain 'PDCEmulator'
            (Get-ADDomainController -Discover -SiteName Nowhere -NextClosestSite).Name | Should -Be 'DC1'
            (Get-TestError { Get-ADDomainController -Discover -SiteName Nowhere }).FullyQualifiedErrorId | Should -BeLike '*ADIdentityNotFoundException*'
            (Get-TestError { Get-ADDomainController -Identity DC9 }).FullyQualifiedErrorId | Should -BeLike '*ADIdentityNotFoundException*'
        }
    }

    Describe 'What HGPM was given for these commands' {
        It 'Evaluates the bits of a number in a filter in memory, signed or not' {
            $Entry = [System.Collections.Generic.Dictionary[string, object[]]]::new([System.StringComparer]::OrdinalIgnoreCase)
            $Entry['groupType'] = [object[]]@('-2147483646')
            [GPOToolsLdapFilter]::Parse('(groupType:1.2.840.113556.1.4.803:=2147483648)').Test($Entry) | Should -BeTrue
            [GPOToolsLdapFilter]::Parse('(groupType:1.2.840.113556.1.4.803:=2147483650)').Test($Entry) | Should -BeTrue
            [GPOToolsLdapFilter]::Parse('(groupType:1.2.840.113556.1.4.803:=6)').Test($Entry) | Should -BeFalse
            [GPOToolsLdapFilter]::Parse('(groupType:1.2.840.113556.1.4.804:=6)').Test($Entry) | Should -BeTrue
            { [GPOToolsLdapFilter]::Parse('(memberOf:1.2.840.113556.1.4.1941:=CN=x)') } | Should -Throw '*is not evaluated in memory*'
        }

        It 'Adds a value to an attribute that has none, and removes one from it' {
            $Current = [System.Collections.Generic.Dictionary[string, object[]]]::new([System.StringComparer]::OrdinalIgnoreCase)
            @((Get-PSGPOAttributeChange -Current $Current -Add @{ otherTelephone = '1', '2' })['otherTelephone']) | Should -Be @('1', '2')
            @((Get-PSGPOAttributeChange -Current $Current -Remove @{ otherTelephone = '1' })['otherTelephone']).Count | Should -Be 0
        }

        It 'Takes a group name of 256 characters, and a user name of 20' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Long = 'g' * 64
            $Directory.NewObject("CN=Users,$Domain", [GPOToolsGroup]@{ Name = $Long; ObjectClass = 'group'; SamAccountName = ('g' * 256) }, $null, $false).Name | Should -Be $Long
            { $Directory.NewObject("CN=Users,$Domain", [GPOToolsGroup]@{ Name = 'x'; ObjectClass = 'group'; SamAccountName = ('g' * 257) }, $null, $false) } | Should -Throw
            { $Directory.NewObject("CN=Users,$Domain", [GPOToolsUser]@{ Name = 'y'; ObjectClass = 'user'; SamAccountName = ('u' * 21) }, $null, $false) } | Should -Throw
        }
    }
}
