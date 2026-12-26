function Add-ADFineGrainedPasswordPolicySubject {
    <#
    .SYNOPSIS
        Applies a fine-grained password policy to users and groups, as the command of the same name
        of the ActiveDirectory module.

    .DESCRIPTION
        Applies a password settings object (PSO) to users and to groups. The members of a group get
        it when the group is a global security group (on Samba, any security group that is not a
        builtin one): HGPM warns about the others. A computer or another object is refused. One that
        has the policy already is left.

        All the subjects of a call are looked for first: when one is not there, nothing is changed.
        The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The password policy: a distinguished name, a GUID or a name, or an object another command
        returned.

    .PARAMETER Partition
        Distinguished name of the naming context where the policy is looked for when -Identity is
        not a distinguished name. By default, the domain.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER Subjects
        Users and groups: distinguished names, GUIDs, SIDs, account names or objects.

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
        Add-ADFineGrainedPasswordPolicySubject -Identity Admins -Subjects 'Domain Admins', jdoe

        Applies the policy to a group and a user.

    .EXAMPLE
        Get-ADGroup -Filter 'Name -like "Tier0*"' | Add-ADFineGrainedPasswordPolicySubject Admins

        Applies the policy to several groups.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/add-adfinegrainedpasswordpolicysubject/

    .LINK
        Add-PSGPOFineGrainedPasswordPolicySubject

    .LINK
        Get-ADFineGrainedPasswordPolicySubject
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [string]$Partition,

        [switch]$PassThru,

        [Parameter(Mandatory, Position = 1, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object[]]$Subjects,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type FineGrainedPasswordPolicy
        if (-not $target) { return }
        $found = @(Resolve-PSGPOActiveDirectoryPrincipal -Cmdlet $PSCmdlet -Directory $target.Directory -Identity $Subjects -Type Principal)
        if ($found.Count -and $PSCmdlet.ShouldProcess($target.DistinguishedName, "Add $(@($found | ForEach-Object { $_.DistinguishedName }) -join ' ; ')")) {
            Set-PSGPOPasswordPolicySubject -Cmdlet $PSCmdlet -Target $target -Subject $found -PassThru:$PassThru
        }
    }
}
