#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The links of a GPO deleted: read again from the domain, so that one added since the directory was
# read, or one of a site of the forest, does not stay, to a GPO not found. The domain is a table of
# gPLink values behind the LDAP functions; the same on a real domain is in PSGPOTools.GroupPolicyLdap.tests.ps1.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    Describe 'The links of a GPO deleted from a domain' {
        BeforeEach {
            $Dn = 'DC=contoso,DC=com'
            $Id = [guid]'8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E21'
            $GpoDn = "CN={$("$Id".ToUpperInvariant())},CN=Policies,CN=System,$Dn"
            $OtherDn = "CN={11111111-2222-3333-4444-555555555555},CN=Policies,CN=System,$Dn"
            $Servers = "OU=Servers,$Dn"
            $Kiosks = "OU=Kiosks,$Dn"
            $New = "OU=New,$Dn"
            $Site = "CN=Paris,CN=Sites,CN=Configuration,$Dn"

            $Directory = [GPOToolsLdapDirectory]::new('contoso.com', $Dn, 'dc1.contoso.com', 'Samba AD')
            $Gpo = $Directory.AddExistingGpo([GPOToolsGpo]@{ DisplayName = 'Printers'; Id = $Id; DistinguishedName = $GpoDn })
            $Other = $Directory.AddExistingGpo([GPOToolsGpo]@{ DisplayName = 'Other'; Id = [guid]'11111111-2222-3333-4444-555555555555'; DistinguishedName = $OtherDn })
            foreach ($Name in 'Servers', 'Kiosks') { $null = $Directory.AddOrganizationalUnit($Directory.Domain, $Name) }
            $null = $Directory.AddSite('Paris', $Site)
            # As the directory was read: linked to Servers only.
            $Directory.SetLinks($Directory.FindSom($Servers), "[LDAP://$OtherDn;0][LDAP://$GpoDn;0]")

            # As the domain is now: Kiosks, an OU created since and a site too, the name of the GPO as GPMC writes it.
            $script:GpLinks = [ordered]@{
                $Servers = "[LDAP://$OtherDn;0][LDAP://$GpoDn;0]"
                $Kiosks = "[LDAP://$($GpoDn.ToLowerInvariant());2]"
                $New = "[LDAP://$GpoDn;1]"
                $Site = "[LDAP://$GpoDn;0][LDAP://$OtherDn;0]"
            }
            $script:Writable = @($script:GpLinks.Keys)
            $script:Actions = [System.Collections.Generic.List[string]]::new()
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch {
                if (-not $SearchBase) { return [pscustomobject]@{ DistinguishedName = ''; Attributes = @{ configurationNamingContext = [string[]]@('CN=Configuration,DC=contoso,DC=com') } } }
                $InSites = $SearchBase -like 'CN=Sites,*'
                foreach ($Each in @($script:GpLinks.Keys)) {
                    if (($Each -like '*,CN=Sites,*') -ne $InSites -or $Filter -notmatch 'gPLink=\*(\{[-0-9A-F]+\})\*' -or $script:GpLinks[$Each] -notlike "*$($Matches[1])*") { continue }
                    [pscustomobject]@{ DistinguishedName = $Each; Attributes = @{ name = [string[]]@($Each -replace '^\w+=([^,]+),.*$', '$1'); gPLink = [string[]]@($script:GpLinks[$Each]); allowedAttributesEffective = [string[]]@(if ($Each -in $script:Writable) { 'gPLink' }) } }
                }
            }
            Mock Update-PSGPODomainGpLink {
                $script:GpLinks[$Som.DistinguishedName] = "$(& $Change $script:GpLinks[$Som.DistinguishedName])"
                $script:Actions.Add("unlink $($Som.Name)")
                $script:GpLinks[$Som.DistinguishedName]
            }
            Mock Assert-PSGPODomainGpoRemoval { }
            Mock Remove-PSGPODomainGpo { $script:Actions.Add('delete') }
            Mock Remove-PSGPOGpoContainer { $script:Actions.Add("delete the container$(if ($KeepLinks) { ', links kept' })") }
            Mock Write-PSGPOAuditEntry { }
        }

        It 'Finds every link of the domain and of the sites, and gives the directory what it did not have' {
            $Found = @($Directory.FindLinksOf($Gpo))
            $Found.Som.DistinguishedName | Should -Be @($Servers, $Kiosks, $New, $Site)
            $Found.Som.Kind | Should -Be @('OrganizationalUnit', 'OrganizationalUnit', 'OrganizationalUnit', 'Site')
            $Found.CanDelete | Should -Not -Contain $false
            @($Directory.GetLinksOf($Gpo).Som.Name | Sort-Object) | Should -Be @('Kiosks', 'Servers')
            $Directory.FindSom($Kiosks).Links[0].Enforced | Should -BeTrue
            $Directory.FindSom($Kiosks).Links[0].Gpo | Should -Be $Gpo -Because 'whatever the case of its name in gPLink'
            @($Directory.GetSiteLinksOf($Gpo).Som.Name) | Should -Be @('Paris')
        }

        It 'Forgets a link the domain does not have anymore' {
            $script:GpLinks[$Servers] = "[LDAP://$OtherDn;0]"
            @($Directory.FindLinksOf($Gpo)).Som.Name | Should -Not -Contain 'Servers'
            @($Directory.FindSom($Servers).Links.Gpo) | Should -Be @($Other)
            $Directory.FindSom($Servers).Links[0].Order | Should -Be 1
        }

        It 'Does not take the link of a GPO of another domain that has the same GUID' {
            $script:GpLinks[$New] = "[LDAP://CN={$("$Id".ToUpperInvariant())},CN=Policies,CN=System,DC=child,$Dn;0]"
            @($Directory.FindLinksOf($Gpo)).Som.Name | Should -Be @('Servers', 'Kiosks', 'Paris')
        }

        It 'Deletes them all with the GPO, the sites last: <_>' -ForEach 'Remove-PSGPO', 'Remove-GPO' {
            Mock Resolve-PSGPOGpoDirectory { $Directory }
            Mock Use-PSGPODomainConfiguration { }
            if ($_ -eq 'Remove-PSGPO') { $Removed = Remove-PSGPO -Name 'Printers' -Directory $Directory -NoBackup -Confirm:$false -WarningVariable Warnings }
            else { Remove-GPO -Name 'Printers' -WarningVariable Warnings }
            $Warnings | Should -BeNullOrEmpty
            $script:Actions | Should -Be @('unlink Servers', 'unlink Kiosks', 'unlink New', 'delete', 'unlink Paris')
            $script:GpLinks.Values | Should -Not -BeLike "*$Id*"
            $script:GpLinks[$Servers], $script:GpLinks[$Site] | Should -Be @("[LDAP://$OtherDn;0]", "[LDAP://$OtherDn;0]") -Because 'the links of the other GPOs stay'
            $Directory.Gpos.DisplayName | Should -Be @('Other')
            if ($_ -eq 'Remove-PSGPO') { $Removed.Links | Should -Be @($Servers, $Kiosks, $New, $Site) }
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'RemoveLink' -and $Target -eq 'CN=Paris,CN=Sites,CN=Configuration,DC=contoso,DC=com' }
        }

        It 'Deletes the GPO and names the sites where the account has no right' {
            $script:Writable = @($Servers, $Kiosks, $New)
            $Removed = Remove-PSGPO -Name 'Printers' -Directory $Directory -NoBackup -Confirm:$false -WarningVariable Warnings 3>$null
            $Removed.SitesLeft | Should -Be @('Paris')
            $Removed.Links | Should -Not -Contain $Site
            "$Warnings" | Should -BeLike "*the account cannot delete its links to the sites Paris:*"
            $Directory.Gpos.DisplayName | Should -Be @('Other')
            $Left = @($Directory.FindSite('Paris').Links | Where-Object GpoDistinguishedName -EQ $GpoDn)
            $Left.Count | Should -Be 1
            $Left[0].Gpo | Should -BeNullOrEmpty -Because 'a link to a GPO not found'
        }

        It 'Remove-PSGPO deletes nothing when a link of the domain it did not know of cannot be deleted' {
            $script:Writable = @($Servers, $Kiosks, $Site)
            Remove-PSGPO -Name 'Printers' -Directory $Directory -NoBackup -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable Errors
            "$Errors" | Should -BeLike "*cannot delete the links of the GPO 'Printers' to New*"
            $script:Actions | Should -BeNullOrEmpty
            $Directory.FindGpo('Printers') | Should -Be $Gpo
        }

        It 'Remove-GPO deletes the other links then, and names every one that remains' {
            Mock Resolve-PSGPOGpoDirectory { $Directory }
            $script:Writable = @($Servers, $Kiosks)
            Remove-GPO -Name 'Printers' -WarningVariable Warnings 3>$null
            "$Warnings" | Should -BeLike "*the account cannot delete its links to New, the site Paris."
            $script:Actions | Should -Be @('unlink Servers', 'unlink Kiosks', 'delete the container')
        }

        It 'Remove-GPO -KeepLinks deletes no link, those of the sites included' {
            Mock Resolve-PSGPOGpoDirectory { $Directory }
            Remove-GPO -Name 'Printers' -KeepLinks -WarningVariable Warnings
            $Warnings | Should -BeNullOrEmpty
            $script:Actions | Should -Be @('delete the container, links kept')
            $script:GpLinks[$Site] | Should -BeLike "*$Id*"
        }

        It 'Keeps the links of a GPO this computer cannot delete: <_>' -ForEach 'Remove-PSGPO', 'Remove-GPO' {
            Mock Assert-PSGPODomainGpoRemoval { throw 'This change needs samba-tool on this computer.' }
            Mock Resolve-PSGPOGpoDirectory { $Directory }
            if ($_ -eq 'Remove-PSGPO') { Remove-PSGPO -Name 'Printers' -Directory $Directory -NoBackup -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable Errors }
            else { Remove-GPO -Name 'Printers' -ErrorAction SilentlyContinue -ErrorVariable Errors }
            "$Errors" | Should -BeLike '*needs samba-tool*'
            $script:Actions | Should -BeNullOrEmpty
            $Directory.FindGpo('Printers') | Should -Be $Gpo
        }

        It 'Says which links are gone when the GPO could not be deleted after them: <_>' -ForEach 'Remove-PSGPO', 'Remove-GPO' {
            Mock Remove-PSGPODomainGpo { throw 'samba-tool gpo del failed (255): access denied.' }
            Mock Resolve-PSGPOGpoDirectory { $Directory }
            if ($_ -eq 'Remove-PSGPO') { Remove-PSGPO -Name 'Printers' -Directory $Directory -NoBackup -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable Errors }
            else { Remove-GPO -Name 'Printers' -ErrorAction SilentlyContinue -ErrorVariable Errors }
            "$Errors" | Should -BeLike '*access denied. Its links to Servers, Kiosks, New are deleted already: link it there again, or delete it again.*'
            $script:GpLinks[$Site] | Should -BeLike "*$Id*" -Because 'the sites come last'
            $Directory.FindGpo('Printers') | Should -Be $Gpo
        }

        It 'Keeps in the backup every link of the domain it deletes, one of an OU created since included' {
            Mock Test-PSGPOBackupAllowed { $true }
            Mock Use-PSGPODomainConfiguration { }
            Mock Save-PSGPOBackup { $script:Kept = @($Link.Som.DistinguishedName); [pscustomobject]@{ Path = $Path; Comment = $null; Labels = @() } }
            Mock Save-PSGPOBackupNote { $script:Note = $Comment; $Backup }
            $null = Remove-PSGPO -Name 'Printers' -Directory $Directory -BackupPath (Join-Path $TestDrive 'backups') -Confirm:$false
            $script:Kept | Should -Be @($Servers, $Kiosks, $New)
            $script:Note | Should -BeLike 'GPO deleted on * It was linked to the sites Paris: *'
            $Property = Get-PSGPOBackupProperty -Directory $Directory -Gpo $Other -Link @([pscustomobject]@{ Som = [GPOToolsSom]@{ DistinguishedName = $New }; Link = [GPOToolsGpoLink]@{ Enforced = $true; Order = 2 } })
            $Property.Links.Count | Should -Be 1
            $Property.Links[0].Container, $Property.Links[0].Order | Should -Be @($New, 2)
        }

        It 'Changes nothing when the links cannot be read' {
            Mock Invoke-PSGPOLdapSearch { throw 'The LDAP server is unavailable.' }
            Mock Resolve-PSGPOGpoDirectory { $Directory }
            Remove-PSGPO -Name 'Printers' -Directory $Directory -NoBackup -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable Errors
            "$Errors" | Should -BeLike '*is not deleted: its links cannot be read, The LDAP server is unavailable.*'
            Remove-GPO -Name 'Printers' -ErrorAction SilentlyContinue -ErrorVariable Errors
            "$Errors" | Should -BeLike '*The LDAP server is unavailable.*'
            $script:Actions | Should -BeNullOrEmpty
            $Directory.FindGpo('Printers') | Should -Be $Gpo
        }
    }
}
