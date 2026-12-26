function Get-ADDefaultDomainPasswordPolicy {
    <#
    .SYNOPSIS
        Gets the password policy of a domain, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Gets the password and lockout policy of a domain, which applies to the users no fine-grained
        policy applies to. It is read from the head of the domain, where the domain controllers take
        it. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a
        Samba domain answers as a Windows one.

        A duration is a TimeSpan; zero means never for MaxPasswordAge (the password does not expire)
        and LockoutDuration (until an administrator unlocks the account).

    .PARAMETER Identity
        The domain: its DNS name, its NetBIOS name, its distinguished name, its SID or its GUID, or
        what Get-ADDomain returned.

    .PARAMETER Current
        LocalComputer (or 0) or LoggedOnUser (or 1): the domain of the computer or of the user. HGPM
        knows one: the domain it finds, or the one of -Server.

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
        Get-ADDefaultDomainPasswordPolicy

        The password policy of the domain.

    .EXAMPLE
        (Get-ADForest).Domains | Get-ADDefaultDomainPasswordPolicy | Select-Object DistinguishedName, MinPasswordLength, LockoutThreshold

        The one of each domain of the forest.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-addefaultdomainpasswordpolicy/

    .LINK
        Get-PSGPODefaultPasswordPolicy

    .LINK
        Set-ADDefaultDomainPasswordPolicy
    #>
    [CmdletBinding(DefaultParameterSetName = 'Current')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADDefaultDomainPasswordPolicy')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(ParameterSetName = 'Current', Position = 1)]
        [ValidateSet('LocalComputer', 'LoggedOnUser', '0', '1')]
        [string]$Current,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        try {
            $result = Get-PSGPODomainPasswordPolicy -Directory (Resolve-PSGPOActiveDirectoryDomain -BoundParameters $PSBoundParameters -Identity $Identity)
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $Identity
            return
        }
        $result
    }
}
