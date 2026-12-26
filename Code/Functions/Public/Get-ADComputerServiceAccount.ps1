function Get-ADComputerServiceAccount {
    <#
    .SYNOPSIS
        Gets the service accounts a computer hosts, as the command of the same name of the
        ActiveDirectory module.

    .DESCRIPTION
        Gets the managed service accounts linked to a computer (msDS-HostServiceAccount): the
        standalone ones. A group managed service account is not linked to a computer:
        Get-ADServiceAccount says who may read its password. HGPM reads the directory over LDAP:
        Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

        An object that is not there is an error a script catches with try and catch
        (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's
        module; -ErrorAction SilentlyContinue gives nothing.

    .PARAMETER Identity
        The computer: a distinguished name, a GUID, a SID or an account name (with or without its
        $), or an object another command returned.

    .PARAMETER Partition
        Distinguished name of the naming context where -Identity is looked for when it is not a
        distinguished name. By default, the domain.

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
        Get-ADComputerServiceAccount -Identity SRV01

        The service accounts of a computer.

    .EXAMPLE
        Get-ADComputer -Filter * | Get-ADComputerServiceAccount | Select-Object Name, HostComputers

        Those of all the computers.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adcomputerserviceaccount/

    .LINK
        Get-PSGPOObject

    .LINK
        Get-ADServiceAccount
    #>
    [CmdletBinding()]
    [OutputType('Microsoft.ActiveDirectory.Management.ADServiceAccount')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Computer -Attribute 'msDS-HostServiceAccount'
        if (-not $target) { return }
        try {
            $results = @(foreach ($dn in $target.Entry.GetText('msDS-HostServiceAccount')) { Get-PSGPOActiveDirectoryObject -Directory $target.Directory -Identity $dn -Type ServiceAccount })
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $target.DistinguishedName
            return
        }
        $results
    }
}
