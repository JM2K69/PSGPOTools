#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# LAPS (PSGPOLaps.ps1, ReadLapsPassword and SetLapsExpiration of the directory, Get-PSGPOLapsPassword,
# Set-PSGPOLapsPasswordExpiration): the LAPS of a computer read with it, its password read in
# memory on the sample and over LDAP mocked (Windows LAPS clear or encrypted, legacy LAPS), the
# audit log of the reads and of the expirations, never the password (PSGPOTools.Ldap.tests.ps1 reads
# and changes a computer of the test OU of a real domain controller). The encrypted passwords
# (PSGPODpapiNg.ps1, PSGPOGkdi.ps1): the group keys of a root key made for the tests, blobs HGPM
# encrypts as Windows does and decrypts, GetKey mocked.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'
        $Domain = 'DC=corp,DC=contoso,DC=com'
        $Workstations = "OU=Workstations,OU=Paris,OU=Sites,$Domain"
        # A binary search entry, as Invoke-PSGPOLdapBinarySearch returns it.
        function New-BinaryEntry {
            param([string]$DistinguishedName, [hashtable]$Text = @{}, [hashtable]$Binary = @{})
            $values = @{}
            foreach ($name in $Text.Keys) { $values[$name] = @(foreach ($value in @($Text[$name])) { , [System.Text.Encoding]::UTF8.GetBytes([string]$value) }) }
            foreach ($name in $Binary.Keys) { $values[$name] = @(foreach ($value in @($Binary[$name])) { , [byte[]]$value }) }
            [pscustomobject]@{ DistinguishedName = $DistinguishedName; Values = $values }
        }
        # The JSON a Windows LAPS client writes in msLAPS-Password: "t" a hexadecimal FILETIME.
        function New-LapsJson {
            param([string]$Account, [datetime]$Updated, [string]$Password)
            ConvertTo-Json -Compress -InputObject ([ordered]@{ n = $Account; t = $Updated.ToFileTimeUtc().ToString('x'); p = $Password })
        }
        function ConvertTo-PlainText { param([securestring]$Secure) ConvertFrom-SecureString -SecureString $Secure -AsPlainText }
        # A root key of the Group Key Distribution Service for the tests, and the envelope a domain
        # controller would give for it: the L1 key (L0, L1 - 1) and the L2 key (L0, L1, L2) of the
        # readers of a SID, private.
        $script:Root = @{ Data = [byte[]](1..64); Id = [guid]'7d2c0f3a-1b5e-4c6d-8e9f-0a1b2c3d4e5f'; Hash = 'SHA512'; L0 = 361 }
        function Get-TestL1Key {
            param([byte[]]$SecurityDescriptor, [int]$L1)
            $kdf = { param($Key, $Context) Invoke-PSGPOGkdiKdf -Hash $script:Root.Hash -Key $Key -Label $script:PSGPOGkdiLabel -Context $Context -Length 64 }
            $key = & $kdf $script:Root.Data (Get-PSGPOGkdiContext -RootKeyId $script:Root.Id -L0 $script:Root.L0 -L1 -1 -L2 -1)
            $key = & $kdf $key ([byte[]]((Get-PSGPOGkdiContext -RootKeyId $script:Root.Id -L0 $script:Root.L0 -L1 31 -L2 -1) + $SecurityDescriptor))
            for ($index = 30; $index -ge $L1; $index--) { $key = & $kdf $key (Get-PSGPOGkdiContext -RootKeyId $script:Root.Id -L0 $script:Root.L0 -L1 $index -L2 -1) }
            , $key
        }
        function New-TestEnvelope {
            param([string]$Sid, [int]$L1 = 9, [int]$L2 = 20, [string]$Algorithm = 'DH', [int]$PrivateKeyLength = 512)
            $sd = New-PSGPOGkdiSecurityDescriptor -Sid $Sid
            @{
                L0 = $script:Root.L0; L1 = $L1; L2 = $L2; RootKeyId = $script:Root.Id; Hash = $script:Root.Hash; IsPublicKey = $false
                L1Key = Get-TestL1Key -SecurityDescriptor $sd -L1 ($L1 - 1)
                L2Key = Get-PSGPOGkdiSeedKey -RootKeyData $script:Root.Data -RootKeyId $script:Root.Id -Hash $script:Root.Hash -SecurityDescriptor $sd -L0 $script:Root.L0 -L1 $L1 -L2 $L2
                SecretAgreementAlgorithm = $Algorithm; PrivateKeyLength = $PrivateKeyLength
            }
        }
        # FFC DH parameters for the tests (DHPM): a 2048-bit odd modulus and the generator 2; the
        # agreement holds for any modulus.
        $script:DhKeyLength = 256
        $script:DhP = [byte[]](@(0xF1) + [byte[]](1..254) + @(0x0B))
        $script:DhParameters = [byte[]]([BitConverter]::GetBytes([int](12 + 2 * $script:DhKeyLength)) + [System.Text.Encoding]::ASCII.GetBytes('DHPM') + [BitConverter]::GetBytes([int]$script:DhKeyLength) +
            $script:DhP + [byte[]]((, [byte]0 * ($script:DhKeyLength - 1)) + @(2)))
        # A blob of $Content protected for $Sid with the L2 key of the test root key.
        function New-TestBlob {
            param([byte[]]$Content, [string]$Sid, [string]$Algorithm = 'DH', [int]$L1 = 9, [int]$L2 = 20)
            $sd = New-PSGPOGkdiSecurityDescriptor -Sid $Sid
            $l2Key = Get-PSGPOGkdiSeedKey -RootKeyData $script:Root.Data -RootKeyId $script:Root.Id -Hash $script:Root.Hash -SecurityDescriptor $sd -L0 $script:Root.L0 -L1 $L1 -L2 $L2
            $protection = @{ Sid = $Sid; L2Key = $l2Key; RootKeyId = $script:Root.Id; L0 = $script:Root.L0; L1 = $L1; L2 = $L2; Hash = $script:Root.Hash; SecretAgreementAlgorithm = $Algorithm; PrivateKeyLength = $(if ($Algorithm -eq 'ECDH_P384') { 384 } elseif ($Algorithm -like 'ECDH*') { 256 } else { 512 }) }
            if ($Algorithm -eq 'DH') { $protection.SecretAgreementParameters = $script:DhParameters }
            if ($Content) { return , (Protect-PSGPODpapiNgSecret -Content $Content @protection) }
            $protection
        }
        $script:Admins = 'S-1-5-21-1004336348-1177238915-682003330-512'
        # A connection that keeps the requests it is sent; a kind in $script:Refuse fails with its code.
        function New-TestConnection {
            [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                Add-Member -MemberType ScriptMethod -Name SendRequest -Value {
                    param($Request)
                    $Kind = $Request.GetType().Name -replace 'Request$', ''
                    $Changes = @(if ($Kind -eq 'Modify') { foreach ($Change in $Request.Modifications) { '{0} {1} {2}' -f $Change.Operation, $Change.Name, (@($Change.GetValues([string])) -join '|') } })
                    $script:Requests.Add([pscustomobject]@{ Kind = $Kind; DistinguishedName = $Request.DistinguishedName; Changes = $Changes })
                    if ($script:Refuse.ContainsKey($Kind)) {
                        $Problem = [System.Exception]::new('Refused')
                        $Problem | Add-Member -NotePropertyName Response -NotePropertyValue ([pscustomobject]@{ ResultCode = $script:Refuse[$Kind]; ErrorMessage = $script:Refuse[$Kind] })
                        throw $Problem
                    }
                } -PassThru
        }
    }

    Describe 'LAPS of a computer' {
        It 'Reads the kind and the expiration of its LAPS with the computer: Windows LAPS first' {
            $Expires = [datetime]::new(2026, 12, 18, 7, 45, 10, [DateTimeKind]::Utc)
            $Entry = [pscustomobject]@{ DistinguishedName = "CN=PC1,$Workstations"; Attributes = @{
                    objectClass = [string[]]@('top', 'person', 'organizationalPerson', 'user', 'computer'); name = [string[]]@('PC1')
                    'msLAPS-PasswordExpirationTime' = [string[]]@($Expires.ToFileTimeUtc()); 'ms-Mcs-AdmPwdExpirationTime' = [string[]]@('133000000000000000')
                }
            }
            $Computer = ConvertTo-PSGPODirectoryObject -Entry $Entry
            $Computer.LapsKind | Should -Be 'Windows'
            $Computer.LapsExpirationTime | Should -Be $Expires
            $Entry.Attributes.Remove('msLAPS-PasswordExpirationTime')
            (ConvertTo-PSGPODirectoryObject -Entry $Entry).LapsKind | Should -Be 'Legacy'
            $Entry.Attributes.Remove('ms-Mcs-AdmPwdExpirationTime')
            $None = ConvertTo-PSGPODirectoryObject -Entry $Entry
            $None.LapsKind | Should -BeNullOrEmpty
            $None.LapsExpirationTime | Should -BeNullOrEmpty
            $script:PSGPOObjectAttribute | Should -Contain 'msLAPS-PasswordExpirationTime' -Because 'the expirations are read with the objects, not the passwords'
            $script:PSGPOObjectAttribute | Should -Not -Contain 'msLAPS-Password'
        }

        It 'Reads the JSON of Windows LAPS: the account, the time of the update, the password' {
            $Updated = [datetime]::new(2026, 11, 18, 7, 45, 10, [DateTimeKind]::Utc)
            $Data = ConvertFrom-PSGPOLapsPasswordJson -Text (New-LapsJson -Account 'Administrator' -Updated $Updated -Password 'Kq7#"x{y}')
            $Data.Account | Should -Be 'Administrator'
            $Data.Updated | Should -Be $Updated
            $Data.Password | Should -Be 'Kq7#"x{y}'
            { ConvertFrom-PSGPOLapsPasswordJson -Text 'not json' } | Should -Throw '*not the JSON object a LAPS client writes*'
        }
    }

    Describe 'LAPS of a directory in memory' {
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Reads the LAPS of the schema and the password of each kind of the sample' {
            $Directory.GetLapsSchema() | Should -Be @('Windows', 'Legacy')
            $Clear = $Directory.ReadLapsPassword($Directory.FindObject('PAR-WS-001'))
            $Clear.Source | Should -Be 'WindowsLaps'
            $Clear.Account | Should -Be 'Administrator'
            ConvertTo-PlainText $Clear.Password | Should -Be 'Tq4#wR8!kM2@vZ6x'
            $Clear.PasswordUpdateTime | Should -Be ([datetime]::new(2026, 11, 18, 7, 45, 10, [DateTimeKind]::Utc))
            $Legacy = $Directory.ReadLapsPassword($Directory.FindObject('PAR-WS-002'))
            $Legacy.Source | Should -Be 'LegacyLaps'
            $Legacy.Account | Should -BeNullOrEmpty -Because 'the policy of legacy LAPS names the account'
            $Encrypted = $Directory.ReadLapsPassword($Directory.FindObject('FS01'))
            $Encrypted.IsEncrypted | Should -BeTrue
            ConvertTo-PlainText $Encrypted.Password | Should -Be 'Wd3@nF7#qL5!xT9$' -Because 'the sample gives the password it decrypts to'
            $Encrypted.HistoryCount | Should -Be 2
            $History = $Directory.ReadLapsPasswordHistory($Encrypted)
            @($History.IsHistory) | Should -Be @($true, $true)
            ConvertTo-PlainText $History[0].Password | Should -Be 'Bm6%kR2&vZ8@pQ4#' -Because 'the newest first'
        }

        It 'Says why a computer has no LAPS password, and that only a computer has one' {
            { $Directory.ReadLapsPassword($Directory.FindObject('DC01')) } | Should -Throw '*No LAPS password of DC01 is read: the computer has none*'
            { $Directory.ReadLapsPassword($Directory.FindObject('amartin')) } | Should -Throw '*Alice Martin is not a computer*'
            $Bare = Import-PSGPODirectory -Path $SamplePath
            $Bare.LapsSchema = [string[]]@()
            { $Bare.ReadLapsPassword($Bare.FindObject('DC01')) } | Should -Throw '*the schema of corp.contoso.com has no LAPS*'
        }

        It 'Sets when a LAPS password expires; not for a computer without LAPS, nor in a directory read only' {
            $Computer = $Directory.FindObject('PAR-WS-001')
            $When = [datetime]::new(2026, 12, 1, 22, 0, 0, [DateTimeKind]::Utc)
            $Directory.SetLapsExpiration($Computer, $When) | Should -Be $When
            $Computer.LapsExpirationTime | Should -Be $When
            { $Directory.SetLapsExpiration($Directory.FindObject('DC01'), $When) } | Should -Throw '*DC01 has no LAPS password*'
            $Directory.IsReadOnly = $true
            { $Directory.SetLapsExpiration($Computer, [datetime]::UtcNow) } | Should -Throw '*read-only*'
            $Computer.LapsExpirationTime | Should -Be $When
        }

        It 'Refuses a LAPS of another kind in a JSON description' {
            $Path = Join-Path $TestDrive 'laps.json'
            '{ "domain": "corp.contoso.com", "lapsSchema": [ "Other" ] }' | Set-Content -LiteralPath $Path
            { Import-PSGPODirectory -Path $Path } | Should -Throw '*the LAPS of the schema is of kind Other: Windows or Legacy*'
        }
    }

    Describe 'LAPS over LDAP' {
        BeforeEach {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', $Domain, 'dc1.corp.contoso.com', 'Samba AD')
            $Ldap.ContainersRead = $true
            $Ldap.Account = 'CORP\adm-t1'
            $Ldap.LapsSchema = [string[]]@('Windows')
            $script:Requests = [System.Collections.Generic.List[object]]::new()
            $script:Refuse = @{}
            $Computer = [GPOToolsComputer]@{ Name = 'PC1'; ObjectClass = 'computer'; SamAccountName = 'PC1$'; DistinguishedName = "CN=PC1,$Workstations"; LapsKind = 'Windows' }
            Mock New-PSGPODirectoryConnection { New-TestConnection }
            Mock Write-PSGPOAuditEntry { }
            Mock Write-PSGPOLogEntry { }
            Mock Invoke-PSGPOAddOnBeforeChange { }
        }

        It 'Reads a clear Windows LAPS password, and says the read in the audit log, never the password' {
            $script:Updated = [datetime]::new(2026, 11, 18, 7, 45, 10, [DateTimeKind]::Utc)
            $Updated = $script:Updated
            Mock Invoke-PSGPOLdapBinarySearch {
                New-BinaryEntry -DistinguishedName $SearchBase -Text @{ 'msLAPS-Password' = (New-LapsJson -Account 'Administrator' -Updated $script:Updated -Password 'Zr8!pQ3#'); 'msLAPS-PasswordExpirationTime' = '134101011100000000' }
            }
            $Read = $Ldap.ReadLapsPassword($Computer)
            $Read.Source | Should -Be 'WindowsLaps'
            ConvertTo-PlainText $Read.Password | Should -Be 'Zr8!pQ3#'
            $Read.PasswordUpdateTime | Should -Be $Updated
            $Read.ExpirationTime | Should -Not -BeNullOrEmpty
            Should -Invoke Invoke-PSGPOLdapBinarySearch -Times 1 -Exactly -ParameterFilter { $Scope -eq 'Base' -and $Attribute -contains 'msLAPS-EncryptedPassword' -and $Attribute -contains 'ms-Mcs-AdmPwd' }
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter {
                $Action -eq 'ReadLapsPassword' -and $Target -eq "CN=PC1,$Workstations" -and $Details.Source -eq 'WindowsLaps' -and $Details.Account -eq 'Administrator' -and
                -not (@($Details.Values) -match 'Zr8!pQ3#')
            }
            Should -Invoke Invoke-PSGPOAddOnBeforeChange -Times 0 -Exactly -Because 'a read is not a change'
        }

        It 'Decrypts an encrypted Windows LAPS password and its history with the group key of the domain controller; says why it does not' {
            $Protection = New-TestBlob -Sid $script:Admins
            $script:Current = New-PSGPOLapsEncryptedBlob -Account 'Administrator' -Text 'Vx5#Rk9!' -Updated ([datetime]::new(2026, 11, 20, 3, 0, 0, [DateTimeKind]::Utc)) -Protection $Protection
            $script:Older = New-PSGPOLapsEncryptedBlob -Account 'Administrator' -Text 'Old1#pass' -Updated ([datetime]::new(2026, 10, 20, 3, 0, 0, [DateTimeKind]::Utc)) -Protection $Protection
            Mock Invoke-PSGPOLdapBinarySearch {
                New-BinaryEntry -DistinguishedName $SearchBase -Binary @{ 'msLAPS-EncryptedPassword' = @(, $script:Current); 'msLAPS-EncryptedPasswordHistory' = @(, $script:Older) } -Text @{ 'msLAPS-PasswordExpirationTime' = '134101011100000000' }
            }
            Mock Get-PSGPOGkdiGroupKey { New-TestEnvelope -Sid $Sid }
            $script:PSGPOLapsDecryption = 'Gkdi'
            try {
                $Read = $Ldap.ReadLapsPassword($Computer)
                $Read.Source | Should -Be 'WindowsLapsEncrypted'
                $Read.DecryptionError | Should -BeNullOrEmpty
                ConvertTo-PlainText $Read.Password | Should -Be 'Vx5#Rk9!'
                $Read.Account | Should -Be 'Administrator'
                $Read.PasswordUpdateTime | Should -Be ([datetime]::new(2026, 11, 20, 3, 0, 0, [DateTimeKind]::Utc))
                $Read.HistoryCount | Should -Be 1
                Should -Invoke Get-PSGPOGkdiGroupKey -Times 1 -Exactly -ParameterFilter { $Sid -eq $script:Admins -and $KeyIdentifier.L0 -eq 361 -and $KeyIdentifier.L1 -eq 9 -and $KeyIdentifier.L2 -eq 20 }
                Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'ReadLapsPassword' -and $Details.Source -eq 'WindowsLapsEncrypted' -and -not (@($Details.Values) -match 'Vx5#Rk9!') }
                $Old = @($Ldap.ReadLapsPasswordHistory($Read))
                ConvertTo-PlainText $Old[0].Password | Should -Be 'Old1#pass'
                $Old[0].IsHistory | Should -BeTrue
                Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'ReadLapsPassword' -and $Details.History -eq 1 }

                Mock Get-PSGPOGkdiGroupKey { throw 'dc1.corp.contoso.com does not serve the Group Key Distribution Service: the encrypted LAPS passwords need a Windows domain controller (Samba AD does not serve it).' }
                $Refused = $Ldap.ReadLapsPassword($Computer)
                $Refused.Password | Should -BeNullOrEmpty
                $Refused.DecryptionError | Should -BeLike '*does not serve the Group Key Distribution Service*'
                $Refused.PasswordUpdateTime | Should -Be ([datetime]::new(2026, 11, 20, 3, 0, 0, [DateTimeKind]::Utc)) -Because 'the header of the blob says when it was set'
                Should -Invoke Write-PSGPOLogEntry -Times 1 -Exactly -ParameterFilter { $Level -eq 'Warning' -and $Source -eq 'LAPS' }
                Should -Invoke Write-PSGPOAuditEntry -Times 2 -Exactly -Because 'nothing read, nothing in the audit log'
            } finally {
                $script:PSGPOLapsDecryption = 'Auto'
            }
        }

        It 'Reads a legacy LAPS password' {
            Mock Invoke-PSGPOLdapBinarySearch { New-BinaryEntry -DistinguishedName $SearchBase -Text @{ 'ms-Mcs-AdmPwd' = 'Lg5%aB'; 'ms-Mcs-AdmPwdExpirationTime' = '134101011100000000' } }
            $Legacy = $Ldap.ReadLapsPassword($Computer)
            $Legacy.Source | Should -Be 'LegacyLaps'
            ConvertTo-PlainText $Legacy.Password | Should -Be 'Lg5%aB'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'ReadLapsPassword' -and $Details.Source -eq 'LegacyLaps' }
        }

        It 'Says why no password is read: the account may not, or the schema has no LAPS' {
            Mock Invoke-PSGPOLdapBinarySearch { New-BinaryEntry -DistinguishedName $SearchBase }
            { $Ldap.ReadLapsPassword($Computer) } | Should -Throw '*No LAPS password of PC1 is read: the computer has none, or the account CORP\adm-t1 may not read it (a confidential attribute).*'
            $Ldap.LapsSchema = [string[]]@()
            { $Ldap.ReadLapsPassword($Computer) } | Should -Throw '*the schema of corp.contoso.com has no LAPS (Windows LAPS: Update-LapsADSchema)*'
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Reads the LAPS the schema has' {
            $Ldap.LapsSchema = $null
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq '' } { [pscustomobject]@{ DistinguishedName = ''; Attributes = @{ schemaNamingContext = [string[]]@("CN=Schema,CN=Configuration,$Domain") } } }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -like 'CN=Schema,*' } {
                [pscustomobject]@{ DistinguishedName = "CN=ms-LAPS-PasswordExpirationTime,$SearchBase"; Attributes = @{ lDAPDisplayName = [string[]]@('msLAPS-PasswordExpirationTime') } }
            }
            $Ldap.GetLapsSchema() | Should -Be @('Windows')
            $Ldap.GetLapsSchema() | Should -Be @('Windows')
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter { $SearchBase -like 'CN=Schema,*' -and $Filter -like '*ms-Mcs-AdmPwdExpirationTime*' } -Because 'read once'
        }

        It 'Writes the expiration of the LAPS the computer has, and says it in the audit log' {
            $When = [datetime]::new(2026, 12, 1, 22, 0, 0, [DateTimeKind]::Utc)
            $null = $Ldap.SetLapsExpiration($Computer, $When)
            $script:Requests[0].Kind | Should -Be 'Modify'
            $script:Requests[0].Changes | Should -Be @("Replace msLAPS-PasswordExpirationTime $($When.ToFileTimeUtc())")
            Should -Invoke Invoke-PSGPOAddOnBeforeChange -Times 1 -Exactly
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'SetLapsPasswordExpiration' -and $Details.Kind -eq 'Windows' -and $Details.After -eq $When.ToString('o') }
            $Computer.LapsKind = 'Legacy'
            $null = $Ldap.SetLapsExpiration($Computer, $When)
            $script:Requests[1].Changes | Should -Be @("Replace ms-Mcs-AdmPwdExpirationTime $($When.ToFileTimeUtc())")
            $script:Refuse = @{ Modify = 'InsufficientAccessRights' }
            { $Ldap.SetLapsExpiration($Computer, $When) } | Should -Throw '*The LAPS expiration of PC1 was refused: the account CORP\adm-t1 has not the right to make it*'
            Should -Invoke Write-PSGPOAuditEntry -Times 2 -Exactly
        }
    }

    Describe 'Encrypted passwords (DPAPI-NG)' {
        It 'Derives the L2 key of a blob from the envelope of a domain controller as from its root key' {
            $Sd = New-PSGPOGkdiSecurityDescriptor -Sid $script:Admins
            $Envelope = New-TestEnvelope -Sid $script:Admins -L1 5 -L2 7
            foreach ($Wanted in @(@(5, 7), @(5, 3), @(5, 0), @(4, 31), @(4, 10), @(2, 0))) {
                $FromEnvelope = Get-PSGPOGkdiL2Key -Envelope $Envelope -L1 $Wanted[0] -L2 $Wanted[1]
                $FromRoot = Get-PSGPOGkdiSeedKey -RootKeyData $script:Root.Data -RootKeyId $script:Root.Id -SecurityDescriptor $Sd -L0 $script:Root.L0 -L1 $Wanted[0] -L2 $Wanted[1]
                [System.Convert]::ToHexString($FromEnvelope) | Should -Be ([System.Convert]::ToHexString($FromRoot)) -Because "L1 $($Wanted[0]), L2 $($Wanted[1])"
            }
            $Envelope.IsPublicKey = $true
            { Get-PSGPOGkdiL2Key -Envelope $Envelope -L1 5 -L2 7 } | Should -Throw '*the public key only*'
        }

        It 'Decrypts the blobs it encrypts as Windows does: <Name>' -ForEach @(@{ Algorithm = 'DH'; Name = 'DH' }, @{ Algorithm = 'ECDH_P256'; Name = 'ECDH_P256' }, @{ Algorithm = 'ECDH_P384'; Name = 'ECDH_P384' }, @{ Algorithm = ''; Name = 'symmetric key' }) {
            $Content = [System.Text.Encoding]::Unicode.GetBytes("{`"n`":`"Administrator`",`"t`":`"1dd0000`",`"p`":`"Kq7#x`"}`0")
            $Bytes = New-TestBlob -Content $Content -Sid $script:Admins -Algorithm $Algorithm
            $Blob = ConvertFrom-PSGPODpapiNgBlob -Bytes $Bytes
            $Blob.Sid | Should -Be $script:Admins
            $Blob.KeyIdentifier.IsPublicKey | Should -Be ([bool]$Algorithm)
            $Blob.KeyIdentifier.DomainName | Should -Be 'corp.contoso.com'
            $Blob.KeyIdentifier.RootKeyId | Should -Be $script:Root.Id
            $Envelope = New-TestEnvelope -Sid $script:Admins -Algorithm $Algorithm -PrivateKeyLength $(if ($Algorithm -eq 'ECDH_P384') { 384 } elseif ($Algorithm -like 'ECDH*') { 256 } else { 512 })
            $Plain = Unprotect-PSGPODpapiNgBlob -Blob $Blob -Envelope $Envelope
            [System.Convert]::ToHexString($Plain) | Should -Be ([System.Convert]::ToHexString($Content))
            (ConvertFrom-PSGPOLapsDecryptedContent -Bytes $Plain).Password | Should -Be 'Kq7#x'
            $Other = New-TestEnvelope -Sid 'S-1-5-21-1004336348-1177238915-682003330-519' -Algorithm $Algorithm -PrivateKeyLength $Envelope.PrivateKeyLength
            { Unprotect-PSGPODpapiNgBlob -Blob $Blob -Envelope $Other } | Should -Throw -Because 'the key of other readers does not decrypt it'
        }

        It 'Wraps and unwraps a key as RFC 3394 says' {
            $Kek = [System.Convert]::FromHexString('000102030405060708090A0B0C0D0E0F101112131415161718191A1B1C1D1E1F')
            $Key = [System.Convert]::FromHexString('00112233445566778899AABBCCDDEEFF000102030405060708090A0B0C0D0E0F')
            $Wrapped = '28C9F404C4B810F4CBCCB35CFB87F8263F5786E2D80ED326CBC7F0E71A99F43BFB988B9B7A02DD21'
            [System.Convert]::ToHexString((Invoke-PSGPOAesKeyWrap -Kek $Kek -Key $Key)) | Should -Be $Wrapped
            [System.Convert]::ToHexString((Invoke-PSGPOAesKeyUnwrap -Kek $Kek -Wrapped ([System.Convert]::FromHexString($Wrapped)))) | Should -Be ([System.Convert]::ToHexString($Key))
            $Kek[0] = 0xFF
            { Invoke-PSGPOAesKeyUnwrap -Kek $Kek -Wrapped ([System.Convert]::FromHexString($Wrapped)) } | Should -Throw '*not the right one*'
        }

        It 'Builds the security descriptor GetKey wants for the readers of a SID' {
            $Descriptor = [GPOToolsSecurityDescriptor]::Parse((New-PSGPOGkdiSecurityDescriptor -Sid $script:Admins))
            $Descriptor.Owner | Should -Be 'S-1-5-18'
            $Descriptor.Group | Should -Be 'S-1-5-18'
            @($Descriptor.Dacl).Count | Should -Be 2
            @($Descriptor.Dacl.Sid) | Should -Be @($script:Admins, 'S-1-1-0')
            @($Descriptor.Dacl.Mask) | Should -Be @(3, 2)
        }

        It 'Reads a GroupKeyEnvelope as a domain controller gives it' {
            $Text = { param($Value) [System.Text.Encoding]::Unicode.GetBytes("$Value`0") }
            $Kdf = [byte[]](@(0, 0, 0, 0, 1, 0, 0, 0) + [BitConverter]::GetBytes([int]14) + @(0, 0, 0, 0) + (& $Text 'SHA512'))
            $Parts = [ordered]@{ Kdf = (& $Text 'SP800_108_CTR_HMAC'); KdfParameters = $Kdf; Secret = (& $Text 'DH'); SecretParameters = $script:DhParameters; Domain = (& $Text 'corp.contoso.com'); Forest = (& $Text 'corp.contoso.com'); L1 = [byte[]](1..64); L2 = [byte[]](65..128) }
            $Header = [byte[]]([BitConverter]::GetBytes([int]1) + [System.Text.Encoding]::ASCII.GetBytes('KDSK') + [BitConverter]::GetBytes([int]2) + [BitConverter]::GetBytes([int]361) +
                [BitConverter]::GetBytes([int]9) + [BitConverter]::GetBytes([int]20) + $script:Root.Id.ToByteArray() +
                [BitConverter]::GetBytes([int]$Parts.Kdf.Length) + [BitConverter]::GetBytes([int]$Parts.KdfParameters.Length) + [BitConverter]::GetBytes([int]$Parts.Secret.Length) +
                [BitConverter]::GetBytes([int]$Parts.SecretParameters.Length) + [BitConverter]::GetBytes([int]512) + [BitConverter]::GetBytes([int]2048) +
                [BitConverter]::GetBytes([int]64) + [BitConverter]::GetBytes([int]64) + [BitConverter]::GetBytes([int]$Parts.Domain.Length) + [BitConverter]::GetBytes([int]$Parts.Forest.Length))
            $Bytes = [byte[]]($Header + $Parts.Kdf + $Parts.KdfParameters + $Parts.Secret + $Parts.SecretParameters + $Parts.Domain + $Parts.Forest + $Parts.L1 + $Parts.L2)
            $Envelope = ConvertFrom-PSGPOGroupKeyEnvelope -Bytes $Bytes
            $Envelope.L0 | Should -Be 361
            $Envelope.L1, $Envelope.L2 | Should -Be @(9, 20)
            $Envelope.RootKeyId | Should -Be $script:Root.Id
            $Envelope.KdfAlgorithm | Should -Be 'SP800_108_CTR_HMAC'
            $Envelope.Hash | Should -Be 'SHA512'
            $Envelope.SecretAgreementAlgorithm | Should -Be 'DH'
            $Envelope.PrivateKeyLength | Should -Be 512
            $Envelope.DomainName | Should -Be 'corp.contoso.com'
            [System.Convert]::ToHexString($Envelope.L2Key) | Should -Be ([System.Convert]::ToHexString([byte[]](65..128)))
            $Envelope.IsPublicKey | Should -BeFalse
            { ConvertFrom-PSGPOGroupKeyEnvelope -Bytes ([byte[]]$Bytes[0..100]) } | Should -Throw '*cut short*'
        }

        It 'Reads the header of an encrypted Windows LAPS password; refuses what is not one' {
            $Updated = [datetime]::new(2026, 11, 20, 3, 12, 44, [DateTimeKind]::Utc)
            $Bytes = New-PSGPOLapsEncryptedBlob -Account 'Administrator' -Text 'Zz9#' -Updated $Updated -Protection (New-TestBlob -Sid $script:Admins)
            $Laps = ConvertFrom-PSGPOLapsEncryptedBlob -Bytes $Bytes
            $Laps.Updated | Should -Be $Updated
            $Laps.Blob.Length | Should -Be ($Bytes.Length - 16)
            { ConvertFrom-PSGPOLapsEncryptedBlob -Bytes ([byte[]](1..10)) } | Should -Throw '*cut short*'
            { ConvertFrom-PSGPODpapiNgBlob -Bytes ([byte[]](1..40)) } | Should -Throw '*not a DPAPI-NG blob of Windows LAPS*'
        }
    }

    Describe 'Commands' {
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Gives the LAPS passwords of the computers named or piped, as secure strings or as texts' {
            $All = @('PAR-WS-001', "CN=PAR-WS-002,$Workstations" | Get-PSGPOLapsPassword -Directory $Directory)
            $All.Count | Should -Be 2
            $All[0].PSObject.TypeNames[0] | Should -Be 'PSGPOTools.LapsPassword'
            $All[0].Password | Should -BeOfType ([securestring])
            (Get-PSGPOLapsPassword -Directory $Directory -Identity PAR-WS-001 -AsPlainText).Password | Should -Be 'Tq4#wR8!kM2@vZ6x'
            @(Get-PSGPOObject -Directory $Directory -Container $Workstations -Type Computer | Get-PSGPOLapsPassword -Directory $Directory).Source | Should -Be @('WindowsLaps', 'LegacyLaps')
            $All = @(Get-PSGPOLapsPassword -Directory $Directory -Identity FS01 -AsPlainText -IncludeHistory)
            @($All.Password) | Should -Be @('Wd3@nF7#qL5!xT9$', 'Bm6%kR2&vZ8@pQ4#', 'Jy9!cH4$wN1^sE7*')
            @($All.IsHistory) | Should -Be @($false, $true, $true)
            $Directory.FindObject('FS01').LapsData.Password = ''
            Get-PSGPOLapsPassword -Directory $Directory -Identity FS01 -ErrorVariable Undecrypted -ErrorAction SilentlyContinue
            "$Undecrypted" | Should -BeLike '*The LAPS password of FS01 is encrypted and is not decrypted*'
            Get-PSGPOLapsPassword -Directory $Directory -Identity DC01 -ErrorVariable Problem -ErrorAction SilentlyContinue
            "$Problem" | Should -BeLike '*No LAPS password of DC01*'
        }

        It 'Expires LAPS passwords now or when asked, only what -WhatIf does not stop' {
            $Before = (Get-PSGPOObject -Directory $Directory -Container $Workstations -Type Computer | Where-Object Name -EQ 'PAR-WS-001').LapsExpirationTime
            Set-PSGPOLapsPasswordExpiration -Directory $Directory -Identity PAR-WS-001 -WhatIf
            $Directory.FindObject('PAR-WS-001').LapsExpirationTime | Should -Be $Before
            $Start = [datetime]::UtcNow.AddSeconds(-1)
            $Changed = Set-PSGPOLapsPasswordExpiration -Directory $Directory -Identity PAR-WS-001 -PassThru
            $Changed.Name | Should -Be 'PAR-WS-001'
            $Changed.LapsExpirationTime | Should -BeGreaterOrEqual $Start
            $When = [datetime]::new(2027, 1, 5, 21, 0, 0, [DateTimeKind]::Utc)
            'PAR-WS-002' | Set-PSGPOLapsPasswordExpiration -Directory $Directory -WhenEffective $When
            $Directory.FindObject('PAR-WS-002').LapsExpirationTime | Should -Be $When
            Set-PSGPOLapsPasswordExpiration -Directory $Directory -Identity DC01 -ErrorVariable Problem -ErrorAction SilentlyContinue
            "$Problem" | Should -BeLike '*DC01 has no LAPS password*'
        }
    }
}
