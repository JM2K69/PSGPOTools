#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# When Start-HMAD recommends Repair-PSGPODnsPartition, and what it recommends. The banner is in
# PSGPOTools.GuiMain.tests.ps1, the command in PSGPOTools.Dns.tests.ps1.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    Describe 'Recommendation of the repair of the DNS partitions' {
        BeforeEach {
            $script:Settings = @{}
            $script:Partitions = @(foreach ($Name in 'Domain', 'Forest') { [pscustomobject]@{ Partition = $Name; Name = "DC=${Name}DnsZones,DC=hardenbox,DC=labo"; DistinguishedName = "CN=$Name"; ReferenceDomain = ''; ExpectedDomain = 'DC=hardenbox,DC=labo'; CanWrite = $true } })
            Mock Get-PSGPOUserSetting { $script:Settings }
            Mock Set-PSGPOUserSetting { foreach ($Name in $Values.Keys) { $script:Settings[$Name] = $Values[$Name] } }
            Mock Get-PSGPODirectory { $Directory = [GPOToolsDirectory]::new('hardenbox.labo'); $Directory.DnsPartitions = $script:Partitions; $Directory }
        }

        It 'Names the partitions without a domain of reference, and the command for the domain of the window' {
            $Advice = Get-PSGPODnsPartitionAdvice
            $Advice.DomainName | Should -Be 'hardenbox.labo'
            $Advice.Partitions | Should -Be @('DomainDnsZones', 'ForestDnsZones')
            $Advice.Command | Should -Be 'Repair-PSGPODnsPartition'
            $script:Partitions[0].ReferenceDomain = 'DC=hardenbox,DC=labo'
            $Account = [pscredential]::new('admin', [securestring]::new())
            $Advice = Get-PSGPODnsPartitionAdvice -DomainParameters @{ Server = 'dc.hardenbox.labo'; UseSsl = [switch]$true; Credential = $Account }
            $Advice.Partitions | Should -Be @('ForestDnsZones')
            $Advice.Command | Should -Be 'Repair-PSGPODnsPartition -Server dc.hardenbox.labo -UseSsl -Credential (Get-Credential)'
            $Errors = $null
            $null = [System.Management.Automation.Language.Parser]::ParseInput($Advice.Command, [ref]$null, [ref]$Errors)
            $Errors.Count | Should -Be 0
        }

        It 'Recommends nothing when the setting is there, or to an account that may not write it' {
            foreach ($Each in $script:Partitions) { $Each.CanWrite = $false }
            Get-PSGPODnsPartitionAdvice | Should -BeNullOrEmpty
            $script:Partitions[0].CanWrite = $true
            Get-PSGPODnsPartitionAdvice | Should -BeNullOrEmpty -Because 'the command would be refused for the other partition'
            foreach ($Each in $script:Partitions) { $Each.ReferenceDomain = 'DC=hardenbox,DC=labo' }
            Get-PSGPODnsPartitionAdvice | Should -BeNullOrEmpty
            $script:Partitions = @()
            Get-PSGPODnsPartitionAdvice | Should -BeNullOrEmpty
        }

        It 'Recommends nothing for a domain it was asked not to recommend it for again' {
            Set-PSGPODnsPartitionDeclined -DomainName 'other.labo' -Confirm:$false
            Get-PSGPODnsPartitionAdvice | Should -Not -BeNullOrEmpty
            Set-PSGPODnsPartitionDeclined -DomainName 'hardenbox.labo' -Confirm:$false
            $script:Settings.DnsPartitionDeclined | Should -Be @('hardenbox.labo', 'other.labo')
            Get-PSGPODnsPartitionAdvice | Should -BeNullOrEmpty
        }

        It 'Does not wait, when the window closes, for a check that a domain controller keeps waiting' {
            $Worker = New-PSGPOWindowWorker
            $null = $Worker.PowerShell.EndInvoke($Worker.Handle)
            $Worker.PowerShell.Commands.Clear()
            # As a call to a domain controller: nothing stops it before its end.
            $null = $Worker.PowerShell.AddScript('[System.Threading.Thread]::Sleep(6000)')
            $null = $Worker.PowerShell.BeginInvoke()
            [System.Threading.Thread]::Sleep(300)
            $Watch = [System.Diagnostics.Stopwatch]::StartNew()
            Remove-PSGPOWindowWorker -Worker $Worker
            $Watch.ElapsedMilliseconds | Should -BeLessThan 3000
        }
    }
}
