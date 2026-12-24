function Add-PSGPOFineGrainedPasswordPolicySubject {
    <#
    .SYNOPSIS
        Applies fine-grained password policies (PSO) to users and groups.
    .DESCRIPTION
        Adds the users and groups to the "Directly Applies To" list of the PSO (msDS-PSOAppliesTo),
        as the Active Directory Administrative Center does. A PSO applied to a group reaches its
        members: on Windows domain controllers through global security groups only, on Samba AD
        through every security group but the built-in ones. Get-PSGPOResultantPasswordPolicy tells
        which PSO applies to a user. Those it already applies to are left.

        The change is written to the domain controller the domain is read from, then to the audit
        log (SetPasswordPolicy: the subjects added); an add-on may refuse it.
    .PARAMETER Name
        Names of the PSOs (* and ? make a pattern).
    .PARAMETER Subject
        Users and groups: account names (DOMAIN\name too), names or distinguished names.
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
        Add-PSGPOFineGrainedPasswordPolicySubject -Name 'PSO - Tier 1 Admins' -Subject 'GG-Tier1-Admins', 'adm-t1-bdurand'
    .OUTPUTS
        PSGPOTools.FineGrainedPasswordPolicy
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/add-psgpofinegrainedpasswordpolicysubject/
    .LINK
        Remove-PSGPOFineGrainedPasswordPolicySubject
    .LINK
        Get-PSGPOResultantPasswordPolicy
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
    $accounts = @(foreach ($item in $Subject) { $store.ResolveAccount($item) })
    foreach ($policy in @(Find-PSGPOPasswordPolicy -Store $store -Name $Name)) {
        foreach ($account in $accounts) {
            if (-not $PSCmdlet.ShouldProcess("password settings object '$($policy.Name)' of $($store.DomainName)", "Apply it to $($account.Name)")) { continue }
            try {
                $store.AddSubject($policy, $account)
            } catch {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new("The password settings object '$($policy.Name)' is not applied to $($account.Name): $($_.Exception.GetBaseException().Message)", $_.Exception), 'PSGPOAddFineGrainedPasswordPolicySubject', 'WriteError', $policy.Name))
            }
        }
        ConvertTo-PSGPOPasswordPolicyOutput -Policy $policy -Store $store
    }
}
