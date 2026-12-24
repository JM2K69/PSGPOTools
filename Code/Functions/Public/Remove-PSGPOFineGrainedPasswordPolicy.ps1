function Remove-PSGPOFineGrainedPasswordPolicy {
    <#
    .SYNOPSIS
        Deletes fine-grained password policies (PSO) of the domain.
    .DESCRIPTION
        The users the PSO applied to get the next PSO that concerns them, or the password policy of
        the domain. As in the Active Directory Administrative Center, a PSO protected from
        accidental deletion is kept: clear its protection first (Set-PSGPOFineGrainedPasswordPolicy
        -ProtectedFromAccidentalDeletion $false). Asks to confirm.

        The deletion is made on the domain controller the domain is read from, then written to the
        audit log (RemovePasswordPolicy); an add-on may refuse it.
    .PARAMETER Name
        Names of the PSOs (* and ? make a pattern).
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from and write to: its DNS name. By default, the domain
        of the computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Remove-PSGPOFineGrainedPasswordPolicy -Name 'PSO - Old'
    .EXAMPLE
        Set-PSGPOFineGrainedPasswordPolicy -Name 'PSO - Old' -ProtectedFromAccidentalDeletion $false
        Remove-PSGPOFineGrainedPasswordPolicy -Name 'PSO - Old' -Confirm:$false
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgpofinegrainedpasswordpolicy/
    .LINK
        Set-PSGPOFineGrainedPasswordPolicy
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', DefaultParameterSetName = 'Domain')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string[]]$Name,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    Use-PSGPODomainConfiguration -Directory $Directory
    $store = Get-PSGPOPasswordPolicyStore -Directory $Directory
    foreach ($policy in @(Find-PSGPOPasswordPolicy -Store $store -Name $Name)) {
        if (-not $PSCmdlet.ShouldProcess("password settings object '$($policy.Name)' of $($store.DomainName)", 'Delete it')) { continue }
        try {
            $store.RemovePolicy($policy)
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new("The password settings object '$($policy.Name)' is not deleted: $($_.Exception.GetBaseException().Message)", $_.Exception), 'PSGPORemoveFineGrainedPasswordPolicy', 'WriteError', $policy.Name))
        }
    }
}
