function New-ADReplicationSiteLink {
    <#
    .SYNOPSIS
        Makes a site link, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Makes a site link between sites. A link needs one site at least; it is useful with two. For
        the change notification between sites, -OtherAttributes @{ options = 1 }. The changes are
        written in order, and undone when one is refused. The change is written to the audit log of
        HGPM.

    .PARAMETER Name
        Name of the site link, 64 characters at most.

    .PARAMETER Cost
        Cost of the link, 1 to 32767: the replication takes the cheapest way. 100 by default.

    .PARAMETER Description
        Description of the site link (description).

    .PARAMETER Instance
        An object Get-ADReplicationSiteLink returned whose properties are taken for the new one (a
        template). -Name and the other parameters come before it.

    .PARAMETER InterSiteTransportProtocol
        IP (or 0, the default), or SMTP (or 1), which does not replicate a domain.

    .PARAMETER OtherAttributes
        Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER ReplicationFrequencyInMinutes
        Minutes between two replications, 15 to 10080, by 15. 180 by default.

    .PARAMETER ReplicationSchedule
        When it replicates: what the property ReplicationSchedule of another object gives, an
        ActiveDirectorySchedule of .NET (Windows), a hashtable (@{ default = 0; hours = @(@{ days =
        1, 2, 3, 4, 5; from = 20; to = 24; value = 15 }) }: days from 0, Sunday, hours in UTC, value
        the quarters of each hour as bits), or a number of 0 to 15 for every hour. Nothing: always.

    .PARAMETER SitesIncluded
        Sites the link joins: names, distinguished names, GUIDs or objects.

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
        New-ADReplicationSiteLink -Name Paris-Lyon -SitesIncluded Paris, Lyon -Cost 50 -ReplicationFrequencyInMinutes 15

        Makes a site link that replicates every 15 minutes.

    .EXAMPLE
        New-ADReplicationSiteLink Paris-Lyon Paris, Lyon -OtherAttributes @{ options = 1 } -PassThru

        Makes a site link with the change notification: the changes go at once.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-adreplicationsitelink/

    .LINK
        New-PSGPOReplicationSiteLink

    .LINK
        New-ADReplicationSiteLinkBridge
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationSiteLink')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ValueFromPipelineByPropertyName)]
        [int]$Cost,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Description,

        [object]$Instance,

        [Parameter(ValueFromPipelineByPropertyName)]
        [ValidateSet('IP', 'SMTP', '0', '1')]
        [string]$InterSiteTransportProtocol,

        [hashtable]$OtherAttributes,

        [switch]$PassThru,

        [Parameter(ValueFromPipelineByPropertyName)]
        [int]$ReplicationFrequencyInMinutes,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$ReplicationSchedule,

        [Parameter(Position = 1, ValueFromPipelineByPropertyName)]
        [object[]]$SitesIncluded,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    begin { $commandLine = [string[]]@($PSBoundParameters.Keys) }

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOReplicationNewObject -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type ReplicationSiteLink
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'New')) { Write-PSGPOReplicationChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
        Clear-PSGPOPipelineParameter -BoundParameters $PSBoundParameters -Keep $commandLine
    }
}
