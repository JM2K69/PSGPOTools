#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The replication forced between two domain controllers, one object replicated, and a DNS zone moved
# to another partition while both answer its names. Against a throwaway domain only
# (CI/Start-SambaReplicationLab.sh makes one): PSGPOTOOLS_TEST_REPLICATION_SERVERS has the names of its two
# domain controllers, 'dc1.repl.test,dc2.repl.test', and the account has a Kerberos ticket of its
# administrator. These tests make and delete objects and zones at the root of the domain.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
    $Run = @("$env:PSGPOTOOLS_TEST_REPLICATION_SERVERS" -split ',' | Where-Object { $_ }).Count -eq 2
}

Describe 'Replication between two domain controllers' -Skip:(-not $Run) {
    BeforeAll {
        $First, $Second = "$env:PSGPOTOOLS_TEST_REPLICATION_SERVERS" -split ',' | ForEach-Object Trim
        $FirstName, $SecondName = $First, $Second | ForEach-Object { ($_ -split '\.')[0].ToUpperInvariant() }
        $Read = Get-PSGPODirectory -Server $First
        $Domain = $Read.Domain.DistinguishedName
        $Unit = "HMAD-Replication-$PID"
        $ZoneName = "oaduc-moved.$($Read.DomainName)"
        # The answer of the DNS server of a domain controller
        function Get-TestDnsAnswer {
            param([string]$Server, [string]$Name, [string]$Type = 'A')
            @(dig +short +time=2 +tries=1 $Type $Name "@$Server" | Where-Object { $_ -and $_ -notlike ';*' } | Sort-Object)
        }
        function Get-TestPartition {
            param([string]$Server)
            @(Get-PSGPODnsZone -Directory (Get-PSGPODirectory -Server $Server) -Name $ZoneName | ForEach-Object { $_.Partition })
        }
    }
    AfterAll {
        if ($Read) {
            Get-ADOrganizationalUnit -Filter "Name -like 'HMAD-Replication-*'" -Server $First | Remove-ADOrganizationalUnit -Recursive -Confirm:$false
            foreach ($Left in Get-PSGPODnsZone -Directory (Get-PSGPODirectory -Server $First) -Name $ZoneName) { Remove-PSGPODnsZone -Directory (Get-PSGPODirectory -Server $First) -Zone $Left -Confirm:$false }
        }
    }

    It 'Replicates every naming context of every domain controller' {
        $Result = @(Sync-PSGPOReplication -Directory $Read)
        @($Result | Where-Object Status -NE 'Success' | ForEach-Object { "$_ $($_.Message)" }) | Should -BeNullOrEmpty
        @($Result | ForEach-Object { "$($_.Source)>$($_.Destination)" } | Sort-Object -Unique) | Should -Be @("$FirstName>$SecondName", "$SecondName>$FirstName")
        @($Result.Partition | Sort-Object -Unique).Count | Should -BeGreaterOrEqual 5 -Because 'the schema, the configuration, the domain and the two partitions of the DNS'
    }

    It 'Brings a change to the other domain controller at once' {
        New-ADOrganizationalUnit -Name $Unit -Path $Domain -ProtectedFromAccidentalDeletion $false -Server $First
        $Result = @(Sync-PSGPOReplication -Directory $Read -DomainController $Second -Source $First -Partition $Domain)
        @($Result.Status) | Should -Be @('Success')
        (Get-ADOrganizationalUnit -Identity "OU=$Unit,$Domain" -Server $Second).Name | Should -Be $Unit
    }

    It 'Replicates one object with Sync-ADObject, by its name or from the pipeline' {
        New-ADUser -Name 'repl1' -SamAccountName 'repl1' -Path "OU=$Unit,$Domain" -Server $First
        Sync-ADObject -Object "CN=repl1,OU=$Unit,$Domain" -Source $First -Destination $Second
        (Get-ADUser -Identity 'repl1' -Server $Second).Name | Should -Be 'repl1'
        Set-ADUser -Identity 'repl1' -Description 'changed' -Server $First
        (Get-ADUser -Identity 'repl1' -Server $First | Sync-ADObject -Destination $Second -PassThru).DistinguishedName | Should -Be "CN=repl1,OU=$Unit,$Domain"
        (Get-ADUser -Identity 'repl1' -Properties Description -Server $Second).Description | Should -Be 'changed'
        { Sync-ADObject -Object "CN=repl1,OU=$Unit,$Domain" -Source 'nowhere' -Destination $Second -ErrorAction Stop } | Should -Throw "*'nowhere' is not a domain controller*"
    }

    It 'Moves a DNS zone to each partition, with its records: both domain controllers answer it, neither has it twice' {
        $null = New-PSGPODnsZone -Directory $Read -Name $ZoneName -DynamicUpdate None
        $null = Add-PSGPODnsRecord -Directory $Read -Zone $ZoneName -Name 'www' -Type A -Data '10.99.7.1' -TimeToLive 1
        $null = Add-PSGPODnsRecord -Directory $Read -Zone $ZoneName -Name '_sip._tcp' -Type SRV -Data "sip.$ZoneName" -Port 5060 -TimeToLive 1
        $Before = @(Get-PSGPODnsRecord -Directory $Read -Zone $ZoneName | ForEach-Object { "$($_.Name) $($_.Type) $($_.Data) $($_.TimeToLive)" } | Sort-Object)
        foreach ($Partition in 'Forest', 'Legacy', 'Domain') {
            $Directory = Get-PSGPODirectory -Server $First
            $Moved = Move-PSGPODnsZone -Directory $Directory -Zone $ZoneName -Partition $Partition -PassThru -Confirm:$false -WarningAction SilentlyContinue
            $Moved.Partition | Should -Be $Partition
            foreach ($Server in $First, $Second) {
                Get-TestPartition $Server | Should -Be @($Partition) -Because "$Server has the zone in its new partition only"
                Get-TestDnsAnswer $Server "www.$ZoneName" | Should -Be @('10.99.7.1') -Because "$Server answers it after its move to $Partition"
            }
            @(Get-PSGPODnsRecord -Directory (Get-PSGPODirectory -Server $Second) -Zone $ZoneName | ForEach-Object { "$($_.Name) $($_.Type) $($_.Data) $($_.TimeToLive)" } | Sort-Object) | Should -Be $Before
        }
        # Written where it is now
        $null = Add-PSGPODnsRecord -Directory (Get-PSGPODirectory -Server $First) -Zone $ZoneName -Name 'after' -Type A -Data '10.99.7.2' -TimeToLive 1
        Get-TestDnsAnswer $First "after.$ZoneName" | Should -Be @('10.99.7.2')
    }

    Context 'A move that something stops, or that others write during' {
        BeforeAll {
            # The records of the zone in a partition of a domain controller, 'www 10.99.7.1'; nothing when it is not there
            function Get-TestRecord {
                param([string]$Server, [string]$Partition)
                $Read = Get-PSGPODirectory -Server $Server
                foreach ($Found in @(Get-PSGPODnsZone -Directory $Read -Name $ZoneName | Where-Object Partition -EQ $Partition)) {
                    Get-PSGPODnsRecord -Directory $Read -Zone $Found | Where-Object Type -EQ 'A' | ForEach-Object { "$($_.Name) $($_.Data)" } | Sort-Object
                }
            }
            # What a move leaves under another name, in every partition of a domain controller
            function Get-TestLeftover {
                param([string]$Server)
                foreach ($Base in "DC=DomainDnsZones,$Domain", "DC=ForestDnsZones,$Domain", "CN=System,$Domain") {
                    Get-ADObject -LDAPFilter '(&(objectClass=dnsZone)(|(name=..InProgress-*)(name=..Deleted-*)))' -SearchBase $Base -Server $Server | ForEach-Object { $_.DistinguishedName }
                }
            }
            # A record written in the zone of a partition of a domain controller, as a dynamic update there
            function Set-TestRecord {
                param([string]$Server, [string]$Partition, [string]$Name, [string]$Data)
                $Read = Get-PSGPODirectory -Server $Server
                $Found = @(Get-PSGPODnsZone -Directory $Read -Name $ZoneName | Where-Object Partition -EQ $Partition)[0]
                foreach ($Old in @(Get-PSGPODnsRecord -Directory $Read -Zone $Found | Where-Object { $_.Name -eq $Name -and $_.Type -eq 'A' })) { $null = Remove-PSGPODnsRecord -Directory $Read -Record $Old -Confirm:$false }
                $null = Add-PSGPODnsRecord -Directory $Read -Zone $Found -Name $Name -Type A -Data $Data -TimeToLive 1
            }
            # The rename of a zone, as the module does it: for the mocks that do it, then something else
            function Rename-TestZone {
                param($Connection, [string]$DistinguishedName, [string]$NewDistinguishedName)
                $Name, $Parent = $NewDistinguishedName -split ',', 2
                [void]$Connection.SendRequest([System.DirectoryServices.Protocols.ModifyDNRequest]::new($DistinguishedName, $Parent, $Name))
            }
            Mock -ModuleName HMAD Write-PSGPOAuditEntry { }
        }
        BeforeEach {
            # A zone of its own in DomainDnsZones for each one, on both domain controllers
            $ZoneName = "oaduc-stop$(Get-Random -Maximum 99999).$($Read.DomainName)"
            $Directory = Get-PSGPODirectory -Server $First
            $null = New-PSGPODnsZone -Directory $Directory -Name $ZoneName -DynamicUpdate None
            $null = Add-PSGPODnsRecord -Directory $Directory -Zone $ZoneName -Name 'www' -Type A -Data '10.99.7.1' -TimeToLive 1
            $null = Sync-PSGPOReplication -Directory $Directory -DomainController $Second -Source $First -Partition "DC=DomainDnsZones,$Domain"
        }
        AfterEach {
            foreach ($Left in Get-PSGPODnsZone -Directory (Get-PSGPODirectory -Server $First) -Name $ZoneName) { Remove-PSGPODnsZone -Directory (Get-PSGPODirectory -Server $First) -Zone $Left -Confirm:$false }
        }

        It 'Takes with it what was written on the other domain controller only' {
            Set-TestRecord $Second Domain 'elsewhere' '10.99.7.3'
            Move-PSGPODnsZone -Directory $Directory -Zone $ZoneName -Partition Forest -Confirm:$false
            Get-TestRecord $First Forest | Should -Be @('elsewhere 10.99.7.3', 'www 10.99.7.1')
            Get-TestLeftover $First | Should -BeNullOrEmpty
        }

        It 'Gives the zone its name again when its rename was done but the answer never came, and keeps what the DNS wrote in the copy' {
            Mock -ModuleName HMAD Rename-PSGPOLdapZone { Rename-TestZone $Connection $DistinguishedName $NewDistinguishedName }
            Mock -ModuleName HMAD Rename-PSGPOLdapZone {
                Set-TestRecord $First Forest 'live' '10.99.7.4'
                Set-TestRecord $Second Forest 'live-there' '10.99.7.5'
                Rename-TestZone $Connection $DistinguishedName $NewDistinguishedName
                throw 'The answer never came.'
            } -ParameterFilter { $NewDistinguishedName -like 'DC=..Deleted-*' }
            { Move-PSGPODnsZone -Directory $Directory -Zone $ZoneName -Partition Forest -Confirm:$false -ErrorAction Stop } | Should -Throw 'The answer never came.'
            Get-TestRecord $First Domain | Should -Be @('live 10.99.7.4', 'live-there 10.99.7.5', 'www 10.99.7.1') -Because 'the zone is where it was, with the records the DNS servers took in the copy, that of the other domain controller too'
            Get-TestPartition $First | Should -Be @('Domain')
            Get-TestPartition $Second | Should -Be @('Domain')
            foreach ($Server in $First, $Second) { Get-TestLeftover $Server | Should -BeNullOrEmpty }
            Get-TestDnsAnswer $First "www.$ZoneName" | Should -Be @('10.99.7.1')
            Should -Invoke -ModuleName HMAD Write-PSGPOAuditEntry -Times 0 -Exactly -ParameterFilter { $Action -eq 'MoveDnsZone' }
        }

        It 'Says it in the audit log, and deletes nothing, when what was done cannot be undone' {
            Mock -ModuleName HMAD Rename-PSGPOLdapZone { Rename-TestZone $Connection $DistinguishedName $NewDistinguishedName }
            Mock -ModuleName HMAD Start-Sleep { }
            Mock -ModuleName HMAD Rename-PSGPOLdapZone { throw 'No rename.' } -ParameterFilter { $DistinguishedName -like 'DC=..Deleted-*' }
            Mock -ModuleName HMAD Rename-PSGPOLdapZone { Rename-TestZone $Connection $DistinguishedName $NewDistinguishedName; throw 'The answer never came.' } -ParameterFilter { $NewDistinguishedName -like 'DC=..Deleted-*' }
            { Move-PSGPODnsZone -Directory $Directory -Zone $ZoneName -Partition Forest -Confirm:$false -ErrorAction Stop } | Should -Throw "The answer never came. What was done could not be undone (No rename.). The zone and its copy are under these names: DC=..Deleted-$ZoneName,CN=MicrosoftDNS,DC=DomainDnsZones,$Domain ; DC=$ZoneName,CN=MicrosoftDNS,DC=ForestDnsZones,$Domain. Keep one of them*" -Because 'these are the names that are left'
            Get-TestRecord $First Forest | Should -Be @('www 10.99.7.1') -Because 'the copy is the only one that answers: it stays'
            Should -Invoke -ModuleName HMAD Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'MoveDnsZone' -and $Details.NotUndone -like "DC=..Deleted-$ZoneName,* ; DC=$ZoneName,*" }
            Get-TestLeftover $First | ForEach-Object { Remove-ADObject -Identity $_ -Recursive -Server $First -Confirm:$false }
        }

        It 'Keeps the last change of a name, made in the old zone elsewhere or in the new one' {
            Mock -ModuleName HMAD Rename-PSGPOLdapZone { Rename-TestZone $Connection $DistinguishedName $NewDistinguishedName }
            Mock -ModuleName HMAD Rename-PSGPOLdapZone {
                # Both zones are there: each name is written in one of them, then in the other
                Set-TestRecord $Second Domain 'newer-here' '10.99.7.10'
                Set-TestRecord $First Forest 'newer-there' '10.99.7.11'
                Start-Sleep -Milliseconds 2100
                Set-TestRecord $First Forest 'newer-here' '10.99.7.20'
                Set-TestRecord $Second Domain 'newer-there' '10.99.7.21'
                Rename-TestZone $Connection $DistinguishedName $NewDistinguishedName
            } -ParameterFilter { $NewDistinguishedName -like 'DC=..Deleted-*' }
            Move-PSGPODnsZone -Directory $Directory -Zone $ZoneName -Partition Forest -Confirm:$false
            Get-TestRecord $First Forest | Should -Be @('newer-here 10.99.7.20', 'newer-there 10.99.7.21', 'www 10.99.7.1')
            Get-TestLeftover $First | Should -BeNullOrEmpty
        }

        It 'Keeps the old copy while a domain controller has the old zone, and asks it twice' {
            $script:Real = & (Get-Module HMAD) { ${function:Send-PSGPODnsRemoval} }
            $script:Refused = 1
            $script:Calls = 0
            Mock -ModuleName HMAD Send-PSGPODnsRemoval {
                $script:Calls++
                if ($script:Calls -le $script:Refused) { return [ordered]@{ 'behind.test' = 'refused' } }
                & $script:Real @PesterBoundParameters
            }
            Move-PSGPODnsZone -Directory $Directory -Zone $ZoneName -Partition Forest -Confirm:$false -WarningVariable Notes -WarningAction SilentlyContinue
            $Notes | Should -BeNullOrEmpty -Because 'it followed the second time'
            Get-TestLeftover $First | Should -BeNullOrEmpty
            $script:Calls = 0
            $script:Refused = 2
            Move-PSGPODnsZone -Directory (Get-PSGPODirectory -Server $First) -Zone $ZoneName -Partition Domain -Confirm:$false -WarningVariable Notes -WarningAction SilentlyContinue
            $Kept = "DC=..Deleted-$ZoneName,CN=MicrosoftDNS,DC=ForestDnsZones,$Domain"
            Get-TestLeftover $First | Should -Be @($Kept)
            "$Notes" | Should -BeLike "*old copy of the zone is kept, as $($Kept): *behind.test (refused)*still in its old partition too on behind.test (refused)*"
            Get-TestRecord $First Domain | Should -Be @('www 10.99.7.1')
            Remove-ADObject -Identity $Kept -Recursive -Server $First -Confirm:$false
        }

        It 'Does not delete the old copy an earlier move kept: it is to be looked at first' {
            $Old = "DC=..Deleted-$ZoneName,CN=MicrosoftDNS,DC=DomainDnsZones,$Domain"
            New-ADObject -Name "..Deleted-$ZoneName" -Type dnsZone -Path "CN=MicrosoftDNS,DC=DomainDnsZones,$Domain" -Server $First
            Mock -ModuleName HMAD ConvertFrom-PSGPOGeneralizedTime { [datetime]::UtcNow.AddDays(-2) }
            { Move-PSGPODnsZone -Directory $Directory -Zone $ZoneName -Partition Forest -Force -Confirm:$false -ErrorAction Stop } | Should -Throw "An old copy of the zone $ZoneName was left by its last move: $Old.*"
            Get-TestLeftover $First | Should -Be @($Old)
            Remove-ADObject -Identity $Old -Recursive -Server $First -Confirm:$false
        }

        It 'Leaves alone what another move does with the same zone' {
            # Its copy, made since the checks
            $Theirs = "DC=..InProgress-$ZoneName,CN=MicrosoftDNS,DC=ForestDnsZones,$Domain"
            $script:Real = & (Get-Module HMAD) { ${function:Receive-PSGPODnsPartition} }
            $script:Other = { New-ADObject -Name "..InProgress-$ZoneName" -Type dnsZone -Path "CN=MicrosoftDNS,DC=ForestDnsZones,$Domain" -Server $First }
            Mock -ModuleName HMAD Receive-PSGPODnsPartition { & $script:Other; & $script:Real @PesterBoundParameters }
            { Move-PSGPODnsZone -Directory $Directory -Zone $ZoneName -Partition Forest -Confirm:$false -ErrorAction Stop } | Should -Throw
            Get-TestLeftover $First | Should -Be @($Theirs) -Because 'the copy is not that of this move'
            Get-TestRecord $First Domain | Should -Be @('www 10.99.7.1')
            # While it is there, no move of the zone starts, to any partition, -Force or not
            foreach ($Partition in 'Forest', 'Legacy') { { Move-PSGPODnsZone -Directory $Directory -Zone $ZoneName -Partition $Partition -Force -Confirm:$false -ErrorAction Stop } | Should -Throw "*is being moved, or its last move stopped less than 30 minutes ago: $Theirs is there*" }
            Remove-ADObject -Identity $Theirs -Recursive -Server $First -Confirm:$false

            # The zone, renamed by the other move just before this one does
            Mock -ModuleName HMAD Receive-PSGPODnsPartition { & $script:Real @PesterBoundParameters }
            Mock -ModuleName HMAD Rename-PSGPOLdapZone { Rename-TestZone $Connection $DistinguishedName $NewDistinguishedName }
            Mock -ModuleName HMAD Rename-PSGPOLdapZone {
                Rename-TestZone $Connection $DistinguishedName $NewDistinguishedName
                Rename-TestZone $Connection $DistinguishedName $NewDistinguishedName
            } -ParameterFilter { $NewDistinguishedName -like 'DC=..Deleted-*' }
            { Move-PSGPODnsZone -Directory $Directory -Zone $ZoneName -Partition Forest -Confirm:$false -ErrorAction Stop } | Should -Throw
            Get-TestPartition $First | Should -BeNullOrEmpty -Because 'the other move has the zone, and the copy of this one is deleted'
            Get-TestLeftover $First | Should -Be @("DC=..Deleted-$ZoneName,CN=MicrosoftDNS,DC=DomainDnsZones,$Domain")
            Get-TestLeftover $First | ForEach-Object { Remove-ADObject -Identity $_ -Recursive -Server $First -Confirm:$false }
        }

        It 'Undoes what it did when the user stops it (Ctrl+C)' {
            $Shell = [powershell]::Create()
            try {
                $null = $Shell.AddScript({
                        param($Manifest, $Server, $Name)
                        Import-Module $Manifest
                        # As a domain controller that takes long to answer
                        & (Get-Module HMAD) { function script:Send-PSGPODnsPartition { Start-Sleep -Seconds 60; [ordered]@{} } }
                        Move-PSGPODnsZone -Zone $Name -Partition Forest -Server $Server -Confirm:$false
                    }).AddArgument((Get-Module HMAD).Path).AddArgument($First).AddArgument($ZoneName)
                $Running = $Shell.BeginInvoke()
                $Clock = [System.Diagnostics.Stopwatch]::StartNew()
                while (-not @(Get-TestLeftover $First).Count -and $Clock.Elapsed.TotalSeconds -lt 30) { Start-Sleep -Milliseconds 300 }
                Get-TestLeftover $First | Should -Be @("DC=..InProgress-$ZoneName,CN=MicrosoftDNS,DC=ForestDnsZones,$Domain")
                $Running.IsCompleted | Should -BeFalse
                $Shell.Stop()
            } finally { $Shell.Dispose() }
            Get-TestLeftover $First | Should -BeNullOrEmpty
            Get-TestPartition $First | Should -Be @('Domain')
            Get-TestRecord $First Domain | Should -Be @('www 10.99.7.1')
        }
    }

    It 'Does not convert a zone of a DNS server of Samba, and changes nothing' {
        { Convert-PSGPODnsZone -Directory (Get-PSGPODirectory -Server $First) -Zone $ZoneName -ZoneFile 'moved.dns' -Confirm:$false -ErrorAction Stop } | Should -Throw '*domain controller of Samba*Nothing was changed*'
        Get-TestPartition $First | Should -Be @('Domain')
        Get-TestDnsAnswer $First "www.$ZoneName" | Should -Be @('10.99.7.1')
    }
}
