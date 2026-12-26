#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The -Filter language of the commands of the ActiveDirectory module (PSGPOActiveDirectoryFilter.ps1):
# the LDAP filter a domain controller is asked, the escaping of the values, the variables of the
# caller, the errors, and the evaluation of a filter on the objects of a command
# (Get-ADDomainController -Filter).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force

}

InModuleScope -ModuleName HGPM {
    BeforeDiscovery {
        $And = '1.2.840.113556.1.4.803'
        $Or = '1.2.840.113556.1.4.804'
        $In = '1.2.840.113556.1.4.1941'
        # Type of the command, filter, LDAP filter
        $Comparisons = @(
            , @('User', '*', '')
            , @('User', ' * ', '')
            , @('User', 'Name -eq "abc"', '(name=abc)')
            , @('User', "Name -eq 'abc'", '(name=abc)')
            , @('User', 'Name -eq abc', '(name=abc)')
            , @('User', 'name -EQ "abc"', '(name=abc)')
            , @('User', 'Name -ne "abc"', '(&(name=*)(!(name=abc)))')
            , @('User', '-not (Name -eq "abc")', '(!(name=abc))')
            , @('User', '!(Name -eq "abc")', '(!(name=abc))')
            , @('User', '-not Name -eq "abc"', '(!(name=abc))')
            , @('User', 'Name -like "a*"', '(name=a*)')
            , @('User', 'Name -like "*a*b*"', '(name=*a*b*)')
            , @('User', 'Name -like "abc"', '(name=abc)')
            , @('User', 'Name -like "*"', '(name=*)')
            , @('User', 'Name -notlike "*"', '(!(name=*))')
            , @('User', 'Name -notlike "a*b"', '(&(name=*)(!(name=a*b)))')
            , @('User', 'Name -approx "abc"', '(name~=abc)')
            # -eq has no wildcard: the star is the character.
            , @('User', 'Name -eq "a*"', '(name=a\2a)')
            # The friendly names, and the LDAP names
            , @('User', 'Surname -eq "Martin"', '(sn=Martin)')
            , @('User', 'GivenName -eq "Zoe"', '(givenName=Zoe)')
            , @('User', 'EmailAddress -like "*@contoso.com"', '(mail=*@contoso.com)')
            , @('User', 'Office -eq "P1"', '(physicalDeliveryOfficeName=P1)')
            , @('User', 'OfficePhone -eq "+33 1"', '(telephoneNumber=+33 1)')
            , @('User', 'MobilePhone -eq "06"', '(mobile=06)')
            , @('User', 'City -eq "Paris"', '(l=Paris)')
            , @('User', 'State -eq "IDF"', '(st=IDF)')
            , @('User', 'Country -eq "FR"', '(c=FR)')
            , @('User', 'POBox -eq "12"', '(postOfficeBox=12)')
            , @('User', 'StreetAddress -eq "x"', '(streetAddress=x)')
            , @('OrganizationalUnit', 'StreetAddress -eq "x"', '(street=x)')
            , @('User', 'SamAccountName -eq "jdoe"', '(sAMAccountName=jdoe)')
            , @('User', 'UserPrincipalName -eq "jdoe@contoso.com"', '(userPrincipalName=jdoe@contoso.com)')
            , @('User', 'extensionAttribute1 -eq "x"', '(extensionAttribute1=x)')
            , @('User', 'ServicePrincipalNames -like "HTTP/*"', '(servicePrincipalName=HTTP/*)')
            , @('Computer', 'OperatingSystem -like "*Server*"', '(operatingSystem=*Server*)')
            , @('Computer', 'DNSHostName -eq "pc1.contoso.com"', '(dNSHostName=pc1.contoso.com)')
            , @('Object', 'ObjectClass -eq "contact"', '(objectClass=contact)')
            , @('Object', 'isDeleted -eq $true', '(isDeleted=TRUE)')
            # The flags of the account
            , @('User', 'Enabled -eq $true', "(!(userAccountControl:${And}:=2))")
            , @('User', 'Enabled -eq $false', "(userAccountControl:${And}:=2)")
            , @('User', 'Enabled -ne $true', "(userAccountControl:${And}:=2)")
            , @('User', 'Enabled -eq "True"', "(!(userAccountControl:${And}:=2))")
            , @('User', "Enabled -eq 'false'", "(userAccountControl:${And}:=2)")
            , @('User', 'PasswordNeverExpires -eq $true', "(userAccountControl:${And}:=65536)")
            , @('User', 'PasswordNeverExpires -eq $false', "(!(userAccountControl:${And}:=65536))")
            , @('User', 'PasswordNotRequired -eq $true', "(userAccountControl:${And}:=32)")
            , @('User', 'SmartcardLogonRequired -eq $true', "(userAccountControl:${And}:=262144)")
            , @('User', 'DoesNotRequirePreAuth -eq $true', "(userAccountControl:${And}:=4194304)")
            , @('Computer', 'TrustedForDelegation -eq $true', "(userAccountControl:${And}:=524288)")
            , @('User', 'LockedOut -eq $true', '(lockoutTime>=1)')
            , @('User', 'LockedOut -eq $false', '(!(lockoutTime>=1))')
            # The groups
            , @('Group', 'GroupCategory -eq "Security"', "(groupType:${And}:=2147483648)")
            , @('Group', 'GroupCategory -eq "Distribution"', "(!(groupType:${And}:=2147483648))")
            , @('Group', 'GroupScope -eq "Global"', "(groupType:${And}:=2)")
            , @('Group', 'GroupScope -eq "DomainLocal"', "(groupType:${And}:=4)")
            , @('Group', 'GroupScope -eq "Universal"', "(groupType:${And}:=8)")
            # The bits, the numbers, the members
            , @('User', 'userAccountControl -band 2', "(userAccountControl:${And}:=2)")
            , @('User', 'userAccountControl -band 0x10000', "(userAccountControl:${And}:=65536)")
            , @('User', 'userAccountControl -bor 6', "(userAccountControl:${Or}:=6)")
            , @('User', 'badPwdCount -ge 3', '(badPwdCount>=3)')
            , @('User', 'badPwdCount -le 3', '(badPwdCount<=3)')
            , @('User', 'badPwdCount -gt 3', '(&(badPwdCount=*)(!(badPwdCount<=3)))')
            , @('User', 'badPwdCount -lt 3', '(&(badPwdCount=*)(!(badPwdCount>=3)))')
            , @('User', 'pwdLastSet -eq 0', '(pwdLastSet=0)')
            , @('User', 'memberOf -recursivematch "CN=g,DC=x"', "(memberOf:${In}:=CN=g,DC=x)")
            , @('User', 'MemberOf -eq "CN=g,DC=x"', '(memberOf=CN=g,DC=x)')
            # An attribute without a value
            , @('User', 'Description -eq $null', '(!(description=*))')
            , @('User', 'Description -ne $null', '(description=*)')
            , @('User', "Description -ne ''", '(description=*)')
            , @('User', "EmployeeID -ne ''", '(employeeID=*)')
            # The name of a class, which the domain controller takes as its category
            , @('Object', 'ObjectCategory -eq "person" -and ObjectClass -eq "user"', '(&(objectCategory=person)(objectClass=user))')
            , @('Object', 'ObjectCategory -ne "computer"', '(&(objectCategory=*)(!(objectCategory=computer)))')
            , @('Object', 'ObjectCategory -eq "CN=Person,CN=Schema,CN=Configuration,DC=x"', '(objectCategory=CN=Person,CN=Schema,CN=Configuration,DC=x)')
            # The precedence, the parentheses, the line breaks
            , @('User', 'Name -eq "a" -and Name -eq "b"', '(&(name=a)(name=b))')
            , @('User', 'Name -eq "a" -or Name -eq "b"', '(|(name=a)(name=b))')
            , @('User', 'Name -eq "a" -and Name -eq "b" -and Name -eq "c"', '(&(name=a)(name=b)(name=c))')
            , @('User', '(Name -eq "a") -or (Name -eq "b") -and (Name -eq "c")', '(|(name=a)(&(name=b)(name=c)))')
            , @('User', '((Name -eq "a") -or (Name -eq "b")) -and (Name -eq "c")', '(&(|(name=a)(name=b))(name=c))')
            , @('User', "Name -eq 'a'`n  -and`tName -eq 'b'", '(&(name=a)(name=b))')
            , @('User', '-not (Name -eq "a" -or Name -eq "b")', '(!(|(name=a)(name=b)))')
            # The characters of an LDAP filter are escaped, those of a DN kept.
            , @('User', 'Name -eq "a(b)\c*"', '(name=a\28b\29\5cc\2a)')
            , @('User', 'Name -like "a(b)*"', '(name=a\28b\29*)')
            , @('User', 'Name -eq "*)(objectClass=*"', '(name=\2a\29\28objectClass=\2a)')
            , @('User', "Name -eq 'a''b'", "(name=a'b)")
            , @('User', 'Name -eq "a`"b"', '(name=a"b)')
            , @('User', 'Name -eq "(-and -or)"', '(name=\28-and -or\29)')
            , @('User', 'Name -like "é*"', '(name=é*)')
        ) | ForEach-Object { @{ Type = $_[0]; Filter = $_[1]; Expected = $_[2] } }

        # Filter, part of the message
        $Wrong = @(
            , @('', '*The filter is empty*')
            , @('Name', '*an operator*')
            , @('Name -eq', '*a value after -eq is missing*')
            , @('Name "a"', '*an operator*')
            , @('Name -foo "a"', '*Operator Not supported: -foo*')
            , @('(Name -eq "a"', '*closing parenthesis is missing*')
            , @('Name -eq "a")', '*')
            , @('Name -eq "a" -and', '*a comparison is missing*')
            , @('Name -eq "a" Name -eq "b"', '*')
            , @('-and Name -eq "a"', '*')
            , @('Name -eq "a', '*')
            , @('Name -eq $doesNotExist', "*'doesNotExist' found in expression*is not defined*")
            , @('Name -eq "$($value)"', '*subexpression*')
            , @('CanonicalName -eq "x"', '*CanonicalName is computed*')
            , @('PasswordExpired -eq $true', '*PasswordExpired is computed*')
            , @('ProtectedFromAccidentalDeletion -eq $true', '*is computed*')
            , @('Enabled -eq "maybe"', '*')
            , @('userAccountControl -band "abc"', '*the bits of a number*')
            , @('LastLogonDate -gt "not a date"', '*is compared with a date*')
            , @('GroupScope -eq "Nowhere"', '*')
            # An empty cell of a file: every account without a value would be found.
            , @("EmployeeID -eq ''", '*EmployeeID is compared with an empty text by -eq: EmployeeID -eq $null finds*')
            , @('EmailAddress -eq ""', '*is compared with an empty text by -eq*')
            , @('EmailAddress -eq "$null"', '*is compared with an empty text by -eq*')
            , @("Name -like ''", '*is compared with an empty text by -like*')
        ) | ForEach-Object { @{ Filter = $_[0]; Message = $_[1] } }
    }

    BeforeAll {
        $Sample = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json')
        # The filter of a script: its variables are those of the caller.
        function ConvertTo-TestFilter {
            param([object]$Filter, [string]$Type = 'User', [System.Management.Automation.SessionState]$SessionState = $ExecutionContext.SessionState)
            ConvertTo-PSGPOLdapFilter -Filter $Filter -Type $Type -SessionState $SessionState -Directory $Sample
        }
    }

    Describe 'Filters of the ActiveDirectory module as LDAP filters' {
        It '<Type>: <Filter>' -ForEach $Comparisons {
            $Found = ConvertTo-TestFilter $Filter $Type
            $Found | Should -BeExactly $Expected
            # What is made is an LDAP filter a domain controller can read.
            if ($Found -and $Found -notmatch '1941') { { [GPOToolsLdapFilter]::Parse($Found) } | Should -Not -Throw }
        }

        It 'Refuses <Filter>, with the type of the error of Microsoft''s module' -ForEach $Wrong {
            $Problem = $null
            try { $null = ConvertTo-TestFilter $Filter } catch { $Problem = $_.Exception }
            $Problem | Should -Not -BeNullOrEmpty
            $Problem.GetType().FullName | Should -Be 'Microsoft.ActiveDirectory.Management.ADFilterParsingException'
            $Problem.Message | Should -BeLike $Message
        }

        It 'Takes a script block' {
            ConvertTo-TestFilter { Name -like 'x*' -and Enabled -eq $true } | Should -BeExactly '(&(name=x*)(!(userAccountControl:1.2.840.113556.1.4.803:=2)))'
        }
    }

    Describe 'Variables of a filter' {
        It 'Reads the variables of the caller, their properties, and escapes their values' {
            $Wanted = "O'Brien (x)*"
            $Person = [pscustomobject]@{ SamAccountName = 'jdoe'; Address = [pscustomobject]@{ City = 'Paris' } }
            ConvertTo-TestFilter 'Name -eq $Wanted' | Should -BeExactly "(name=O'Brien \28x\29\2a)"
            ConvertTo-TestFilter 'Name -like $Wanted' | Should -BeExactly "(name=O'Brien \28x\29*)"
            ConvertTo-TestFilter 'Name -eq "$Wanted"' | Should -BeExactly "(name=O'Brien \28x\29\2a)"
            ConvertTo-TestFilter 'SamAccountName -eq $Person.SamAccountName' | Should -BeExactly '(sAMAccountName=jdoe)'
            ConvertTo-TestFilter 'City -eq $Person.Address.City' | Should -BeExactly '(l=Paris)'
        }

        It 'Leaves a dollar in single quotes, as PowerShell does' {
            $Name = 'x'
            ConvertTo-TestFilter "SamAccountName -eq 'PC1`$'" | Should -BeExactly '(sAMAccountName=PC1$)'
            ConvertTo-TestFilter 'Name -eq ''$Name''' | Should -BeExactly '(name=$Name)'
        }

        It 'Reads a boolean in a variable, and refuses one that is empty, as Microsoft''s module does' {
            $Yes = $true
            $Nothing = $null
            ConvertTo-TestFilter 'Enabled -eq $Yes' | Should -BeExactly '(!(userAccountControl:1.2.840.113556.1.4.803:=2))'
            { ConvertTo-TestFilter 'Description -eq $Nothing' } | Should -Throw "*'Nothing' found in expression*is not defined*"
        }
    }

    Describe 'Dates, SIDs and GUIDs of a filter' {
        It 'Compares a date with a file time as the directory has it, but for an account that never expires' {
            $Date = [datetime]::new(2026, 1, 2, 3, 4, 5, [System.DateTimeKind]::Local)
            $Time = $Date.ToFileTime()
            ConvertTo-TestFilter 'LastLogonDate -ge $Date' | Should -BeExactly "(lastLogonTimestamp>=$Time)"
            ConvertTo-TestFilter 'LastLogonDate -lt $Date' | Should -BeExactly "(&(lastLogonTimestamp=*)(!(lastLogonTimestamp>=$Time)))"
            # Microsoft's module finds the accounts that must change their password too (0).
            ConvertTo-TestFilter 'PasswordLastSet -lt $Date' | Should -BeExactly "(&(pwdLastSet=*)(!(pwdLastSet>=$Time)))"
            ConvertTo-TestFilter 'PasswordLastSet -le $Date' | Should -BeExactly "(pwdLastSet<=$Time)"
            ConvertTo-TestFilter 'PasswordLastSet -ne $Date' | Should -BeExactly "(&(pwdLastSet=*)(!(pwdLastSet=$Time)))"
            ConvertTo-TestFilter 'PasswordLastSet -like "*"' | Should -BeExactly '(pwdLastSet=*)'
            ConvertTo-TestFilter 'LastBadPasswordAttempt -notlike "*"' | Should -BeExactly '(!(badPasswordTime=*))'
            ConvertTo-TestFilter 'AccountExpirationDate -lt $Date' | Should -BeExactly "(&(accountExpires>=1)(!(accountExpires>=$Time)))"
        }

        It 'Takes a date without a zone as local, in a variable or in the text' {
            $Unspecified = [datetime]::new(2026, 1, 2)
            $Time = [datetime]::new(2026, 1, 2, 0, 0, 0, [System.DateTimeKind]::Local).ToFileTime()
            ConvertTo-TestFilter 'LastLogonDate -ge $Unspecified' | Should -BeExactly "(lastLogonTimestamp>=$Time)"
            ConvertTo-TestFilter "LastLogonDate -ge '2026-01-02'" | Should -BeExactly "(lastLogonTimestamp>=$Time)"
            ConvertTo-TestFilter "LastLogonDate -ge '1/2/2026'" | Should -BeExactly "(lastLogonTimestamp>=$Time)" -Because 'PowerShell reads the month first'
        }

        It 'Compares the dates of the directory with a generalized time, in UTC' {
            $Date = [datetime]::new(2026, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc)
            ConvertTo-TestFilter 'whenCreated -ge $Date' | Should -BeExactly '(whenCreated>=20260102030405.0Z)'
            ConvertTo-TestFilter 'Created -ge $Date' | Should -BeExactly '(whenCreated>=20260102030405.0Z)'
            ConvertTo-TestFilter 'Modified -lt $Date' | Should -BeExactly '(&(whenChanged=*)(!(whenChanged>=20260102030405.0Z)))'
        }

        It 'Writes a SID and a GUID in bytes for a domain controller, as texts in memory' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            ConvertTo-PSGPOLdapFilter -Filter 'SID -eq "S-1-5-32-544"' -Type Group -SessionState $ExecutionContext.SessionState -Directory $Ldap | Should -BeExactly '(objectSid=\01\02\00\00\00\00\00\05\20\00\00\00\20\02\00\00)'
            ConvertTo-PSGPOLdapFilter -Filter 'ObjectGUID -eq "3f065624-8a28-262b-e0c4-1f5cf80c67cc"' -Type Group -SessionState $ExecutionContext.SessionState -Directory $Ldap | Should -BeExactly '(objectGUID=\24\56\06\3f\28\8a\2b\26\e0\c4\1f\5c\f8\0c\67\cc)'
            ConvertTo-TestFilter 'SID -eq "S-1-5-32-544"' | Should -BeExactly '(objectSid=S-1-5-32-544)'
        }

        It 'Finds the DN of the manager an account name gives' {
            ConvertTo-TestFilter 'Manager -eq "amartin"' | Should -BeExactly '(manager=CN=Alice Martin,OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com)'
            { ConvertTo-TestFilter 'Manager -eq "nobody"' } | Should -Throw '*neither a distinguished name nor an account*'
        }
    }

    Describe 'Filters evaluated on objects' {
        BeforeAll {
            $Controller = [pscustomobject]@{ Name = 'DC1'; HostName = 'dc1.corp.contoso.com'; Site = 'Paris'; IsReadOnly = $false; IsGlobalCatalog = $true; LdapPort = 389; IPv6Address = $null; OperationMasterRoles = @('PDCEmulator', 'RIDMaster') }
            function Test-TestFilter {
                param([string]$Filter)
                $Tree = ConvertFrom-PSGPOActiveDirectoryFilter -Filter $Filter -SessionState $ExecutionContext.SessionState
                Test-PSGPOActiveDirectoryFilter -Tree $Tree -InputObject $Controller -Filter $Filter
            }
        }

        It 'Refuses an empty text as the filter of a domain controller does, not $null' {
            { Test-TestFilter "IPv6Address -eq ''" } | Should -Throw '*is compared with an empty text by -eq*'
            Test-TestFilter 'IPv6Address -eq $null' | Should -BeTrue
            Test-TestFilter "Site -ne ''" | Should -BeTrue
        }

        It '<_> is true' -ForEach @(
            '*', 'Name -eq "dc1"', 'Name -like "DC*"', 'Name -notlike "RODC*"', 'Name -ne "DC2"', 'IsReadOnly -eq $false', 'IsGlobalCatalog -eq $true', 'LdapPort -ge 389', 'LdapPort -lt 636',
            'IPv6Address -notlike "*"', 'Site -eq "Paris" -and IsGlobalCatalog -eq $true', 'Site -eq "Lyon" -or Name -eq "DC1"', '-not (Site -eq "Lyon")', 'OperationMasterRoles -eq "PDCEmulator"'
        ) { Test-TestFilter $_ | Should -BeTrue }

        It '<_> is false' -ForEach @('Name -eq "dc"', 'Name -like "RODC*"', 'IsReadOnly -eq $true', 'IPv6Address -like "*"', 'Site -eq "Paris" -and Name -eq "DC2"', 'LdapPort -gt 389', 'OperationMasterRoles -eq "SchemaMaster"') {
            Test-TestFilter $_ | Should -BeFalse
        }
    }
}
