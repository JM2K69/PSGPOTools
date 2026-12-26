#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# HGPM has the commands of the GroupPolicy module of Microsoft: its 26 commands and its 2 aliases, with
# the parameters of its documentation. What a script written for Microsoft's module would miss is in
# $Gaps: a gap that is not written there fails, and one that is closed too.
BeforeDiscovery {
    # A parameter: Name/Alias:Binding, the binding being its position, then M (mandatory), P (value of
    # the pipeline) and N (property of the objects of the pipeline).
    $Microsoft = [ordered]@{
        'Backup-GPO' = 'All Comment Confirm Domain/DomainName:N Guid/Id:MN Name/DisplayName:0MP Path/BackupLocation:M Server/DC WhatIf'
        'Copy-GPO' = 'Confirm CopyAcl MigrationTable SourceDomain/DomainName SourceDomainController SourceGuid/Id:MN SourceName/DisplayName:0MP TargetDomain ' +
            'TargetDomainController TargetName:M WhatIf'
        'Get-GPInheritance' = 'Domain/DomainName:N Server/DC Target/Path:0MPN'
        'Get-GPO' = 'All Domain/DomainName:1N Guid/Id:0MN Name/DisplayName:0MP Server/DC:2'
        'Get-GPOReport' = 'All:5M Domain/DomainName:3N Guid/Id:0MN Name/DisplayName:0MP Path:2 ReportType:1M Server/DC:4'
        'Get-GPPermission' = 'All DomainName/Domain:N Guid/ID:MN Name/DisplayName:0MP Server/DC TargetName TargetType'
        'Get-GPPrefRegistryValue' = 'Context:M Domain/DomainName:N Guid/Id:MN Key/FullKeyPath:M Name/DisplayName:0MP Order:N Server/DC ValueName'
        'Get-GPRegistryValue' = 'Domain/DomainName:N Guid/Id:MN Key/FullKeyPath:M Name/DisplayName:0MP Server/DC ValueName'
        'Get-GPResultantSetOfPolicy' = 'Computer Path/FilePath:M ReportType:M User'
        'Get-GPStarterGPO' = 'All Domain/DomainName Guid/Id:MN Name/DisplayName:0MP Server/DC'
        'Import-GPO' = 'BackupGpoName/DisplayName:MPN BackupId/Id:MN Confirm CreateIfNeeded Domain/DomainName:N MigrationTable Path/BackupLocation/BackupDirectory:MN Server/DC ' +
            'TargetGuid TargetName WhatIf'
        'Invoke-GPUpdate' = 'AsJob Boot Computer/DNSHostName:0P Force LogOff RandomDelayInMinutes/RandomnessInMinutes:1 Sync Target'
        'New-GPLink' = 'Confirm Domain/DomainName Enforced Guid/ID:MN LinkEnabled Name/DisplayName:0MP Order Server/DC Target:M WhatIf'
        'New-GPO' = 'Comment Confirm Domain/DomainName:N Name/DisplayName:0M Server/DC StarterGpoGuid/Id:MN StarterGpoName:M WhatIf'
        'New-GPStarterGPO' = 'Comment Confirm Domain/DomainName Name/DisplayName:0M Server/DC WhatIf'
        'Remove-GPLink' = 'Confirm Domain/DomainName Guid/ID/GPOID:MN Name/DisplayName:0MP Server/DC Target:MN WhatIf'
        'Remove-GPO' = 'Confirm Domain/DomainName:N Guid/ID/GPOID:MN KeepLinks Name/DisplayName:0MPN Server/DC WhatIf'
        'Remove-GPPrefRegistryValue' = 'Confirm Context:M Domain/DomainName:N Guid/Id:MN Key/FullKeyPath:MN Name/DisplayName:0MP Order:N Server/DC:6 ValueName:N WhatIf'
        'Remove-GPRegistryValue' = 'Confirm Domain/DomainName:3N Guid/Id:0MN Key/FullKeyPath:1MN Name/DisplayName:0MP Server/DC:4 ValueName:2N WhatIf'
        'Rename-GPO' = 'Confirm Domain/DomainName:N Guid/Id:MN Name/DisplayName:0MP Server/DC TargetName:M WhatIf'
        'Restore-GPO' = 'All:M BackupId/Id:MN Confirm Domain/DomainName:N Guid:M Name/DisplayName:0M Path/BackupLocation/BackupDirectory:MN Server/DC WhatIf'
        'Set-GPInheritance' = 'Confirm Domain/DomainName:N IsBlocked:M Server/DC Target/Path:0MPN WhatIf'
        'Set-GPLink' = 'Confirm Domain/DomainName Enforced Guid/ID/GPOID:MN LinkEnabled Name/DisplayName:0MP Order Server/DC Target:MN WhatIf'
        'Set-GPPermission' = 'All:M Confirm DomainName/Domain Guid/ID:MN Name/DisplayName:0MPN PermissionLevel:M Replace Server/DC TargetName:M TargetType:M WhatIf'
        'Set-GPPrefRegistryValue' = 'Action:MN Confirm Context:M Disable Domain/DomainName:N Guid/Id:MN Key/FullKeyPath:MN Name/DisplayName:0MP Order:N Server/DC Type:N Value:N ValueName:N ' +
            'WhatIf'
        'Set-GPRegistryValue' = 'Additive Confirm Disable Domain/DomainName:N Guid/Id:MN Key/FullKeyPath:MN Name/DisplayName:0MP Server/DC Type:N Value:N ValueName:N ValuePrefix WhatIf'
    }
    $Cases = @(foreach ($Name in $Microsoft.Keys) { @{ Command = $Name; Documented = @($Microsoft[$Name] -split ' ') } })
}

BeforeAll {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
    $Gaps = @{}
    $Common = [System.Management.Automation.Cmdlet]::CommonParameters
    # What a command of HGPM does not take of the parameters of Microsoft. More is no gap: a parameter
    # that is not mandatory (-Name cannot be, next to a mandatory -Guid, with names in the pipeline), or
    # a property of the pipeline Microsoft does not read.
    function Get-Gap {
        param([System.Management.Automation.CommandInfo]$Command, [string[]]$Documented)
        foreach ($Text in $Documented) {
            $Names, $Binding = $Text -split ':'
            $Name, $Aliases = $Names -split '/'
            $Parameter = $Command.Parameters[$Name]
            if (-not $Parameter) { "-$Name missing"; continue }
            foreach ($Alias in $Aliases) { if ($Parameter.Aliases -notcontains $Alias) { "-$Name without the alias $Alias" } }
            $Sets = @($Parameter.ParameterSets.Values)
            $Position = @($Sets.Position | Where-Object { $_ -ge 0 } | Select-Object -Unique) -join ','
            if ($Position -ne ("$Binding" -replace '\D')) { "-$Name at the position '$Position'" }
            if ($Sets.IsMandatory -contains $true -and "$Binding" -cnotmatch 'M') { "-$Name mandatory" }
            if ($Sets.ValueFromPipeline -notcontains $true -and "$Binding" -cmatch 'P') { "-$Name not from the pipeline" }
            if ($Sets.ValueFromPipelineByPropertyName -notcontains $true -and "$Binding" -cmatch 'N') { "-$Name not from a property of the pipeline" }
        }
    }
}

Describe 'The GroupPolicy module of Microsoft' {
    It 'Has 26 commands in the table' -ForEach @(@{ Count = $Microsoft.Count }) {
        $Count | Should -Be 26
    }

    It 'Has <Command> with the parameters of Microsoft' -ForEach $Cases {
        $Found = Get-Command -Name "HGPM\$Command" -CommandType Function -ErrorAction SilentlyContinue
        $Found | Should -Not -BeNullOrEmpty
        @(Get-Gap -Command $Found -Documented $Documented | Sort-Object) -join '; ' | Should -Be (@($Gaps[$Command] | Sort-Object) -join '; ')
    }

    It 'Has the alias <Alias> of <Command>' -ForEach @(
        @{ Alias = 'Get-GPPermissions'; Command = 'Get-GPPermission' }
        @{ Alias = 'Set-GPPermissions'; Command = 'Set-GPPermission' }
    ) {
        (Get-Module HGPM).ExportedAliases[$Alias].Definition | Should -Be $Command
    }

    It 'Has the values of Microsoft for -<Parameter> of <Command>' -ForEach @(
        @{ Command = 'New-GPLink'; Parameter = 'LinkEnabled'; Values = 'Unspecified', 'No', 'Yes' }
        @{ Command = 'Set-GPLink'; Parameter = 'Enforced'; Values = 'Unspecified', 'No', 'Yes' }
        @{ Command = 'Set-GPInheritance'; Parameter = 'IsBlocked'; Values = 'No', 'Yes' }
        @{ Command = 'Set-GPPermission'; Parameter = 'PermissionLevel'; Values = 'None', 'GpoApply', 'GpoRead', 'GpoEdit', 'GpoEditDeleteModifySecurity' }
        @{ Command = 'Set-GPPermission'; Parameter = 'TargetType'; Values = 'Computer', 'User', 'Group' }
        @{ Command = 'Set-GPPrefRegistryValue'; Parameter = 'Context'; Values = 'User', 'Computer' }
        @{ Command = 'Set-GPPrefRegistryValue'; Parameter = 'Action'; Values = 'Create', 'Replace', 'Update', 'Delete' }
        @{ Command = 'Get-GPResultantSetOfPolicy'; Parameter = 'ReportType'; Values = 'Xml', 'Html' }
        @{ Command = 'Invoke-GPUpdate'; Parameter = 'Target'; Values = 'User', 'Computer' }
    ) {
        $Found = (Get-Command -Name "HGPM\$Command").Parameters[$Parameter]
        $Own = if ($Found.ParameterType.IsEnum) { [enum]::GetNames($Found.ParameterType) } else { @($Found.Attributes | Where-Object { $_ -is [ValidateSet] }).ValidValues }
        @($Own | Sort-Object) | Should -Be @($Values | Sort-Object)
    }

    It 'Has the help of <Command>: a synopsis, two examples, each parameter, its page' -ForEach $Cases {
        $Help = Get-Help "HGPM\$Command" -Full
        "$($Help.Synopsis)".Trim() | Should -Not -BeLike "$Command*" -Because 'a command without help shows its syntax as synopsis'
        @($Help.examples.example).Count | Should -BeGreaterThan 1
        foreach ($Name in (Get-Command "HGPM\$Command").Parameters.Keys) {
            if ($Name -in $Common -or $Name -in 'WhatIf', 'Confirm') { continue }
            $Text = @($Help.parameters.parameter | Where-Object name -EQ $Name)[0]
            "$($Text.description.Text)".Trim() | Should -Not -BeNullOrEmpty -Because "-$Name has its description"
        }
        $Links = @($Help.relatedLinks.navigationLink)
        $Links[0].uri | Should -Be "https://jm2k69.github.io/PSGPOTools/en/reference/commands/$($Command.ToLowerInvariant())/"
        Get-Command -Name "HGPM\$($Links[1].linkText)" -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
    }
}

Describe 'The temporary files of HGPM' {
    # What a command reads of SYSVOL and of the central store goes through files of its own: written even
    # under -WhatIf, and never asked for when the script sets $ConfirmPreference to Low.
    It 'Are not asked for in <_>' -ForEach 'PSGPOSysvol.ps1', 'PSGPOAdmxStoreCopy.ps1' {
        $File = Join-Path $PSScriptRoot '..' '..' 'Code' 'Functions' 'Private' $_
        $Lines = @(Get-Content -LiteralPath $File | Where-Object { $_ -match '-WhatIf:\$false' })
        $Lines | Should -Not -BeNullOrEmpty
        $Lines | Where-Object { $_ -notmatch '-Confirm:\$false' } | Should -BeNullOrEmpty
    }
}
