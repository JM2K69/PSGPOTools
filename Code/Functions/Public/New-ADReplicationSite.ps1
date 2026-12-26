function New-ADReplicationSite {
    <#
    .SYNOPSIS
        Makes a site, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Makes a site with its NTDS Site Settings and its container of servers. It is in no site link
        yet: Set-ADReplicationSiteLink -SitesIncluded @{ Add = ... } puts it in one. A Samba domain
        has its own KCC, which reads some of these options only. The changes are written in order,
        and undone when one is refused. The change is written to the audit log of HGPM.

    .PARAMETER Name
        Name of the site: letters, digits and hyphens, 63 at most, as the domain controllers
        register it in the DNS.

    .PARAMETER AutomaticInterSiteTopologyGenerationEnabled
        The KCC makes the connections with the other sites.

    .PARAMETER AutomaticTopologyGenerationEnabled
        The KCC makes the connections within the site.

    .PARAMETER Description
        Description of the site (description).

    .PARAMETER Instance
        An object Get-ADReplicationSite returned whose properties are taken for the new one (a
        template). -Name and the other parameters come before it.

    .PARAMETER InterSiteTopologyGenerator
        Domain controller that makes the connections with the other sites: its name, a distinguished
        name, a GUID or an object. The domain controllers choose another one when it does not
        answer.

    .PARAMETER ManagedBy
        User or group that manages the object: a distinguished name, a GUID, a SID, an account name
        or an object.

    .PARAMETER OtherAttributes
        Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER ProtectedFromAccidentalDeletion
        Protects the site from accidental deletion, or no longer with $false.

    .PARAMETER RedundantServerTopologyEnabled
        The KCC makes redundant connections between the sites.

    .PARAMETER ReplicationSchedule
        When it replicates: what the property ReplicationSchedule of another object gives, an
        ActiveDirectorySchedule of .NET (Windows), a hashtable (@{ default = 0; hours = @(@{ days =
        1, 2, 3, 4, 5; from = 20; to = 24; value = 15 }) }: days from 0, Sunday, hours in UTC, value
        the quarters of each hour as bits), or a number of 0 to 15 for every hour. It is the
        schedule of the connections the KCC makes within the site.

    .PARAMETER ScheduleHashingEnabled
        The connections with the other sites start at spread times within the schedule.

    .PARAMETER TopologyCleanupEnabled
        The KCC deletes the connections that are no longer needed.

    .PARAMETER TopologyDetectStaleEnabled
        The KCC replaces the domain controllers that do not answer.

    .PARAMETER TopologyMinimumHopsEnabled
        The KCC adds connections so that a change goes through three domain controllers at most.

    .PARAMETER UniversalGroupCachingEnabled
        The domain controllers of the site keep the universal groups of the users who log on: no
        global catalog is needed each time.

    .PARAMETER UniversalGroupCachingRefreshSite
        Site whose global catalog gives these universal groups: a name, a distinguished name, a GUID
        or an object. $null: the nearest one.

    .PARAMETER WindowsServer2000BridgeheadSelectionMethodEnabled
        One bridgehead server is chosen for the site, as Windows 2000 does, instead of sharing the
        connections out.

    .PARAMETER WindowsServer2000KCCISTGSelectionBehaviorEnabled
        The generator of the topology is chosen as Windows 2000 does.

    .PARAMETER WindowsServer2003KCCBehaviorEnabled
        The KCC works as the one of Windows Server 2003.

    .PARAMETER WindowsServer2003KCCIgnoreScheduleEnabled
        The KCC ignores the schedules of the site links.

    .PARAMETER WindowsServer2003KCCSiteLinkBridgingEnabled
        The bit NTDSSETTINGS_OPT_W2K3_BRIDGES_REQUIRED of the options of the site: only the site
        links that a bridge joins are transitive.

    .PARAMETER Server
        Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or
        the name of its domain. By default, the domain controller HGPM finds for this computer.

    .PARAMETER Credential
        Account to connect with. By default, the one of the session (Kerberos). Outside Windows its
        password goes over LDAPS, which this parameter turns on.

    .PARAMETER AuthType
        Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential,
        over LDAPS).

    .EXAMPLE
        New-ADReplicationSite -Name Lyon -Description 'Lyon office'

        Makes a site.

    .EXAMPLE
        New-ADReplicationSite Lyon -UniversalGroupCachingEnabled $true -UniversalGroupCachingRefreshSite Paris -PassThru

        Makes a site whose domain controllers keep the universal groups, and returns it.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-adreplicationsite/

    .LINK
        New-PSGPOReplicationSite

    .LINK
        Set-ADReplicationSiteLink
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationSite')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$AutomaticInterSiteTopologyGenerationEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$AutomaticTopologyGenerationEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Description,

        [object]$Instance,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$InterSiteTopologyGenerator,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$ManagedBy,

        [hashtable]$OtherAttributes,

        [switch]$PassThru,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$ProtectedFromAccidentalDeletion,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$RedundantServerTopologyEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$ReplicationSchedule,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$ScheduleHashingEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$TopologyCleanupEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$TopologyDetectStaleEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$TopologyMinimumHopsEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$UniversalGroupCachingEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$UniversalGroupCachingRefreshSite,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$WindowsServer2000BridgeheadSelectionMethodEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$WindowsServer2000KCCISTGSelectionBehaviorEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$WindowsServer2003KCCBehaviorEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$WindowsServer2003KCCIgnoreScheduleEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$WindowsServer2003KCCSiteLinkBridgingEnabled,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    begin { $commandLine = [string[]]@($PSBoundParameters.Keys) }

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOReplicationNewObject -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type ReplicationSite
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'New')) { Write-PSGPOReplicationChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
        Clear-PSGPOPipelineParameter -BoundParameters $PSBoundParameters -Keep $commandLine
    }
}
