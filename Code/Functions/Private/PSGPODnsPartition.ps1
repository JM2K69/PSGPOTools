<#
    The domain of reference of the partitions of the DNS (DomainDnsZones, ForestDnsZones): the
    domain the permissions of their objects refer to, msDS-SDReferenceDomain of their crossRef in
    the configuration of the forest. Samba leaves it out when it makes a domain, and does without. A
    domain controller of Windows does not: it refuses an object created there without permissions
    (0000217F), and its DNS server a new name or a zone (9005). Repair-PSGPODnsPartition writes it.
#>

# The partitions of the DNS of the domain and of its forest, with the domain of reference each one
# has and the one it should have. CanWrite: whether the account may write it (an attribute missing in
# allowedAttributesEffective, or this one missing, is no right). Server: the domain controller to
# write it on, the domain naming master of the forest: a domain controller of Windows that does not
# own this role changes nothing in CN=Partitions. Nothing for a partition the domain does not have.
function Read-PSGPOLdapDnsPartition {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [ValidateSet('Domain', 'Forest')] [string[]]$Partition = @('Domain', 'Forest')
    )

    $contexts = $Directory.GetNamingContexts()
    if (-not $contexts.Configuration) { return }
    $names = Get-PSGPODnsPartitionName -DomainDistinguishedName $Directory.Domain.DistinguishedName -ForestDistinguishedName $contexts.RootDomain
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $container = "CN=Partitions,$($contexts.Configuration)"
        $master = Get-PSGPORoleOwner -Connection $connection -Entry (Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $container -Scope Base -Attribute 'fSMORoleOwner' -AllowMissing)
        foreach ($each in $Partition) {
            $entry = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $container -Scope OneLevel `
                    -Filter "(&(objectClass=crossRef)(nCName=$(ConvertTo-PSGPOLdapFilterValue $names[$each])))" -Attribute 'nCName', 'msDS-SDReferenceDomain', 'allowedAttributesEffective')[0]
            if (-not $entry) { continue }
            [pscustomobject]@{
                PSTypeName        = 'PSGPODnsPartition'
                Partition         = $each
                Name              = $names[$each]
                DistinguishedName = $entry.DistinguishedName
                ReferenceDomain   = "$(Get-PSGPOLdapValue -Entry $entry -Name 'msDS-SDReferenceDomain')"
                ExpectedDomain    = if ($each -eq 'Forest') { $contexts.RootDomain } else { $Directory.Domain.DistinguishedName }
                CanWrite          = @($entry.Attributes['allowedAttributesEffective']) -contains 'msDS-SDReferenceDomain'
                Server            = if ($master) { $master } else { $Directory.Server }
            }
        }
    } finally {
        $connection.Dispose()
    }
}

# Writes the domain of reference of a partition that has none, on the domain naming master. Returns
# whether it was written: that one may have it already, and the domain controller the partition was
# read from not yet. ReferenceDomain is then the one it has.
function Set-PSGPOLdapDnsPartition {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory, [Parameter(Mandatory)] [object]$Partition)

    $what = "The domain of reference of $($Partition.Name)"
    $connection = $null
    try {
        $connection = New-PSGPODirectoryConnection -Directory $Directory -Server $Partition.Server
        $there = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Partition.DistinguishedName -Scope Base -Attribute 'msDS-SDReferenceDomain'
        $value = "$(Get-PSGPOLdapValue -Entry $there -Name 'msDS-SDReferenceDomain')"
        if (-not $value) { Invoke-PSGPOLdapModify -Connection $connection -DistinguishedName $Partition.DistinguishedName -Replace ([ordered]@{ 'msDS-SDReferenceDomain' = $Partition.ExpectedDomain }) }
        $Partition.ReferenceDomain = if ($value) { $value } else { $Partition.ExpectedDomain }
        -not $value
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "$what cannot be written on $($Partition.Server)." -ErrorRecord $_
        $base = $_.Exception.GetBaseException()
        if ($base.PSObject.Properties['Response'] -and $base.Response) { throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change $what -Directory $Directory) }
        throw
    } finally {
        if ($connection) { $connection.Dispose() }
    }
}

# Refuses to put a zone in a partition without a domain of reference: the DNS server of Windows
# cannot, and a conversion it refuses leaves what it has in memory in disorder until it reads the
# directory again. What cannot be read does not stop the change: the DNS server answers for it.
function Assert-PSGPODnsReferenceDomain {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory, [Parameter(Mandatory)] [ValidateSet('Domain', 'Forest', 'Legacy')] [string]$Partition)

    # The one of Windows 2000 is in the domain itself.
    if ($Partition -eq 'Legacy') { return }
    try {
        $found = @(Read-PSGPOLdapDnsPartition -Directory $Directory -Partition $Partition)[0]
    } catch {
        Write-Verbose "The settings of the partition $Partition are not read: $($_.Exception.GetBaseException().Message)"
        return
    }
    if (-not $found -or $found.ReferenceDomain) { return }
    throw (Get-PSGPOText 'Nothing is changed: the partition {0} has no domain of reference for its permissions, and a DNS server of Windows cannot put a zone there. Samba leaves it out when it makes a domain (dcdiag /test:CheckSDRefDom says it too). An enterprise administrator sets it once: {1}' $found.Name "Repair-PSGPODnsPartition -Server $($Directory.Server)")
}
