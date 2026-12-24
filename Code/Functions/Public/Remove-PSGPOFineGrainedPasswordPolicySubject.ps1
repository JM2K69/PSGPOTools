function Remove-PSGPOFineGrainedPasswordPolicySubject {
    <#
    .SYNOPSIS
        Stops applying fine-grained password policies (PSO) to users and groups.
    .DESCRIPTION
        Removes the users and groups from the "Directly Applies To" list of the PSO
        (msDS-PSOAppliesTo), as the Active Directory Administrative Center does: they get the next
        PSO that concerns them, or the password policy of the domain. Those it does not apply to are
        left.

        The change is written to the domain controller the domain is read from, then to the audit
        log (SetPasswordPolicy: the subjects removed); an add-on may refuse it.
    .PARAMETER Name
        Names of the PSOs (* and ? make a pattern).
    .PARAMETER Subject
        Users and groups: account names (DOMAIN\name too), names or distinguished names. A
        distinguished name the domain no longer has is removed too.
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
        Remove-PSGPOFineGrainedPasswordPolicySubject -Name 'PSO - Tier 1 Admins' -Subject 'adm-t1-bdurand'
    .OUTPUTS
        PSGPOTools.FineGrainedPasswordPolicy
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgpofinegrainedpasswordpolicysubject/
    .LINK
        Add-PSGPOFineGrainedPasswordPolicySubject
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType('PSGPOTools.FineGrainedPasswordPolicy')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string[]]$Name,

        [Parameter(Mandatory, Position = 1)]
        [string[]]$Subject,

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
    # A distinguished name is taken as it is: the PSO may name an object the domain no longer has.
    $subjects = @(foreach ($item in $Subject) {
            if ($item -match '^[A-Za-z]+=.+,(?i:DC)=') { [pscustomobject]@{ Name = $item; DistinguishedName = $item } }
            else { $account = $store.ResolveAccount($item); [pscustomobject]@{ Name = $account.Name; DistinguishedName = $account.DistinguishedName } }
        })
    foreach ($policy in @(Find-PSGPOPasswordPolicy -Store $store -Name $Name)) {
        foreach ($item in $subjects) {
            if (-not $PSCmdlet.ShouldProcess("password settings object '$($policy.Name)' of $($store.DomainName)", "Stop applying it to $($item.Name)")) { continue }
            try {
                $store.RemoveSubject($policy, $item.DistinguishedName)
            } catch {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new("The password settings object '$($policy.Name)' still applies to $($item.Name): $($_.Exception.GetBaseException().Message)", $_.Exception), 'PSGPORemoveFineGrainedPasswordPolicySubject', 'WriteError', $policy.Name))
            }
        }
        ConvertTo-PSGPOPasswordPolicyOutput -Policy $policy -Store $store
    }
}
