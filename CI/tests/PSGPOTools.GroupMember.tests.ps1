#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The members of a group (PSGPOGroupMember.ps1, AddGroupMember and RemoveGroupMember of the
# directory, Add- and Remove-PSGPOGroupMember): the scopes of the groups, the primary group, in
# memory on the sample and over LDAP mocked (PSGPOTools.Ldap.tests.ps1 changes the groups of the test OU
# of a real domain controller).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'
        $Domain = 'DC=corp,DC=contoso,DC=com'
        $Share = "CN=GL-Paris-Share-RW,OU=Groups,OU=Paris,OU=Sites,$Domain"
        # A connection that keeps the changes sent to it in $script:Requests (the operation, the
        # group, the member), and answers $script:Refuse[member DN] with its result code.
        function New-TestConnection {
            [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                Add-Member -MemberType ScriptMethod -Name SendRequest -Value {
                    param($Request)
                    $Modification = $Request.Modifications[0]
                    $Member = "$($Modification[0])"
                    $script:Requests.Add([pscustomobject]@{ Group = $Request.DistinguishedName; Operation = "$($Modification.Operation)"; Attribute = $Modification.Name; Member = $Member })
                    if ($script:Refuse.ContainsKey($Member)) {
                        $Problem = [System.Exception]::new('Refused')
                        $Problem | Add-Member -NotePropertyName Response -NotePropertyValue ([pscustomobject]@{ ResultCode = $script:Refuse[$Member]; ErrorMessage = $script:Refuse[$Member] })
                        throw $Problem
                    }
                } -PassThru
        }
    }

    Describe 'Members of a group in memory' {
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Adds members: their groups, the page Members, those already members left' {
            $Group = $Directory.FindObject($Share)
            $Bob = $Directory.FindObject('bdurand')
            $Added = $Directory.AddGroupMember($Group, @($Bob, $Directory.FindObject('amartin')))
            @($Added.Name) | Should -Be @('Bob Durand') -Because 'Alice Martin is a member already'
            $Bob.MemberOf | Should -Contain $Share
            @((Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName $Share).GetPage('Members').Items.Name) | Should -Be @('Alice Martin', 'Bob Durand')
            @($Directory.AddGroupMember($Group, @($Bob))) | Should -BeNullOrEmpty
            @($Directory.AddGroupMember($Group, @())) | Should -BeNullOrEmpty
        }

        It 'Refuses <Case>' -ForEach @(
            @{ Case = 'a domain local group in a global group'; Group = 'Domain Admins'; Member = 'GL-Paris-Share-RW'; Message = '*GL-Paris-Share-RW is a domain local group: a global group holds users, computers and global groups*' }
            @{ Case = 'a universal group in a global group'; Group = 'Domain Admins'; Member = 'Paris - All'; Message = '*Paris - All is a universal group: a global group holds*' }
            @{ Case = 'a domain local group in a universal group'; Group = 'Paris - All'; Member = 'GL-Paris-Share-RW'; Message = '*a universal group holds users, computers, global and universal groups*' }
            @{ Case = 'a group in itself'; Group = 'Domain Admins'; Member = 'Domain Admins'; Message = '*A group is not a member of itself: Domain Admins*' }
            @{ Case = 'a member in a user'; Group = 'amartin'; Member = 'bdurand'; Message = '*Alice Martin is not a group*' }
        ) {
            { $Directory.AddGroupMember($Directory.FindObject($Group), @($Directory.FindObject($Member))) } | Should -Throw $Message
        }

        It 'Lets a global group in a universal one, and anything in a domain local one' {
            @($Directory.AddGroupMember($Directory.FindObject('Paris - All'), @($Directory.FindObject('Domain Admins')))).Count | Should -Be 1
            @($Directory.AddGroupMember($Directory.FindObject($Share), @($Directory.FindObject('Paris - All'), $Directory.FindObject('PAR-WS-001'), $Directory.FindObject('Paul Lambert (supplier)')))).Count | Should -Be 3
            { $Directory.AddGroupMember($Directory.FindObject($Share), @($Directory.FindObject("OU=Users,OU=Paris,OU=Sites,$Domain"))) } | Should -Throw '*Users cannot be a member of a group*'
        }

        It 'Removes members, those no longer members left, never from their primary group' {
            $Group = $Directory.FindObject($Share)
            $Alice = $Directory.FindObject('amartin')
            @($Directory.RemoveGroupMember($Group, @($Alice)).Name) | Should -Be @('Alice Martin')
            $Alice.MemberOf | Should -Not -Contain $Share
            @($Directory.RemoveGroupMember($Group, @($Alice))) | Should -BeNullOrEmpty
            { $Directory.RemoveGroupMember($Directory.FindObject('Domain Users'), @($Alice)) } | Should -Throw '*Domain Users is the primary group of Alice Martin*'
        }

        It 'Changes nothing in a directory read only' {
            $Directory.IsReadOnly = $true
            { $Directory.AddGroupMember($Directory.FindObject($Share), @($Directory.FindObject('bdurand'))) } | Should -Throw '*read-only*'
            $Directory.FindObject('bdurand').MemberOf | Should -Not -Contain $Share
        }
    }

    Describe 'Members of a group over LDAP' {
        BeforeEach {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', $Domain, 'dc1.corp.contoso.com', 'Samba AD')
            $Ldap.ContainersRead = $true
            $Group = [GPOToolsGroup]@{ Name = 'GL-Paris-Share-RW'; ObjectClass = 'group'; DistinguishedName = $Share; ObjectSid = 'S-1-5-21-1-2-3-1311' }
            $Group.SetGroupType([int](0x4 -bor 0x80000000))
            $Alice = [GPOToolsUser]@{ Name = 'Alice Martin'; ObjectClass = 'user'; DistinguishedName = "CN=Alice Martin,OU=Users,$Domain"; PrimaryGroupId = 513 }
            $Bob = [GPOToolsUser]@{ Name = 'Bob Durand'; ObjectClass = 'user'; DistinguishedName = "CN=Bob Durand,OU=Users,$Domain"; PrimaryGroupId = 513 }
            $script:Requests = [System.Collections.Generic.List[object]]::new()
            $script:Refuse = @{}
            Mock New-PSGPODirectoryConnection { New-TestConnection }
            Mock Write-PSGPOAuditEntry { }
            Mock Write-PSGPOLogEntry { }
        }

        It 'Adds each member to the attribute member of the group, those already there left, and says those added' {
            $script:Refuse = @{ "CN=Alice Martin,OU=Users,$Domain" = 'AttributeOrValueExists' }
            @($Ldap.AddGroupMember($Group, @($Alice, $Bob)).Name) | Should -Be @('Bob Durand')
            @($script:Requests.Operation) | Should -Be @('Add', 'Add')
            $script:Requests[1].Attribute | Should -Be 'member'
            $script:Requests[1].Group | Should -Be $Share
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter {
                $Action -eq 'AddGroupMember' -and $Target -eq $Share -and @($Details.Members) -join ';' -eq "CN=Bob Durand,OU=Users,$Domain"
            }
        }

        It 'Removes members, those no longer there left; nothing in the audit log when none is removed' {
            $script:Refuse = @{ "CN=Alice Martin,OU=Users,$Domain" = 'NoSuchAttribute'; "CN=Bob Durand,OU=Users,$Domain" = 'UnwillingToPerform' }
            @($Ldap.RemoveGroupMember($Group, @($Alice, $Bob))) | Should -BeNullOrEmpty
            @($script:Requests.Operation) | Should -Be @('Delete', 'Delete')
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Says why a member was refused, and the audit log those added before' {
            $script:Refuse = @{ "CN=Bob Durand,OU=Users,$Domain" = 'InsufficientAccessRights' }
            { $Ldap.AddGroupMember($Group, @($Alice, $Bob)) } | Should -Throw '*Adding Bob Durand to GL-Paris-Share-RW was refused: the account*(Alice Martin added first)*'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { @($Details.Members) -join ';' -eq "CN=Alice Martin,OU=Users,$Domain" }
        }

        It 'Asks the add-ons first, and refuses the primary group before any request' {
            $Primary = [GPOToolsGroup]@{ Name = 'Domain Users'; ObjectClass = 'group'; DistinguishedName = "CN=Domain Users,CN=Users,$Domain"; ObjectSid = 'S-1-5-21-1-2-3-513' }
            { $Ldap.RemoveGroupMember($Primary, @($Alice)) } | Should -Throw '*primary group of Alice Martin*'
            Mock Invoke-PSGPOAddOnBeforeChange { throw 'Contoso: a ticket is required.' }
            { $Ldap.AddGroupMember($Group, @($Bob)) } | Should -Throw '*a ticket is required*'
            $script:Requests.Count | Should -Be 0
        }
    }

    Describe 'Commands' {
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Adds and removes members by their names, -WhatIf changing nothing' {
            Add-PSGPOGroupMember -Directory $Directory -Identity 'GL-Paris-Share-RW' -Members bdurand, cpetit -WhatIf
            $Directory.FindObject('bdurand').MemberOf | Should -Not -Contain $Share
            @(Add-PSGPOGroupMember -Directory $Directory -Identity 'GL-Paris-Share-RW' -Members bdurand, cpetit, amartin -PassThru).Name | Should -Be @('Bob Durand', 'Claire Petit')
            Get-PSGPOObject -Directory $Directory -Container "OU=Groups,OU=Paris,OU=Sites,$Domain" -Type Group | Where-Object Name -EQ 'GL-Paris-Share-RW' |
                Remove-PSGPOGroupMember -Directory $Directory -Members bdurand -Confirm:$false
            $Directory.FindObject('bdurand').MemberOf | Should -Not -Contain $Share
            $Directory.FindObject('cpetit').MemberOf | Should -Contain $Share
            Add-PSGPOGroupMember -Directory $Directory -Identity 'Domain Admins' -Members 'GL-Paris-Share-RW' -ErrorVariable Refused -ErrorAction SilentlyContinue
            "$Refused" | Should -BeLike '*a global group holds users, computers and global groups*'
            Add-PSGPOGroupMember -Directory $Directory -Identity 'GL-Paris-Share-RW' -Members nobody -ErrorVariable Missing -ErrorAction SilentlyContinue
            "$Missing" | Should -BeLike "*No object 'nobody'*"
        }
    }
}
