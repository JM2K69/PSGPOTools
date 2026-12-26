function Get-PSGPOAuditLog {
    <#
    .SYNOPSIS
        What the consoles and the commands changed in the domain: the audit log.
    .DESCRIPTION
        Each change the domain accepted, from the console or a command, is a line of the audit
        log: when, by which account, from which computer, on which domain controller, what and on
        what (a GPO, an object, a container, the configuration). The log is in Audit.Path of the configuration
        of the domain (a share the administrators write, the same for every console); by default
        in the folder Audit of the backups of the account. Newest first.

        The changes OADUC, now part of HGPM, wrote are listed with those of HGPM: Module says which
        one wrote each (HGPM or OADUC). They are read where they are: in the same folder, or in the
        one of OADUC (Oaduc.AuditPath, else Audit.Path of the configuration OADUC left in the
        domain, else the folder of its data on this computer).
    .PARAMETER Path
        Folder of the audit log, read alone; by default, Audit.Path of the configuration and the
        folder of the audit log of OADUC when it is another one.
    .PARAMETER Domain
        Domain whose changes are listed; all of them by default.
    .PARAMETER Name
        Display name of a GPO, or name of an object (* and ? make a pattern): only its changes.
    .PARAMETER Action
        Only these actions (NewGpo, RenameGpo, SetGpoStatus, RemoveGpo, RemoveDeletedGpoBackup,
        NewLink, SetLink, RemoveLink, SetBlockInheritance, SetWmiFilter, NewWmiFilter,
        EditWmiFilter, RemoveWmiFilter, SetWmiFilterPermission, SetGpoPermission,
        SetGpoSecurityFiltering, ApproveGpo, PendingGpo, SaveGpoFile, RestoreGpo, ImportGpo, ImportPolicyRuleSet,
        NewFilteringGroups, SaveConfiguration, InstallAdmx, NewPasswordPolicy, SetPasswordPolicy,
        RemovePasswordPolicy, InitializeAuditShare, InitializeBackupShare, PurgeAuditLog, and those
        of the objects: NewUser, ResetPassword, AddGroupMember, AddPermission, AddDnsRecord,
        NewDhcpScope...); * and ? make a pattern.
    .PARAMETER Account
        Only the changes of this account (* and ? make a pattern).
    .PARAMETER After
        Only the changes after this date.
    .PARAMETER Before
        Only the changes before this date.
    .EXAMPLE
        Get-PSGPOAuditLog -Path \\files\gpo-audit -After (Get-Date).AddDays(-7) | Format-Table Time, Account, Action, Target
    .EXAMPLE
        Get-PSGPOAuditLog -Name 'C - Servers - Baseline' -Action SaveGpoFile
    .EXAMPLE
        # What was changed with OADUC
        Get-PSGPOAuditLog | Where-Object Module -EQ 'OADUC'
    .OUTPUTS
        PSGPOTools.AuditEntry
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpoauditlog/
    #>
    [CmdletBinding()]
    [OutputType('PSGPOTools.AuditEntry')]
    param(
        [string]$Path,
        [string]$Domain,
        [string]$Name,
        [string[]]$Action,
        [string]$Account,
        [datetime]$After,
        [datetime]$Before
    )

    $oaduc = $null
    if (-not $Path) {
        $Path = Get-PSGPOAuditPath
        $oaduc = Get-PSGPOOaducAuditPath -Path $Path
    }
    $entries = @(Read-PSGPOAuditEntry -Path $Path -Domain $Domain)
    if ($oaduc) {
        # The log of HGPM is given without it.
        try {
            $entries = @($entries + @(Read-PSGPOOaducAuditEntry -Path $oaduc -Domain $Domain -Known $entries) | Sort-Object -Property Time -Descending -Stable)
        } catch {
            Write-Warning "The audit log of OADUC is not read: $($_.Exception.GetBaseException().Message)"
        }
    }
    foreach ($entry in $entries) {
        if ($Name -and -not (Test-PSGPONameMatch -Name $(if ($entry.GpoName) { $entry.GpoName } else { $entry.ObjectName }) -Pattern $Name)) { continue }
        if ($Action -and -not @($Action | Where-Object { Test-PSGPONameMatch -Name $entry.Action -Pattern $_ }).Count) { continue }
        if ($Account -and -not (Test-PSGPONameMatch -Name $entry.Account -Pattern $Account)) { continue }
        if ($PSBoundParameters.ContainsKey('After') -and $entry.Time -le $After.ToUniversalTime()) { continue }
        if ($PSBoundParameters.ContainsKey('Before') -and $entry.Time -ge $Before.ToUniversalTime()) { continue }
        $entry
    }
}
