#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# Platform detection and reading of the directory over LDAP (Get-PSGPODirectory). The model is
# built from LDAP search entries without a server; the tests against a real domain controller
# run only when PSGPOTOOLS_TEST_LDAP_SERVER names one (with a Kerberos ticket on Linux):
#   PSGPOTOOLS_TEST_LDAP_SERVER=dc.hardenbox.labo pwsh -File CI/Invoke-Tests.ps1
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    # Evaluated during discovery, in the module scope.
    $LdapServer = $env:PSGPOTOOLS_TEST_LDAP_SERVER

    BeforeAll {
        . (Join-Path $PSScriptRoot 'Fixtures' 'LdapObjectDirectory.ps1')

        function Write-TestFile {
            param([string]$Name, [string]$Content)
            $File = Join-Path $TestDrive $Name
            Set-Content -LiteralPath $File -Value $Content -Encoding utf8
            $File
        }
    }

    Describe 'Samba and Kerberos configuration' {
        It 'Reads the [global] parameters of smb.conf with normalized names' {
            $File = Write-TestFile 'smb.conf' @'
# Global parameters
[global]
	netbios name = DC
	Server Role = active directory domain controller
	realm = hardenbox.labo
	; a comment
	dns forwarder = 1.1.1.1 \
	    1.0.0.1
	idmap_ldb:use rfc2307 = yes

[sysvol]
	path = /var/lib/samba/sysvol
	realm = not.global
'@
            $Config = Read-PSGPOSambaConfig -Path $File
            $Config['serverrole'] | Should -Be 'active directory domain controller'
            $Config['realm'] | Should -Be 'hardenbox.labo'
            $Config['dnsforwarder'] | Should -Be '1.1.1.1 1.0.0.1'
            $Config['netbiosname'] | Should -Be 'DC'
            $Config.ContainsKey('path') | Should -BeFalse
        }

        It 'Returns nothing for a missing smb.conf' {
            (Read-PSGPOSambaConfig -Path (Join-Path $TestDrive 'none.conf')).Count | Should -Be 0
        }

        It 'Reads the default realm of krb5.conf' {
            $File = Write-TestFile 'krb5.conf' @'
[realms]
    default_realm = NOT.THIS
[libdefaults]
    default_realm = HARDENBOX.LABO
    dns_lookup_kdc = true
'@
            Get-PSGPOKerberosDefaultRealm -Path $File | Should -Be 'HARDENBOX.LABO'
            Get-PSGPOKerberosDefaultRealm -Path (Join-Path $TestDrive 'none.conf') | Should -BeNullOrEmpty
        }

        It 'Detects a Samba domain controller (<Role>)' -ForEach @(
            @{ Role = 'active directory domain controller' }
            @{ Role = 'Active Directory Domain Controller' }
            @{ Role = 'dc' }
        ) {
            $Smb = Write-TestFile 'smb-dc.conf' "[global]`n server role = $Role`n realm = HARDENBOX.LABO"
            $Result = Resolve-PSGPOUnixPlatform -SmbConfPath $Smb -Krb5ConfPath (Join-Path $TestDrive 'none.conf')
            $Result.IsDomainController | Should -BeTrue
            $Result.DomainControllerType | Should -Be 'Samba'
            $Result.Realm | Should -Be 'HARDENBOX.LABO'
            $Result.DomainName | Should -Be 'hardenbox.labo'
        }

        It 'Detects a domain member, its realm from smb.conf or else from krb5.conf' {
            $Member = Write-TestFile 'smb-member.conf' "[global]`n security = ads`n realm = corp.contoso.com"
            $Krb5 = Write-TestFile 'krb5-other.conf' "[libdefaults]`n default_realm = OTHER.LAN"
            $Result = Resolve-PSGPOUnixPlatform -SmbConfPath $Member -Krb5ConfPath $Krb5
            $Result.IsDomainController | Should -BeFalse
            $Result.DomainName | Should -Be 'corp.contoso.com'

            $Result = Resolve-PSGPOUnixPlatform -SmbConfPath (Join-Path $TestDrive 'none.conf') -Krb5ConfPath $Krb5
            $Result.Realm | Should -Be 'OTHER.LAN'
            $Result.DomainName | Should -Be 'other.lan'

            $Result = Resolve-PSGPOUnixPlatform -SmbConfPath (Join-Path $TestDrive 'none.conf') -Krb5ConfPath (Join-Path $TestDrive 'none.conf')
            $Result.DomainName | Should -BeNullOrEmpty
        }
    }

    Describe 'Get-PSGPOPlatform' {
        AfterAll { $script:PSGPOPlatform = $null }

        It 'Detects the operating system of this computer and keeps the result in the module scope' {
            $Platform = Get-PSGPOPlatform -Force
            $Platform | Should -BeOfType ([GPOToolsPlatform])
            $Platform.OperatingSystem | Should -Be $(if ($IsWindows) { 'Windows' } elseif ($IsMacOS) { 'MacOS' } else { 'Linux' })
            $Platform.ComputerName | Should -Be ([Environment]::MachineName)
            $script:PSGPOPlatform | Should -Be $Platform
            Get-PSGPOPlatform | Should -Be $Platform -Because 'the platform is detected once'
            Get-PSGPOPlatform -Force | Should -Not -Be $Platform
        }

        It 'Finds the LDAP library, or says what to install' {
            $Platform = Get-PSGPOPlatform -Force
            if ($Platform.LdapAvailable) { $Platform.LdapUnavailableReason | Should -BeNullOrEmpty }
            else { $Platform.LdapUnavailableReason | Should -BeLike '*libldap*' }
            if ($IsWindows) { $Platform.LdapAvailable | Should -BeTrue }
        }

        It 'Reads the system description and the addresses of this computer' {
            $Platform = Get-PSGPOPlatform -Force
            $Platform.OperatingSystemDescription | Should -Be ([System.Runtime.InteropServices.RuntimeInformation]::OSDescription)
            foreach ($Address in $Platform.IPAddresses) {
                [System.Net.IPAddress]::Parse($Address) | Should -Not -BeNullOrEmpty
                [System.Net.IPAddress]::IsLoopback([System.Net.IPAddress]::Parse($Address)) | Should -BeFalse
                $Address | Should -Not -BeLike 'fe80:*'
            }
        }

        It 'Describes the platform in one line' {
            $Platform = [GPOToolsPlatform]@{ ComputerName = 'dc'; OperatingSystem = 'Linux'; DomainName = 'hardenbox.labo'; IsDomainController = $true; DomainControllerType = 'Samba' }
            "$Platform" | Should -Be 'dc (Linux, Samba domain controller of hardenbox.labo)'
            "$([GPOToolsPlatform]@{ ComputerName = 'pc'; OperatingSystem = 'Windows' })" | Should -Be 'pc (Windows, not in a domain)'
        }
    }

    Describe 'Directory read over LDAP' {
        BeforeAll {
            $Directory = New-TestLdapDirectory
            $Lyon = $Directory.FindContainer("OU=Lyon,$TestLdapDomainDN")
            $Workstations = $Directory.FindContainer("OU=Workstations,OU=Lyon,$TestLdapDomainDN")
        }

        It 'Reads the domain' {
            $Directory | Should -BeOfType ([GPOToolsLdapDirectory])
            $Directory.DomainName | Should -Be 'hardenbox.labo'
            $Directory.Domain.DistinguishedName | Should -Be $TestLdapDomainDN
            $Directory.GetRootContainer().Kind | Should -Be 'Domain'
            $Directory.GetRootContainer().Description | Should -Be 'The lab'
            $Directory.Server | Should -Be 'dc.hardenbox.labo'
            $Directory.IsReadOnly | Should -BeFalse
            $Directory.Source | Should -Be 'read over LDAP from dc.hardenbox.labo (Samba AD)'
            $Directory.ServerType | Should -Be 'Samba AD'
        }

        It 'Builds the tree of the containers whatever the order of the entries, sorted by name' {
            @($Directory.GetRootContainer().Children.Name) | Should -Be @('Builtin', 'Computers', 'Domain Controllers', 'Lyon', 'Sales, Paris', 'Users')
            @($Lyon.Children.Name) | Should -Be @('Workstations')
            $Workstations.Children[0].Name | Should -Be 'Laptops'
            $Workstations.Children[0].Parent | Should -Be $Workstations
            $Workstations.Description | Should -Be 'The workstations of Lyon'
            $Directory.FindContainer("OU=Sales\, Paris,$TestLdapDomainDN").Name | Should -Be 'Sales, Paris'
            # An OU in a container, as Active Directory Users and Computers shows it.
            $Directory.FindContainer("OU=Interns,CN=Users,$TestLdapDomainDN").Parent.Name | Should -Be 'Users'
        }

        It 'Knows the kind of each container: an OU, a container, the builtin domain' {
            $Directory.FindContainer("CN=Users,$TestLdapDomainDN").Kind | Should -Be 'Container'
            $Directory.FindContainer("CN=Builtin,$TestLdapDomainDN").Kind | Should -Be 'Builtin'
            $Lyon.Kind | Should -Be 'OrganizationalUnit'
            Get-PSGPOContainerKind -ObjectClass @('top', 'organizationalUnit') | Should -Be 'OrganizationalUnit'
            Get-PSGPOContainerKind -ObjectClass @('top', 'msExchSystemObjectsContainer', 'container') | Should -Be 'Container'
        }

        It 'Leaves out a container below one the view does not show (CN=System)' {
            $Directory.FindContainer("CN=Policies,CN=System,$TestLdapDomainDN") | Should -BeNullOrEmpty
            @($Directory.GetContainers()).Count | Should -Be 10 -Because 'the domain and its nine containers read'
            $Directory.GetContainers()[0] | Should -Be $Directory.GetRootContainer() -Because 'each parent before its children'
        }

        It 'Reads what the account may create in each container (allowedChildClassesEffective)' {
            $Directory.GetRootContainer().CanCreate('user') | Should -BeTrue
            $Directory.GetRootContainer().CanCreate('organizationalUnit') | Should -BeTrue
            $Laptops = $Workstations.Children[0]
            $Laptops.CanCreate('computer') | Should -BeTrue
            $Laptops.CanCreate('user') | Should -BeFalse -Because 'the account may create computers only there'
            $Lyon.CanCreate('user') | Should -BeFalse -Because 'nothing read: nothing the account may create'
            # Without the rights read, every class: a directory in memory.
            $Set = Get-TestLdapEntrySet
            $All = ConvertTo-PSGPOLdapDirectory -Server 'dc' -DomainEntry $Set.Domain
            Set-PSGPODirectoryContainerEntry -Directory $All -DomainEntry $Set.Domain -ContainerEntry $Set.Containers
            $All.FindContainer("OU=Lyon,$TestLdapDomainDN").CanCreate('user') | Should -BeTrue
        }

        It 'Escapes and reads back the values of the names of the containers' {
            [GPOToolsDirectory]::EscapeRdnValue('Sales, Paris') | Should -Be 'Sales\, Paris'
            [GPOToolsDirectory]::EscapeRdnValue('#1 team ') | Should -Be '\#1 team\ '
            [GPOToolsDirectory]::EscapeRdnValue('A+B="C"') | Should -Be 'A\+B\=\"C\"'
            [GPOToolsDirectory]::GetRdnValue('OU=Sales\, Paris,DC=hardenbox,DC=labo') | Should -Be 'Sales, Paris'
            [GPOToolsDirectory]::GetParentDistinguishedName('OU=Sales\, Paris,DC=hardenbox,DC=labo') | Should -Be 'DC=hardenbox,DC=labo'
            $Unit = $Directory.AddOrganizationalUnit($Lyon, 'R&D, Lyon')
            $Unit.DistinguishedName | Should -Be "OU=R&D\, Lyon,OU=Lyon,$TestLdapDomainDN"
            [void]$Lyon.Children.Remove($Unit)
        }
    }

    Describe 'PDC emulator' {
        BeforeEach {
            $Set = Get-TestLdapEntrySet
            $PdcDN = 'CN=DC1,CN=Servers,CN=Default-First-Site-Name,CN=Sites,CN=Configuration,DC=hardenbox,DC=labo'
            $Set.Domain.Attributes['fsmoroleowner'] = [string[]]@("CN=NTDS Settings,$PdcDN")
            $script:Down = $null
            $script:Connected = [System.Collections.Generic.List[string]]::new()
            Mock Resolve-PSGPODomainServer { if ($Server) { $Server } else { 'hardenbox.labo' } }
            Mock New-PSGPOLdapConnection {
                if ($Server -eq $script:Down) { throw "The LDAP server $Server is unavailable." }
                $script:Connected.Add($Server)
                [pscustomobject]@{ Server = $Server } | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru
            }
            Mock Invoke-PSGPOLdapSearch {
                # The name of the domain reaches dc2.
                if ($SearchBase -eq '') {
                    $Name = if ($Connection.Server -eq 'hardenbox.labo') { 'dc2.hardenbox.labo' } else { $Connection.Server }
                    return New-TestLdapEntry '' @{ defaultNamingContext = $TestLdapDomainDN; dnsHostName = $Name; vendorName = 'Samba Team (https://www.samba.org)'; configurationNamingContext = "CN=Configuration,$TestLdapDomainDN" }
                }
                if ($SearchBase -eq $TestLdapDomainDN -and $Scope -eq 'Base') { return $Set.Domain }
                if ($SearchBase -eq $PdcDN) { return New-TestLdapEntry $PdcDN @{ dNSHostName = 'dc1.hardenbox.labo' } }
                if ($Filter -like '*organizationalUnit*') { return $Set.Containers }
                if ($Filter -like '*crossRef*') { return New-TestLdapEntry 'CN=HARDENBOX,CN=Partitions' @{ nETBIOSName = 'HARDENBOX' } }
            }
            Mock Get-PSGPOLdapAccount { 'HARDENBOX\Administrator' }
            Mock Test-PSGPODomainAdministrator { $true }
            Mock Use-PSGPODomainConfiguration { }
            Mock Get-PSGPOConfigurationData { @{ Audit = @{} } }
        }

        It 'Reads the domain from its PDC emulator, found by the domain controller the name of the domain reaches' {
            $Read = Get-PSGPODirectory -SkipGpo -WarningVariable Warnings 3>$null
            $Read.Server | Should -Be 'dc1.hardenbox.labo'
            $Read.PdcEmulator | Should -Be 'dc1.hardenbox.labo'
            $Read.IsPdcEmulator() | Should -BeTrue
            @($script:Connected) | Should -Be @('hardenbox.labo', 'dc1.hardenbox.labo')
            @($Warnings | Where-Object { "$_" -like '*PDC emulator*' }) | Should -BeNullOrEmpty
            $Read.NetBiosName | Should -Be 'HARDENBOX'
            $Read.Account | Should -Be 'HARDENBOX\Administrator'
            @($Read.GetRootContainer().Children.Name) | Should -Contain 'Lyon'
        }

        It 'Reads from the domain controller -Server gives, even when it is not the PDC emulator' {
            $Read = Get-PSGPODirectory -SkipGpo -Server 'dc2.hardenbox.labo' 3>$null
            $Read.Server | Should -Be 'dc2.hardenbox.labo'
            $Read.PdcEmulator | Should -Be 'dc1.hardenbox.labo'
            $Read.IsPdcEmulator() | Should -BeFalse
        }

        It 'Reads from the domain controller found when the PDC emulator cannot be reached' {
            $script:Down = 'dc1.hardenbox.labo'
            $Read = Get-PSGPODirectory -SkipGpo -WarningVariable Warnings 3>$null
            $Read.Server | Should -Be 'dc2.hardenbox.labo'
            @($Warnings | Where-Object { "$_" -like 'The PDC emulator*' }) | Should -BeLike 'The PDC emulator of the domain, dc1.hardenbox.labo, cannot be read (*unavailable*): the domain is read from dc2.hardenbox.labo.'
        }

        It 'Reads a domain whose PDC emulator is not known from the domain controller found' {
            $Set.Domain.Attributes.Remove('fsmoroleowner')
            $Read = Get-PSGPODirectory -SkipGpo 3>$null
            $Read.Server | Should -Be 'dc2.hardenbox.labo'
            $Read.PdcEmulator | Should -BeNullOrEmpty
            $Read.IsPdcEmulator() | Should -BeTrue -Because 'nothing says another one is'
        }

        It 'Lists the domain controllers of the domain, the PDC emulator first' {
            Mock Invoke-PSGPOLdapSearch { New-TestLdapEntry 'CN=DC2' @{ dNSHostName = 'dc2.hardenbox.labo' }; New-TestLdapEntry 'CN=DC1' @{ dNSHostName = 'dc1.hardenbox.labo' } }
            $Directory = New-TestLdapDirectory
            $Directory.PdcEmulator = 'dc1.hardenbox.labo'
            @(Get-PSGPODomainController -Directory $Directory) | Should -Be @('dc1.hardenbox.labo', 'dc2.hardenbox.labo')
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter { $Filter -eq '(&(objectCategory=computer)(userAccountControl:1.2.840.113556.1.4.803:=8192))' }
        }
    }

    Describe 'Directory service of the domain controller' {
        It 'Is <Expected> for the vendor name "<Vendor>"' -ForEach @(
            @{ Vendor = 'Samba Team (https://www.samba.org)'; Expected = 'Samba AD' }
            @{ Vendor = ''; Expected = 'Active Directory' }
            @{ Vendor = $null; Expected = 'Active Directory' }
        ) {
            [GPOToolsLdapDirectory]::GetServerType($Vendor) | Should -Be $Expected
        }

    }

    Describe 'Commands of the system' {
        BeforeAll {
            $Pwsh = (Get-Process -Id $PID).Path
        }

        It 'Gives a prompt the end of input instead of waiting for the keyboard' {
            $Watch = [System.Diagnostics.Stopwatch]::StartNew()
            $Result = Invoke-PSGPONativeCommand -FilePath $Pwsh -ArgumentList '-NoProfile', '-Command', '$Line = [Console]::In.ReadLine(); "read: [$Line]"' -TimeoutSeconds 60
            $Result.ExitCode | Should -Be 0
            $Result.Output | Should -Be 'read: []'
            $Watch.Elapsed.TotalSeconds | Should -BeLessThan 30
        }

        It 'Stops a command that does not end in time' {
            $Watch = [System.Diagnostics.Stopwatch]::StartNew()
            { Invoke-PSGPONativeCommand -FilePath $Pwsh -ArgumentList '-NoProfile', '-Command', 'Start-Sleep -Seconds 60' -TimeoutSeconds 3 } |
                Should -Throw -ExpectedMessage '*did not end within 3 seconds: stopped.'
            $Watch.Elapsed.TotalSeconds | Should -BeLessThan 30
        }

        It 'Returns the exit code, the output and the errors, the arguments passed as they are' {
            $Result = Invoke-PSGPONativeCommand -FilePath $Pwsh -ArgumentList '-NoProfile', '-Command', '"one"; "two words"; [Console]::Error.WriteLine("bad thing"); exit 3'
            $Result.ExitCode | Should -Be 3
            $Result.Output | Should -Be @('one', 'two words')
            $Result.Error.Trim() | Should -Be 'bad thing'
        }

        It 'Never lets smbclient ask for a password' {
            Mock Get-Command { [pscustomobject]@{ Source = '/usr/bin/smbclient' } } -ParameterFilter { $Name -eq 'smbclient' }
            Mock Invoke-PSGPONativeCommand { [pscustomobject]@{ ExitCode = 0; Output = @('listed'); Error = '' } }
            $null = Invoke-PSGPOSmbClient -Server 'dc' -Share 'sysvol' -Command 'ls'
            # smbclient: Kerberos, and no --no-pass, with which it does not use the ticket.
            Should -Invoke Invoke-PSGPONativeCommand -Times 1 -Exactly -ParameterFilter { $FilePath -eq '/usr/bin/smbclient' -and $ArgumentList -notcontains '--no-pass' -and $ArgumentList -contains '--use-kerberos=required' }
        }

    }

    Describe 'LDAP errors' {
        It 'Explains <Case>' -ForEach @(
            @{ Case = 'wrong credentials'; Code = 49; Expected = '*user name or the password is wrong*' }
            @{ Case = 'an unreachable server'; Code = 81; Expected = '*cannot be reached*dc.test*port 389*' }
            @{ Case = 'a refused weak authentication'; Code = 8; Expected = '*stronger authentication*-UseSsl*' }
        ) {
            Add-Type -AssemblyName System.DirectoryServices.Protocols
            $Exception = [System.DirectoryServices.Protocols.LdapException]::new($Code, 'server message')
            Get-PSGPOLdapErrorMessage -Exception $Exception -Server 'dc.test' -Port 389 | Should -BeLike "LDAP connection to dc.test:389 failed: server message $Expected"
        }

        It 'Refuses to send a password over plain LDAP outside Windows' -Skip:$IsWindows {
            $Credential = [pscredential]::new('administrator', (ConvertTo-SecureString 'not-used' -AsPlainText -Force))
            { New-PSGPOLdapConnection -Server 'dc.test' -Credential $Credential } | Should -Throw -ExpectedMessage '*only sent over LDAPS*-UseSsl*kinit administrator*'
        }
    }

    Describe 'Get-PSGPODirectory against a domain controller' -Skip:(-not $LdapServer) {
        BeforeAll {
            $Directory = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
        }

        It 'Reads the domain of the domain controller' {
            $Directory | Should -BeOfType ([GPOToolsLdapDirectory])
            $Directory.Domain.DistinguishedName | Should -Match '^DC='
            $Directory.IsReadOnly | Should -BeFalse
        }

        It 'Names the directory service of the domain controller' {
            $Directory.ServerType | Should -BeIn 'Samba AD', 'Active Directory'
            $Directory.Source | Should -BeLike "read over LDAP from * ($($Directory.ServerType))"
            if ($Directory.ServerType -eq 'Samba AD') { $Directory.ServerVersion | Should -Match '^\d+\.\d+' }
        }

        It 'Reads the containers Active Directory Users and Computers shows, not those of the advanced view' {
            $Names = @($Directory.GetRootContainer().Children.Name)
            foreach ($Name in 'Builtin', 'Computers', 'Domain Controllers', 'Users') { $Names | Should -Contain $Name }
            $Names | Should -Not -Contain 'System' -Because 'shown only in the advanced view'
            $Directory.FindContainer("CN=Builtin,$($Directory.Domain.DistinguishedName)").Kind | Should -Be 'Builtin'
            $Directory.FindContainer("OU=Domain Controllers,$($Directory.Domain.DistinguishedName)").Kind | Should -Be 'OrganizationalUnit'
            $Directory.NetBiosName | Should -Not -BeNullOrEmpty
        }

        It 'Names the account it is read with, and its rights' {
            $Directory.Account | Should -Match '^[^\\]+\\[^\\]+$|^CN='
            # The tests run as a domain administrator: every right.
            $Directory.IsDomainAdministrator | Should -BeTrue -Because 'it changes the configuration of the domain'
            $Directory.GetRootContainer().CanCreate('organizationalUnit') | Should -BeTrue
            $Directory.FindContainer("CN=Users,$($Directory.Domain.DistinguishedName)").CanCreate('user') | Should -BeTrue
        }

        It 'Reads the objects of a container: the users and groups of CN=Users, the domain controllers, one level' {
            $DomainDn = $Directory.Domain.DistinguishedName
            $Users = @(Get-PSGPOObject -Directory $Directory -Container "CN=Users,$DomainDn")
            $Administrator = @($Users | Where-Object { $_ -is [GPOToolsUser] -and $_.ObjectSid -like '*-500' })[0]
            $Administrator | Should -Not -BeNullOrEmpty -Because 'the account of the administrator of the domain (RID 500)'
            $Administrator.ObjectClass | Should -Be 'user'
            $Administrator.ObjectGuid | Should -Match '^[0-9a-f]{8}-' -Because 'objectGUID is read as bytes'
            $Administrator.SamAccountName | Should -Not -BeNullOrEmpty
            $Administrator.WhenCreated | Should -Not -BeNullOrEmpty
            $Admins = @($Users | Where-Object { $_ -is [GPOToolsGroup] -and $_.ObjectSid -like '*-512' })[0]
            $Admins | Should -Not -BeNullOrEmpty -Because 'Domain Admins (RID 512)'
            $Admins.Scope | Should -Be ([GPOToolsGroupScope]::Global)
            $Admins.IsSecurity | Should -BeTrue
            @($Users | Where-Object { $_ -is [GPOToolsGroup] -and $_.Scope -eq 'Universal' -and $_.ObjectSid -like '*-519' }).Count | Should -Be 1 -Because 'Enterprise Admins is universal'
            @($Users.Name) | Should -Be @($Users.Name | Sort-Object) -Because 'by name'
            $Controllers = @(Get-PSGPOObject -Directory $Directory -Container "OU=Domain Controllers,$DomainDn" -Type Computer)
            $Controllers.Count | Should -BeGreaterThan 0
            @($Controllers | Where-Object IsDomainController).Count | Should -Be $Controllers.Count
            @($Controllers | Where-Object { $_.DnsHostName -eq $Directory.Server }).Count | Should -Be 1 -Because 'the domain controller read from is one of them'
            @(Get-PSGPOObject -Directory $Directory -Container $DomainDn) | Where-Object { $_.ObjectClass -in 'organizationalUnit', 'container', 'builtinDomain' } | Should -BeNullOrEmpty -Because 'the containers are those of the tree'
        }

        It 'Finds the objects of the domain by ambiguous name resolution: the types asked, the first ones only' {
            $Groups = @(Find-PSGPOObject -Directory $Directory -Name 'Domain' -Type Group)
            @($Groups | Where-Object { $_.ObjectSid -like '*-512' }).Count | Should -Be 1 -Because 'Domain Admins'
            @($Groups | Where-Object { $_ -isnot [GPOToolsGroup] }) | Should -BeNullOrEmpty
            $Administrator = @(Find-PSGPOObject -Directory $Directory -Name 'Administrator' -Type User | Where-Object { $_.ObjectSid -like '*-500' })
            $Administrator.Count | Should -Be 1
            $Administrator[0].DistinguishedName | Should -BeLike "*,CN=Users,$($Directory.Domain.DistinguishedName)"
            @(Find-PSGPOObject -Directory $Directory -Name 'Domain' -First 1 -WarningAction SilentlyContinue).Count | Should -Be 1
            @(Find-PSGPOObject -Directory $Directory -SearchBase "OU=Domain Controllers,$($Directory.Domain.DistinguishedName)" -Type Computer | Where-Object IsDomainController).Count | Should -BeGreaterThan 0
        }

        It 'Reads the properties of an account and of a group: every attribute, the primary group, the members' {
            $DomainDn = $Directory.Domain.DistinguishedName
            $Field = { param($Sheet, [string]$Page, [string]$Label) @($Sheet.GetPage($Page).Fields | Where-Object Label -EQ $Label)[0].Value }
            $Administrator = @(Get-PSGPOObject -Directory $Directory -Container "CN=Users,$DomainDn" -Type User | Where-Object { $_.ObjectSid -like '*-500' })[0]
            $Sheet = $Administrator | Get-PSGPOObjectProperty -Directory $Directory -Advanced
            $Sheet.ObjectClass | Should -Be 'user'
            $Sheet.Attributes['objectSid'] | Should -Be @($Administrator.ObjectSid) -Because 'read as bytes, shown as its text'
            $Sheet.Attributes['objectGUID'] | Should -Be @($Administrator.ObjectGuid)
            $Logon = @($Sheet.GetPage('Account').Fields | Where-Object Label -EQ 'User logon name (pre-Windows 2000)')[0]
            "$($Logon.Prefix)$($Logon.Value)" | Should -Be "$($Directory.NetBiosName)\$($Administrator.SamAccountName)" -Because 'the account after the NetBIOS name of the domain'
            & $Field $Sheet 'Object' 'Canonical name of object' | Should -Be "$($Directory.DomainName)/Users/$($Administrator.Name)"
            & $Field $Sheet 'Object' 'Created' | Should -Match '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$'
            & $Field $Sheet 'Account' 'Password last set' | Should -Match '^\d{4}-' -Because 'a FILETIME'
            $MemberOf = $Sheet.GetPage('Member Of')
            @($MemberOf.Items | Where-Object IsPrimary).Count | Should -Be 1 -Because 'Domain Users, found by its SID'
            $Admins = @(Get-PSGPOObject -Directory $Directory -Container "CN=Users,$DomainDn" -Type Group | Where-Object { $_.ObjectSid -like '*-512' })[0]
            @($MemberOf.Items.DistinguishedName) | Should -Contain $Admins.DistinguishedName
            $Sheet.Pages[-1].Name | Should -Be 'Attributes'
            $Group = Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName $Admins.DistinguishedName
            @($Group.GetPage('Members').Items.DistinguishedName) | Should -Contain $Administrator.DistinguishedName
            & $Field $Group 'General' 'Group scope' | Should -Be (Get-PSGPOText 'Global')
            & $Field $Group 'General' 'Group type' | Should -Be (Get-PSGPOText 'Security')
        }

        It 'Reads the permissions of the test OU in words: its owner, its own entries, those the domain passes on to it' {
            # Read only: nothing is written.
            $DomainDn = $Directory.Domain.DistinguishedName
            $Security = Get-PSGPOObjectSecurity -Directory $Directory -Identity "OU=OADUC Tests,$DomainDn"
            $Security.Owner | Should -Match '\\Domain Admins$'
            $Security.InheritanceEnabled | Should -BeTrue
            $Own = @($Security.Permissions | Where-Object { -not $_.IsInherited })
            @($Own | Where-Object { $_.Principal -eq 'NT AUTHORITY\Authenticated Users' }).Access | Should -Contain 'Read'
            @($Own | Where-Object { $_.Principal -eq 'BUILTIN\Account Operators' }).Access | Should -Contain 'Create User objects, Delete User objects'
            $Inherited = @($Security.Permissions | Where-Object IsInherited)
            $Inherited.Count | Should -BeGreaterThan 0
            @($Inherited | Where-Object { $_.InheritedFrom -ne $DomainDn }).Count | Should -Be 0 -Because 'they come from the domain'
            @($Inherited | Where-Object { $_.Principal -match '\\Enterprise Admins$' }).Access | Should -Contain 'Full control'
            @($Security.Permissions | Where-Object { $_.Access -match '^[0-9a-f]{8}-' -or $_.AppliesTo -match '[0-9a-f]{8}-' }).Count | Should -Be 0 -Because 'every GUID is named'
        }

        It 'Changes the permissions in the test OU: an entry added and removed, its owner, its inheritance' {
            # A unit of its own in OU=OADUC Tests (never Tier 0), a group of it the entry is for;
            # deleted after.
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Tests = "OU=OADUC Tests,$($Read.Domain.DistinguishedName)"
            $Connection = New-PSGPODirectoryConnection -Directory $Read
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Tests -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Tests, 'organizationalUnit'))
                }
            } finally {
                $Connection.Dispose()
            }
            $Unit = "OU=oaduc-test-permissions,$Tests"
            try {
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-permissions' -ProtectedFromAccidentalDeletion $false
                $null = New-PSGPOGroup -Directory $Read -Path $Unit -Name 'oaduc-test-helpdesk'
                $Added = Add-PSGPOObjectPermission -Directory $Read -Identity $Unit -Principal 'oaduc-test-helpdesk' -Rights ControlAccess -ObjectType 'Reset Password' `
                    -AppliesTo Descendants -InheritedObjectType user -PassThru
                $Added.Access | Should -Be 'Reset Password'
                $Added.Principal | Should -Match '\\oaduc-test-helpdesk$'
                $Own = @(Get-PSGPOObjectPermission -Directory $Read -Identity $Unit -Principal 'oaduc-test-helpdesk' -Explicit)
                $Own.Count | Should -Be 1 -Because 'read again from the domain controller'
                $Own[0].AppliesTo | Should -Be 'Descendant User objects'
                $Below = @(Get-PSGPOObjectPermission -Directory $Read -Identity "CN=oaduc-test-helpdesk,$Unit" -Principal 'oaduc-test-helpdesk')
                $Below[0].InheritedFrom | Should -Be $Unit -Because 'the domain controller passes it on'

                Set-PSGPOObjectOwner -Directory $Read -Identity $Unit -Owner $Read.Account
                (Get-PSGPOObjectSecurity -Directory $Read -Identity $Unit).Owner | Should -Be $Read.Account
                Set-PSGPOObjectOwner -Directory $Read -Identity $Unit -Owner 'Domain Admins'
                (Get-PSGPOObjectSecurity -Directory $Read -Identity $Unit).Owner | Should -Match '\\Domain Admins$'

                Disable-PSGPOObjectInheritance -Directory $Read -Identity $Unit -KeepInherited
                $Kept = Get-PSGPOObjectSecurity -Directory $Read -Identity $Unit
                $Kept.InheritanceEnabled | Should -BeFalse
                @($Kept.Permissions | Where-Object IsInherited).Count | Should -Be 0
                @($Kept.Permissions | Where-Object { $_.Principal -match '\\Enterprise Admins$' }).Count | Should -BeGreaterThan 0 -Because 'its inherited entries kept as its own'
                Enable-PSGPOObjectInheritance -Directory $Read -Identity $Unit
                $Again = Get-PSGPOObjectSecurity -Directory $Read -Identity $Unit
                $Again.InheritanceEnabled | Should -BeTrue
                @($Again.Permissions | Where-Object IsInherited).Count | Should -BeGreaterThan 0

                Remove-PSGPOObjectPermission -Directory $Read -Identity $Unit -Principal 'oaduc-test-helpdesk'
                @(Get-PSGPOObjectPermission -Directory $Read -Identity $Unit -Principal 'oaduc-test-helpdesk').Count | Should -Be 0

                # The delegation of control: tasks granted, found, taken back.
                Grant-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-helpdesk' -Task ResetUserPasswords, ModifyGroupMembership
                if ($Read.GetLapsSchema()) { Grant-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-helpdesk' -Task ReadLapsPasswords }
                $Found = @(Get-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-helpdesk')
                @($Found | Where-Object State -EQ 'Granted').Task | Should -Contain 'ResetUserPasswords'
                @($Found | Where-Object State -EQ 'Granted').Task | Should -Contain 'ModifyGroupMembership'
                if ($Read.GetLapsSchema()) { @($Found | Where-Object State -EQ 'Granted').Task | Should -Contain 'ReadLapsPasswords' }
                Revoke-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-helpdesk' -Task ResetUserPasswords, ModifyGroupMembership, ReadLapsPasswords
                @(Get-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-helpdesk').Count | Should -Be 0
            } finally {
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing) {
                        $Request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Unit)
                        [void]$Request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
                        [void]$Connection.SendRequest($Request)
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Grants a role in the test OU, finds it granted then partial, says who holds what, and takes it back' {
            # The role is defined for this session only (the configuration of the domain in SYSVOL
            # is not written); a unit of its own in OU=OADUC Tests, deleted after.
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Tests = "OU=OADUC Tests,$($Read.Domain.DistinguishedName)"
            $Connection = New-PSGPODirectoryConnection -Directory $Read
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Tests -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Tests, 'organizationalUnit'))
                }
            } finally {
                $Connection.Dispose()
            }
            $Unit = "OU=oaduc-test-roles,$Tests"
            Use-PSGPODomainConfiguration -Directory $Read
            $Before = $script:PSGPOConfigurationState.Override
            try {
                $Override = @{}
                foreach ($Key in $Before.Keys) { $Override[$Key] = $Before[$Key] }
                $Override.Delegation = @{ Roles = @(@{ Name = 'HGPM Test Helpdesk'; Tasks = @('ResetUserPasswords', 'UnlockUsers')
                            Permissions = @(@{ rights = 'ReadProperty', 'WriteProperty'; objectType = 'mail'; appliesTo = 'Descendants'; inheritedObjectType = 'user' }) }) }
                $script:PSGPOConfigurationState.Override = $Override
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-roles' -ProtectedFromAccidentalDeletion $false
                $null = New-PSGPOGroup -Directory $Read -Path $Unit -Name 'oaduc-test-holder'
                $Granted = @(Grant-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-holder' -Role 'HGPM Test Helpdesk' -PassThru | Where-Object { $_ -is [GPOToolsRoleAssignment] })
                $Granted.State | Should -Be 'Granted'
                $Found = @(Get-PSGPORoleAssignment -Directory $Read -SearchBase $Unit)
                $Found.Role | Should -Be 'HGPM Test Helpdesk' -Because 'read again from the domain controller'
                $Found.State | Should -Be 'Granted'
                $Found.Principal | Should -Match '\\oaduc-test-holder$'
                @(Get-PSGPOObjectPermission -Directory $Read -Identity $Unit -Principal 'oaduc-test-holder' -Explicit).Access | Should -Contain 'Read and write mail'

                # An entry of the role taken back by hand: partial, the drift; its tasks then said too.
                Revoke-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-holder' -Task UnlockUsers
                $Drift = @(Get-PSGPORoleAssignment -Directory $Read -SearchBase $Unit)
                $Drift.State | Should -Be 'Partial'
                $Drift.Missing | Should -Be 1
                $Report = @(Read-PSGPODelegationReport -Directory $Read -SearchBase $Unit)
                @($Report | ForEach-Object { "$($_.Kind) $($_.Name) $($_.State)" }) | Should -Be @('Role HGPM Test Helpdesk Partial', 'Task ResetUserPasswords Granted')
                Grant-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-holder' -Role 'HGPM Test Helpdesk'
                (Get-PSGPORoleAssignment -Directory $Read -SearchBase $Unit).State | Should -Be 'Granted' -Because 'the missing entry granted again'
                Revoke-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-holder' -Role 'HGPM Test Helpdesk'
                @(Get-PSGPORoleAssignment -Directory $Read -SearchBase $Unit).Count | Should -Be 0
                @(Get-PSGPOObjectPermission -Directory $Read -Identity $Unit -Principal 'oaduc-test-holder' -Explicit).Count | Should -Be 0
            } finally {
                $script:PSGPOConfigurationState.Override = $Before
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing) {
                        $Request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Unit)
                        [void]$Request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
                        [void]$Connection.SendRequest($Request)
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Grants the predefined roles of a tiered administration in the test OU, each one found granted, and takes them back' {
            # Their entries made with the schema of the forest (BitLocker recovery, the LAPS of the lab),
            # written by the domain controller and read again; the roles defined for this session only
            # (the configuration of the domain in SYSVOL is not written); a unit of its own in
            # OU=OADUC Tests, deleted after.
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Tests = "OU=OADUC Tests,$($Read.Domain.DistinguishedName)"
            $Connection = New-PSGPODirectoryConnection -Directory $Read
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Tests -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Tests, 'organizationalUnit'))
                }
            } finally {
                $Connection.Dispose()
            }
            $Unit = "OU=oaduc-test-tiering,$Tests"
            $Names = @('User accounts', 'Groups', 'Computers', 'Contact managers', 'Domain join', 'BitLocker recovery')
            if ($Read.GetLapsSchema()) { $Names += 'LAPS expiration' }
            $Roles = @(Get-PSGPODelegationRolePreset -Directory $Read | Where-Object { $_.Name -in $Names })
            @($Roles.Name) | Should -Be $Names -Because 'the schema of the forest names what they give'
            Use-PSGPODomainConfiguration -Directory $Read
            $Before = $script:PSGPOConfigurationState.Override
            try {
                $Override = @{}
                foreach ($Key in $Before.Keys) { $Override[$Key] = $Before[$Key] }
                $Override.Delegation = @{ Roles = [object[]]@(foreach ($Role in $Roles) { ConvertTo-PSGPODelegationRoleData -Role $Role }) }
                $script:PSGPOConfigurationState.Override = $Override
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-tiering' -ProtectedFromAccidentalDeletion $false
                $null = New-PSGPOGroup -Directory $Read -Path $Unit -Name 'oaduc-test-tier-grp'
                Grant-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-tier-grp' -Role $Names
                $Found = @(Get-PSGPORoleAssignment -Directory $Read -SearchBase $Unit)
                @($Found | ForEach-Object { "$($_.Role) $($_.State)" }) | Should -Be @($Names | ForEach-Object { "$_ Granted" }) -Because 'read again from the domain controller'
                @(Get-PSGPOObjectPermission -Directory $Read -Identity $Unit -Principal 'oaduc-test-tier-grp' -Explicit).Access | Should -Contain 'Reset Password'
                Revoke-PSGPODelegation -Directory $Read -Identity $Unit -Principal 'oaduc-test-tier-grp' -Role $Names
                @(Get-PSGPORoleAssignment -Directory $Read -SearchBase $Unit).Count | Should -Be 0
                @(Get-PSGPOObjectPermission -Directory $Read -Identity $Unit -Principal 'oaduc-test-tier-grp' -Explicit).Count | Should -Be 0
            } finally {
                $script:PSGPOConfigurationState.Override = $Before
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing) {
                        $Request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Unit)
                        [void]$Request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
                        [void]$Connection.SendRequest($Request)
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Reads what a delegated account manages in the test OU: the unit of its users, the users there, not the rest' {
            # Seen as a group of the test OU would see it (its SID): the DACLs read in one search
            # per container. A unit of its own in OU=OADUC Tests, deleted after.
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Tests = "OU=OADUC Tests,$($Read.Domain.DistinguishedName)"
            $Connection = New-PSGPODirectoryConnection -Directory $Read
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Tests -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Tests, 'organizationalUnit'))
                }
            } finally {
                $Connection.Dispose()
            }
            $Unit = "OU=oaduc-test-managed,$Tests"
            try {
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-managed' -ProtectedFromAccidentalDeletion $false
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Unit -Name 'users' -ProtectedFromAccidentalDeletion $false
                $Group = New-PSGPOGroup -Directory $Read -Path $Unit -Name 'oaduc-test-delegated'
                $null = New-PSGPOUser -Directory $Read -Path "OU=users,$Unit" -Name 'HGPM Managed User' -SamAccountName 'oaduc-test-mgd'
                Grant-PSGPODelegation -Directory $Read -Identity "OU=users,$Unit" -Principal 'oaduc-test-delegated' -Task ResetUserPasswords
                $Seen = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
                # A user of the domain, member of the group delegated.
                $Seen.ManagerSids = [string[]]@("$($Group.ObjectSid -replace '-\d+$', '')-999999", $Group.ObjectSid)
                $Units = @($Seen.FindObject($Unit), $Seen.FindObject("OU=users,$Unit"))
                $Objects = @($Seen.GetObjects("OU=users,$Unit", $false)) + @($Seen.GetObjects($Unit, $false))
                $Seen.ReadManagedState(@($Units) + @($Objects))
                $Units[0].IsManaged | Should -BeFalse -Because 'nothing is delegated on it'
                $Units[1].IsManaged | Should -BeTrue -Because 'its users are delegated'
                ($Objects | Where-Object Name -EQ 'HGPM Managed User').IsManaged | Should -BeTrue -Because 'its password is delegated'
                ($Objects | Where-Object Name -EQ 'oaduc-test-delegated').IsManaged | Should -BeFalse
            } finally {
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing) {
                        $Request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Unit)
                        [void]$Request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
                        [void]$Connection.SendRequest($Request)
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Reads the DNS zones of the domain and the records of its zone, as its DNS server answers them' {
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Zones = @(Get-PSGPODnsZone -Directory $Read)
            $Zone = @($Zones | Where-Object { $_.Name -eq $Read.DomainName })[0]
            $Zone | Should -Not -BeNullOrEmpty -Because 'the zone of the domain is integrated in Active Directory'
            $Zone.Partition | Should -Be 'Domain'
            $Zone.Kind | Should -Be 'Forward'
            @($Zones | Where-Object { $_.Name -eq "_msdcs.$($Read.DomainName)" }).Partition | Should -Be 'Forest'
            $Records = @(Get-PSGPODnsRecord -Directory $Read -Zone $Zone)
            $Soa = @($Records | Where-Object Type -EQ 'SOA')[0]
            $Soa.Name | Should -Be '@'
            $Soa.PrimaryServer | Should -Not -BeNullOrEmpty
            $Ldap = @($Records | Where-Object { $_.Name -eq '_ldap._tcp' -and $_.Type -eq 'SRV' })
            @($Ldap.Port) | Should -Contain 389
            @($Ldap.Target | ForEach-Object { $_.ToLowerInvariant() }) | Should -Contain $env:PSGPOTOOLS_TEST_LDAP_SERVER.ToLowerInvariant() -Because 'the domain controller read is a domain controller of its domain'
            # The serial of the SOA as the DNS server answers it (dig on Linux, Resolve-DnsName on Windows).
            $Answer = if (Get-Command Resolve-DnsName -ErrorAction SilentlyContinue) {
                @(Resolve-DnsName -Name $Zone.Name -Type SOA -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER -DnsOnly | Where-Object Type -EQ 'SOA')[0].SerialNumber
            } elseif (Get-Command dig -ErrorAction SilentlyContinue) {
                @(("$(dig +short SOA $Zone.Name "@$($env:PSGPOTOOLS_TEST_LDAP_SERVER)")".Trim() -split '\s+'))[2]
            }
            if ($Answer) { [uint32]$Answer | Should -Be $Soa.SerialNumber -Because 'the DNS server serves the zone the directory keeps' }
        }

        It 'Creates the test zones oaduc-tests of the domain and 0.99.10.in-addr.arpa, writes their records as the DNS server answers them, deletes them' {
            # Allowed by the user (2026-11-27): zones of their own, created, written and deleted at the
            # end; nothing in the real zones (10.99.0.0/24 is a network of no lab). The DNS server of
            # Samba AD answers a change at once; that of Windows once it reads the directory again
            # (3 minutes by default): there only the directory is checked.
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Name = "oaduc-tests.$($Read.DomainName)"
            $Reverse = '0.99.10.in-addr.arpa'
            $Server = $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Ask = if ((Get-Command dig -ErrorAction SilentlyContinue) -and -not (Test-PSGPOWindowsDnsServer -Directory $Read)) { { param($Type, $Query) @(dig +short $Type $Query "@$Server" | Where-Object { $_ } | Sort-Object) } }
            foreach ($Left in $Name, $Reverse) { if (Get-PSGPODnsZone -Directory $Read -Name $Left) { Remove-PSGPODnsZone -Directory $Read -Zone $Left -Confirm:$false 3>$null } }
            try {
                $Zone = New-PSGPODnsZone -Directory $Read -Name $Name -DynamicUpdate None -PassThru 3>$null
                $Zone.DistinguishedName | Should -Be "DC=$Name,CN=MicrosoftDNS,DC=DomainDnsZones,$($Read.Domain.DistinguishedName)"
                $null = New-PSGPODnsZone -Directory $Read -NetworkId '10.99.0.0/24' -DynamicUpdate None 3>$null
                $Found = @(Get-PSGPODnsZone -Directory (Get-PSGPODirectory -SkipGpo -Server $Server) -Name $Name)[0]
                @($Found.Partition, $Found.Kind, $Found.ZoneType, $Found.DynamicUpdate, $Found.AgingEnabled) | Should -Be @('Domain', 'Forward', 'Primary', 'None', $false) -Because 'read again from the domain controller'

                $null = Add-PSGPODnsRecord -Directory $Read -Zone $Name -Name 'www' -Type A -Data '10.99.0.80' -TimeToLive 300 -CreatePtr 3>$null
                $null = Add-PSGPODnsRecord -Directory $Read -Zone $Name -Name 'www' -Type A -Data '10.99.0.81' -TimeToLive 300 3>$null
                $null = Add-PSGPODnsRecord -Directory $Read -Zone $Name -Name 'intranet' -Type CNAME -Data "www.$Name" 3>$null
                $null = Add-PSGPODnsRecord -Directory $Read -Zone $Name -Name '@' -Type MX -Data "mail.$Name" -Preference 10 3>$null
                $null = Add-PSGPODnsRecord -Directory $Read -Zone $Name -Name '@' -Type TXT -Data 'v=spf1 -all' 3>$null
                $null = Add-PSGPODnsRecord -Directory $Read -Zone $Name -Name '_sip._tcp' -Type SRV -Data "sip.$Name" -Weight 5 -Port 5060 3>$null
                $null = Add-PSGPODnsRecord -Directory $Read -Zone $Name -Name 'six' -Type AAAA -Data 'fd00:99::80' -AgeRecord 3>$null
                { Add-PSGPODnsRecord -Directory $Read -Zone $Name -Name 'www' -Type CNAME -Data "intranet.$Name" 3>$null } | Should -Throw '*may not share its name*'
                Get-PSGPODnsRecord -Directory $Read -Zone $Name -Name 'www' -Type A | Where-Object Address -EQ '10.99.0.81' | Set-PSGPODnsRecord -Directory $Read -Data '10.99.0.82' -UpdatePtr 3>$null
                Get-PSGPODnsRecord -Directory $Read -Zone $Name -Name 'six' | Remove-PSGPODnsRecord -Directory $Read -Confirm:$false 3>$null

                $Again = Get-PSGPODirectory -SkipGpo -Server $Server
                $Records = @(Get-PSGPODnsRecord -Directory $Again -Zone $Name)
                # Sorted both alike: the culture of Linux and of Windows sort _ and @ otherwise.
                @($Records | Where-Object Type -NE 'SOA' | ForEach-Object { "$($_.Name) $($_.Type) $($_.Data) $($_.TimeToLive)" } | Sort-Object) | Should -Be @(@(
                        "@ MX [10] mail.$Name. 3600", "@ NS $($Read.Server.ToLowerInvariant()). 3600", '@ TXT v=spf1 -all 3600', "_sip._tcp SRV [0][5][5060] sip.$Name. 3600"
                        "intranet CNAME www.$Name. 3600", 'www A 10.99.0.80 300', 'www A 10.99.0.82 300') | Sort-Object) -Because 'six is deleted with its last record'
                $Soa = @($Records | Where-Object Type -EQ 'SOA')[0]
                $Soa.SerialNumber | Should -Be 10 -Because 'created at 1, then 7 records added, one changed, one deleted'
                @(Get-PSGPODnsRecord -Directory $Again -Zone $Reverse | Where-Object Type -EQ 'PTR' | ForEach-Object { "$($_.Name) $($_.Data)" }) | Should -Be @("80 www.$Name.", "82 www.$Name.")
                if ($Ask) {
                    & $Ask A "www.$Name" | Should -Be @('10.99.0.80', '10.99.0.82') -Because 'the DNS server answers the records written over LDAP'
                    & $Ask CNAME "intranet.$Name" | Should -Be "www.$Name."
                    & $Ask MX $Name | Should -Be "10 mail.$Name."
                    & $Ask TXT $Name | Should -Be '"v=spf1 -all"'
                    & $Ask SRV "_sip._tcp.$Name" | Should -Be "0 5 5060 sip.$Name."
                    & $Ask AAAA "six.$Name" | Should -BeNullOrEmpty
                    & $Ask PTR '82.0.99.10.in-addr.arpa' | Should -Be "www.$Name."
                    @((& $Ask SOA $Name) -split '\s+')[2] | Should -Be '10'
                }

                # Its permissions, as those of any object: an entry for the DNS administrators of the
                # domain set on the zone, inherited by its nodes, then removed.
                $ZoneDn = "DC=$Name,CN=MicrosoftDNS,DC=DomainDnsZones,$($Read.Domain.DistinguishedName)"
                (Get-PSGPOObjectSecurity -Directory $Read -Identity $ZoneDn).Permissions.Count | Should -BeGreaterThan 0
                Add-PSGPOObjectPermission -Directory $Read -Identity $ZoneDn -Principal 'Domain Admins' -Rights GenericAll -AppliesTo Descendants -InheritedObjectType dnsNode -Confirm:$false
                @(Get-PSGPOObjectPermission -Directory (Get-PSGPODirectory -SkipGpo -Server $Server) -Identity "DC=www,$ZoneDn" | Where-Object { $_.IsInherited -and $_.InheritedFrom -eq $ZoneDn -and $_.Access -eq 'Full control' }).Count | Should -Be 1 -Because 'the domain controller passes it to the nodes'
                Get-PSGPOObjectPermission -Directory $Read -Identity $ZoneDn -Explicit | Where-Object { $_.InheritedObjectType -eq 'dnsNode' } | Remove-PSGPOObjectPermission -Directory $Read -Confirm:$false
                @(Get-PSGPOObjectPermission -Directory $Read -Identity $ZoneDn -Explicit | Where-Object InheritedObjectType -EQ 'dnsNode') | Should -BeNullOrEmpty
                # Its delegation: the records of the zone to the administrators of the domain, read back, taken back.
                @(Grant-PSGPODelegation -Directory $Read -Identity $ZoneDn -Principal 'Domain Admins' -Task ManageDnsRecords -PassThru | ForEach-Object { "$($_.Task) $($_.State)" }) | Should -Be @('ManageDnsRecords Granted')
                @(Get-PSGPODelegation -Directory (Get-PSGPODirectory -SkipGpo -Server $Server) -Identity $ZoneDn).Task | Should -Be @('ManageDnsRecords')
                Revoke-PSGPODelegation -Directory $Read -Identity $ZoneDn -Principal 'Domain Admins' -Task ManageDnsRecords
                @(Get-PSGPODelegation -Directory $Read -Identity $ZoneDn) | Should -BeNullOrEmpty

                $null = Set-PSGPODnsZone -Directory $Read -Zone $Name -DynamicUpdate Secure -AgingEnabled $true -MinimumTimeToLive 300 3>$null
                $Again = Get-PSGPODirectory -SkipGpo -Server $Server
                $Found = @(Get-PSGPODnsZone -Directory $Again -Name $Name)[0]
                @($Found.DynamicUpdate, $Found.AgingEnabled, $Found.NoRefreshInterval) | Should -Be @('Secure', $true, 168)
                $Soa = @(Get-PSGPODnsRecord -Directory $Again -Zone $Name -Type SOA)[0]
                @($Soa.SerialNumber, $Soa.MinimumTimeToLive) | Should -Be @(11, 300)
                if ($Ask) { @((& $Ask SOA $Name) -split '\s+')[2, 6] | Should -Be @('11', '300') }

                Remove-PSGPODnsZone -Directory $Read -Zone $Name -Confirm:$false 3>$null
                Remove-PSGPODnsZone -Directory $Read -Zone $Reverse -Confirm:$false 3>$null
                @(Get-PSGPODnsZone -Directory (Get-PSGPODirectory -SkipGpo -Server $Server) -Name 'oaduc-tests.*', $Reverse) | Should -BeNullOrEmpty
                if ($Ask) { & $Ask A "www.$Name" | Should -BeNullOrEmpty -Because 'the DNS server no longer serves it' }
            } finally {
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    foreach ($Partition in "DC=DomainDnsZones,$($Read.Domain.DistinguishedName)") {
                        foreach ($Left in $Name, $Reverse) {
                            $Dn = "DC=$Left,CN=MicrosoftDNS,$Partition"
                            if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Dn -Scope Base -Attribute 'name' -AllowMissing) {
                                $Request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Dn)
                                [void]$Request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
                                [void]$Connection.SendRequest($Request)
                            }
                        }
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Knows the GUIDs of the schema as the forest defines them' {
            # The table of a directory in memory, against the schema and the extended rights of the
            # domain controller: the same GUIDs for the same names (Samba AD names some extended
            # rights otherwise, and has no Validated write to computer attributes).
            $Live = New-PSGPOSchemaGuidName -Entry @(Read-PSGPOLdapSchemaGuidEntry -Directory $Directory)
            $Wrong = foreach ($Line in $script:PSGPOSchemaGuidTable) {
                $Guid, $Kind, $Name = $Line.Split('|')
                if ($Guid -eq '9b026da6-0d3c-465c-8bee-5199d7165cba' -and -not $Live.ContainsKey([guid]$Guid)) { continue }
                $Found = $Live[[guid]$Guid]
                if (-not $Found -or -not $Found.ContainsKey($Kind)) { "$Kind $Name ($Guid) missing"; continue }
                if ($Kind -in 'Class', 'Attribute' -and $Found[$Kind] -cne $Name) { "$Kind $Name ($Guid) is $($Found[$Kind])" }
            }
            @($Wrong) | Should -BeNullOrEmpty
        }

        It 'Reads the password policies of the domain, and generates passwords as long as the policy of an account asks' {
            $Store = Get-PSGPOPasswordPolicyStore -Directory $Directory
            $Store | Should -BeOfType ([GPOToolsLdapPasswordPolicyStore])
            $Store.DomainPolicy.MinPasswordLength | Should -BeGreaterThan 0
            [object]::ReferenceEquals((Get-PSGPOPasswordPolicyStore -Directory $Directory), $Store) | Should -BeTrue -Because 'read once'
            (Get-PSGPODefaultPasswordPolicy -Directory $Directory).MinPasswordLength | Should -Be $Store.DomainPolicy.MinPasswordLength
            @(Get-PSGPOFineGrainedPasswordPolicy -Directory $Directory).Count | Should -Be $Store.Policies.Count
            $Administrator = @(Get-PSGPOObject -Directory $Directory -Container "CN=Users,$($Directory.Domain.DistinguishedName)" -Type User | Where-Object { $_.ObjectSid -like '*-500' })[0]
            $Resultant = Get-PSGPOResultantPasswordPolicy -Directory $Directory -Identity $Administrator.DistinguishedName
            $Resultant.Source | Should -Be 'DomainController' -Because 'the domain controller says which PSO it applies (msDS-ResultantPSO)'
            $Resultant.Settings.MinPasswordLength | Should -BeGreaterThan 0
            (New-PSGPOPassword -Directory $Directory -Identity $Administrator.DistinguishedName).Length | Should -BeGreaterOrEqual $Resultant.Settings.MinPasswordLength
            (New-PSGPOPassword -Directory $Directory -Kind Passphrase).Length | Should -BeGreaterOrEqual $Store.DomainPolicy.MinPasswordLength
        }

        It 'Makes the objects of New in the test OU: an organizational unit protected, a user with its password, a group, a computer, a contact' {
            # Made in an organizational unit of its own below OU=OADUC Tests (never Tier 0), deleted
            # after, its protection removed first.
            $Tests = "OU=OADUC Tests,$($Directory.Domain.DistinguishedName)"
            $Connection = New-PSGPODirectoryConnection -Directory $Directory
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Tests -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Tests, 'organizationalUnit'))
                }
            } finally {
                $Connection.Dispose()
            }
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Unit = "OU=oaduc-test-new,$Tests"
            try {
                $Made = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-new' -Description 'Made by the tests of HGPM'
                $Made.DistinguishedName | Should -Be $Unit
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try { Test-PSGPODeletionProtection -Descriptor (Get-PSGPODomainSecurityDescriptor -Connection $Connection -DistinguishedName $Unit) | Should -BeTrue } finally { $Connection.Dispose() }

                $Generated = New-PSGPOUser -Directory $Read -Path $Unit -Name 'HGPM Test User' -GivenName 'HGPM' -Surname 'Test' -SamAccountName 'oaduc-test-new' -GeneratePassword -ChangePasswordAtLogon
                $Generated.Password.Length | Should -BeGreaterOrEqual (Get-PSGPODefaultPasswordPolicy -Directory $Read).MinPasswordLength
                $User = $Read.ReadAttributes("CN=HGPM Test User,$Unit")
                ([int]$User['userAccountControl'][0] -band 0x2) | Should -Be 0 -Because 'enabled once it has its password'
                $User['pwdLastSet'] | Should -Be @('0')
                $User['userPrincipalName'] | Should -Be @("oaduc-test-new@$($Read.DomainName)")
                $Short = [securestring]::new()
                foreach ($Character in 'Kp7#'.ToCharArray()) { $Short.AppendChar($Character) }
                New-PSGPOUser -Directory $Read -Path $Unit -Name 'HGPM Short' -SamAccountName 'oaduc-test-short' -AccountPassword $Short -ErrorVariable Refused -ErrorAction SilentlyContinue
                "$Refused" | Should -BeLike '*The password of HGPM Short was refused*'
                { $Read.ReadAttributes("CN=HGPM Short,$Unit") } | Should -Throw '*not in the directory*' -Because 'the user is deleted again'

                $Group = New-PSGPOGroup -Directory $Read -Path $Unit -Name 'oaduc-test-group' -GroupScope DomainLocal -GroupCategory Distribution
                $Group.Scope | Should -Be ([GPOToolsGroupScope]::DomainLocal)
                $Group.IsSecurity | Should -BeFalse
                $Computer = New-PSGPOComputer -Directory $Read -Path $Unit -Name 'oaduc-test-pc'
                $Computer.SamAccountName | Should -Be 'HGPM-TEST-PC$'
                $Contact = New-PSGPOContact -Directory $Read -Path $Unit -Name 'HGPM Test Contact' -EmailAddress 'contact@example.com'
                $Contact | Should -BeOfType ([GPOToolsContact])
                @(Get-PSGPOObject -Directory $Read -Container $Unit).Count | Should -Be 4
            } finally {
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    foreach ($Entry in @(Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope OneLevel -Attribute 'cn' -AllowMissing)) {
                        [void]$Connection.SendRequest([System.DirectoryServices.Protocols.DeleteRequest]::new($Entry.DistinguishedName))
                    }
                    if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing) {
                        Set-PSGPODomainDeletionProtection -Connection $Connection -DistinguishedName $Unit -Protected $false
                        [void]$Connection.SendRequest([System.DirectoryServices.Protocols.DeleteRequest]::new($Unit))
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Renames, moves, protects and deletes in the test OU: a protected unit refused, then deleted with what it holds' {
            $Tests = "OU=OADUC Tests,$($Directory.Domain.DistinguishedName)"
            $Connection = New-PSGPODirectoryConnection -Directory $Directory
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Tests -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Tests, 'organizationalUnit'))
                }
            } finally {
                $Connection.Dispose()
            }
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Moving = "OU=oaduc-test-moving,$Tests"
            $Kept = "OU=oaduc-test-kept,$Tests"
            try {
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-moving' -ProtectedFromAccidentalDeletion $false
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-kept'
                $null = New-PSGPOContact -Directory $Read -Path $Moving -Name 'HGPM Test Contact'
                (Rename-PSGPOObject -Directory $Read -Identity "CN=HGPM Test Contact,$Moving" -NewName 'HGPM Contact Renamed' -PassThru).DistinguishedName | Should -Be "CN=HGPM Contact Renamed,$Moving"
                (Move-PSGPOObject -Directory $Read -Identity "CN=HGPM Contact Renamed,$Moving" -TargetPath $Kept -PassThru).DistinguishedName | Should -Be "CN=HGPM Contact Renamed,$Kept"
                @(Get-PSGPOObject -Directory $Read -Container $Kept).Name | Should -Be @('HGPM Contact Renamed')
                $Read.TestDeletionProtection($Read.FindContainer($Kept)) | Should -BeTrue
                Remove-PSGPOObject -Directory $Read -Identity $Kept -Recursive -Confirm:$false -ErrorVariable Protected -ErrorAction SilentlyContinue
                "$Protected" | Should -BeLike '*oaduc-test-kept is protected from accidental deletion*'
                Remove-PSGPOObject -Directory $Read -Identity $Moving -Confirm:$false
                $Read.FindContainer($Moving) | Should -BeNullOrEmpty
                Set-PSGPOObject -Directory $Read -Identity $Kept -ProtectedFromAccidentalDeletion $false
                $Read.TestDeletionProtection($Read.FindContainer($Kept)) | Should -BeFalse
                Remove-PSGPOObject -Directory $Read -Identity $Kept -Confirm:$false -ErrorVariable Holds -ErrorAction SilentlyContinue
                "$Holds" | Should -BeLike '*contains other objects*'
                Remove-PSGPOObject -Directory $Read -Identity $Kept -Recursive -Confirm:$false
                { $Read.ReadAttributes($Kept) } | Should -Throw '*not in the directory*' -Because 'deleted with what it holds'
            } finally {
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    foreach ($Unit in $Moving, $Kept) {
                        if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing) {
                            Set-PSGPODomainDeletionProtection -Connection $Connection -DistinguishedName $Unit -Protected $false
                            $Request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Unit)
                            [void]$Request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
                            [void]$Connection.SendRequest($Request)
                        }
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Changes the members of the groups of the test OU: added, refused by the scope, read by the properties, removed' {
            $Tests = "OU=OADUC Tests,$($Directory.Domain.DistinguishedName)"
            $Connection = New-PSGPODirectoryConnection -Directory $Directory
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Tests -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Tests, 'organizationalUnit'))
                }
            } finally {
                $Connection.Dispose()
            }
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Unit = "OU=oaduc-test-groups,$Tests"
            try {
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-groups' -ProtectedFromAccidentalDeletion $false
                $Global = New-PSGPOGroup -Directory $Read -Path $Unit -Name 'oaduc-test-gg'
                $Local = New-PSGPOGroup -Directory $Read -Path $Unit -Name 'oaduc-test-dl' -GroupScope DomainLocal
                $User = New-PSGPOUser -Directory $Read -Path $Unit -Name 'HGPM Test Member' -SamAccountName 'oaduc-test-mbr'
                @(Add-PSGPOGroupMember -Directory $Read -Identity $Local.DistinguishedName -Members $User.DistinguishedName, $Global.DistinguishedName -PassThru).Count | Should -Be 2
                @(Add-PSGPOGroupMember -Directory $Read -Identity $Local.DistinguishedName -Members $User.DistinguishedName -PassThru) | Should -BeNullOrEmpty -Because 'a member already'
                @((Get-PSGPOObjectProperty -Directory $Read -DistinguishedName $Local.DistinguishedName).GetPage('Members').Items.Name) | Should -Be @('HGPM Test Member', 'oaduc-test-gg')
                $Read.ReadAttributes($User.DistinguishedName)['memberOf'] | Should -Contain $Local.DistinguishedName -Because 'the domain controller keeps memberOf'
                Add-PSGPOGroupMember -Directory $Read -Identity $Global.DistinguishedName -Members $Local.DistinguishedName -ErrorVariable Refused -ErrorAction SilentlyContinue
                "$Refused" | Should -BeLike '*a global group holds users, computers and global groups*'
                @(Remove-PSGPOGroupMember -Directory $Read -Identity $Local.DistinguishedName -Members $User.DistinguishedName -Confirm:$false -PassThru).Count | Should -Be 1
                @((Get-PSGPOObjectProperty -Directory $Read -DistinguishedName $Local.DistinguishedName).GetPage('Members').Items.Name) | Should -Be @('oaduc-test-gg')
                Remove-PSGPOGroupMember -Directory $Read -Identity "CN=Domain Users,CN=Users,$($Read.Domain.DistinguishedName)" -Members $User.DistinguishedName -Confirm:$false -ErrorVariable Primary -ErrorAction SilentlyContinue
                "$Primary" | Should -BeLike '*is the primary group of HGPM Test Member*'
            } finally {
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing) {
                        $Request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Unit)
                        [void]$Request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
                        [void]$Connection.SendRequest($Request)
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Creates, changes, applies and deletes a test PSO, applied to accounts of the test OU only' {
            # Allowed by the user (2026-11-25): one PSO, oaduc-test-pso, of a precedence after the
            # real ones, applied only to a group and a user of an organizational unit of its own below
            # OU=OADUC Tests, deleted at the end. Not protected from accidental deletion: the
            # protection would add a deny entry to the Password Settings Container.
            $Tests = "OU=OADUC Tests,$($Directory.Domain.DistinguishedName)"
            $Connection = New-PSGPODirectoryConnection -Directory $Directory
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Tests -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Tests, 'organizationalUnit'))
                }
            } finally {
                $Connection.Dispose()
            }
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Unit = "OU=oaduc-test-pso,$Tests"
            $Name = 'oaduc-test-pso'
            $Pso = "CN=$Name,CN=Password Settings Container,CN=System,$($Read.Domain.DistinguishedName)"
            try {
                if (Get-PSGPOFineGrainedPasswordPolicy -Directory $Read -Name $Name) { Remove-PSGPOFineGrainedPasswordPolicy -Directory $Read -Name $Name -Confirm:$false }
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-pso' -ProtectedFromAccidentalDeletion $false
                $Group = New-PSGPOGroup -Directory $Read -Path $Unit -Name 'oaduc-test-pso-gg'
                $User = New-PSGPOUser -Directory $Read -Path $Unit -Name 'HGPM Test PSO' -SamAccountName 'oaduc-test-psou'
                $null = Add-PSGPOGroupMember -Directory $Read -Identity $Group.DistinguishedName -Members $User.DistinguishedName
                $New = New-PSGPOFineGrainedPasswordPolicy -Directory $Read -Name $Name -Precedence 9999 -MinPasswordLength 21 -Description 'HGPM tests: deleted at once' -ProtectedFromAccidentalDeletion $false -AppliesTo $Group.DistinguishedName
                $New.DistinguishedName | Should -Be $Pso
                $Again = Get-PSGPOFineGrainedPasswordPolicy -Directory (Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER) -Name $Name
                $Again.MinPasswordLength | Should -Be 21 -Because 'read again from the domain controller'
                $Again.MaxPasswordAge | Should -Be ([TimeSpan]::FromDays(42))
                $Again.AppliesTo | Should -Be @($Group.DistinguishedName)
                $Resultant = Get-PSGPOResultantPasswordPolicy -Directory $Read -Identity $User.DistinguishedName
                $Resultant.AppliedPolicy | Should -Be $Name -Because 'the domain controller applies it through the group'
                $Resultant.Source | Should -Be 'DomainController'
                (New-PSGPOPassword -Directory $Read -Identity $User.DistinguishedName).Length | Should -BeGreaterOrEqual 21
                (Set-PSGPOFineGrainedPasswordPolicy -Directory $Read -Name $Name -MinPasswordLength 22 -LockoutThreshold 5 -Confirm:$false).MinPasswordLength | Should -Be 22
                $null = Remove-PSGPOFineGrainedPasswordPolicySubject -Directory $Read -Name $Name -Subject $Group.DistinguishedName -Confirm:$false
                $null = Add-PSGPOFineGrainedPasswordPolicySubject -Directory $Read -Name $Name -Subject $User.DistinguishedName -Confirm:$false
                $Again = Get-PSGPOFineGrainedPasswordPolicy -Directory (Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER) -Name $Name
                $Again.AppliesTo | Should -Be @($User.DistinguishedName)
                $Again.MinPasswordLength | Should -Be 22
                $Again.LockoutThreshold | Should -Be 5
                Remove-PSGPOFineGrainedPasswordPolicy -Directory $Read -Name $Name -Confirm:$false
                Get-PSGPOFineGrainedPasswordPolicy -Directory (Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER) -Name $Name | Should -BeNullOrEmpty
            } finally {
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Pso -Scope Base -Attribute 'cn' -AllowMissing) {
                        [void]$Connection.SendRequest([System.DirectoryServices.Protocols.DeleteRequest]::new($Pso))
                    }
                    if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing) {
                        $Request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Unit)
                        [void]$Request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
                        [void]$Connection.SendRequest($Request)
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Reads the Windows LAPS password of a computer of the test OU, and sets when it expires' {
            # A computer of its own below OU=OADUC Tests, its password written as a Windows LAPS
            # client writes it (generated, never shown), read and expired by HGPM, deleted at the
            # end. Skipped when the schema of the domain has no Windows LAPS.
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            if ($Read.GetLapsSchema() -notcontains 'Windows') { Set-ItResult -Skipped -Because 'the schema of the domain has no Windows LAPS'; return }
            $Tests = "OU=OADUC Tests,$($Read.Domain.DistinguishedName)"
            $Connection = New-PSGPODirectoryConnection -Directory $Read
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Tests -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Tests, 'organizationalUnit'))
                }
            } finally {
                $Connection.Dispose()
            }
            $Unit = "OU=oaduc-test-laps,$Tests"
            $Dn = "CN=HGPMTESTLAPS,$Unit"
            try {
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-laps' -ProtectedFromAccidentalDeletion $false
                $null = New-PSGPOComputer -Directory $Read -Path $Unit -Name 'HGPMTESTLAPS'
                $Password = New-PSGPOPassword -Length 20
                $Updated = [datetime]::UtcNow.AddMinutes(-5)
                $Expires = [datetime]::UtcNow.AddDays(30)
                $Json = ConvertTo-Json -Compress -InputObject ([ordered]@{ n = 'Administrator'; t = $Updated.ToFileTimeUtc().ToString('x'); p = $Password })
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    Invoke-PSGPOLdapModify -Connection $Connection -DistinguishedName $Dn -Replace ([ordered]@{ 'msLAPS-Password' = $Json; 'msLAPS-PasswordExpirationTime' = $Expires.ToFileTimeUtc().ToString([cultureinfo]::InvariantCulture) })
                } finally {
                    $Connection.Dispose()
                }
                $Computer = @(Get-PSGPOObject -Directory $Read -Container $Unit -Type Computer)[0]
                $Computer.LapsKind | Should -Be 'Windows' -Because 'the expirations are read with the computers'
                [Math]::Abs(($Computer.LapsExpirationTime - $Expires).TotalSeconds) | Should -BeLessThan 1
                $Laps = Get-PSGPOLapsPassword -Directory $Read -Identity $Dn -AsPlainText
                $Laps.Source | Should -Be 'WindowsLaps'
                $Laps.Account | Should -Be 'Administrator'
                $Laps.Password -ceq $Password | Should -BeTrue -Because 'the password the client wrote'
                [Math]::Abs(($Laps.PasswordUpdateTime - $Updated).TotalSeconds) | Should -BeLessThan 1
                $When = [datetime]::UtcNow.AddMinutes(-1)
                Set-PSGPOLapsPasswordExpiration -Directory $Read -Identity $Dn -WhenEffective $When
                $Again = Get-PSGPOLapsPassword -Directory (Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER) -Identity $Dn
                [Math]::Abs(($Again.ExpirationTime - $When).TotalSeconds) | Should -BeLessThan 1 -Because 'read again from the domain controller'
                # An encrypted password (a blob HGPM makes for a root key of its own): Samba serves no
                # Group Key Distribution Service, so the domain controller gives no key to decrypt it.
                $Admins = ($Computer.ObjectSid -replace '-\d+$', '') + '-512'
                $Sd = New-PSGPOGkdiSecurityDescriptor -Sid $Admins
                $Root = [guid]::NewGuid()
                $L2Key = Get-PSGPOGkdiSeedKey -RootKeyData ([byte[]](1..64)) -RootKeyId $Root -SecurityDescriptor $Sd -L0 361 -L1 9 -L2 20
                $Encrypted = New-PSGPOLapsEncryptedBlob -Account 'Administrator' -Text (New-PSGPOPassword -Length 20) -Updated ([datetime]::UtcNow) `
                    -Protection @{ Sid = $Admins; L2Key = $L2Key; RootKeyId = $Root; L0 = 361; L1 = 9; L2 = 20; DomainName = $Read.DomainName }
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try { Invoke-PSGPOLdapModify -Connection $Connection -DistinguishedName $Dn -Replace ([ordered]@{ 'msLAPS-EncryptedPassword' = $Encrypted }) } finally { $Connection.Dispose() }
                Get-PSGPOLapsPassword -Directory $Read -Identity $Dn -ErrorVariable Undecrypted -ErrorAction SilentlyContinue
                "$Undecrypted" | Should -BeLike "*The LAPS password of HGPMTESTLAPS is encrypted and is not decrypted*"
                if (-not $IsWindows) { "$Undecrypted" | Should -BeLike '*does not serve the Group Key Distribution Service*' -Because 'GetKey called with the Samba Python bindings' }
                # Its properties: the LAPS page, never a password among the attributes (read with *).
                $Sheet = Get-PSGPOObjectProperty -Directory $Read -DistinguishedName $Dn -Advanced
                foreach ($Name in $script:PSGPOLapsSecretAttribute) { $Sheet.Attributes.ContainsKey($Name) | Should -BeFalse -Because "$Name holds a password" }
                $Sheet.Attributes.ContainsKey('msLAPS-PasswordExpirationTime') | Should -BeTrue
                @($Sheet.GetPage('LAPS').Fields | Where-Object Label -EQ 'Type')[0].Value | Should -Be 'Windows LAPS'
                # Its protection from accidental deletion, read from its DACL: its unit was made without.
                @((Get-PSGPOObjectProperty -Directory $Read -DistinguishedName $Unit).GetPage('Object').Fields | Where-Object Label -EQ 'Protect object from accidental deletion')[0].Checked | Should -BeFalse
            } finally {
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing) {
                        $Request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Unit)
                        [void]$Request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
                        [void]$Connection.SendRequest($Request)
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Changes the attributes of a user of the test OU as its properties do: replaced, added, removed, cleared; its manager, its options' {
            # A unit of its own below OU=OADUC Tests (never Tier 0), with a user and its manager, deleted after.
            $Tests = "OU=OADUC Tests,$($Directory.Domain.DistinguishedName)"
            $Connection = New-PSGPODirectoryConnection -Directory $Directory
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Tests -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Tests, 'organizationalUnit'))
                }
            } finally {
                $Connection.Dispose()
            }
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Unit = "OU=oaduc-test-attributes,$Tests"
            try {
                $null = New-PSGPOOrganizationalUnit -Directory $Read -Path $Tests -Name 'oaduc-test-attributes' -ProtectedFromAccidentalDeletion $false
                $User = New-PSGPOUser -Directory $Read -Path $Unit -Name 'HGPM Test Attributes' -SamAccountName 'oaduc-test-attr'
                $Boss = New-PSGPOUser -Directory $Read -Path $Unit -Name 'HGPM Test Boss' -SamAccountName 'oaduc-test-boss'
                Set-PSGPOObject -Directory $Read -Identity $User.DistinguishedName -Replace @{ title = 'Tester'; department = 'Quality'; otherTelephone = '01 02', '03 04'; manager = $Boss.DistinguishedName }
                Set-PSGPOObject -Directory $Read -Identity $User.DistinguishedName -Add @{ otherTelephone = '05 06' } -Remove @{ otherTelephone = '01 02' } -Clear department
                $Again = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
                $Attributes = $Again.ReadAttributes($User.DistinguishedName)
                $Attributes['title'] | Should -Be @('Tester')
                @($Attributes['otherTelephone'] | Sort-Object) | Should -Be @('03 04', '05 06')
                $Attributes.ContainsKey('department') | Should -BeFalse
                $Attributes['manager'] | Should -Be @($Boss.DistinguishedName)
                # The pages as the window shows them: the fields read back, what the account may write, the names of the schema.
                $Sheet = Get-PSGPOObjectProperty -Directory $Again -DistinguishedName $User.DistinguishedName
                (@($Sheet.GetPage('Organization').Fields | Where-Object Label -EQ 'Manager')[0]).Value | Should -Be 'HGPM Test Boss'
                @($Attributes['allowedAttributesEffective']) | Should -Contain 'title' -Because 'an administrator of the domain may write it'
                @($Sheet.GetPage('Attributes').Fields.Label) | Should -Contain 'otherTelephone' -Because 'its name as the schema writes it, whatever the case the domain controller gives'
                (Get-PSGPOAttributeSchema -Directory $Again -Name 'otherTelephone').IsSingleValued | Should -BeFalse
                (Get-PSGPOAttributeSchema -Directory $Again -Name 'title').IsSingleValued | Should -BeTrue
                # An option of the account (Password never expires), and a refusal of the domain controller in words.
                $Control = [int]$Attributes['userAccountControl'][0]
                Set-PSGPOObject -Directory $Read -Identity $User.DistinguishedName -Replace @{ userAccountControl = "$($Control -bor 0x10000)" }
                ([int]$Read.ReadAttributes($User.DistinguishedName)['userAccountControl'][0] -band 0x10000) | Should -Be 0x10000
                Set-PSGPOObject -Directory $Read -Identity $User.DistinguishedName -Replace @{ manager = 'CN=Nobody,DC=nowhere' } -ErrorVariable Refused -ErrorAction SilentlyContinue
                "$Refused" | Should -BeLike '*The change of HGPM Test Attributes (manager)*'
            } finally {
                $Connection = New-PSGPODirectoryConnection -Directory $Read
                try {
                    if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing) {
                        $Request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Unit)
                        [void]$Request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
                        [void]$Connection.SendRequest($Request)
                    }
                } finally {
                    $Connection.Dispose()
                }
            }
        }

        It 'Changes an account of the test OU: its password reset as its policy asks, enabled, disabled, unlocked' {
            # An account of its own in OU=OADUC Tests (never Tier 0), made by LDAP and deleted after.
            $Unit = "OU=OADUC Tests,$($Directory.Domain.DistinguishedName)"
            $Dn = "CN=oaduc-test-account,$Unit"
            $Connection = New-PSGPODirectoryConnection -Directory $Directory
            try {
                if (-not (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Unit -Scope Base -Attribute 'ou' -AllowMissing)) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.AddRequest]::new($Unit, 'organizationalUnit'))
                }
                if (Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $Dn -Scope Base -Attribute 'cn' -AllowMissing) {
                    [void]$Connection.SendRequest([System.DirectoryServices.Protocols.DeleteRequest]::new($Dn))
                }
                $Add = [System.DirectoryServices.Protocols.AddRequest]::new($Dn, 'user')
                [void]$Add.Attributes.Add([System.DirectoryServices.Protocols.DirectoryAttribute]::new('sAMAccountName', 'oaduc-test-acct'))
                [void]$Connection.SendRequest($Add)
            } finally {
                $Connection.Dispose()
            }
            try {
                $Account = $Directory.FindAccount('oaduc-test-acct')
                $Account.DistinguishedName | Should -Be $Dn
                $Account.IsDisabled | Should -BeTrue -Because 'a new account without a password is disabled'
                $Policy = Get-PSGPOAccountPasswordPolicy -Directory $Directory -Account $Account
                $Generated = Set-PSGPOAccountPassword -Directory $Directory -Identity $Dn -Generate -ChangePasswordAtLogon
                $Generated.Password.Length | Should -BeGreaterOrEqual $Policy.MinPasswordLength
                $Directory.ReadAttributes($Dn)['pwdLastSet'] | Should -Be @('0') -Because 'to change at the next logon'
                Enable-PSGPOAccount -Directory $Directory -Identity $Dn
                ([int]$Directory.ReadAttributes($Dn)['userAccountControl'][0] -band 0x2) | Should -Be 0
                Disable-PSGPOAccount -Directory $Directory -Identity 'oaduc-test-acct'
                ([int]$Directory.ReadAttributes($Dn)['userAccountControl'][0] -band 0x2) | Should -Be 2
                Unlock-PSGPOAccount -Directory $Directory -Identity $Dn
                $Directory.ReadAttributes($Dn)['lockoutTime'] | Should -Be @('0')
                $Short = [securestring]::new()
                foreach ($Character in 'Kp7#'.ToCharArray()) { $Short.AppendChar($Character) }
                Set-PSGPOAccountPassword -Directory $Directory -Identity $Dn -NewPassword $Short -ErrorVariable Refused -ErrorAction SilentlyContinue
                "$Refused" | Should -BeLike '*The password of oaduc-test-account was refused: a value does not meet the rules of the domain*' -Because 'the domain controller checks the policy'
            } finally {
                $Connection = New-PSGPODirectoryConnection -Directory $Directory
                try { [void]$Connection.SendRequest([System.DirectoryServices.Protocols.DeleteRequest]::new($Dn)) } finally { $Connection.Dispose() }
            }
        }
    }

    Describe 'Sites and Services and the Directory Editor against a domain controller' -Skip:(-not $LdapServer) {
        # The test objects of the configuration allowed on both labs (2026-12-12): the site
        # oaduc-test-site, the subnet 192.0.2.0/24, a site link and a bridge, deleted at the end;
        # nothing of the servers, their NTDS Settings nor DEFAULTIPSITELINK is changed. The entries
        # of the Directory Editor are written in OU=OADUC Tests only.
        BeforeAll {
            $TestSite = 'oaduc-test-site'
            $TestSubnet = '192.0.2.0/24'
            $TestLink = 'oaduc-test-link'
            $TestBridge = 'oaduc-test-bridge'
            function Remove-TestTopology {
                $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER -WarningAction SilentlyContinue
                foreach ($Each in @(
                        @{ Command = 'Remove-PSGPOReplicationSiteLinkBridge'; Name = $TestBridge }
                        @{ Command = 'Remove-PSGPOReplicationSiteLink'; Name = $TestLink }
                        @{ Command = 'Remove-PSGPOReplicationSubnet'; Name = $TestSubnet }
                        @{ Command = 'Remove-PSGPOReplicationSite'; Name = "$TestSite-renamed" }
                        @{ Command = 'Remove-PSGPOReplicationSite'; Name = $TestSite })) {
                    try { & $Each.Command -Directory $Read -Identity $Each.Name -Confirm:$false -ErrorAction Stop } catch { Write-Verbose "$($Each.Name): $($_.Exception.Message)" }
                }
            }
            # What a run stopped before its end left.
            Remove-TestTopology
            $Directory = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER -WarningAction SilentlyContinue
            $Domain = $Directory.Domain.DistinguishedName
            $Tests = "OU=OADUC Tests,$Domain"
        }
        AfterAll { Remove-TestTopology }

        It 'Reads the topology of the forest: its sites, DEFAULTIPSITELINK, its domain controllers' {
            $Sites = @(Get-PSGPOReplicationSite -Directory $Directory)
            $Sites.Count | Should -BeGreaterThan 0
            (Get-PSGPOReplicationSiteLink -Directory $Directory -Name DEFAULTIPSITELINK).Cost | Should -BeGreaterThan 0
            @(Get-PSGPOReplicationServer -Directory $Directory | Where-Object IsDomainController).Count | Should -BeGreaterThan 0
            @(Get-PSGPOReplicationTransport -Directory $Directory).Name | Should -Contain 'IP'
        }

        It 'Creates the test site, its subnet, a site link and a bridge; changes and renames them; deletes them' {
            $Other = @((Get-PSGPOReplicationSiteLink -Directory $Directory -Name DEFAULTIPSITELINK).Sites)[0]
            $null = New-PSGPOReplicationSite -Directory $Directory -Name $TestSite -Description 'HGPM tests' -Location 'Lab' -Confirm:$false
            $null = New-PSGPOReplicationSubnet -Directory $Directory -Name $TestSubnet -Site $TestSite -Confirm:$false
            $null = New-PSGPOReplicationSiteLink -Directory $Directory -Name $TestLink -Site $TestSite, $Other -Cost 250 -ReplicationInterval 60 -Schedule @{ hours = @(@{ days = 1..5; from = 8; to = 18; value = 0 }) } -Confirm:$false
            $null = New-PSGPOReplicationSiteLinkBridge -Directory $Directory -Name $TestBridge -SiteLink $TestLink, DEFAULTIPSITELINK -Confirm:$false

            # As the domain controller gives them again.
            $Read = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER -WarningAction SilentlyContinue
            $Site = Get-PSGPOReplicationSite -Directory $Read -Name $TestSite
            @($Site.Subnets) | Should -Be @($TestSubnet)
            @($Site.SiteLinks) | Should -Contain $TestLink
            $Site.Location | Should -Be 'Lab'
            $Link = Get-PSGPOReplicationSiteLink -Directory $Read -Name $TestLink
            @($Link.Cost, $Link.ReplicationInterval) | Should -Be @(250, 60)
            $Link.Schedule.GetHour(1, 9) | Should -Be 0 -Because 'not available on Monday at 9:00 UTC'
            $Link.Schedule.GetHour(0, 9) | Should -Be 15
            @((Get-PSGPOReplicationSiteLinkBridge -Directory $Read -Name $TestBridge).SiteLinks | Sort-Object) | Should -Be @('DEFAULTIPSITELINK', $TestLink)
            (Get-PSGPOReplicationSiteLink -Directory $Read -Name DEFAULTIPSITELINK).Sites | Should -Not -Contain $TestSite -Because 'DEFAULTIPSITELINK is not changed'

            # Changed, renamed: its subnet and its site link follow it.
            Set-PSGPOReplicationSiteLink -Directory $Read -Identity $TestLink -Cost 300 -Confirm:$false
            Set-PSGPOReplicationSite -Directory $Read -Identity $TestSite -NewName "$TestSite-renamed" -Confirm:$false
            $Again = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER -WarningAction SilentlyContinue
            (Get-PSGPOReplicationSiteLink -Directory $Again -Name $TestLink).Cost | Should -Be 300
            (Get-PSGPOReplicationSubnet -Directory $Again -Name $TestSubnet).Site | Should -Be "$TestSite-renamed"
            @((Get-PSGPOReplicationSiteLink -Directory $Again -Name $TestLink).Sites) | Should -Contain "$TestSite-renamed"

            # Deleted, the bridge first.
            Remove-PSGPOReplicationSiteLinkBridge -Directory $Again -Identity $TestBridge -Confirm:$false
            Remove-PSGPOReplicationSiteLink -Directory $Again -Identity $TestLink -Confirm:$false
            Remove-PSGPOReplicationSubnet -Directory $Again -Identity $TestSubnet -Confirm:$false
            Remove-PSGPOReplicationSite -Directory $Again -Identity "$TestSite-renamed" -Confirm:$false
            $Last = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER -WarningAction SilentlyContinue
            @(Get-PSGPOReplicationSite -Directory $Last).Name | Should -Not -Contain "$TestSite-renamed"
            @(Get-PSGPOReplicationSubnet -Directory $Last).Name | Should -Not -Contain $TestSubnet
            @(Get-PSGPOReplicationSiteLink -Directory $Last).Name | Should -Not -Contain $TestLink
        }

        It 'Reads every naming context; writes entries in OU=OADUC Tests, never the schema' {
            $Contexts = $Directory.GetNamingContexts()
            @(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase Configuration -Scope OneLevel).Name | Should -Contain 'Sites'
            $Container = @(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase Schema -Scope OneLevel -Filter '(lDAPDisplayName=container)' -Property lDAPDisplayName, schemaIDGUID)[0]
            [guid]::new([byte[]]$Container.GetValue('schemaIDGUID')) | Should -Be ([guid]'bf967a8b-0de6-11d0-a285-00aa003049e2')
            (Get-PSGPODirectoryEntryMandatory -Directory $Directory -ObjectClass container).RdnAttribute | Should -Be 'cn'
            @(Get-PSGPODirectoryEntryChildClass -Directory $Directory -Parent $Tests) | Should -Contain 'container'
            $System = Get-PSGPODirectoryEntryGuard -Directory $Directory -DistinguishedName "CN=System,$Domain"
            @($System.Delete, $System.Rename, $System.Move) | Should -Be @($false, $false, $false) -Because 'the system needs it (isCriticalSystemObject)'
            (Get-PSGPODirectoryEntryGuard -Directory $Directory -DistinguishedName $Contexts.Configuration).Move | Should -BeFalse
            { New-PSGPODirectoryEditorEntry -Directory $Directory -Parent $Contexts.Schema -ObjectClass container -Name oaduc-never } | Should -Throw 'The schema is read-only here.'

            $Box = New-PSGPODirectoryEditorEntry -Directory $Directory -Parent $Tests -ObjectClass container -Name 'oaduc-editor-box'
            try {
                $null = New-PSGPODirectoryEditorEntry -Directory $Directory -Parent $Box -ObjectClass container -Name 'inside'
                $Renamed = Rename-PSGPODirectoryEditorEntry -Directory $Directory -DistinguishedName $Box -NewName 'oaduc-editor-boxes'
                $Renamed | Should -Be "CN=oaduc-editor-boxes,$Tests"
                @(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase $Renamed -Scope OneLevel).Name | Should -Be @('inside')
                Get-PSGPODirectoryEntryChildCount -Directory $Directory -DistinguishedName $Renamed | Should -Be 1
                Remove-PSGPODirectoryEditorEntry -Directory $Directory -DistinguishedName $Renamed
                @(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase $Tests -Scope OneLevel -Filter '(name=oaduc-editor-box*)') | Should -BeNullOrEmpty
            } finally {
                foreach ($Left in "CN=oaduc-editor-box,$Tests", "CN=oaduc-editor-boxes,$Tests") {
                    if (@(Get-PSGPODirectoryEntry -Directory $Directory -SearchBase $Tests -Scope OneLevel -Filter "(distinguishedName=$Left)").Count) {
                        $Directory.ChangeEntries('RemoveObject', $Left, 'container', 'cleanup', [hashtable[]]@(New-PSGPOEntryChange -Kind Delete -DistinguishedName $Left -Recursive $true), @{})
                    }
                }
            }
        }
    }
}
