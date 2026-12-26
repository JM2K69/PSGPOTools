function Get-ADAccountAuthorizationGroup {
    <#
    .SYNOPSIS
        Gets the security groups in the token of an account, as the command of the same name of the
        ActiveDirectory module.

    .DESCRIPTION
        Gets the security groups a user, a computer or a service account belongs to, directly or
        through other groups, its primary group too: those the domain controller puts in its token
        (tokenGroups). A group of another domain, or an identity that is no object of this one, is
        not returned. HGPM reads the directory over LDAP: Active Directory Web Services are not
        used, and a Samba domain answers as a Windows one.

        An object that is not there is an error a script catches with try and catch
        (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's
        module; -ErrorAction SilentlyContinue gives nothing.

    .PARAMETER Identity
        The account: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an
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
        Get-ADAccountAuthorizationGroup -Identity jdoe | Select-Object Name, GroupScope

        All the security groups of a user.

    .EXAMPLE
        (Get-ADAccountAuthorizationGroup jdoe).Name -contains 'Domain Admins'

        Says whether a user is an administrator of the domain, by any way.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adaccountauthorizationgroup/

    .LINK
        Get-PSGPOObject

    .LINK
        Get-ADPrincipalGroupMembership
    #>
    [CmdletBinding()]
    [OutputType('Microsoft.ActiveDirectory.Management.ADGroup')]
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
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Account
        if (-not $target) { return }
        try {
            # A constructed attribute: only read on the object itself.
            $entry = @(Search-PSGPOActiveDirectoryEntry -Directory $target.Directory -SearchBase $target.DistinguishedName -Scope Base -Attribute 'tokenGroups')[0]
            $plan = New-PSGPOActiveDirectoryPlan -Directory $target.Directory -Type Group
            $results = @(foreach ($raw in $entry.GetRaw('tokenGroups')) {
                    $sid = if ($raw -is [byte[]]) { ConvertFrom-PSGPOBinarySid -Bytes $raw } else { "$raw" }
                    $group = Find-PSGPOActiveDirectoryEntry -Directory $target.Directory -Identity $sid -Type Group -Attribute $plan.Attribute
                    if ($group) { ConvertTo-PSGPOActiveDirectoryObject -Entry $group -Plan $plan -Directory $target.Directory } else { Write-Verbose "$sid is not a group of this domain." }
                })
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $target.DistinguishedName
            return
        }
        $results
    }
}
