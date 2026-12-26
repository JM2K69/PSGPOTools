function Get-ADUserResultantPasswordPolicy {
    <#
    .SYNOPSIS
        Gets the fine-grained password policy a user gets, as the command of the same name of the
        ActiveDirectory module.

    .DESCRIPTION
        Gets the password settings object (PSO) that applies to a user, directly or by its groups,
        as the domain controller says it (msDS-ResultantPSO). Nothing is returned when none applies:
        the user has the policy of the domain, Get-ADDefaultDomainPasswordPolicy. HGPM reads the
        directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers
        as a Windows one.

        An object that is not there is an error a script catches with try and catch
        (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's
        module; -ErrorAction SilentlyContinue gives nothing.

    .PARAMETER Identity
        The user: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an
        object another command returned.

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
        Get-ADUserResultantPasswordPolicy -Identity jdoe

        The policy of a user.

    .EXAMPLE
        Get-ADGroupMember 'Domain Admins' | Get-ADUserResultantPasswordPolicy | Select-Object -Unique Name

        The policies the administrators have.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-aduserresultantpasswordpolicy/

    .LINK
        Get-PSGPOResultantPasswordPolicy

    .LINK
        Get-ADFineGrainedPasswordPolicy
    #>
    [CmdletBinding()]
    [OutputType('Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy')]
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
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type User
        if (-not $target) { return }
        try {
            $dn = Get-PSGPOAdResultantPasswordPolicy -Directory $target.Directory -DistinguishedName $target.DistinguishedName
            $result = if ($dn) { Get-PSGPOActiveDirectoryObject -Directory $target.Directory -Identity $dn -Type FineGrainedPasswordPolicy }
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $target.DistinguishedName
            return
        }
        if ($result) { $result }
    }
}
