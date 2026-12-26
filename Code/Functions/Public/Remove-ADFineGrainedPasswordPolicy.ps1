function Remove-ADFineGrainedPasswordPolicy {
    <#
    .SYNOPSIS
        Deletes a fine-grained password policy, as the command of the same name of the
        ActiveDirectory module.

    .DESCRIPTION
        Deletes a password settings object (PSO): those it applied to get the next one that applies
        to them, or the policy of the domain. It asks for a confirmation; a script passes
        -Confirm:$false. A policy protected from accidental deletion is refused: clear its
        protection first. The change is written to the audit log of HGPM.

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
        Remove-ADFineGrainedPasswordPolicy -Identity Test

        Deletes a policy, after a confirmation.

    .EXAMPLE
        Get-ADFineGrainedPasswordPolicy -Filter 'Name -like "tmp-*"' | Remove-ADFineGrainedPasswordPolicy -Confirm:$false

        Deletes several policies without asking.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-adfinegrainedpasswordpolicy/

    .LINK
        Remove-PSGPOFineGrainedPasswordPolicy

    .LINK
        Set-ADFineGrainedPasswordPolicy
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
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
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type FineGrainedPasswordPolicy
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Remove')) {
            Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command {
                param($Target)
                $store = Get-PSGPOPasswordPolicyStore -Directory $Target.Directory
                $store.RemovePolicy((Get-PSGPOPasswordPolicy -Store $store -DistinguishedName $Target.DistinguishedName))
            }
        }
    }
}
