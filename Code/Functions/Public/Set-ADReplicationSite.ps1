function Set-ADReplicationSite {
    <#
    .SYNOPSIS
        Changes a site, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Changes a site: its description, its manager, and in its NTDS Site Settings its options, its
        schedule and its generator. A Samba domain has its own KCC, which reads some of these
        options only. What has a parameter is changed by it; the other attributes by their LDAP
        names with -Add, -Remove, -Replace and -Clear. An empty value ('' or $null) empties an
        attribute.

        -Instance takes an object the Get command returned whose properties were changed, and writes
        only those. The changes are written in order, and undone when one is refused. The change is
        written to the audit log of HGPM.

    .PARAMETER Identity
        The site: a distinguished name, a GUID or a name, or an object another command returned.

    .PARAMETER Add
        Values to add to attributes, by their LDAP names.

    .PARAMETER AutomaticInterSiteTopologyGenerationEnabled
        The KCC makes the connections with the other sites.

    .PARAMETER AutomaticTopologyGenerationEnabled
        The KCC makes the connections within the site.

    .PARAMETER Clear
        LDAP names of the attributes to empty.

    .PARAMETER Description
        Description of the site (description).

    .PARAMETER Instance
        An object Get-ADReplicationSite returned, with its properties changed: those changed are
        written.

    .PARAMETER InterSiteTopologyGenerator
        Domain controller that makes the connections with the other sites: its name, a distinguished
        name, a GUID or an object. The domain controllers choose another one when it does not
        answer.

    .PARAMETER ManagedBy
        User or group that manages the object: a distinguished name, a GUID, a SID, an account name
        or an object.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER ProtectedFromAccidentalDeletion
        Protects the site from accidental deletion, or no longer with $false.

    .PARAMETER RedundantServerTopologyEnabled
        The KCC makes redundant connections between the sites.

    .PARAMETER Remove
        Values to remove from attributes, by their LDAP names.

    .PARAMETER Replace
        Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone =
        '01', '02' }. An empty value is an error: use -Clear.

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
        Set-ADReplicationSite -Identity Lyon -AutomaticInterSiteTopologyGenerationEnabled $false

        The KCC no longer makes the connections with the other sites.

    .EXAMPLE
        Get-ADReplicationSite -Filter * | Set-ADReplicationSite -ProtectedFromAccidentalDeletion $true

        Protects all the sites from accidental deletion.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adreplicationsite/

    .LINK
        Set-PSGPOReplicationSite

    .LINK
        Get-ADReplicationSite
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationSite')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Add,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$AutomaticInterSiteTopologyGenerationEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$AutomaticTopologyGenerationEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [string[]]$Clear,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Description,

        [Parameter(Mandatory, ParameterSetName = 'Instance')]
        [ValidateNotNullOrEmpty()]
        [object]$Instance,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$InterSiteTopologyGenerator,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$ManagedBy,

        [switch]$PassThru,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$ProtectedFromAccidentalDeletion,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$RedundantServerTopologyEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Remove,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Replace,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$ReplicationSchedule,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$ScheduleHashingEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$TopologyCleanupEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$TopologyDetectStaleEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$TopologyMinimumHopsEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$UniversalGroupCachingEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$UniversalGroupCachingRefreshSite,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$WindowsServer2000BridgeheadSelectionMethodEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$WindowsServer2000KCCISTGSelectionBehaviorEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$WindowsServer2003KCCBehaviorEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$WindowsServer2003KCCIgnoreScheduleEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$WindowsServer2003KCCSiteLinkBridgingEnabled,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOReplicationChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type ReplicationSite
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOReplicationChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
