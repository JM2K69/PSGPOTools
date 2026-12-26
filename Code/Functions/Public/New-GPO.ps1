Function New-GPO {
    <#
    .SYNOPSIS
        Creates a GPO, empty or from a Starter GPO.
    .DESCRIPTION
        Same name, parameters and output as New-GPO of the GroupPolicy module of Microsoft. The GPO is
        not linked: New-GPLink does it.

        A name another GPO of the domain has already, whatever its case, is an error and nothing is
        created. From a Starter GPO, the GPO takes its Administrative Templates; its comment is the
        one of -Comment.

        What differs: with the approval workflow of HGPM, the GPO of an account that is not an
        approver waits for its approval, and applies to nobody until then.
    .PARAMETER Name
        Name of the GPO.
    .PARAMETER Comment
        Comment of the GPO (its Description).
    .PARAMETER StarterGpoGuid
        GUID of the Starter GPO it starts from.
    .PARAMETER StarterGpoName
        Exact name of the Starter GPO it starts from.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        New-GPO -Name 'Workstations - Firewall' -Comment 'Firewall of the workstations'
    .EXAMPLE
        New-GPO -Name 'Kiosks' | New-GPLink -Target 'OU=Kiosks,DC=contoso,DC=com'

        Creates a GPO and links it.
    .EXAMPLE
        New-GPO -Name 'Servers - Base' -StarterGpoName 'Base'
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-gpo/
    .LINK
        New-PSGPO
    #>
    [CmdletBinding(DefaultParameterSetName = 'New', SupportsShouldProcess)]
    [OutputType('PSGPOGpo')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [string]$Comment,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server,

        [Parameter(ParameterSetName = 'NewStarterGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$StarterGpoGuid,

        [Parameter(ParameterSetName = 'NewStarterName', Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$StarterGpoName
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $title = $Name.Trim()
        if ($directory.FindGpo($title)) {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message "A GPO named '$title' already exists in the domain $($directory.DomainName)." -Id 'GpoAlreadyExists' -Category ResourceExists -Target $title))
            return
        }
        try {
            $starter = $null
            if ($PSCmdlet.ParameterSetName -ne 'New') {
                $found = Find-PSGPOStarterGpo -Directory $directory -Guid $PSBoundParameters['StarterGpoGuid'] -Name $StarterGpoName
                if ($found.Error) { $PSCmdlet.WriteError($found.Error); return }
                $starter = $found.StarterGpo
                if ($starter.Problem) { throw $starter.Problem }
            }
            $what = if ($starter) { "Create it from the Starter GPO '$($starter.DisplayName)'" } else { 'Create it' }
            if (-not $PSCmdlet.ShouldProcess("GPO '$title' in $($directory.DomainName)", $what)) { return }
            $gpo = $directory.NewGpo($title)
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'NewGpoFailed' -Target $title))
            return
        }
        try {
            if ($starter) { Copy-PSGPOStarterSetting -Directory $directory -Gpo $gpo -StarterGpo $starter }
            if ($Comment) { $directory.WriteGpoComment($gpo, $Comment) }
        } catch {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The GPO '$title' is created, but not completed: $($_.Exception.GetBaseException().Message)" -Id 'NewGpoNotCompleted' -Category OperationStopped -Target $title -InnerException $_.Exception))
        }
        ConvertTo-PSGPOGpo -Directory $directory -Gpo $gpo
    }
}
