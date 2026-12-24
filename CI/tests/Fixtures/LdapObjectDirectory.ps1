# LDAP search entries of a small domain, shaped as Samba 4.22 returns them (attribute names in
# lower case). Dot-sourced by the tests, in the module scope: New-TestLdapDirectory builds the
# directory without a domain controller, as Get-PSGPODirectory -SkipGpo reads it.

function New-TestLdapEntry {
    param([string]$DistinguishedName, [hashtable]$Attributes = @{})
    $Values = @{}
    foreach ($Name in $Attributes.Keys) { $Values[$Name.ToLowerInvariant()] = [string[]]@($Attributes[$Name]) }
    [pscustomobject]@{ DistinguishedName = $DistinguishedName; Attributes = $Values }
}

$TestLdapDomainDN = 'DC=hardenbox,DC=labo'

function Get-TestLdapEntrySet {
    $Domain = New-TestLdapEntry $TestLdapDomainDN @{ description = 'The lab'; allowedChildClassesEffective = @('organizationalUnit', 'user', 'group', 'computer', 'container') }
    # Children before parents, to check the order does not matter.
    $Containers = @(
        New-TestLdapEntry "OU=Laptops,OU=Workstations,OU=Lyon,$TestLdapDomainDN" @{ name = 'Laptops'; objectClass = @('top', 'organizationalUnit'); allowedChildClassesEffective = 'computer' }
        New-TestLdapEntry "OU=Workstations,OU=Lyon,$TestLdapDomainDN" @{ name = 'Workstations'; objectClass = @('top', 'organizationalUnit'); description = 'The workstations of Lyon' }
        New-TestLdapEntry "OU=Lyon,$TestLdapDomainDN" @{ name = 'Lyon'; objectClass = @('top', 'organizationalUnit') }
        New-TestLdapEntry "OU=Domain Controllers,$TestLdapDomainDN" @{ name = 'Domain Controllers'; objectClass = @('top', 'organizationalUnit') }
        New-TestLdapEntry "OU=Sales\, Paris,$TestLdapDomainDN" @{ name = 'Sales, Paris'; objectClass = @('top', 'organizationalUnit') }
        New-TestLdapEntry "CN=Users,$TestLdapDomainDN" @{ name = 'Users'; objectClass = @('top', 'container'); description = 'Default container for upgraded user accounts' }
        # An OU in a container: Active Directory Users and Computers shows it below the container.
        New-TestLdapEntry "OU=Interns,CN=Users,$TestLdapDomainDN" @{ name = 'Interns'; objectClass = @('top', 'organizationalUnit') }
        New-TestLdapEntry "CN=Computers,$TestLdapDomainDN" @{ name = 'Computers'; objectClass = @('top', 'container') }
        New-TestLdapEntry "CN=Builtin,$TestLdapDomainDN" @{ name = 'Builtin'; objectClass = @('top', 'builtinDomain') }
        # Below a container the view does not show (CN=System): left out.
        New-TestLdapEntry "CN=Policies,CN=System,$TestLdapDomainDN" @{ name = 'Policies'; objectClass = @('top', 'container') }
    )
    @{ Domain = $Domain; Containers = $Containers }
}

function New-TestLdapDirectory {
    $Set = Get-TestLdapEntrySet
    $Directory = ConvertTo-PSGPOLdapDirectory -Server 'dc.hardenbox.labo' -VendorName 'Samba Team (https://www.samba.org)' -DomainEntry $Set.Domain -EffectiveRights
    $Directory.IsGpoSkipped = $true
    Set-PSGPODirectoryContainerEntry -Directory $Directory -DomainEntry $Set.Domain -ContainerEntry $Set.Containers -EffectiveRights
    $Directory
}
