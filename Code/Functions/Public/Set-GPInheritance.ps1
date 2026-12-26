Function Set-GPInheritance {
    <#
    .SYNOPSIS
        Blocks the inheritance of the GPOs on an organizational unit or on the domain, or no longer.
    .DESCRIPTION
        Same name, parameters and output as Set-GPInheritance of the GroupPolicy module of Microsoft: the
        GPOs linked above do not apply below a target that blocks the inheritance, but for the enforced
        links.

        The target is given back, as Get-GPInheritance shows it.
    .PARAMETER Target
        Distinguished name of the organizational unit or of the domain.
    .PARAMETER IsBlocked
        Yes blocks the inheritance, No does not anymore.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Set-GPInheritance -Target 'OU=Kiosks,DC=contoso,DC=com' -IsBlocked Yes
    .EXAMPLE
        Get-GPInheritance -Target 'OU=Kiosks,DC=contoso,DC=com' | Set-GPInheritance -IsBlocked No
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-gpinheritance/
    .LINK
        Set-PSGPOInheritance
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('PSGPOSom')]
    param(
        # DistinguishedName: the organizational units of Get-ADOrganizationalUnit, through the pipeline.
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Path', 'DistinguishedName')]
        [ValidateNotNullOrEmpty()]
        [string]$Target,

        [Parameter(Mandatory)]
        [PSGPOYesNo()]
        [PSGPOBlockInheritance]$IsBlocked,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $som = Resolve-PSGPOGpoTarget -Cmdlet $PSCmdlet -Directory $directory -Target $Target -ForChange
        if (-not $som) { return }
        $blocked = $IsBlocked -eq [PSGPOBlockInheritance]::Yes
        if ($som.BlockInheritance -ne $blocked) {
            if (-not $PSCmdlet.ShouldProcess($som.DistinguishedName, $(if ($blocked) { 'Block the inheritance of the GPOs' } else { 'Do not block the inheritance of the GPOs' }))) { return }
            try {
                $directory.SetBlockInheritance($som, $blocked)
            } catch {
                $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'SetGpoInheritanceFailed' -Target $som.DistinguishedName))
                return
            }
        }
        ConvertTo-PSGPOSom -Directory $directory -Som $som
    }
}
