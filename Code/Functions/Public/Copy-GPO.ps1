Function Copy-GPO {
    <#
    .SYNOPSIS
        Creates a GPO with the settings of another one, in the same domain or in another one.
    .DESCRIPTION
        Same name, parameters and output as Copy-GPO of the GroupPolicy module of Microsoft. The new
        GPO takes the settings and the status of the source, not its links. Its permissions are those
        of a new GPO, or those of the source with -CopyAcl. The target name must be free.

        The WMI filter comes along in the same domain. In another domain it does not, nor do the
        permissions of the accounts that domain does not have, unless a migration table names them: a
        warning says so.

        What differs: with the approval workflow of HGPM, -CopyAcl is refused to an account whose GPOs
        wait for an approval, which gives the permissions.
    .PARAMETER SourceGuid
        GUID of the GPO to copy, with or without braces.
    .PARAMETER SourceName
        Exact display name of the GPO to copy, whatever its case.
    .PARAMETER TargetName
        Name of the new GPO.
    .PARAMETER SourceDomain
        DNS name of the domain of the GPO to copy; the one of the computer by default.
    .PARAMETER TargetDomain
        DNS name of the domain of the new GPO; the one of the computer by default.
    .PARAMETER SourceDomainController
        Domain controller to read the source from; the PDC emulator of its domain by default. In one
        domain, both GPOs are those of the domain controller of the target.
    .PARAMETER TargetDomainController
        Domain controller to create the GPO on; the PDC emulator of its domain by default.
    .PARAMETER MigrationTable
        Migration table (.migtable) for the accounts and the UNC paths the settings name.
    .PARAMETER CopyAcl
        Gives the new GPO the permissions of the source.
    .EXAMPLE
        Copy-GPO -SourceName 'Workstations' -TargetName 'Workstations - Test'
    .EXAMPLE
        Copy-GPO -SourceName 'Workstations' -SourceDomain lab.contoso.com -TargetName 'Workstations' -TargetDomain contoso.com -MigrationTable ./lab.migtable
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/copy-gpo/
    .LINK
        Copy-PSGPO
    #>
    [CmdletBinding(DefaultParameterSetName = 'SourcebyGUID', SupportsShouldProcess)]
    [OutputType('PSGPOGpo')]
    param(
        [Parameter(ParameterSetName = 'SourcebyGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$SourceGuid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'SourcebyName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$SourceName,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$TargetName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$SourceDomain,

        [string]$TargetDomain,

        [string]$SourceDomainController,

        [string]$TargetDomainController,

        [string]$MigrationTable,

        [switch]$CopyAcl
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $sourceDirectory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $SourceDomain -Server $SourceDomainController
        $targetDirectory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $TargetDomain -Server $TargetDomainController
        if ($sourceDirectory.DomainName -eq $targetDirectory.DomainName) { $sourceDirectory = $targetDirectory }
        $source = Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $sourceDirectory -Guid $PSBoundParameters['SourceGuid'] -Name $SourceName
        if (-not $source) { return }
        $title = $TargetName.Trim()
        if ($targetDirectory.FindGpo($title)) {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message "A GPO named '$title' already exists in the domain $($targetDirectory.DomainName)." -Id 'GpoAlreadyExists' -Category ResourceExists -Target $title))
            return
        }
        try {
            if ($CopyAcl -and $targetDirectory.IsWorkflowCreator()) { throw 'With the approval workflow, the approval gives a GPO its permissions: copy it without -CopyAcl, it waits for its approval as any new GPO.' }
            $table = if ($MigrationTable) { $PSCmdlet.GetUnresolvedProviderPathFromPSPath($MigrationTable) }
            $plan = Get-PSGPOGpoCopyPlan -SourceDirectory $sourceDirectory -Source $source -TargetDirectory $targetDirectory -MigrationTable $table
            if (-not $PSCmdlet.ShouldProcess("GPO '$($source.DisplayName)' of $($sourceDirectory.DomainName)", "Copy it to a new GPO '$title' of $($targetDirectory.DomainName)$(if ($CopyAcl) { ', with its permissions' })")) { return }
            $gpo = $targetDirectory.NewGpo($title)
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'CopyGpoFailed' -Target $title))
            return
        }
        try {
            $left = @(Copy-PSGPOGpoContent -SourceDirectory $sourceDirectory -Source $source -TargetDirectory $targetDirectory -Target $gpo -Plan $plan -CopyAcl:$CopyAcl)
            foreach ($item in $left) { Write-Warning "Not copied to '$title': $item." }
        } catch {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The GPO '$title' is created, but not completed: $($_.Exception.GetBaseException().Message)" -Id 'CopyGpoNotCompleted' -Category OperationStopped -Target $title -InnerException $_.Exception))
        }
        ConvertTo-PSGPOGpo -Directory $targetDirectory -Gpo $gpo
    }
}
