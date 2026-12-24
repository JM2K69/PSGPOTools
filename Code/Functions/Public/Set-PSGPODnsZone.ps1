function Set-PSGPODnsZone {
    <#
    .SYNOPSIS
        Changes the properties of a DNS zone integrated in Active Directory, as its properties in
        the DNS Manager do.
    .DESCRIPTION
        Only what is given changes, over LDAP for Windows and Samba AD domains alike: its dynamic
        updates and the aging of its records (dNSProperty, the other properties of the zone kept),
        and its start of authority (SOA: its primary server, its mailbox, its intervals; its serial
        incremented). Its name servers are its NS records (Add-PSGPODnsRecord -Type NS).

        The DNS server of Windows answers the change once it reads the directory again (every 3
        minutes by default): a warning says so. The change is asked first to the add-ons, then
        written to the audit log (SetDnsZone). -WhatIf says what would be changed.
    .PARAMETER Zone
        The zone: its name, or a zone of Get-PSGPODnsZone, piped.
    .PARAMETER DynamicUpdate
        None, NonsecureAndSecure, Secure.
    .PARAMETER AgingEnabled
        The aging of its records ("Scavenge stale resource records"): $true or $false.
    .PARAMETER NoRefreshInterval
        The no-refresh interval of the aging, in hours (1 to 8760).
    .PARAMETER RefreshInterval
        The refresh interval of the aging, in hours (1 to 8760).
    .PARAMETER PrimaryServer
        The primary server of its SOA.
    .PARAMETER ResponsiblePerson
        The mailbox of its SOA (hostmaster.contoso.com).
    .PARAMETER Refresh
        SOA: the refresh interval of the secondary servers, in seconds.
    .PARAMETER Retry
        SOA: the retry interval, in seconds.
    .PARAMETER Expire
        SOA: when a secondary zone expires, in seconds.
    .PARAMETER MinimumTimeToLive
        SOA: the minimum (default) TTL, in seconds.
    .PARAMETER PassThru
        Gives the zone changed.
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
        Set-PSGPODnsZone -Zone corp.contoso.com -AgingEnabled $true -NoRefreshInterval 168 -RefreshInterval 168
    .EXAMPLE
        Set-PSGPODnsZone -Zone apps.corp.contoso.com -DynamicUpdate None -MinimumTimeToLive 600 -WhatIf
    .OUTPUTS
        GPOToolsDnsZone
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgpodnszone/
    .LINK
        Get-PSGPODnsZone
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDnsZone])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Zone,

        [ValidateSet('None', 'NonsecureAndSecure', 'Secure')]
        [string]$DynamicUpdate,

        [bool]$AgingEnabled,

        [int]$NoRefreshInterval,

        [int]$RefreshInterval,

        [string]$PrimaryServer,

        [string]$ResponsiblePerson,

        [int]$Refresh,

        [int]$Retry,

        [int]$Expire,

        [int]$MinimumTimeToLive,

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
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
        $changed = $false
    }
    process {
        try {
            $found = Resolve-PSGPODnsZone -Directory $Directory -Zone $Zone
            $setting = @{}
            foreach ($key in @($script:PSGPODnsZoneSetting) + @($script:PSGPODnsSoaSetting)) { if ($PSBoundParameters.ContainsKey($key)) { $setting[$key] = $PSBoundParameters[$key] } }
            if (-not $setting.Count) { throw 'Give what changes: -DynamicUpdate, -AgingEnabled, -NoRefreshInterval, -RefreshInterval, or a setting of the SOA.' }
            $problems = @(Test-PSGPODnsZoneChange -Change $setting)
            if ($problems.Count) { throw ($problems -join ' ') }
            if ($PSCmdlet.ShouldProcess($found.Name, "Change the DNS zone: $(@($setting.Keys | Sort-Object | ForEach-Object { "$_ $($setting[$_])" }) -join ', ')")) {
                $written = $Directory.SetDnsZone($found, $setting)
                $changed = $true
                if ($PassThru) { $written }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetDnsZone', 'WriteError', $Zone))
        }
    }
    end {
        if ($changed -and (Test-PSGPOWindowsDnsServer -Directory $Directory)) { Write-Warning (Get-PSGPOText 'The DNS servers of Windows answer the change once they read the directory again, within 3 minutes by default.') }
    }
}
