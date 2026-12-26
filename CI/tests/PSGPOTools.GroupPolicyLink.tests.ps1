#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The commands named as those of the GroupPolicy module of Microsoft, for the links of the GPOs, the
# inheritance and the permissions: New-GPLink, Set-GPLink, Remove-GPLink, Get-GPInheritance,
# Set-GPInheritance, Get-GPPermission and Set-GPPermission (Code/HGPM). On the sample directory changed
# in memory; what goes to the domain, and the accounts it finds, on LDAP entries without a domain controller.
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
        # The links of an organizational unit of the sample, as the directory has them.
        function Get-LinkText {
            param([string]$Target)
            @($script:TestDirectory.FindSom($Target).Links | Sort-Object Order | ForEach-Object { "$($_.Order) $($_.Gpo.DisplayName)$(if (-not $_.Enabled) { ' off' })$(if ($_.Enforced) { ' enforced' })" })
        }
        # The permission an account has of its own on a GPO: the level, + when it applies it.
        function Get-PermissionText {
            param([string]$Sid)
            $Row = @(Get-PSGPOPermissionFromDescriptor -Descriptor $script:TestDirectory.LoadGpoDescriptor($script:TestDirectory.FindGpo($Kiosks)) | Where-Object { $_.Sid -eq $Sid -and -not $_.Inherited })[0]
            if ($Row) { "$($Row.Permission)$(if ($Row.Applies) { '+' })" } else { '' }
        }
        $Kiosks = 'C - Kiosks - Assigned Access'
        $KiosksId = [guid]'8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E35'
        $DomainDN = 'DC=corp,DC=contoso,DC=com'
        $Servers = "OU=Servers,$DomainDN"
        $Baseline = 'C - Servers - Security Baseline'
        $Updates = 'C - Servers - Windows Update'
    }

    Describe 'The links and the permissions, on a directory in memory' {
        BeforeEach {
            $script:TestDirectory = Import-PSGPODirectory -Path $SamplePath
            $script:TestDirectory.IsReadOnly = $false
            $Directory = $script:TestDirectory
            Mock Get-PSGPOGpoDirectory { $script:TestDirectory }
        }

        Describe 'New-GPLink' {
            It 'Links a GPO, enabled and not enforced, with the last link order, and gives the link' {
                $Link = New-GPLink -Name $Kiosks -Target $Servers
                $Link.GpoId | Should -Be $KiosksId
                $Link.DisplayName | Should -Be $Kiosks
                $Link.Enabled | Should -BeTrue
                $Link.Enforced | Should -BeFalse
                $Link.Target | Should -Be $Servers
                $Link.Order | Should -Be 3
                $Link.GpoDomainName | Should -Be 'corp.contoso.com'
                $Link.PSObject.TypeNames | Should -Contain 'Microsoft.GroupPolicy.GpoLink'
                "$Link" | Should -Be $Kiosks
                Get-LinkText $Servers | Should -Be @("1 $Baseline", "2 $Updates", "3 $Kiosks")
            }

            It 'Takes the GPO of the pipeline, its options and its link order' {
                $Link = Get-GPO -Name $Kiosks | New-GPLink -Target $Servers -LinkEnabled No -Enforced Yes -Order 1
                $Link.Order | Should -Be 1
                Get-LinkText $Servers | Should -Be @("1 $Kiosks off enforced", "2 $Baseline", "3 $Updates")
            }

            It 'Takes the GUID of the GPO, and $true as Yes' {
                (New-GPLink -Guid $KiosksId -Target $Servers -Enforced $true -LinkEnabled $false).Enforced | Should -BeTrue
                Get-LinkText $Servers | Should -Contain "3 $Kiosks off enforced"
            }

            It 'Takes the order after the last link as the last one' {
                (New-GPLink -Name $Kiosks -Target $Servers -Order 3).Order | Should -Be 3
            }

            It 'Finds the target written as <Written>' -ForEach @(
                @{ Written = 'ou=servers, dc=CORP, dc=contoso, dc=com' }
                @{ Written = 'LDAP://OU=Servers,DC=corp,DC=contoso,DC=com' }
                @{ Written = 'LDAP://dc1.corp.contoso.com/OU=Servers,DC=corp,DC=contoso,DC=com' }
                @{ Written = ' OU = Servers,DC=corp,DC=contoso,DC=com ' }
            ) {
                (New-GPLink -Name $Kiosks -Target $Written).Target | Should -Be $Servers
            }

            It 'Finds an organizational unit with a comma in its name, escaped in both ways' {
                $null = $Directory.AddOrganizationalUnit($Directory.Domain, 'Sales, Paris')
                (New-GPLink -Name $Kiosks -Target "OU=Sales\, Paris,$DomainDN").Target | Should -Be "OU=Sales\, Paris,$DomainDN"
                (Get-GPInheritance -Target "OU=Sales\2C Paris,$DomainDN").Name | Should -Be 'Sales, Paris'
            }

            It 'Refuses a GPO already linked there, and does not change its link' {
                $Problem = Get-CommandError { New-GPLink -Name $Baseline -Target $Servers -LinkEnabled No }
                $Problem.Count | Should -Be 1
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoLinkAlreadyExists*'
                $Problem[0].CategoryInfo.Category | Should -Be 'ResourceExists'
                Get-LinkText $Servers | Should -Be @("1 $Baseline", "2 $Updates")
            }

            It 'Lets a script link a GPO or change its link, with -ErrorAction Stop' {
                # What the installation scripts do: New-GPLink, else Set-GPLink.
                $Link = try { New-GPLink -Name $Baseline -Target $Servers -LinkEnabled No -ErrorAction Stop } catch { Set-GPLink -Name $Baseline -Target $Servers -LinkEnabled No }
                $Link.Enabled | Should -BeFalse
            }

            It 'Refuses the link order <_>, and links nothing' -ForEach 0, -1, 4 {
                $Order = $_
                (Get-CommandError { New-GPLink -Name $Kiosks -Target $Servers -Order $Order })[0].FullyQualifiedErrorId | Should -BeLike 'GpoLinkOrderOutOfRange*'
                Get-LinkText $Servers | Should -HaveCount 2
            }

            It 'Says why a target is not found: <Target>' -ForEach @(
                @{ Target = 'OU=Nope,DC=corp,DC=contoso,DC=com'; Why = 'no such domain or organizational unit' }
                @{ Target = 'OU=Servers,DC=other,DC=com'; Why = 'another domain' }
                @{ Target = 'Servers'; Why = 'distinguished name' }
            ) {
                $Problem = Get-CommandError { New-GPLink -Name $Kiosks -Target $Target }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoTargetNotFound*'
                $Problem[0].CategoryInfo.Category | Should -Be 'ObjectNotFound'
                $Problem[0].Exception.Message | Should -BeLike "*$Why*"
            }

            It 'Refuses a site clearly: HGPM reads their links only' {
                $null = $Directory.AddSite('Lyon', "CN=Lyon,CN=Sites,CN=Configuration,$DomainDN")
                $Problem = Get-CommandError { New-GPLink -Name $Kiosks -Target 'Lyon' }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoSiteTargetNotSupported*'
                $Problem[0].Exception.Message | Should -BeLike '*GPMC*'
            }

            It 'Goes on after a GPO that does not exist' {
                $Links = 'Not there', $Kiosks | New-GPLink -Target $Servers -ErrorAction SilentlyContinue
                $Links.DisplayName | Should -Be $Kiosks
            }

            It 'Changes nothing with -WhatIf' {
                New-GPLink -Name $Kiosks -Target $Servers -WhatIf | Should -BeNullOrEmpty
                Get-LinkText $Servers | Should -HaveCount 2
            }

            It 'Gives the error of a directory that refuses, and keeps no link' {
                $Directory.FindSom($Servers).CanLink = $false
                $Problem = Get-CommandError { New-GPLink -Name $Kiosks -Target $Servers }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'NewGpoLinkFailed*'
                Get-LinkText $Servers | Should -HaveCount 2
            }
        }

        Describe 'Set-GPLink' {
            It 'Changes what is given only' {
                $Link = Set-GPLink -Name $Updates -Target $Servers -Enforced Yes
                $Link.Enforced | Should -BeTrue
                $Link.Enabled | Should -BeTrue
                Get-LinkText $Servers | Should -Be @("1 $Baseline", "2 $Updates enforced")
                $null = Set-GPLink -Name $Updates -Target $Servers -LinkEnabled No -Enforced Unspecified
                Get-LinkText $Servers | Should -Be @("1 $Baseline", "2 $Updates off enforced")
            }

            It 'Moves a link, the last order plus one being the last one' {
                (Set-GPLink -Name $Updates -Target $Servers -Order 1).Order | Should -Be 1
                Get-LinkText $Servers | Should -Be @("1 $Updates", "2 $Baseline")
                (Set-GPLink -Name $Updates -Target $Servers -Order 3).Order | Should -Be 2
                (Get-CommandError { Set-GPLink -Name $Updates -Target $Servers -Order 4 })[0].FullyQualifiedErrorId | Should -BeLike 'GpoLinkOrderOutOfRange*'
            }

            It 'Takes the links of Get-GPInheritance through the pipeline' {
                $Links = @((Get-GPInheritance -Target $Servers).GpoLinks | Set-GPLink -LinkEnabled No)
                $Links.Count | Should -Be 2
                Get-LinkText $Servers | Should -Be @("1 $Baseline off", "2 $Updates off")
            }

            It 'Gives the link back when there is nothing to change, and asks nothing' {
                (Set-GPLink -Name $Updates -Target $Servers -LinkEnabled Yes -WhatIf).DisplayName | Should -Be $Updates
            }

            It 'Says that a GPO is not linked there' {
                $Problem = Get-CommandError { Set-GPLink -Name $Kiosks -Target $Servers -Enforced Yes }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoLinkNotFound*'
                $Problem[0].CategoryInfo.Category | Should -Be 'ObjectNotFound'
            }

            It 'Changes nothing with -WhatIf' {
                Set-GPLink -Name $Updates -Target $Servers -Enforced Yes -Order 1 -WhatIf | Should -BeNullOrEmpty
                Get-LinkText $Servers | Should -Be @("1 $Baseline", "2 $Updates")
            }
        }

        Describe 'Remove-GPLink' {
            It 'Deletes the link, keeps the GPO and gives it back' {
                $Gpo = Remove-GPLink -Name $Baseline -Target $Servers -Confirm:$false
                $Gpo | Should -BeOfType 'PSGPOGpo'
                $Gpo.DisplayName | Should -Be $Baseline
                Get-LinkText $Servers | Should -Be @("1 $Updates")
            }

            It 'Deletes the links given by the pipeline' {
                $null = (Get-GPInheritance -Target $Servers).GpoLinks | Remove-GPLink -Confirm:$false
                Get-LinkText $Servers | Should -BeNullOrEmpty
            }

            It 'Says that a GPO is not linked there, and changes nothing with -WhatIf' {
                (Get-CommandError { Remove-GPLink -Name $Kiosks -Target $Servers -Confirm:$false })[0].FullyQualifiedErrorId | Should -BeLike 'GpoLinkNotFound*'
                Remove-GPLink -Name $Baseline -Target $Servers -WhatIf | Should -BeNullOrEmpty
                Get-LinkText $Servers | Should -HaveCount 2
            }
        }

        Describe 'Get-GPInheritance and Set-GPInheritance' {
            It 'Gives the links of an organizational unit, and all those that apply there by precedence' {
                $Som = Get-GPInheritance -Target $Servers
                $Som.Name | Should -Be 'Servers'
                $Som.ContainerType | Should -Be 'OU'
                $Som.Path | Should -Be $Servers
                $Som.GpoInheritanceBlocked | Should -BeFalse
                @($Som.GpoLinks | ForEach-Object { "$_" }) | Should -Be @($Baseline, $Updates)
                # The enforced links first, then from the organizational unit up to the domain.
                @($Som.InheritedGpoLinks | ForEach-Object { "$_" }) | Should -Be @(
                    'C - All - LAPS', $Baseline, $Updates, 'Default Domain Policy', 'C - All - Defender Antivirus', 'C - All - Windows Firewall')
                # Order is the one of each link where it is, as Microsoft's module gives it.
                $There = @((Get-GPInheritance -Target $DomainDN).GpoLinks) + @($Som.GpoLinks)
                foreach ($Link in $Som.InheritedGpoLinks) { $Link.Order | Should -Be @($There | Where-Object { $_.GpoId -eq $Link.GpoId -and $_.Target -eq $Link.Target })[0].Order }
                @($Som.InheritedGpoLinks.Order | Where-Object { $_ -eq 1 }).Count | Should -Be 2 -Because 'the domain and the unit have one each'
                $Som.InheritedGpoLinks[0].Target | Should -Be $DomainDN
                $Som.PSObject.TypeNames | Should -Contain 'Microsoft.GroupPolicy.Som'
            }

            It 'Leaves the disabled links out of the inherited ones, not out of its links' {
                $null = Set-GPLink -Name $Baseline -Target $Servers -LinkEnabled No
                $Som = Get-GPInheritance -Target $Servers
                @($Som.GpoLinks).Count | Should -Be 2
                @($Som.InheritedGpoLinks.DisplayName) | Should -Not -Contain $Baseline
            }

            It 'Keeps the enforced links only from above a unit that blocks the inheritance' {
                @((Get-GPInheritance -Target "OU=Tier 0,$DomainDN").InheritedGpoLinks.DisplayName) | Should -Be @('C - All - LAPS', 'C - Tier 0 - Restrict Logon')
            }

            It 'Gives the domain, an organizational unit without links, and a site' {
                (Get-GPInheritance -Target $DomainDN).ContainerType | Should -Be 'Domain'
                @((Get-GPInheritance -Target "OU=Application Servers,$Servers").GpoLinks).Count | Should -Be 0
                $null = $Directory.AddSite('Lyon', "CN=Lyon,CN=Sites,CN=Configuration,$DomainDN")
                (Get-GPInheritance -Target 'Lyon').ContainerType | Should -Be 'Site'
            }

            It 'Shows a link whose GPO is deleted by its GUID' {
                $Som = $Directory.FindSom($Servers)
                $Directory.SetLinks($Som, "[LDAP://CN={0BADF00D-0000-4000-8000-000000000000},CN=Policies,CN=System,$DomainDN;0]")
                $Link = (Get-GPInheritance -Target $Servers).GpoLinks[0]
                $Link.GpoId | Should -Be ([guid]'0BADF00D-0000-4000-8000-000000000000')
                "$Link" | Should -Be '{0badf00d-0000-4000-8000-000000000000}'
            }

            It 'Takes targets and units of the pipeline' {
                @($Servers, "OU=Tier 0,$DomainDN" | Get-GPInheritance).Name | Should -Be @('Servers', 'Tier 0')
                # What Get-ADOrganizationalUnit gives.
                ([pscustomobject]@{ DistinguishedName = $Servers; Name = 'x' } | Get-GPInheritance).Name | Should -Be 'Servers'
            }

            It 'Blocks the inheritance, and no longer' {
                $Som = Set-GPInheritance -Target $Servers -IsBlocked Yes
                $Som.GpoInheritanceBlocked | Should -BeTrue
                @($Som.InheritedGpoLinks).Count | Should -Be 3
                $Directory.FindSom($Servers).BlockInheritance | Should -BeTrue
                ($Som | Set-GPInheritance -IsBlocked No).GpoInheritanceBlocked | Should -BeFalse
                (Set-GPInheritance -Target $Servers -IsBlocked $true).GpoInheritanceBlocked | Should -BeTrue
            }

            It 'Blocks nothing with -WhatIf, nor on a target that does not exist' {
                Set-GPInheritance -Target $Servers -IsBlocked Yes -WhatIf | Should -BeNullOrEmpty
                $Directory.FindSom($Servers).BlockInheritance | Should -BeFalse
                (Get-CommandError { Set-GPInheritance -Target "OU=Nope,$DomainDN" -IsBlocked Yes })[0].FullyQualifiedErrorId | Should -BeLike 'GpoTargetNotFound*'
            }

            It 'Changes the domain when a script sets a property of the objects' {
                $Som = Get-GPInheritance -Target $Servers
                $Som.GpoLinks[1].Enabled = $false
                $Som.GpoLinks[1].Enforced = $true
                Get-LinkText $Servers | Should -Be @("1 $Baseline", "2 $Updates off enforced")
                $Som.GpoLinks[1].Enabled | Should -BeFalse
                $Som.GpoInheritanceBlocked = $true
                $Directory.FindSom($Servers).BlockInheritance | Should -BeTrue
                $Som.GpoLinks[0].Delete()
                Get-LinkText $Servers | Should -Be @("1 $Updates off enforced")
                { $Som.GpoLinks[0].Enabled = $false } | Should -Throw '*not linked*anymore*'
            }
        }

        Describe 'Get-GPPermission' {
            It 'Gives all the permissions of a GPO, also under its name of before' {
                $All = @(Get-GPPermission -Name $Kiosks -All)
                @($All | ForEach-Object { "$($_.Trustee.Name)=$($_.Permission)" } | Sort-Object) | Should -Be @(
                    'Authenticated Users=GpoApply', 'Domain Admins=GpoEditDeleteModifySecurity', 'Enterprise Admins=GpoEditDeleteModifySecurity',
                    'ENTERPRISE DOMAIN CONTROLLERS=GpoRead', 'SYSTEM=GpoEditDeleteModifySecurity')
                $One = $All | Where-Object { $_.Trustee.Name -eq 'Authenticated Users' }
                $One.Trustee.Sid | Should -Be 'S-1-5-11'
                $One.Trustee.Sid.Value | Should -Be 'S-1-5-11'
                $One.Trustee.Domain | Should -Be 'NT AUTHORITY'
                $One.TrusteeType | Should -Be 'WellKnownGroup'
                $One.Inherited | Should -BeFalse
                $One.Denied | Should -BeFalse
                @(Get-GPPermissions -Guid $KiosksId -All).Count | Should -Be $All.Count
            }

            It 'Gives the permission of the account <Account>' -ForEach @(
                @{ Account = 'Authenticated Users'; Level = 'GpoApply' }
                @{ Account = 'NT AUTHORITY\Authenticated Users'; Level = 'GpoApply' }
                @{ Account = 'S-1-5-11'; Level = 'GpoApply' }
                @{ Account = 'Domain Admins'; Level = 'GpoEditDeleteModifySecurity' }
                @{ Account = 'corp\domain admins'; Level = 'GpoEditDeleteModifySecurity' }
                @{ Account = 'corp.contoso.com\Domain Admins'; Level = 'GpoEditDeleteModifySecurity' }
            ) {
                $Permission = Get-GPO -Name $Kiosks | Get-GPPermission -TargetName $Account -TargetType Group
                @($Permission).Count | Should -Be 1
                $Permission.Permission | Should -Be $Level
            }

            It 'Says that an account has no permission: an error a script can leave out' {
                $Problem = Get-CommandError { Get-GPPermission -Name $Kiosks -TargetName 'Nobody' -TargetType Group }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoPermissionNotFound*'
                $Problem[0].CategoryInfo.Category | Should -Be 'ObjectNotFound'
                Get-GPPermission -Name $Kiosks -TargetName 'Nobody' -TargetType Group -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            }

            It 'Never looks for an account of another domain by its bare name' {
                $Problem = Get-CommandError { Get-GPPermission -Name $Kiosks -TargetName 'OTHER\Domain Admins' -TargetType Group }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GpoTrusteeNotFound*'
                $Problem[0].Exception.Message | Should -BeLike '*SID*'
            }

            It 'Asks for the account or -All' {
                (Get-CommandError { Get-GPPermission -Name $Kiosks })[0].FullyQualifiedErrorId | Should -BeLike 'GpoTrusteeRequired*'
            }
        }

        Describe 'Set-GPPermission' {
            It 'Gives <Level> to a group, and gives the GPO back' -ForEach @(
                @{ Level = 'GpoRead'; Text = 'GpoRead' }, @{ Level = 'GpoApply'; Text = 'GpoApply+' }, @{ Level = 'GpoEdit'; Text = 'GpoEdit' }
                @{ Level = 'GpoEditDeleteModifySecurity'; Text = 'GpoEditDeleteModifySecurity' }
            ) {
                $Gpo = Set-GPPermission -Name $Kiosks -TargetName 'CORP\GPO Editors' -TargetType Group -PermissionLevel $Level
                $Gpo.DisplayName | Should -Be $Kiosks
                Get-PermissionText 'GPO Editors' | Should -Be $Text
            }

            It 'Raises a level without -Replace, and never lowers it' {
                $null = Set-GPPermission -Name $Kiosks -TargetName 'GPO Editors' -TargetType Group -PermissionLevel GpoEdit
                $null = Set-GPPermission -Name $Kiosks -TargetName 'GPO Editors' -TargetType Group -PermissionLevel GpoRead
                Get-PermissionText 'GPO Editors' | Should -Be 'GpoEdit'
                $null = Set-GPPermission -Name $Kiosks -TargetName 'GPO Editors' -TargetType Group -PermissionLevel GpoEditDeleteModifySecurity
                Get-PermissionText 'GPO Editors' | Should -Be 'GpoEditDeleteModifySecurity'
                $null = Set-GPPermission -Name $Kiosks -TargetName 'GPO Editors' -TargetType Group -PermissionLevel GpoRead -Replace
                Get-PermissionText 'GPO Editors' | Should -Be 'GpoRead'
            }

            It 'Takes the security filtering away from everyone, who still reads the GPO' {
                # What the installation scripts write on each GPO.
                $null = Get-GPO -Name $Kiosks | Set-GPPermission -TargetName 'Authenticated Users' -TargetType Group -PermissionLevel GpoRead -Replace -WarningVariable Said -WarningAction SilentlyContinue
                Get-PermissionText 'S-1-5-11' | Should -Be 'GpoRead'
                $Said | Should -BeNullOrEmpty
            }

            It 'Keeps the application of the GPO when the right to edit is added, and stops it with -Replace' {
                $null = Set-GPPermission -Name $Kiosks -TargetName 'Pilots' -TargetType Group -PermissionLevel GpoApply
                $null = Set-GPPermission -Name $Kiosks -TargetName 'Pilots' -TargetType Group -PermissionLevel GpoEdit
                Get-PermissionText 'Pilots' | Should -Be 'GpoEdit+'
                $null = Set-GPPermission -Name $Kiosks -TargetName 'Pilots' -TargetType Group -PermissionLevel GpoEdit -Replace
                Get-PermissionText 'Pilots' | Should -Be 'GpoEdit'
            }

            It 'Removes an account with None, and warns when the computers can no longer read the GPO' {
                $null = Set-GPPermission -Name $Kiosks -TargetName 'Authenticated Users' -TargetType Group -PermissionLevel None -WarningVariable Said -WarningAction SilentlyContinue
                Get-PermissionText 'S-1-5-11' | Should -Be ''
                "$Said" | Should -BeLike '*MS16-072*'
                (Set-GPPermission -Name $Kiosks -TargetName 'Nobody' -TargetType Group -PermissionLevel None).DisplayName | Should -Be $Kiosks
            }

            It 'Leaves denied rights as they are without -Replace, and says so' {
                Mock Get-PSGPOPermissionFromDescriptor { [pscustomobject]@{ Sid = 'Odd'; Permission = 'GpoCustom'; Mask = 1; Inherited = $false; Applies = $false; Denied = $true } }
                Mock Set-PSGPOGpoTrusteePermission { }
                $null = Set-GPPermission -Name $Kiosks -TargetName 'Odd' -TargetType Group -PermissionLevel GpoRead -WarningVariable Said -WarningAction SilentlyContinue
                "$Said" | Should -BeLike '*denied right*-Replace*'
                Should -Invoke Set-PSGPOGpoTrusteePermission -Times 0
                $null = Set-GPPermission -Name $Kiosks -TargetName 'Odd' -TargetType Group -PermissionLevel GpoRead -Replace
                Should -Invoke Set-PSGPOGpoTrusteePermission -Times 1 -Exactly
            }

            It 'Changes all the GPOs with -All, whatever one of them refuses' {
                $Directory.FindGpo($Kiosks).CanEdit = $false
                $Problem = Get-CommandError { $script:TestGiven = @(Set-GPPermission -All -TargetName 'Auditors' -TargetType Group -PermissionLevel GpoRead) }
                $Problem.Count | Should -Be 1
                $Problem[0].TargetObject | Should -Be $Kiosks
                $script:TestGiven.Count | Should -Be ($Directory.Gpos.Count - 1)
                Get-PermissionText 'Auditors' | Should -Be ''
            }

            It 'Changes nothing with -WhatIf, nor for an account of another domain' {
                Set-GPPermissions -Name $Kiosks -TargetName 'Pilots' -TargetType Group -PermissionLevel GpoRead -WhatIf | Should -BeNullOrEmpty
                Get-PermissionText 'Pilots' | Should -Be ''
                (Get-CommandError { Set-GPPermission -Name $Kiosks -TargetName 'OTHER\Pilots' -TargetType Group -PermissionLevel GpoRead })[0].FullyQualifiedErrorId | Should -BeLike 'GpoTrusteeNotFound*'
                { Set-GPPermission -Name $Kiosks -TargetName 'Pilots' -TargetType Group -PermissionLevel GpoCustom } | Should -Throw -ErrorId 'ParameterArgumentValidationError*'
            }
        }

        It 'Does not take a name of the pipeline for the GPO before it' {
            # $PSBoundParameters of a command keeps the GUID of the object before.
            @((Get-GPO -Name $Kiosks), $Baseline | Get-GPO).DisplayName | Should -Be @($Kiosks, $Baseline)
            @((Get-GPO -Name $Kiosks), 'Not there' | New-GPLink -Target $Servers -ErrorAction SilentlyContinue).DisplayName | Should -Be @($Kiosks)
        }
    }

    Describe 'What goes to the domain' {
        BeforeAll { . (Join-Path $PSScriptRoot 'Fixtures' 'LdapDirectory.ps1') }
        BeforeEach {
            $script:TestDirectory = New-TestLdapDirectory
            $script:TestDirectory.IsReadOnly = $false
            $script:TestWritten = [System.Collections.Generic.List[string]]::new()
            Mock Get-PSGPOGpoDirectory { $script:TestDirectory }
            Mock Invoke-PSGPOAddOnBeforeChange { }
            Mock Write-PSGPOAuditEntry { }
            Mock New-PSGPODirectoryConnection { $Connection = [pscustomobject]@{}; $Connection | Add-Member -MemberType ScriptMethod -Name Dispose -Value { }; $Connection }
        }

        It 'Writes a new link once, already disabled: the GPO never applies meanwhile' {
            Mock Update-PSGPODomainGpLink {
                $script:TestWritten.Add((& $Change ''))
                $script:TestWritten[-1]
            }
            $Link = New-GPLink -Guid $TestLdapDefaultDcPolicy -Target "OU=Lyon,$TestLdapDomainDN" -LinkEnabled No -Enforced Yes
            $script:TestWritten.Count | Should -Be 1
            $script:TestWritten[0] | Should -BeLike "?LDAP://CN=$TestLdapDefaultDcPolicy,CN=Policies,CN=System,$TestLdapDomainDN;3?"
            $Link.Enabled | Should -BeFalse
            $Link.Enforced | Should -BeTrue
        }

        It 'Keeps no link the domain refused' {
            Mock Update-PSGPODomainGpLink { throw 'The object does not exist.' }
            $Problem = Get-CommandError { New-GPLink -Guid $TestLdapDefaultDcPolicy -Target "OU=Lyon,$TestLdapDomainDN" }
            $Problem[0].FullyQualifiedErrorId | Should -BeLike 'NewGpoLinkFailed*'
            $script:TestDirectory.FindSom("OU=Lyon,$TestLdapDomainDN").Links.Count | Should -Be 0
        }

        Describe 'The account of -TargetName' {
            BeforeAll {
                $DomainSid = 'S-1-5-21-1-2-3'
                # By the filter that finds it: its SID and its type.
                $TestAccounts = @{
                    '(sAMAccountName=GPO Editors)' = "$DomainSid-1105"
                    '(sAMAccountName=anna)' = "$DomainSid-1106"
                    '(sAMAccountName=srv1$)' = "$DomainSid-1107"
                    '(userPrincipalName=anna.b@contoso.com)' = "$DomainSid-1106"
                    '(sAMAccountName=Admins du domaine)' = "$DomainSid-512"
                }
                $TestTypes = @{ "$DomainSid-1105" = 'Group'; "$DomainSid-1106" = 'User'; "$DomainSid-1107" = 'Computer'; "$DomainSid-512" = 'Group' }
            }
            BeforeEach {
                Mock Get-PSGPOGpoDomainIdentity { [pscustomobject]@{ NetBiosName = 'HARDENBOX'; DnsName = 'hardenbox.labo'; Sid = $DomainSid; ObjectGuid = [guid]::Empty } }
                Mock Invoke-PSGPOLdapBinarySearch {
                    $script:TestWritten.Add($Filter)
                    foreach ($Key in $TestAccounts.Keys) {
                        if ($Filter.Contains($Key)) { [pscustomobject]@{ DistinguishedName = 'x'; Values = @{ objectSid = @(, [GPOToolsSecurityDescriptor]::ConvertSidToBytes($TestAccounts[$Key])) } } }
                    }
                }
                Mock Get-PSGPOGpoAccount { $Found = @{}; foreach ($One in $Sid) { $Found[$One] = [pscustomobject]@{ Sid = $One; Name = "name of $One"; SidType = $(if ($TestTypes[$One]) { $TestTypes[$One] } else { 'Unknown' }) } }; $Found }
            }

            It 'Finds <Name> (<Type>)' -ForEach @(
                @{ Name = 'GPO Editors'; Type = 'Group'; Rid = 1105 }
                @{ Name = 'HARDENBOX\GPO Editors'; Type = 'Group'; Rid = 1105 }
                @{ Name = 'hardenbox.labo\GPO Editors'; Type = 'Group'; Rid = 1105 }
                @{ Name = 'GPO Editors@hardenbox.labo'; Type = 'Group'; Rid = 1105 }
                @{ Name = 'anna'; Type = 'User'; Rid = 1106 }
                @{ Name = 'anna.b@contoso.com'; Type = 'User'; Rid = 1106 }
                @{ Name = 'srv1'; Type = 'Computer'; Rid = 1107 }
                @{ Name = 'HARDENBOX\srv1$'; Type = 'Computer'; Rid = 1107 }
                @{ Name = 'S-1-5-21-1-2-3-1106'; Type = 'User'; Rid = 1106 }
                @{ Name = 'GPO Editors'; Type = ''; Rid = 1105 }
            ) {
                $Found = Resolve-PSGPOGpoTrustee -Directory $script:TestDirectory -Name $Name -Type $Type
                $Found.Error | Should -BeNullOrEmpty
                $Found.Sid | Should -Be "S-1-5-21-1-2-3-$Rid"
            }

            It 'Finds the administrators of a domain in another language by their RID' {
                (Resolve-PSGPOGpoTrustee -Directory $script:TestDirectory -Name 'Domain Admins' -Type Group).Sid | Should -Be 'S-1-5-21-1-2-3-512'
            }

            It 'Takes the accounts of every computer without asking the domain: <Name>' -ForEach @(
                @{ Name = 'Authenticated Users'; Sid = 'S-1-5-11' }, @{ Name = "Utilisateurs authentifi$([char]0xE9)s"; Sid = 'S-1-5-11' }
                @{ Name = 'BUILTIN\Administrators'; Sid = 'S-1-5-32-544' }, @{ Name = 'NT AUTHORITY\SYSTEM'; Sid = 'S-1-5-18' }
            ) {
                (Resolve-PSGPOGpoTrustee -Directory $script:TestDirectory -Name $Name -Type Group).Sid | Should -Be $Sid
                $script:TestWritten.Count | Should -Be 0
            }

            It 'Refuses <Name> as a <Type>' -ForEach @(
                @{ Name = 'anna'; Type = 'Group'; Id = 'GpoTrusteeTypeMismatch' }
                @{ Name = 'GPO Editors'; Type = 'User'; Id = 'GpoTrusteeTypeMismatch' }
                @{ Name = 'Authenticated Users'; Type = 'Computer'; Id = 'GpoTrusteeTypeMismatch' }
                @{ Name = 'nobody'; Type = 'User'; Id = 'GpoTrusteeNotFound' }
                @{ Name = 'OTHER\anna'; Type = 'User'; Id = 'GpoTrusteeNotFound' }
                @{ Name = 'anna@other.com'; Type = 'User'; Id = 'GpoTrusteeNotFound' }
            ) {
                $Found = Resolve-PSGPOGpoTrustee -Directory $script:TestDirectory -Name $Name -Type $Type
                $Found.Sid | Should -BeNullOrEmpty
                $Found.Error.FullyQualifiedErrorId | Should -Be $Id
            }

            It 'Escapes a name in the filter' {
                $null = Resolve-PSGPOGpoTrustee -Directory $script:TestDirectory -Name 'x)(objectClass=*' -Type Group
                $script:TestWritten[0] | Should -Not -BeLike '*(objectClass=`*)*'
            }
        }
    }
}
