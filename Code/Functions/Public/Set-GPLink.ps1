Function Set-GPLink {
    <#
    .SYNOPSIS
        Changes a link of a GPO: enabled or not, enforced or not, its link order.
    .DESCRIPTION
        Same name, parameters and output as Set-GPLink of the GroupPolicy module of Microsoft. What is
        not given, or is Unspecified, does not change; the other links of the target move to make room
        for a new link order.

        What differs: the links of the sites are read, not changed, by HGPM, and a GPO is linked in its
        own domain only.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER Target
        Distinguished name of the domain or of the organizational unit the GPO is linked to.
    .PARAMETER LinkEnabled
        Yes or No: a disabled link does not apply the GPO.
    .PARAMETER Enforced
        Yes or No: an enforced link applies below an organizational unit that blocks the inheritance
        too, and wins over the links below it.
    .PARAMETER Order
        New link order, from 1 (the highest precedence) to the number of links of the target; one more
        is the last one too, as Microsoft accepts it.
    .PARAMETER Domain
        DNS name of the domain of the GPO; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Set-GPLink -Name 'Servers - Baseline' -Target 'OU=Servers,DC=contoso,DC=com' -LinkEnabled Yes
    .EXAMPLE
        (Get-GPInheritance -Target 'OU=Servers,DC=contoso,DC=com').GpoLinks | Set-GPLink -Enforced No

        No link of an organizational unit is enforced anymore.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-gplink/
    .LINK
        Set-PSGPOLink
    #>
    [CmdletBinding(DefaultParameterSetName = 'LinkGUID', SupportsShouldProcess)]
    [OutputType('PSGPOGpoLink')]
    param(
        [Parameter(ParameterSetName = 'LinkGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id', 'GPOID')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'LinkName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Target,

        [PSGPOYesNo()]
        [PSGPOLinkState]$LinkEnabled = 'Unspecified',

        [PSGPOYesNo()]
        [PSGPOLinkState]$Enforced = 'Unspecified',

        [int]$Order,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $gpo = Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name
        if (-not $gpo) { return }
        $som = Resolve-PSGPOGpoTarget -Cmdlet $PSCmdlet -Directory $directory -Target $Target -ForChange
        if (-not $som) { return }
        $link = Resolve-PSGPOGpoLink -Cmdlet $PSCmdlet -Som $som -Gpo $gpo
        if (-not $link) { return }
        $count = $som.Links.Count
        if ($PSBoundParameters.ContainsKey('Order') -and ($Order -lt 1 -or $Order -gt $count + 1)) {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The link order $Order is not possible: from 1 to $count on $($som.DistinguishedName)." -Id 'GpoLinkOrderOutOfRange' -Category InvalidArgument -Target $Order))
            return
        }
        $position = [Math]::Min($Order, $count)
        $enabled = if ($LinkEnabled -eq [PSGPOLinkState]::Unspecified) { $link.Enabled } else { $LinkEnabled -eq [PSGPOLinkState]::Yes }
        $isEnforced = if ($Enforced -eq [PSGPOLinkState]::Unspecified) { $link.Enforced } else { $Enforced -eq [PSGPOLinkState]::Yes }
        $changes = @(
            if ($enabled -ne $link.Enabled) { if ($enabled) { 'enabled' } else { 'disabled' } }
            if ($isEnforced -ne $link.Enforced) { if ($isEnforced) { 'enforced' } else { 'not enforced' } }
            if ($position -and $position -ne $link.Order) { "link order $position" }
        )
        if ($changes.Count) {
            if (-not $PSCmdlet.ShouldProcess("Link of the GPO '$($gpo.DisplayName)' to $($som.DistinguishedName)", "Change it: $($changes -join ', ')")) { return }
            try {
                $directory.SetLink($som, $link, $enabled, $isEnforced)
                if ($position -and $position -ne $link.Order) { $directory.MoveLink($som, $link, $position) }
            } catch {
                $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'SetGpoLinkFailed' -Target $gpo.DisplayName))
                return
            }
        }
        ConvertTo-PSGPOGpoLink -Directory $directory -Som $som -Link $link
    }
}
