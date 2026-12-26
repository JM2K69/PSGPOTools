function Get-ADReplicationPartnerMetadata {
    <#
    .SYNOPSIS
        Gets the partners a domain controller replicates with and how it goes, as the command of the
        same name of the ActiveDirectory module.

    .DESCRIPTION
        Gets, for each naming context and each partner of a domain controller, the last attempt, the
        last success, the last result (0: success, else an error number of Windows) and the number
        of failures in a row. Each domain controller has its own state, and is asked over LDAP; one
        that does not answer is an error of its own, and the others are returned. It takes the
        rights of an administrator.

        Microsoft's module asks the web services of the domain controller. HGPM reads the same data
        where the domain controller keeps it, in the attributes repsFrom and repsTo of the head of
        the naming context, as Windows and Samba write them. Partner is empty for one whose NTDS
        Settings is no longer in the directory; IntersiteTransport is not given
        (IntersiteTransportType and IntersiteTransportGuid are). Samba does not mark a writable
        replica in these attributes: Writable is false there.

    .PARAMETER Filter
        Which results to return, by their properties, in the filter language of the ActiveDirectory
        module: 'ConsecutiveReplicationFailures -gt 0'. It is applied by HGPM, not by the domain
        controller.

    .PARAMETER Target
        Domain controllers to ask: names, DNS names, distinguished names or objects; with -Scope,
        sites, domains or the forest. Without a name, the ones of this computer.

    .PARAMETER EnumerationServer
        Domain controller that finds the ones of -Target and -Scope. By default, the one HGPM finds
        for this computer.

    .PARAMETER Partition
        Naming contexts: Default (the domain, the default), Configuration, Schema, * for all of
        them, or distinguished names.

    .PARAMETER PartnerType
        Inbound (or 0, the default: the ones it receives from), Outbound (or 1: the ones it
        notifies) or Both (or 2).

    .PARAMETER Scope
        What -Target names: Server (or 0), Domain (or 1), Forest (or 2) or Site (or 3). Each domain
        controller of it is asked.

    .PARAMETER Credential
        Account to connect with. By default, the one of the session (Kerberos). Outside Windows its
        password goes over LDAPS, which this parameter turns on.

    .PARAMETER AuthType
        Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential,
        over LDAPS).

    .EXAMPLE
        Get-ADReplicationPartnerMetadata -Target DC1 -Partition * | Select-Object Partition, Partner, LastReplicationSuccess, LastReplicationResult

        How a domain controller replicates each naming context.

    .EXAMPLE
        Get-ADReplicationPartnerMetadata -Scope Forest -Filter 'ConsecutiveReplicationFailures -gt 0'

        The replications that fail in the forest.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adreplicationpartnermetadata/

    .LINK
        Get-PSGPOReplicationConnection

    .LINK
        Get-ADReplicationUpToDatenessVectorTable
    #>
    [CmdletBinding(DefaultParameterSetName = 'Target')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'The name of the command of Microsoft.')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationPartnerMetadata')]
    param(
        [ValidateNotNullOrEmpty()]
        [string]$Filter,

        [Parameter(Mandatory, ParameterSetName = 'Target', Position = 0, ValueFromPipeline)]
        [Parameter(ParameterSetName = 'Scope', Position = 0, ValueFromPipeline)]
        [Alias('Name', 'HostName', 'Site', 'Domain', 'Forest')]
        [ValidateNotNullOrEmpty()]
        [object[]]$Target,

        [string]$EnumerationServer,

        [Parameter(Position = 2)]
        [Alias('NC', 'NamingContext')]
        [string[]]$Partition,

        [Parameter(Position = 3)]
        [ValidateSet('Inbound', 'Outbound', 'Both', '0', '1', '2')]
        [string]$PartnerType,

        [Parameter(Mandatory, ParameterSetName = 'Scope', Position = 1)]
        [ValidateSet('Server', 'Domain', 'Forest', 'Site', '0', '1', '2', '3')]
        [string]$Scope,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Invoke-PSGPOReplicationQuery -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Target $Target -Read {
            param($Directory, $HostName)
            Get-PSGPOReplicationPartner -Directory $Directory -HostName $HostName -Partition $(if ($Partition) { $Partition } else { 'Default' }) -PartnerType "$PartnerType"
        }
    }
}
