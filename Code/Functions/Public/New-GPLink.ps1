Function New-GPLink {
    <#
    .SYNOPSIS
        Links a GPO to the domain or to an organizational unit.
    .DESCRIPTION
        Same name, parameters and output as New-GPLink of the GroupPolicy module of Microsoft: the link
        is enabled and not enforced unless said otherwise, and gets the last link order, the lowest
        precedence, without -Order. A GPO already linked there is an error, and its link is not changed:
        Set-GPLink does it.

        What differs: a GPO is linked in its own domain only, and never to a site. HGPM reads the links
        of the sites, the console of Microsoft (GPMC) changes them.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER Target
        Distinguished name of the domain or of the organizational unit to link the GPO to.
    .PARAMETER LinkEnabled
        Yes (by default) or No: a disabled link does not apply the GPO.
    .PARAMETER Enforced
        Yes or No (by default): an enforced link applies below an organizational unit that blocks the
        inheritance too, and wins over the links below it.
    .PARAMETER Order
        Link order, from 1 (the highest precedence) to the number of links of the target plus one.
    .PARAMETER Domain
        DNS name of the domain of the GPO; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        New-GPLink -Name 'Servers - Baseline' -Target 'OU=Servers,DC=contoso,DC=com'
    .EXAMPLE
        New-GPO -Name 'Servers - Audit' | New-GPLink -Target 'OU=Servers,DC=contoso,DC=com' -LinkEnabled No -Order 1

        Creates a GPO, and links it with the highest precedence, its link disabled until it is ready.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-gplink/
    .LINK
        New-PSGPOLink
    #>
    [CmdletBinding(DefaultParameterSetName = 'LinkbyGUID', SupportsShouldProcess)]
    [OutputType('PSGPOGpoLink')]
    param(
        [Parameter(ParameterSetName = 'LinkbyGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id', 'GPOID')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'LinkbyName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory)]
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
        # By name too: a link the domain has twice would be written a third time.
        if (@($som.Links | Where-Object { $_.GpoDistinguishedName -eq $gpo.DistinguishedName }).Count) {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The GPO '$($gpo.DisplayName)' is already linked to $($som.DistinguishedName): Set-GPLink changes this link." -Id 'GpoLinkAlreadyExists' -Category ResourceExists -Target $som.DistinguishedName))
            return
        }
        $last = $som.Links.Count + 1
        if ($PSBoundParameters.ContainsKey('Order') -and ($Order -lt 1 -or $Order -gt $last)) {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The link order $Order is not possible: from 1 to $last on $($som.DistinguishedName)." -Id 'GpoLinkOrderOutOfRange' -Category InvalidArgument -Target $Order))
            return
        }
        $enabled = $LinkEnabled -ne [PSGPOLinkState]::No
        $isEnforced = $Enforced -eq [PSGPOLinkState]::Yes
        $what = "Link it to $($som.DistinguishedName), link order $(if ($Order) { $Order } else { $last })$(if (-not $enabled) { ', disabled' })$(if ($isEnforced) { ', enforced' })"
        if (-not $PSCmdlet.ShouldProcess("GPO '$($gpo.DisplayName)' of $($directory.DomainName)", $what)) { return }
        try {
            $link = Add-PSGPOGpoLink -Directory $directory -Som $som -Gpo $gpo -Enabled $enabled -Enforced $isEnforced -Order $Order
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'NewGpoLinkFailed' -Target $gpo.DisplayName))
            return
        }
        ConvertTo-PSGPOGpoLink -Directory $directory -Som $som -Link $link
    }
}
