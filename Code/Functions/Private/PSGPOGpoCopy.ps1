<#
    Copy-GPO between two domains, or with a migration table. In one domain and without a table, the
    copy is the one of HGPM (Copy-PSGPOContent).
#>

# Copies the settings, the status, the WMI filter and, with -CopyAcl, the permissions of a GPO to a new
# one. Returns what is not copied, in words.
function Copy-PSGPOGpoContent {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$SourceDirectory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Source,
        [Parameter(Mandatory)] [GPOToolsDirectory]$TargetDirectory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Target,
        # Get-PSGPOGpoCopyPlan, made before the target is created
        [AllowNull()] $Plan,
        [switch]$CopyAcl
    )

    if (-not $Plan) {
        foreach ($row in @(Copy-PSGPOContent -Directory $TargetDirectory -Source $Source -Target $Target -CopyAcl:$CopyAcl)) {
            "the permission of $($row.Name) ($(Get-PSGPOPermissionText -Permission $row.Permission)$(if ($row.Denied) { ', denied' }))"
        }
        return
    }
    if ($Plan.Files.Count) { $TargetDirectory.RestoreGpo($Target, $Plan.Files, ($Source.Flags -band 3), $Source.MachineExtensionNames, $Source.UserExtensionNames) }
    elseif (($Target.Flags -band 3) -ne ($Source.Flags -band 3)) { $TargetDirectory.SetGpoStatus($Target, ($Source.Flags -band 3)) }
    $filter = $SourceDirectory.GetWmiFilter($Source)
    if ($filter -and $Plan.SameDomain) { $TargetDirectory.SetWmiFilter($Target, $TargetDirectory.FindWmiFilter("$($filter.Id)")) }
    elseif ($filter) { "its WMI filter '$($filter.Name)', which is one of $($SourceDirectory.DomainName)" }
    if ($CopyAcl) {
        $Plan.NotMapped
        Restore-PSGPOGpoPermission -Directory $TargetDirectory -Gpo $Target -Permission $Plan.Permissions
    }
}

# What a copy writes, worked out before anything is created, since a migration table may be wrong: Files
# (migrated), Permissions (the rows of the source, with the SIDs of the target), NotMapped (the
# accounts the target does not have), SameDomain. $null when HGPM copies by itself.
function Get-PSGPOGpoCopyPlan {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$SourceDirectory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Source,
        [Parameter(Mandatory)] [GPOToolsDirectory]$TargetDirectory,
        [string]$MigrationTable
    )

    $same = $SourceDirectory.DomainName -eq $TargetDirectory.DomainName
    if ($same -and -not $MigrationTable) { return }

    $files = $SourceDirectory.ReadGpoFolder($Source)
    foreach ($name in @($files.Keys)) { if ($name -ieq 'GPT.INI') { $files.Remove($name) } }
    $rows = @(Get-PSGPOPermissionFromDescriptor -Descriptor $SourceDirectory.LoadGpoDescriptor($Source) | Where-Object { -not $_.Inherited })
    $accounts = Get-PSGPOGpoAccount -Directory $SourceDirectory -Sid @($rows | ForEach-Object { $_.Sid })
    $groups = @(foreach ($account in $accounts.Values) {
            if ($account.Sid -notmatch '^S-1-5-21-') { continue }
            [pscustomobject]@{
                Sid = $account.Sid; Name = $account.Name; Type = $account.GroupType; NetBIOSDomain = $account.Domain
                DnsDomain = $account.DnsDomain; Upn = $account.UserPrincipalName; FromDacl = $true
            }
        })
    $table = @(if ($MigrationTable) { Read-PSGPOMigrationTable -Path $MigrationTable })
    $references = @(Get-PSGPOMigrationReference -Files $files -SecurityGroups $groups -IncludePermission)
    $migration = @(Resolve-PSGPOMigrationPlan -Reference $references -Table $table -Directory $TargetDirectory)

    $sourceSid = if (-not $same) { (Get-PSGPOGpoDomainIdentity -Directory $SourceDirectory).Sid }
    $targetSid = if (-not $same) { (Get-PSGPOGpoDomainIdentity -Directory $TargetDirectory).Sid }
    $notMapped = [System.Collections.Generic.List[string]]::new()
    $permissions = @(foreach ($row in $rows) {
            $sid = $row.Sid
            $entry = @($migration | Where-Object { $_.Sid -and $_.Sid -eq $row.Sid })[0]
            if ($entry -and $entry.Mode -eq 'None') { continue }
            if ($entry -and $entry.Destination -and $entry.Destination.Sid) {
                $sid = $entry.Destination.Sid
            } elseif (-not $same -and $sid -match '^S-1-5-21-') {
                # Domain Admins and the other accounts every domain has, by their RID; no other account
                # of the source is one of the target.
                if ($sourceSid -and $targetSid -and $sid -match "^$([regex]::Escape($sourceSid))-(\d{3})$") { $sid = "$targetSid-$($Matches[1])" }
                else { $notMapped.Add("the permission of $($accounts[$row.Sid].QualifiedName), which $($TargetDirectory.DomainName) does not have: name it in a migration table"); continue }
            }
            [pscustomobject]@{ Sid = $sid; Name = $accounts[$row.Sid].Name; Permission = $row.Permission; Inherited = $false; Denied = $row.Denied; Applies = $row.Applies }
        })
    [pscustomobject]@{
        Files = Convert-PSGPOMigratedFile -Files $files -Plan $migration
        Permissions = $permissions
        NotMapped = $notMapped.ToArray()
        SameDomain = $same
    }
}
