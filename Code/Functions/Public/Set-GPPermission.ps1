Function Set-GPPermission {
    <#
    .SYNOPSIS
        Gives an account a permission level on a GPO, or on all of them.
    .DESCRIPTION
        Same name, alias (Set-GPPermissions), parameters and output (the GPO) as Set-GPPermission of the
        GroupPolicy module of Microsoft: without -Replace the level can only be raised, and None removes
        the account. The rights are written on the container of the GPO and on its folder in SYSVOL.

        What differs: an account whose rights are not a level of GPMC (custom or denied ones) is changed
        with -Replace only, with a warning otherwise; without -Replace, an account that applies the GPO
        and gets the right to edit it goes on applying it; an account of another domain is given by its
        SID. A warning says when the computers can no longer read the GPO, whose user settings would not
        apply anymore.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER All
        All the GPOs of the domain.
    .PARAMETER PermissionLevel
        None, GpoRead, GpoApply (read, and the GPO applies), GpoEdit, or GpoEditDeleteModifySecurity. The
        other values of Microsoft are not levels of a GPO.
    .PARAMETER TargetName
        The account: name, DOMAIN\name, name@domain, NT AUTHORITY\name or its SID; a computer with or
        without its final $.
    .PARAMETER TargetType
        User, Group or Computer: an account of another type is an error.
    .PARAMETER Replace
        Removes the permissions the account has first, so that a lower level can be given.
    .PARAMETER DomainName
        DNS name of the domain of the GPO; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Set-GPPermission -Name 'Servers - Baseline' -TargetName 'CONTOSO\GPO Editors' -TargetType Group -PermissionLevel GpoEdit
    .EXAMPLE
        Get-GPO -Name 'Servers - Baseline' | Set-GPPermission -TargetName 'Authenticated Users' -TargetType Group -PermissionLevel GpoRead -Replace

        The GPO does not apply to everyone anymore; the computers still read it.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-gppermission/
    .LINK
        Set-PSGPOPermission
    #>
    [CmdletBinding(DefaultParameterSetName = 'PermissionOne(GUID)', SupportsShouldProcess)]
    [Alias('Set-GPPermissions')]
    [OutputType('PSGPOGpo')]
    param(
        [Parameter(ParameterSetName = 'PermissionOne(GUID)', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'PermissionOne(Name)', Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ParameterSetName = 'PermissionAll')]
        [switch]$All,

        [Parameter(Mandatory)]
        [ValidateSet('None', 'GpoApply', 'GpoRead', 'GpoEdit', 'GpoEditDeleteModifySecurity')]
        [string]$PermissionLevel,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$TargetName,

        [Parameter(Mandatory)]
        [ValidateSet('Computer', 'User', 'Group')]
        [string]$TargetType,

        [switch]$Replace,

        [Alias('Domain')]
        [string]$DomainName,

        [Alias('DC')]
        [string]$Server
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $DomainName -Server $Server
        $gpos = if ($All) { @($directory.Gpos) } else { @(Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name) }
        if (-not $gpos) { return }
        try {
            $trustee = Resolve-PSGPOGpoTrustee -Directory $directory -Name $TargetName -Type $TargetType
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'SetGpoPermissionFailed' -Target $TargetName))
            return
        }
        if ($trustee.Error) { $PSCmdlet.WriteError($trustee.Error); return }
        # Written with the case of its values, whatever the one of the command line.
        $level = @($script:PSGPOGpoPermissionLevels | Where-Object { $_ -eq $PermissionLevel })[0]
        $what = if ($level -eq 'None') { "Remove the permissions of $($trustee.Name)" } else { "Give $($trustee.Name) the permission $level$(if ($Replace) { ', in place of the ones it has' })" }
        foreach ($gpo in $gpos) {
            try {
                $before = @(Get-PSGPOPermissionFromDescriptor -Descriptor $directory.LoadGpoDescriptor($gpo))
                $change = Get-PSGPOGpoPermissionChange -Permission $before -Sid $trustee.Sid -Level $level -Replace:$Replace
                if ($change.Action -eq 'Keep') { Write-Warning "The GPO '$($gpo.DisplayName)' is not changed: $($trustee.Name) $($change.Reason)." }
                if ($change.Action -eq 'Set') {
                    if (-not $PSCmdlet.ShouldProcess("GPO '$($gpo.DisplayName)' of $($directory.DomainName)", $what)) { continue }
                    Set-PSGPOGpoTrusteePermission -Directory $directory -Gpo $gpo -Sid $trustee.Sid -Name $trustee.Name -Level $level -StopApply:$change.StopApply -Before $before | ForEach-Object { Write-Warning $_ }
                }
            } catch {
                $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'SetGpoPermissionFailed' -Target $gpo.DisplayName))
                continue
            }
            ConvertTo-PSGPOGpo -Directory $directory -Gpo $gpo
        }
    }
}
