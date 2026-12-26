function Get-ADReplicationUpToDatenessVectorTable {
    <#
    .SYNOPSIS
        Gets how far a domain controller has the changes of the others, as the command of the same
        name of the ActiveDirectory module.

    .DESCRIPTION
        Gets, for each naming context of a domain controller, the highest update number (USN) it has
        of each other domain controller, and when it last had news of it. Each domain controller has
        its own state, and is asked over LDAP; one that does not answer is an error of its own, and
        the others are returned. It takes the rights of an administrator. HGPM reads it from the
        attribute replUpToDateVector of the head of the naming context. The domain controllers that
        no longer exist stay in it: their Partner is empty.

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
        Get-ADReplicationUpToDatenessVectorTable -Target DC1

        How far a domain controller has the changes of the others.

    .EXAMPLE
        Get-ADReplicationUpToDatenessVectorTable -Scope Domain -Partition Configuration | Sort-Object Partner, Server

        The same for each domain controller of the domain.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adreplicationuptodatenessvectortable/

    .LINK
        Get-PSGPOReplicationServer

    .LINK
        Get-ADReplicationPartnerMetadata
    #>
    [CmdletBinding(DefaultParameterSetName = 'Target')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationUpToDatenessVectorTable')]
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

        [Parameter(Mandatory, ParameterSetName = 'Scope', Position = 1)]
        [Alias('ReplicationSite')]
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
            Get-PSGPOReplicationUpToDateness -Directory $Directory -HostName $HostName -Partition $(if ($Partition) { $Partition } else { 'Default' })
        }
    }
}
