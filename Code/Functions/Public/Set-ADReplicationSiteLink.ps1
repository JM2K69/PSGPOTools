function Set-ADReplicationSiteLink {
    <#
    .SYNOPSIS
        Changes a site link, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Changes a site link: its sites, its cost, its frequency, its schedule. What has a parameter
        is changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and
        -Clear. An empty value ('' or $null) empties an attribute.

        -Instance takes an object the Get command returned whose properties were changed, and writes
        only those. The changes are written in order, and undone when one is refused. The change is
        written to the audit log of HGPM.

    .PARAMETER Identity
        The site link: a distinguished name, a GUID or a name, or an object another command
        returned.

    .PARAMETER Add
        Values to add to attributes, by their LDAP names.

    .PARAMETER Clear
        LDAP names of the attributes to empty.

    .PARAMETER Cost
        Cost of the link, 1 to 32767: the replication takes the cheapest way. 100 by default.

    .PARAMETER Description
        Description of the site link (description).

    .PARAMETER Instance
        An object Get-ADReplicationSiteLink returned, with its properties changed: those changed are
        written.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER Remove
        Values to remove from attributes, by their LDAP names.

    .PARAMETER Replace
        Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone =
        '01', '02' }. An empty value is an error: use -Clear.

    .PARAMETER ReplicationFrequencyInMinutes
        Minutes between two replications, 15 to 10080, by 15. 180 by default.

    .PARAMETER ReplicationSchedule
        When it replicates: what the property ReplicationSchedule of another object gives, an
        ActiveDirectorySchedule of .NET (Windows), a hashtable (@{ default = 0; hours = @(@{ days =
        1, 2, 3, 4, 5; from = 20; to = 24; value = 15 }) }: days from 0, Sunday, hours in UTC, value
        the quarters of each hour as bits), or a number of 0 to 15 for every hour. Nothing: always.

    .PARAMETER SitesIncluded
        Sites the link joins, by what to do: @{ Add = 'Lyon' }, @{ Remove = 'Lyon' } or @{ Replace =
        'Paris', 'Lyon' }. One at least stays.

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
        Set-ADReplicationSiteLink -Identity DEFAULTIPSITELINK -SitesIncluded @{ Add = 'Lyon' } -ReplicationFrequencyInMinutes 15

        Adds a site to a link, which replicates every 15 minutes.

    .EXAMPLE
        Get-ADReplicationSiteLink -Filter 'Cost -gt 100' | Set-ADReplicationSiteLink -Cost 100 -WhatIf

        Says which site links would be changed.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adreplicationsitelink/

    .LINK
        Set-PSGPOReplicationSiteLink

    .LINK
        Get-ADReplicationSiteLink
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationSiteLink')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Add,

        [Parameter(ParameterSetName = 'Identity')]
        [string[]]$Clear,

        [Parameter(ParameterSetName = 'Identity')]
        [int]$Cost,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Description,

        [Parameter(ParameterSetName = 'Instance')]
        [object]$Instance,

        [switch]$PassThru,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Remove,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Replace,

        [Parameter(ParameterSetName = 'Identity')]
        [int]$ReplicationFrequencyInMinutes,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$ReplicationSchedule,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$SitesIncluded,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOReplicationChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type ReplicationSiteLink
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOReplicationChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
