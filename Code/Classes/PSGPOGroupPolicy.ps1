<#
    The objects the commands named as those of the GroupPolicy module of Microsoft give and take: a
    GPO (Get-GPO), one of its two configurations, a backup (Backup-GPO) and a Starter GPO
    (Get-GPStarterGPO), with the properties and the methods scripts use.

    PowerShell classes have no setter: the properties a script sets ($gpo.GpoStatus = ...) or that
    are read when they are asked for (the owner, the comment, the version in SYSVOL) are script
    properties of the types, declared in Private/PSGPOGpoType.ps1.
#>

# The status of a GPO, with the names and the values of Microsoft.
enum PSGPOGpoStatus {
    AllSettingsDisabled = 0
    UserSettingsDisabled = 1
    ComputerSettingsDisabled = 2
    AllSettingsEnabled = 3
}

# What a listing of the GPOs does not read: the owner and the creation date (their containers), the
# comment and the version in SYSVOL (GPO.cmt and GPT.INI). Read the first time one of them is
# asked for, for all the GPOs a command gave at once: Get-GPO -All stays fast, and showing its GPOs
# does not open a connection for each one.
class PSGPOGpoDetail {
    hidden [GPOToolsDirectory]$Directory
    hidden [GPOToolsGpo[]]$Gpos
    # By Id: Owner, OwnerSid, Created
    hidden [hashtable]$Containers
    # By Id: Version, Comment, and the version of the GPO in the directory they were read at
    hidden [hashtable]$Folders = @{}

    PSGPOGpoDetail([GPOToolsDirectory]$Directory, [GPOToolsGpo[]]$Gpos) {
        $this.Directory = $Directory
        $this.Gpos = $Gpos
    }

    [object] GetContainer([GPOToolsGpo]$Gpo) {
        if (-not $this.Containers) { $this.Containers = Read-PSGPOGpoContainer -Directory $this.Directory -Gpo $this.Gpos }
        return $this.Containers["$($Gpo.Id)"]
    }

    [object] GetFolder([GPOToolsGpo]$Gpo) {
        $Read = $this.Folders["$($Gpo.Id)"]
        # Changed since: its GPT.INI is another one.
        if ($Read -and $Read.ReadAt -eq $Gpo.Version) { return $Read }
        $Wanted = if ($Read) { @($Gpo) } else { $this.Gpos }
        $All = Read-PSGPOGpoFolderDetail -Directory $this.Directory -Gpo $Wanted
        foreach ($Key in $All.Keys) { $this.Folders[$Key] = $All[$Key] }
        return $this.Folders["$($Gpo.Id)"]
    }

    [void] Forget([GPOToolsGpo]$Gpo) { $this.Folders.Remove("$($Gpo.Id)") }
}

# The computer or the user configuration of a GPO: DSVersion, SysvolVersion and Enabled, which a
# script may set (script properties).
class PSGPOGpoConfiguration {
    hidden [PSGPOGpo]$Gpo
    hidden [bool]$IsUser

    PSGPOGpoConfiguration([PSGPOGpo]$Gpo, [bool]$IsUser) {
        $this.Gpo = $Gpo
        $this.IsUser = $IsUser
    }

    [int] GetDSVersion() {
        if ($this.IsUser) { return $this.Gpo.Source.GetUserVersion() }
        return $this.Gpo.Source.GetComputerVersion()
    }

    # 65535 when the folder cannot be read: never the version of the directory.
    [int] GetSysvolVersion() {
        $Folder = $this.Gpo.Detail.GetFolder($this.Gpo.Source)
        if ($null -eq $Folder -or $null -eq $Folder.Version) { return 65535 }
        if ($this.IsUser) { return ([int64]$Folder.Version -shr 16) -band 0xFFFF }
        return [int64]$Folder.Version -band 0xFFFF
    }

    # The flag of a GPO that disables this configuration.
    hidden [int] GetFlag() { if ($this.IsUser) { return 1 } else { return 2 } }

    [bool] GetEnabled() { return -not ($this.Gpo.Source.Flags -band $this.GetFlag()) }

    [void] SetEnabled([bool]$Enabled) {
        $Flags = $this.Gpo.Source.Flags -band 3
        $Flags = if ($Enabled) { $Flags -band (-bnot $this.GetFlag()) } else { $Flags -bor $this.GetFlag() }
        $this.Gpo.Directory.SetGpoStatus($this.Gpo.Source, $Flags)
    }

    # As Get-GPO of Microsoft shows a configuration.
    [string] ToString() { return "AD Version: $($this.GetDSVersion()), SysVol Version: $($this.GetSysvolVersion())" }
}

# The WMI filter of a GPO, as Microsoft gives it: Name, Description, Path and GetQueryList().
class PSGPOWmiFilter {
    [string]$Name
    [string]$Description
    [string]$Path
    # The WMI filter of HGPM it stands for
    hidden [GPOToolsWmiFilter]$Source

    PSGPOWmiFilter([GPOToolsWmiFilter]$Source, [string]$DomainName) {
        $this.Source = $Source
        $this.Name = $Source.Name
        $this.Description = $Source.Description
        $this.Path = 'MSFT_SomFilter.ID="{{{0}}}",Domain="{1}"' -f $Source.Id.ToString().ToUpperInvariant(), $DomainName
    }

    # Its queries: the namespace, then the WQL query.
    [string[]] GetQueryList() { return @($this.Source.Queries | ForEach-Object { "$($_.Namespace);$($_.Query)" }) }

    [string] ToString() { return $this.Name }
}

# A GPO, as Get-GPO of Microsoft gives it. Script properties: DisplayName, Description, GpoStatus and
# WmiFilter, which a script may set, DomainName, Owner, Path, CreationTime, ModificationTime.
class PSGPOGpo {
    [guid]$Id
    [PSGPOGpoConfiguration]$User
    [PSGPOGpoConfiguration]$Computer
    # The GPO and the directory of HGPM it stands for
    hidden [GPOToolsGpo]$Source
    hidden [GPOToolsDirectory]$Directory
    hidden [PSGPOGpoDetail]$Detail

    PSGPOGpo([GPOToolsDirectory]$Directory, [GPOToolsGpo]$Source, [PSGPOGpoDetail]$Detail) {
        $this.Id = $Source.Id
        $this.Directory = $Directory
        $this.Source = $Source
        $this.Detail = $Detail
        $this.Computer = [PSGPOGpoConfiguration]::new($this, $false)
        $this.User = [PSGPOGpoConfiguration]::new($this, $true)
    }

    # Its name: the commands of HGPM take the GPO through the pipeline (Get-GPO x | Set-PSGPO ...).
    [string] ToString() { return $this.Source.DisplayName }

    [bool] Equals([object]$Other) { return $Other -is [PSGPOGpo] -and $Other.Id -eq $this.Id }
    [int] GetHashCode() { return $this.Id.GetHashCode() }

    # What the script properties of the GPO read and write: they run in the scope of the script that
    # asks for them, where the functions of the module are not, but where this class is.
    hidden [PSGPOGpoStatus] GetGpoStatus() { return ConvertTo-PSGPOGpoStatus -Flags $this.Source.Flags }
    hidden [void] SetGpoStatus([object]$Status) { $this.Directory.SetGpoStatus($this.Source, (ConvertFrom-PSGPOGpoStatus -Status $Status)) }
    hidden [string] GetDescription() { return $this.Detail.GetFolder($this.Source).Comment }
    hidden [void] SetDescription([string]$Comment) {
        $this.Directory.WriteGpoComment($this.Source, $Comment)
        $this.Detail.Forget($this.Source)
    }
    hidden [PSGPOWmiFilter] GetWmiFilter() {
        $Filter = $this.Directory.GetWmiFilter($this.Source)
        if (-not $Filter) { return $null }
        return [PSGPOWmiFilter]::new($Filter, $this.Directory.DomainName)
    }
    hidden [void] SetWmiFilter([object]$Filter) { Set-PSGPOGpoWmiFilter -Directory $this.Directory -Gpo $this.Source -Filter $Filter }

    [string] GenerateReport([string]$ReportType) {
        return New-PSGPOGpoReport -Directory $this.Directory -Gpo $this.Source -ReportType $ReportType
    }

    [void] GenerateReportToFile([string]$ReportType, [string]$Path) {
        Save-PSGPOGpoReport -Text $this.GenerateReport($ReportType) -ReportType $ReportType -Path $Path
    }

    # Deletes the GPO and its links in the domain, without asking, as the method of Microsoft.
    [void] Delete() { $null = Remove-PSGPOGpoObject -Directory $this.Directory -Gpo $this.Source }

    [void] Rename([string]$NewName) { $this.Directory.RenameGpo($this.Source, $NewName) }

    [PSGPOGpoBackup] Backup([string]$Path, [string]$Comment) {
        return Save-PSGPOGpmcBackup -Directory $this.Directory -Gpo $this.Source -Path $Path -Comment $Comment
    }

    # Who may read, apply or edit the GPO: Trustee, Permission, Inherited, Denied.
    [object[]] GetSecurityInfo() { return @(Get-PSGPOGpoPermission -Directory $this.Directory -Gpo $this.Source) }

    # The folder of the GPO in SYSVOL has the permissions of the GPO in the directory.
    [bool] IsAclConsistent() { return Test-PSGPOGpoAclConsistent -Directory $this.Directory -Gpo $this.Source }

    # Writes the permissions of the folder again, from those of the directory.
    [void] MakeAclConsistent() { Reset-PSGPOGpoFolderAcl -Directory $this.Directory -Gpo $this.Source }
}

# A backup of a GPO in the format of GPMC, as Backup-GPO of Microsoft gives it.
class PSGPOGpoBackup {
    [string]$DisplayName
    [guid]$GpoId
    # The ID of the backup, the name of its folder: Restore-GPO and Import-GPO take it (-BackupId)
    [guid]$Id
    [string]$BackupDirectory
    [datetime]$CreationTime
    [string]$DomainName
    [string]$Comment

    [string] ToString() { return $this.DisplayName }

    # The report kept with the backup.
    [string] GenerateReport([string]$ReportType) {
        if ($ReportType -ne 'Xml') { throw 'A backup keeps the XML report of its GPO only: ask for Xml.' }
        return Read-PSGPOGpmcBackupReport -Path $this.BackupDirectory -Id $this.Id
    }

    [void] GenerateReportToFile([string]$ReportType, [string]$Path) {
        Save-PSGPOGpoReport -Text $this.GenerateReport($ReportType) -ReportType $ReportType -Path $Path
    }

    [void] Delete() { Remove-PSGPOGpmcBackup -Path $this.BackupDirectory -Id $this.Id }
}

# A Starter GPO, as Get-GPStarterGPO of Microsoft gives it. Script properties: Owner, CreationTime
# and ModificationTime, those of its folder in SYSVOL.
class PSGPOStarterGpo {
    [string]$DisplayName
    [guid]$Id
    [int]$UserVersion
    [int]$ComputerVersion
    [string]$StarterGpoVersion
    [string]$StarterGpoType
    [string]$Author
    [string]$Description
    [string]$Product
    # The Starter GPO and the directory of HGPM it stands for
    hidden [object]$Source
    hidden [GPOToolsDirectory]$Directory
    hidden [object]$Folder

    [string] ToString() { return $this.DisplayName }

    hidden [object] GetFolder() {
        if (-not $this.Folder) { $this.Folder = Read-PSGPOStarterGpoFolder -Directory $this.Directory -Id $this.Id }
        return $this.Folder
    }
}
