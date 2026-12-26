function Set-ADReplicationConnection {
    <#
    .SYNOPSIS
        Changes a replication connection, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Changes the source or the schedule of a connection. One the KCC made becomes one made by
        hand: the KCC would put it back as it wants it. Microsoft's module has no command that makes
        or deletes a connection: New-PSGPOReplicationConnection and
        Remove-PSGPOReplicationConnection of HGPM do. What has a parameter is changed by it; the
        other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An empty value
        ('' or $null) empties an attribute.

        -Instance takes an object the Get command returned whose properties were changed, and writes
        only those. The changes are written in order, and undone when one is refused. The change is
        written to the audit log of HGPM.

    .PARAMETER Identity
        The connection: a distinguished name, a GUID or a name, or an object another command
        returned. The connections made by hand often have the name of a server: when several have
        it, give the distinguished name.

    .PARAMETER Add
        Values to add to attributes, by their LDAP names.

    .PARAMETER Clear
        LDAP names of the attributes to empty.

    .PARAMETER Instance
        An object Get-ADReplicationConnection returned, with its properties changed: those changed
        are written.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER Remove
        Values to remove from attributes, by their LDAP names.

    .PARAMETER Replace
        Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone =
        '01', '02' }. An empty value is an error: use -Clear.

    .PARAMETER ReplicateFromDirectoryServer
        Domain controller the connection replicates from: its name, a distinguished name, a GUID or
        an object.

    .PARAMETER ReplicationSchedule
        When it replicates: what the property ReplicationSchedule of another object gives, an
        ActiveDirectorySchedule of .NET (Windows), a hashtable (@{ default = 0; hours = @(@{ days =
        1, 2, 3, 4, 5; from = 20; to = 24; value = 15 }) }: days from 0, Sunday, hours in UTC, value
        the quarters of each hour as bits), or a number of 0 to 15 for every hour.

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
        Get-ADReplicationConnection -Filter 'ReplicateToDirectoryServer -eq "DC2"' | Set-ADReplicationConnection -ReplicateFromDirectoryServer DC3

        A domain controller replicates from another one.

    .EXAMPLE
        Set-ADReplicationConnection -Identity DC1 -ReplicationSchedule 1

        A connection replicates in the first quarter of every hour.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adreplicationconnection/

    .LINK
        Set-PSGPOReplicationConnection

    .LINK
        Get-ADReplicationConnection
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationConnection')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Add,

        [string[]]$Clear,

        [Parameter(Mandatory, ParameterSetName = 'Instance', ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Instance,

        [switch]$PassThru,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Remove,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Replace,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$ReplicateFromDirectoryServer,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$ReplicationSchedule,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOReplicationChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type ReplicationConnection
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOReplicationChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
