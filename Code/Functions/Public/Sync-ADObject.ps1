function Sync-ADObject {
    <#
    .SYNOPSIS
        Replicates one object to a domain controller now, as the command of the same name of the
        ActiveDirectory module.

    .DESCRIPTION
        Asks the domain controller of -Destination to take an object from the one of -Source at
        once, instead of waiting for the replication: a password just reset, an account just
        created. The command ends once the object is there.

        A domain controller of Windows replicates the object alone. One of Samba has no such
        operation: it replicates the whole naming context the object is in, and the object with it.
        To replicate everything, between any domain controllers, use Sync-PSGPOReplication. The
        replication is written to the audit log of HGPM.

    .PARAMETER Object
        The object: a distinguished name or a GUID, or an object another command returned. It may
        not be on the destination yet; give then its distinguished name, or -Source.

    .PARAMETER Source
        Domain controller the object is taken from: its name or its DNS name. By default, the first
        partner of the destination that has the naming context of the object.

    .PARAMETER Destination
        Domain controller that takes the object, by its DNS name (dc2.example.com).

    .PARAMETER PassThru
        Returns the object, read on the destination. By default the command returns nothing.

    .PARAMETER PasswordOnly
        Only the passwords of the object, to a read-only domain controller of Windows, which then
        keeps them. An error with a domain controller of Samba.

    .PARAMETER Credential
        Account to connect with. By default, the one of the session (Kerberos). Outside Windows its
        password goes over LDAPS, which this parameter turns on.

    .PARAMETER AuthType
        Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential,
        over LDAPS).

    .EXAMPLE
        Sync-ADObject -Object 'CN=John Doe,OU=Users,DC=example,DC=com' -Source dc1.example.com -Destination dc2.example.com

        Replicates a user from dc1 to dc2.

    .EXAMPLE
        Get-ADUser -Identity jdoe -Server dc1.example.com | Sync-ADObject -Destination dc2.example.com -PassThru

        Replicates a user to dc2 from one of its partners, and returns it as dc2 has it.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/sync-adobject/

    .LINK
        Sync-PSGPOReplication

    .LINK
        Get-ADReplicationPartnerMetadata
    #>
    [CmdletBinding()]
    [OutputType('Microsoft.ActiveDirectory.Management.ADObject')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Object,

        [Parameter(Position = 1)]
        [string]$Source,

        [Parameter(Mandatory, Position = 2)]
        [Alias('Server', 'HostName', 'IPv4Address')]
        [ValidateNotNullOrEmpty()]
        [string]$Destination,

        [switch]$PassThru,

        [switch]$PasswordOnly,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        try {
            $connection = @{}
            foreach ($name in 'Credential', 'AuthType') { if ($PSBoundParameters.ContainsKey($name)) { $connection[$name] = $PSBoundParameters[$name] } }
            $directory = Get-PSGPOActiveDirectory -BoundParameters ($connection + @{ Server = $Destination })
            $objectName = Resolve-PSGPOReplicatedObject -Directory $directory -Identity $Object -Source $Source -Connection $connection
            Sync-PSGPOActiveDirectoryObject -Directory $directory -Destination $Destination -Source $Source -DistinguishedName $objectName -SecretsOnly:$PasswordOnly
            if ($PassThru) { HGPM\Get-ADObject -Identity $objectName -Server $Destination @connection -ErrorAction Stop }
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $Object
        }
    }
}
