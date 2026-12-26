function Get-ADFineGrainedPasswordPolicySubject {
    <#
    .SYNOPSIS
        Gets the users and groups a fine-grained password policy applies to, as the command of the
        same name of the ActiveDirectory module.

    .DESCRIPTION
        Gets the users and the groups a password settings object (PSO) is applied to directly, not
        the members of these groups. They have the properties of Get-ADObject for an account (Name,
        SamAccountName, SID, ObjectClass). HGPM reads the directory over LDAP: Active Directory Web
        Services are not used, and a Samba domain answers as a Windows one.

        An object that is not there is an error a script catches with try and catch
        (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's
        module; -ErrorAction SilentlyContinue gives nothing.

    .PARAMETER Identity
        The password policy: a distinguished name, a GUID or a name, or an object another command
        returned.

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
        Get-ADFineGrainedPasswordPolicySubject -Identity Admins

        Who the policy applies to.

    .EXAMPLE
        Get-ADFineGrainedPasswordPolicy -Filter * | Get-ADFineGrainedPasswordPolicySubject | Where-Object ObjectClass -eq user

        The users a policy is applied to one by one.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adfinegrainedpasswordpolicysubject/

    .LINK
        Get-PSGPOFineGrainedPasswordPolicy

    .LINK
        Add-ADFineGrainedPasswordPolicySubject
    #>
    [CmdletBinding()]
    [OutputType('Microsoft.ActiveDirectory.Management.ADPrincipal')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type FineGrainedPasswordPolicy -Attribute 'msDS-PSOAppliesTo'
        if (-not $target) { return }
        try {
            $results = @(foreach ($dn in $target.Entry.GetText('msDS-PSOAppliesTo')) { Get-PSGPOActiveDirectoryObject -Directory $target.Directory -Identity $dn -Type Principal })
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $target.DistinguishedName
            return
        }
        $results
    }
}
