function Convert-PSGPODnsZone {
    <#
    .SYNOPSIS
        Takes a primary DNS zone out of Active Directory to a file of the DNS server, or puts it in
        Active Directory, as Store the zone in Active Directory of the DNS Manager does.
    .DESCRIPTION
        A primary zone of a DNS server of Windows is stored in Active Directory, and every DNS
        server of its partition has it, or in a file of one DNS server. The DNS server converts it
        with its records: HGPM asks it with ConvertTo-DnsServerPrimaryZone from Windows (the
        DnsServer module must be there), and with the same operation of its RPC from Linux
        (python3-samba).

        -ZoneFile takes the zone out of Active Directory: only the domain controller asked (-Server)
        has it then, the others no longer answer it, and the secure dynamic updates and the
        permissions of its records are lost. The DNS server would let anybody change the names of a
        zone that had secure updates only: HGPM turns its dynamic updates off. -Partition puts the
        zone in Active Directory: choose its secure updates again then
        (Set-PSGPODnsZone -DynamicUpdate Secure).

        Only the DNS server of Windows does this. The one of Samba keeps every primary zone in
        Active Directory: the command says so and changes nothing.

        The zone of the domain and _msdcs of the forest are what the domain needs to work: they are
        taken out of Active Directory only with -Force. The run is asked first to the add-ons, then
        written to the audit log (ConvertDnsZone). -WhatIf says what would be converted; -Confirm is
        asked by default.
    .PARAMETER Zone
        The zone: its name, or a zone of Get-PSGPODnsZone (with -FileBacked, one that is in a file),
        piped.
    .PARAMETER ZoneFile
        Takes the zone out of Active Directory, to this file: a name without a folder, such as
        apps.contoso.com.dns. The DNS server keeps it in %SystemRoot%\System32\dns.
    .PARAMETER Partition
        Puts the zone in Active Directory, in this partition: Domain (DomainDnsZones), Forest
        (ForestDnsZones) or Legacy (CN=MicrosoftDNS,CN=System of the domain).
    .PARAMETER Force
        The zone of the domain or _msdcs of the forest taken out of Active Directory all the same.
    .PARAMETER PassThru
        Returns the zone as it is after.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from and write to: its DNS name. By default, the
        domain of the computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Convert-PSGPODnsZone -Zone apps.corp.contoso.com -ZoneFile apps.corp.contoso.com.dns -Server dc1.corp.contoso.com
    .EXAMPLE
        Get-PSGPODnsZone -FileBacked -Server dc1.corp.contoso.com | Convert-PSGPODnsZone -Partition Domain -Server dc1.corp.contoso.com -PassThru
    .INPUTS
        GPOToolsDnsZone
    .OUTPUTS
        GPOToolsDnsZone, with -PassThru
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/convert-psgpodnszone/
    .LINK
        Move-PSGPODnsZone
    .LINK
        Get-PSGPODnsZone
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDnsZone])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Zone,

        [ValidateNotNullOrEmpty()]
        [string]$ZoneFile,

        [Alias('ReplicationScope')]
        [ValidateSet('Domain', 'Forest', 'Legacy')]
        [string]$Partition,

        [switch]$Force,

        [switch]$PassThru,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    begin {
        if ([bool]$Partition -eq [bool]$ZoneFile) {
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.ArgumentException]::new((Get-PSGPOText 'Give -ZoneFile to take the zone out of Active Directory, or -Partition to put it in.')), 'PSGPOConvertDnsZone', 'InvalidArgument', $null))
        }
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    }
    process {
        try {
            $found = Resolve-PSGPODnsStoredZone -Directory $Directory -Zone $Zone -File:([bool]$Partition)
            $why = Test-PSGPODnsZoneStorage -Directory $Directory -Zone $found -Partition $Partition -ZoneFile $ZoneFile -Convert
            if ($why) { throw $why }
            if (-not $Force -and $ZoneFile -and (Test-PSGPODnsCriticalZone -Directory $Directory -Zone $found)) { throw (Get-PSGPOText 'The zone {0} is what the domain needs to work: it is taken out of Active Directory only with -Force.' $found.Name) }
            $change = if ($ZoneFile) { "Take the DNS zone out of Active Directory, to the file $ZoneFile" } else { "Put the DNS zone in Active Directory, in the partition $Partition" }
            if ($PSCmdlet.ShouldProcess($found.Name, $change)) {
                $converted = $Directory.ConvertDnsZone($found, $Partition, $ZoneFile, [bool]$Force)
                foreach ($note in $Directory.DnsNotes) { Write-Warning $note }
                if ($PassThru) { $converted }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOConvertDnsZone', 'WriteError', $Zone))
        }
    }
}
