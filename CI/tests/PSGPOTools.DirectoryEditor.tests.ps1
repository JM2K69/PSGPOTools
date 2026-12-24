#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The Directory Editor (Show-DirectoryEditorAvalonia, Get-PSGPODirectoryEntry), the equivalent of ADSI
# Edit: the entries of every naming context of a directory in memory, the tree of its naming
# contexts read as it is opened, the changes of its entries and their guards (the schema never
# written, the objects the system protects).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'
        $Domain = 'DC=corp,DC=contoso,DC=com'
        $Configuration = "CN=Configuration,$Domain"
        $Schema = "CN=Schema,$Configuration"
    }

    Describe 'Entries of every naming context of a directory in memory' {
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Gives the containers and the objects of the domain as entries, not the other naming contexts below it' {
            $Children = @(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase Default -Scope OneLevel -Property name, objectClass)
            @($Children.DistinguishedName) | Should -Contain "CN=Users,$Domain"
            @($Children.DistinguishedName) | Should -Not -Contain $Configuration -Because 'the configuration is a naming context of its own'
            @($Children.DistinguishedName) | Should -Not -Contain "DC=DomainDnsZones,$Domain"
            @($Children | Where-Object DistinguishedName -EQ "CN=Users,$Domain").ObjectClass | Should -Be 'container'
            $Alice = @(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase Default -Scope Subtree -Filter '(&(objectClass=user)(sAMAccountName=Administrator))')
            $Alice.Count | Should -Be 1
            $Alice[0].GetValue('sAMAccountName') | Should -Be 'Administrator'
        }

        It 'Makes the schema when it is first searched: the classes and attributes HGPM knows' {
            $Directory.MemoryEntries.ContainsKey($Schema) | Should -BeFalse -Because 'the sample imports faster without it'
            $User = @(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase Schema -Scope OneLevel -Filter '(lDAPDisplayName=user)')
            $User.Count | Should -Be 1
            $User[0].ObjectClass | Should -Be 'classSchema'
            [guid]::new([byte[]]$User[0].GetValue('schemaIDGUID')) | Should -Be ([guid]'bf967aba-0de6-11d0-a285-00aa003049e2')
            (Get-PSGPODirectoryEntry -Directory $Directory -SearchBase Schema).ObjectClass | Should -Be 'dMD'
        }

        It 'Searches the configuration by its name; refuses a base that is not there' {
            @(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase Configuration -Scope OneLevel).Name | Should -Contain 'Sites'
            Get-PSGPODirectoryEntry -Directory $Directory -SearchBase "CN=Nowhere,$Configuration" -ErrorAction SilentlyContinue -ErrorVariable Missing
            "$Missing" | Should -BeLike '*is not in the directory*'
        }
    }

    Describe 'The tree of the Directory Editor' {
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Has the naming contexts as its roots, those ADSI Edit names first' {
            $Roots = New-PSGPODirectoryEditorTree -NamingContexts $Directory.GetNamingContexts() -Server 'dc01'
            @($Roots.Header) | Should -Be @('Default naming context [dc01]', 'Configuration [dc01]', 'Schema [dc01]', "DC=DomainDnsZones,$Domain", "DC=ForestDnsZones,$Domain")
            @($Roots[0].Children.Tag.Kind) | Should -Be @('Placeholder') -Because 'a node is read when it is opened'
        }

        It 'Reads the children of a node once, its placeholder replaced; its rows by name' {
            $Root = (New-PSGPODirectoryEditorTree -NamingContexts $Directory.GetNamingContexts())[1]
            $Entries = Read-PSGPODirectoryEditorNode -Directory $Directory -Node $Root
            @($Root.Children.Header) | Should -Be @('CN=Sites')
            $Root.Tag.Loaded | Should -BeTrue
            $Rows = @(Get-PSGPODirectoryEditorRow -Entry $Entries -Context 'Configuration')
            @($Rows[0].Name, $Rows[0].Class, $Rows[0].DistinguishedName) | Should -Be @('CN=Sites', 'sitesContainer', "CN=Sites,$Configuration")
            $Sites = $Root.Children[0]
            $null = Read-PSGPODirectoryEditorNode -Directory $Directory -Node $Sites
            @($Sites.Children.Header) | Should -Be @('CN=Default-First-Site-Name', 'CN=Inter-Site Transports', 'CN=Lyon', 'CN=Paris', 'CN=Subnets')
            Get-PSGPODirectoryEntryIcon -ObjectClass 'site' | Should -Be 'location'
        }

        It 'Gives the Attribute Editor and the Security of an entry of the configuration' {
            $Sheet = New-PSGPODirectoryEntrySheet -Directory $Directory -DistinguishedName "CN=Lyon,CN=Sites,$Configuration"
            @($Sheet.Pages.Name) | Should -Be @('Attributes', 'Security')
            $Sheet.ObjectClass | Should -Be 'site'
            @($Sheet.Pages[0].Fields | Where-Object Label -EQ 'location').Value | Should -Be 'FR/Lyon'
        }

        It 'Changes an attribute of an entry of the configuration in memory, and writes it to the audit log' {
            Mock Write-PSGPOAuditEntry { }
            $Item = $Directory.FindObject("CN=Lyon,CN=Sites,$Configuration")
            $Directory.SetAttributes($Item, @{ location = 'FR/Lyon/Part-Dieu' }, @{}, @{})
            (Get-PSGPOReplicationSite -Directory $Directory -Name Lyon).Location | Should -Be 'FR/Lyon/Part-Dieu'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'SetAttributes' -and $Target -eq "CN=Lyon,CN=Sites,$Configuration" }
        }
    }

    Describe 'Changes of the Directory Editor in memory' {
        BeforeEach {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Mock Write-PSGPOAuditEntry { }
        }

        It 'Never writes the schema; leaves the heads of the naming contexts as they are' {
            $null = @(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase Schema -Scope OneLevel)
            $Guard = Get-PSGPODirectoryEntryGuard -Directory $Directory -DistinguishedName "CN=user,$Schema"
            @($Guard.Delete, $Guard.Rename, $Guard.Move) | Should -Be @($false, $false, $false)
            $Guard.Reason | Should -Be 'The schema is read-only here.'
            { New-PSGPODirectoryEditorEntry -Directory $Directory -Parent $Schema -ObjectClass container -Name Nope } | Should -Throw 'The schema is read-only here.'
            { $Directory.ChangeEntries('SetAttributes', "CN=user,$Schema", 'classSchema', 'user', [hashtable[]]@(New-PSGPOEntryChange -Kind Delete -DistinguishedName "CN=user,$Schema"), @{}) } | Should -Throw '*schema is read-only*'
            @(Get-PSGPODirectoryEntryChildClass -Directory $Directory -Parent $Schema) | Should -BeNullOrEmpty
            $Head = Get-PSGPODirectoryEntryGuard -Directory $Directory -DistinguishedName $Configuration
            @($Head.Delete, $Head.Rename, $Head.Move) | Should -Be @($false, $false, $false)
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Offers no delete nor move of an entry the system protects (systemFlags, isCriticalSystemObject)' {
            $Lyon = "CN=Lyon,CN=Sites,$Configuration"
            $Guard = Get-PSGPODirectoryEntryGuard -Directory $Directory -DistinguishedName $Lyon
            @($Guard.Delete, $Guard.Rename, $Guard.Move) | Should -Be @($true, $true, $true)
            # FLAG_DISALLOW_DELETE and FLAG_CONFIG_ALLOW_RENAME (0xC0000000, as the directory keeps it): renamed, neither deleted nor moved.
            $Directory.MemoryEntries[$Lyon].Attributes['systemFlags'] = [object[]]@('-1073741824')
            $Guard = Get-PSGPODirectoryEntryGuard -Directory $Directory -DistinguishedName $Lyon
            @($Guard.Delete, $Guard.Rename, $Guard.Move) | Should -Be @($false, $true, $false)
            { Remove-PSGPODirectoryEditorEntry -Directory $Directory -DistinguishedName $Lyon } | Should -Throw 'The system protects this entry (systemFlags).'
            $null = $Directory.MemoryEntries[$Lyon].Attributes.Remove('systemFlags')
            $Directory.MemoryEntries[$Lyon].Attributes['isCriticalSystemObject'] = [object[]]@('TRUE')
            $Guard = Get-PSGPODirectoryEntryGuard -Directory $Directory -DistinguishedName $Lyon
            @($Guard.Delete, $Guard.Rename, $Guard.Move) | Should -Be @($false, $false, $false)
            { Move-PSGPODirectoryEditorEntry -Directory $Directory -DistinguishedName $Lyon -Target $Configuration } | Should -Throw '*isCriticalSystemObject*'
        }

        It 'Creates, renames, moves and deletes entries of the configuration; a tree delete with what is below it' {
            @(Get-PSGPODirectoryEntryChildClass -Directory $Directory -Parent $Configuration) | Should -Contain 'container'
            $Box = New-PSGPODirectoryEditorEntry -Directory $Directory -Parent $Configuration -ObjectClass container -Name 'HGPM Box'
            $Box | Should -Be "CN=HGPM Box,$Configuration"
            $Child = New-PSGPODirectoryEditorEntry -Directory $Directory -Parent $Configuration -ObjectClass container -Name 'HGPM Child'
            { New-PSGPODirectoryEditorEntry -Directory $Directory -Parent $Configuration -ObjectClass container -Name 'HGPM Box' } | Should -Throw
            $Renamed = Rename-PSGPODirectoryEditorEntry -Directory $Directory -DistinguishedName $Box -NewName 'HGPM Boxes'
            $Renamed | Should -Be "CN=HGPM Boxes,$Configuration"
            $Moved = Move-PSGPODirectoryEditorEntry -Directory $Directory -DistinguishedName $Child -Target $Renamed
            $Moved | Should -Be "CN=HGPM Child,CN=HGPM Boxes,$Configuration"
            { Move-PSGPODirectoryEditorEntry -Directory $Directory -DistinguishedName $Renamed -Target $Moved } | Should -Throw '*cannot be moved to itself, nor below itself.'
            { Move-PSGPODirectoryEditorEntry -Directory $Directory -DistinguishedName $Renamed -Target $Domain } | Should -Throw 'An entry is moved within its naming context only.'
            Get-PSGPODirectoryEntryChildCount -Directory $Directory -DistinguishedName $Renamed | Should -Be 1
            Remove-PSGPODirectoryEditorEntry -Directory $Directory -DistinguishedName $Renamed
            $Directory.MemoryEntries.ContainsKey($Renamed) | Should -BeFalse
            $Directory.MemoryEntries.ContainsKey($Moved) | Should -BeFalse -Because 'a tree delete deletes what is below it'
            Should -Invoke Write-PSGPOAuditEntry -Times 2 -Exactly -ParameterFilter { $Action -eq 'NewDirectoryObject' }
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'RenameObject' -and $Details.To -eq "CN=HGPM Boxes,$Configuration" }
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'MoveObject' }
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'RemoveObject' -and $Details.Below -eq 1 }
        }

        It 'Changes the containers and objects of the domain as the console of the users and computers' {
            $Ou = @(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase Default -Scope OneLevel -Filter '(objectClass=organizationalUnit)')[0].DistinguishedName
            $New = Rename-PSGPODirectoryEditorEntry -Directory $Directory -DistinguishedName $Ou -NewName 'HGPM Renamed'
            $New | Should -Be "OU=HGPM Renamed,$Domain"
            $Directory.FindContainer($New) | Should -Not -BeNullOrEmpty
            { New-PSGPODirectoryEditorEntry -Directory $Directory -Parent $Domain -ObjectClass container -Name Nope } | Should -Throw 'In memory, the objects of the domain are made from the console of the users and computers.'
        }
    }

    Describe 'Changes of the Directory Editor over LDAP' {
        BeforeAll {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Samba AD')
            $Ldap.ContainersRead = $true
            $LabConfiguration = 'CN=Configuration,DC=hardenbox,DC=labo'
            function New-TestConnection {
                [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name SendRequest -Value { param($Request) $script:Requests.Add($Request) } -PassThru
            }
        }
        BeforeEach {
            $script:Requests = [System.Collections.Generic.List[object]]::new()
            Mock New-PSGPODirectoryConnection { New-TestConnection }
            Mock Write-PSGPOAuditEntry { }
            Mock Write-PSGPOLogEntry { }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq '' } {
                [pscustomobject]@{ DistinguishedName = ''; Attributes = @{
                        defaultnamingcontext = @('DC=hardenbox,DC=labo'); configurationnamingcontext = @('CN=Configuration,DC=hardenbox,DC=labo'); schemanamingcontext = @('CN=Schema,CN=Configuration,DC=hardenbox,DC=labo')
                        namingcontexts = @('DC=hardenbox,DC=labo', 'CN=Configuration,DC=hardenbox,DC=labo', 'CN=Schema,CN=Configuration,DC=hardenbox,DC=labo')
                    } }
            }
            # The schema: container (cn, must have cn), its parent top.
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'CN=Schema,CN=Configuration,DC=hardenbox,DC=labo' -and $Filter -like '*lDAPDisplayName=container*' } {
                [pscustomobject]@{ DistinguishedName = 'CN=Container,CN=Schema,CN=Configuration,DC=hardenbox,DC=labo'; Attributes = @{ objectclass = @('top', 'classSchema'); rdnattid = @('cn'); systemmustcontain = @('cn'); subclassof = @('top') } }
            }
            # A test container of the configuration, with one entry below it.
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'CN=HGPM Test,CN=Configuration,DC=hardenbox,DC=labo' } {
                [pscustomobject]@{ DistinguishedName = 'CN=HGPM Test,CN=Configuration,DC=hardenbox,DC=labo'; Attributes = @{ objectclass = @('top', 'container') } }
                if ($Scope -eq 'Subtree') { [pscustomobject]@{ DistinguishedName = 'CN=Child,CN=HGPM Test,CN=Configuration,DC=hardenbox,DC=labo'; Attributes = @{ objectclass = @('top', 'container') } } }
            }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'CN=Configuration,DC=hardenbox,DC=labo' } {
                [pscustomobject]@{ DistinguishedName = 'CN=Configuration,DC=hardenbox,DC=labo'; Attributes = @{ objectclass = @('top', 'configuration'); allowedchildclasseseffective = @('container', 'site') } }
            }
        }

        It 'Creates an entry of the class the domain controller allows, with what its schema says it must have' {
            @(Get-PSGPODirectoryEntryChildClass -Directory $Ldap -Parent $LabConfiguration) | Should -Be @('container', 'site')
            (Get-PSGPODirectoryEntryMandatory -Directory $Ldap -ObjectClass container).RdnAttribute | Should -Be 'cn'
            New-PSGPODirectoryEditorEntry -Directory $Ldap -Parent $LabConfiguration -ObjectClass container -Name 'HGPM Test' | Should -Be "CN=HGPM Test,$LabConfiguration"
            @($script:Requests | ForEach-Object { $_.GetType().Name }) | Should -Be @('AddRequest')
            $script:Requests[0].DistinguishedName | Should -Be "CN=HGPM Test,$LabConfiguration"
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'NewDirectoryObject' -and $ObjectClass -eq 'container' }
        }

        It 'Renames with a ModifyDN request; deletes with the tree delete control what holds entries' {
            Rename-PSGPODirectoryEditorEntry -Directory $Ldap -DistinguishedName "CN=HGPM Test,$LabConfiguration" -NewName 'OADUC Tests' | Should -Be "CN=OADUC Tests,$LabConfiguration"
            $script:Requests[0].GetType().Name | Should -Be 'ModifyDNRequest'
            $script:Requests[0].NewName | Should -Be 'CN=OADUC Tests'
            Remove-PSGPODirectoryEditorEntry -Directory $Ldap -DistinguishedName "CN=HGPM Test,$LabConfiguration"
            $script:Requests[1].GetType().Name | Should -Be 'DeleteRequest'
            @($script:Requests[1].Controls | ForEach-Object { $_.GetType().Name }) | Should -Contain 'TreeDeleteControl'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'RemoveObject' -and $Details.Below -eq 1 }
        }

        It 'Refuses to write the schema before any request' {
            { New-PSGPODirectoryEditorEntry -Directory $Ldap -Parent "CN=Schema,$LabConfiguration" -ObjectClass container -Name Nope } | Should -Throw 'The schema is read-only here.'
            $script:Requests.Count | Should -Be 0
        }
    }
}
