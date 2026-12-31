function Repair-PSGPODnsPartition {
    <#
    .SYNOPSIS
        Sets the domain of reference of the DNS partitions of the domain, which Samba leaves out when
        it makes a domain.
    .DESCRIPTION
        The partitions DomainDnsZones and ForestDnsZones have a setting that says to what domain the
        permissions of their objects refer: msDS-SDReferenceDomain, on their crossRef object, in the
        configuration of the forest. Samba does not write it when it makes a domain, and does without
        it. A domain controller of Windows added later does not: its DNS server refuses new names in
        the zones of these partitions, and to move or convert a zone there.
        dcdiag /test:CheckSDRefDom reports it.

        This command writes the setting where it is missing: the domain for DomainDnsZones, the root
        domain of the forest for ForestDnsZones. A setting that is there is never changed, whatever
        its value, and neither the zones nor their records are touched. The records refused before
        are not created: add them again, or let the computers register them.

        It is needed once for the domain, with an enterprise administrator. A domain that has only
        domain controllers of Samba works without it. Start-HGPM recommends the command when the
        setting is missing and the account may write it.

        The setting is written on the domain naming master of the forest, whatever domain controller
        the domain is read from: the others of Windows do not change it. They have it once they
        replicated the configuration of the forest (Sync-PSGPOReplication does it at once); a
        warning says so when it is the case of the one the domain is read from. Each change is asked first to the add-ons,
        then written to the audit log (RepairDnsPartition). -WhatIf says what is missing and writes
        nothing; -Confirm is asked by default.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Repair-PSGPODnsPartition -WhatIf

        Says whether the setting is there, for each partition, and changes nothing.
    .EXAMPLE
        Repair-PSGPODnsPartition
    .EXAMPLE
        Repair-PSGPODnsPartition -Confirm:$false; Sync-PSGPOReplication

        Sets it without a question, then has the domain controllers replicate it.
    .OUTPUTS
        An object for each partition: Partition (Domain, Forest), Name, ReferenceDomain, and Status:
        Correct (it was there already), Repaired (written now), Missing (not written).
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/repair-psgpodnspartition/
    .LINK
        Move-PSGPODnsZone
    .LINK
        Convert-PSGPODnsZone
    .LINK
        Sync-PSGPOReplication
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', DefaultParameterSetName = 'Domain')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    $partitions = @($Directory.ReadDnsPartitions())
    $elsewhere = $null
    if (-not $partitions.Count) { Write-Warning (Get-PSGPOText 'The domain {0} has no DNS partition (DomainDnsZones, ForestDnsZones): there is nothing to repair.' $Directory.DomainName) }
    foreach ($each in $partitions) {
        $status = if ($each.ReferenceDomain) { 'Correct' } else { 'Missing' }
        if ($status -eq 'Missing' -and $PSCmdlet.ShouldProcess($each.Name, "Set the domain of reference of the permissions (msDS-SDReferenceDomain) to $($each.ExpectedDomain), on $($each.Server)")) {
            try {
                $status = if ($Directory.RepairDnsPartition($each)) { 'Repaired' } else { 'Correct' }
                if (-not [string]::Equals($each.Server, $Directory.Server, [System.StringComparison]::OrdinalIgnoreCase)) { $elsewhere = $each.Server }
            } catch {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORepairDnsPartition', 'WriteError', $each.Name))
            }
        }
        [pscustomobject]@{ Partition = $each.Partition; Name = $each.Name; ReferenceDomain = $each.ReferenceDomain; Status = $status }
    }
    if ($elsewhere) { Write-Warning (Get-PSGPOText 'The setting is on {0}, the domain naming master of the forest. {1} has it once it has replicated the configuration of the forest: Sync-PSGPOReplication does it at once.' $elsewhere $Directory.Server) }
}
