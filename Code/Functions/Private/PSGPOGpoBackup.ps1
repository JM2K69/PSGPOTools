<#
    The backups of GPOs in the format of GPMC, written so that GPMC and the GroupPolicy module of
    Microsoft read them, and what Import-GPO and Restore-GPO read: these backups, and those of HGPM
    (Backup-PSGPO).

    A folder of backups holds manifest.xml, the list of its backups, and a folder {BACKUPID} for each:
      bkupInfo.xml          its entry of manifest.xml
      Backup.xml            the GPO (status, versions, extensions, permissions, WMI filter), the
                            accounts it names and where each of its files is
      gpreport.xml          the report of its settings, in XML
      DomainSysvol\GPO\     its files in SYSVOL, but for GPT.INI
#>

$script:PSGPOGpmcManifestNamespace = 'http://www.microsoft.com/GroupPolicy/GPOOperations/Manifest'
$script:PSGPOGpmcBackupNamespace = 'http://www.microsoft.com/GroupPolicy/GPOOperations'
# The settings of the software installation are in the directory (class store) for a part.
$script:PSGPOSoftwareInstallationExtension = '{C6DC5466-785A-11D2-84D0-00C04FB169F7}'

# Text in a CDATA section, as GPMC writes every value.
function ConvertTo-PSGPOGpmcText {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [AllowEmptyString()] [string]$Text)

    # Characters XML does not allow; the end of a section inside a section.
    $clean = [regex]::Replace("$Text", '[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]', '')
    '<![CDATA[' + $clean.Replace(']]>', ']]]]><![CDATA[>') + ']]>'
}

# The values of an entry of manifest.xml, in their order.
function Get-PSGPOGpmcBackupInfo {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [guid]$BackupId,
        [Parameter(Mandatory)] [datetime]$Time,
        [AllowEmptyString()] [string]$Comment
    )

    $identity = Get-PSGPOGpoDomainIdentity -Directory $Directory
    [ordered]@{
        GPOGuid = '{' + $Gpo.Id.ToString().ToUpperInvariant() + '}'
        GPODomain = $Directory.DomainName
        GPODomainGuid = "{$($identity.ObjectGuid)}"
        GPODomainController = if ($Directory -is [GPOToolsLdapDirectory]) { $Directory.Server } else { $Directory.DomainName }
        BackupTime = $Time.ToString("yyyy-MM-dd'T'HH:mm:ss", [cultureinfo]::InvariantCulture)
        ID = '{' + $BackupId.ToString().ToUpperInvariant() + '}'
        Comment = "$Comment"
        GPODisplayName = $Gpo.DisplayName
    }
}

# Adds a backup to manifest.xml, first in the list as GPMC does; the file is created when needed.
function Add-PSGPOGpmcManifestEntry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$Info
    )

    $file = Join-Path $Path 'manifest.xml'
    $ns = $script:PSGPOGpmcManifestNamespace
    $document = [System.Xml.XmlDocument]::new()
    $document.XmlResolver = $null
    if (Test-Path -LiteralPath $file -PathType Leaf) {
        try { $document.LoadXml((ConvertFrom-PSGPOFileByte -Bytes ([System.IO.File]::ReadAllBytes($file))).Text.TrimStart([char]0xFEFF)) }
        catch { throw "The list of the backups, $file, is not XML: $($_.Exception.Message)" }
    } else {
        $document.LoadXml("<Backups xmlns=""$ns"" xmlns:mfst=""$ns"" mfst:version=""1.0""></Backups>")
    }
    $entry = $document.CreateElement('BackupInst', $ns)
    foreach ($name in $Info.Keys) {
        $child = $document.CreateElement($name, $ns)
        $child.InnerXml = ConvertTo-PSGPOGpmcText -Text $Info[$name]
        [void]$entry.AppendChild($child)
    }
    [void]$document.DocumentElement.PrependChild($entry)
    Save-PSGPOGpmcManifest -Path $file -Document $document
}

# Writes manifest.xml as GPMC does (UTF-8, no byte order mark, no declaration), in one move: a list
# cut by an error would hide every backup.
function Save-PSGPOGpmcManifest {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [System.Xml.XmlDocument]$Document
    )

    $new = "$Path.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        [System.IO.File]::WriteAllText($new, $Document.DocumentElement.OuterXml, [System.Text.UTF8Encoding]::new($false))
        [System.IO.File]::Move($new, $Path, $true)
    } finally {
        if ([System.IO.File]::Exists($new)) { [System.IO.File]::Delete($new) }
    }
}

# The DACL of a GPO as Backup.xml holds it: a security descriptor without owner, group nor SACL, in
# hexadecimal.
function ConvertTo-PSGPOGpmcDescriptor {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsSecurityDescriptor]$Descriptor)

    $dacl = [GPOToolsSecurityDescriptor]::new()
    $dacl.Control = $Descriptor.Control
    $dacl.Dacl = [System.Collections.Generic.List[GPOToolsAce]]::new()
    foreach ($ace in @($Descriptor.Dacl)) {
        # A directory in memory may name an account without its SID: it has no binary form.
        if ($ace.IsKnown() -and $ace.Sid -notmatch '^S-1-\d+') { continue }
        $dacl.Dacl.Add($ace)
    }
    (@($dacl.ToBytes() | ForEach-Object { $_.ToString('x2') }) -join ' ') + ' '
}

# The accounts of a backup (SecurityGroups of Backup.xml): those the settings name, then the accounts
# of the domain in the permissions. Import-GPO maps them with a migration table.
function Get-PSGPOGpmcSecurityGroup {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [System.Collections.IDictionary]$Files,
        [Parameter(Mandatory)] [GPOToolsSecurityDescriptor]$Descriptor
    )

    $domainSid = '^S-1-5-21-'
    $references = @(Get-PSGPOMigrationReference -Files $Files | Where-Object Type -NE 'UNCPath')
    $fromDacl = @($Descriptor.Dacl | Where-Object { $_.IsKnown() -and $_.Sid -match $domainSid } | ForEach-Object { $_.Sid } | Select-Object -Unique)
    $accounts = Get-PSGPOGpoAccount -Directory $Directory -Sid @(@($references | ForEach-Object { $_.Sid } | Where-Object { $_ }) + $fromDacl)
    $element = { param([string]$Name, [string]$Value) if ($Value) { "<$Name>$(ConvertTo-PSGPOGpmcText -Text $Value)</$Name>" } else { "<$Name/>" } }
    $group = {
        param([string]$Sid, [string]$Name, [string]$Type, $Account, [switch]$FromDacl)
        $netBios = if ($Account -and $Account.DnsDomain) { $Account.Domain }
        '<Group{0}>{1}{2}{3}{4}{5}{6}</Group>' -f $(if ($FromDacl) { ' bkp:Source="FromDACL"' }), (& $element 'Sid' $Sid), (& $element 'SamAccountName' $Name),
            (& $element 'Type' $Type), (& $element 'NetBIOSDomainName' $netBios), (& $element 'DnsDomainName' $Account.DnsDomain), (& $element 'UPN' $Account.UserPrincipalName)
    }
    foreach ($reference in $references) {
        $account = if ($reference.Sid) { $accounts[$reference.Sid] }
        if ($reference.Sid -and $reference.Sid -match $domainSid) { & $group $reference.Sid $account.Name $account.GroupType $account }
        # A well-known account is the same everywhere: its name only.
        elseif ($account) { & $group '' $account.Name 'Unknown' $null }
        else { & $group '' $reference.Name 'Unknown' $null }
    }
    foreach ($sid in $fromDacl) { & $group $sid $accounts[$sid].Name $accounts[$sid].GroupType $accounts[$sid] -FromDacl }
}

# The part of Backup.xml that says where the files are: an element for each client-side extension
# GPMC knows by its files (Registry, Scripts, Security), the last one for all the others. $Paths: the
# paths in the GPO, by the path of the file in the backup (DomainSysvol\GPO is added).
function Get-PSGPOGpmcExtensionXml {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        # The folder of the GPO in SYSVOL (\\DC\sysvol\DOMAIN\Policies\{GUID})
        [Parameter(Mandatory)] [string]$SourcePath,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [string[]]$Path
    )

    $variables = @{ Machine = '%GPO_MACH_FSPATH%'; User = '%GPO_USER_FSPATH%' }
    $object = {
        param([string]$Kind, [string]$Item, [string]$Function, [switch]$NoLocation, [string]$Content, [switch]$Upper)
        $scope, $rest = $Item -split '\\', 2
        $inScope = $variables.Contains($scope)
        $variable = if ($inScope) { $variables[$scope] + $(if ($rest) { "\$rest" }) } else { "%GPO_FSPATH%\$Item" }
        # GPMC writes the folder of the scope in capitals for the files no extension claims.
        $source = "$SourcePath\" + $(if ($inScope -and $Upper) { $scope.ToUpperInvariant() + $(if ($rest) { "\$rest" }) } else { $Item })
        $text = '<{0} bkp:Path="{1}" bkp:SourceExpandedPath="{2}"' -f $Kind, [System.Security.SecurityElement]::Escape($variable), [System.Security.SecurityElement]::Escape($source)
        if ($Function) { $text += " bkp:ReEvaluateFunction=""$Function""" }
        if (-not $NoLocation) { $text += ' bkp:Location="{0}"' -f [System.Security.SecurityElement]::Escape("DomainSysvol\GPO\$Item") }
        if ($Content) { "$text>$Content</$Kind>" } else { "$text/>" }
    }
    $folders = [System.Collections.Generic.List[string]]::new()
    $known = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $Path) {
        $parts = $item -split '\\'
        for ($i = 1; $i -lt $parts.Count; $i++) {
            $folder = $parts[0..($i - 1)] -join '\'
            if ($known.Add($folder) -and -not $variables.Contains($folder)) { $folders.Add($folder) }
        }
    }
    $claimed = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $find = { param([string]$Wanted) $Path | Where-Object { $_ -ieq $Wanted } | Select-Object -First 1 }
    $extension = {
        param([string]$Id, [string]$Name, [string[]]$Content)
        "        <GroupPolicyExtension bkp:ID=""$Id"" bkp:DescName=""$Name"">"
        foreach ($line in $Content) { "            $line" }
        '        </GroupPolicyExtension>'
    }

    $registry = @(foreach ($scope in 'Machine', 'User') {
            $file = & $find "$scope\registry.pol"
            if ($file) { [void]$claimed.Add($file); & $object 'FSObjectFile' $file }
        })
    & $extension '{35378EAC-683F-11D2-A89A-00C04FBBCFA2}' 'Registry' (@($registry) + (& $object 'FSObjectFile' 'Adm\*.*' -NoLocation))

    if (& $find 'Machine\Scripts\scripts.ini') { $scripts = $true } else { $scripts = [bool](& $find 'User\Scripts\scripts.ini') }
    if ($scripts) {
        $lines = foreach ($scope in 'Machine', 'User') {
            $file = & $find "$scope\Scripts\scripts.ini"
            if ($file) { [void]$claimed.Add($file); & $object 'FSObjectFile' $file 'ScriptsValidatePaths' }
            foreach ($kind in $(if ($scope -eq 'Machine') { 'Startup', 'Shutdown' } else { 'Logon', 'Logoff' })) {
                $root = "$scope\Scripts\$kind"
                $inside = @($folders | Where-Object { $_ -ieq $root -or $_ -ilike "$([WildcardPattern]::Escape($root))\*" } | ForEach-Object { & $object 'FSObjectDir' $_ }) -join ''
                $files = @($Path | Where-Object { $_ -ilike "$([WildcardPattern]::Escape($root))\*" } | ForEach-Object { [void]$claimed.Add($_); & $object 'FSObjectFile' $_ }) -join ''
                & $object 'FSObjectDir' "$root\*" -NoLocation -Content $inside
                & $object 'FSObjectFile' "$root\*" -NoLocation -Content $files
            }
        }
        & $extension '{42B5FAAE-6536-11d2-AE5A-0000F87571E3}' 'Scripts' $lines
    }

    $security = & $find 'Machine\Microsoft\Windows NT\SecEdit\GptTmpl.inf'
    if ($security) {
        [void]$claimed.Add($security)
        & $extension '{827D319E-6EAC-11D2-A4EA-00C04F79F83A}' 'Security' (& $object 'FSObjectFile' $security 'SecurityValidateSettings')
    }

    $others = @($folders | ForEach-Object { & $object 'FSObjectDir' $_ -Upper }) +
        @($Path | Where-Object { -not $claimed.Contains($_) } | ForEach-Object { & $object 'FSObjectFile' $_ -Upper })
    $head = '    <GroupPolicyExtension bkp:ID="{F15C46CD-82A0-4C2D-A210-5D0D3182A418}" bkp:DescName="Unknown Extension"'
    if ($others.Count) { "$head>$($others -join '')</GroupPolicyExtension>" } else { "$head/>" }
}

# Backs up a GPO in the format of GPMC, in a new folder of $Path; returns the backup.
function Save-PSGPOGpmcBackup {
    [CmdletBinding()]
    [OutputType('PSGPOGpoBackup')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [string]$Path,
        [AllowEmptyString()] [string]$Comment
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { throw "The folder '$Path' does not exist." }
    $root = (Get-Item -LiteralPath $Path).FullName
    $files = $Directory.ReadGpoFolder($Gpo)
    $descriptor = $Directory.LoadGpoDescriptor($Gpo)
    foreach ($names in "$($Gpo.MachineExtensionNames)", "$($Gpo.UserExtensionNames)") {
        if ($names -match [regex]::Escape($script:PSGPOSoftwareInstallationExtension)) {
            Write-Warning "The GPO '$($Gpo.DisplayName)' installs software: its packages are in the directory too (class store), which the backup does not hold."
            break
        }
    }

    $id = [guid]::NewGuid()
    # To the second, as the backup says it.
    $now = [datetime]::UtcNow
    $now = [datetime]::new($now.Ticks - ($now.Ticks % [timespan]::TicksPerSecond), [System.DateTimeKind]::Utc)
    $info = Get-PSGPOGpmcBackupInfo -Directory $Directory -Gpo $Gpo -BackupId $id -Time $now -Comment $Comment
    $utf8 = [System.Text.UTF8Encoding]::new($false)

    # Complete, then given its name: a backup cut by an error is not one.
    $folder = Join-Path $root "{$($id.ToString().ToUpperInvariant())}"
    $null = [System.IO.Directory]::CreateDirectory($folder)
    try {
        $content = Join-Path $folder 'DomainSysvol' 'GPO'
        foreach ($scope in 'Machine', 'User') { $null = [System.IO.Directory]::CreateDirectory((Join-Path $content $scope)) }
        # The path of each file in the backup, as Backup.xml names it: a file system of Linux has a case.
        $paths = [ordered]@{}
        $folderNames = [System.Collections.Generic.Dictionary[string, string]]::new([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($path in $files.Keys) {
            if ($path -ieq 'GPT.INI') { continue }
            Assert-PSGPOGpoFilePath -Path $path
            $name = $path -replace '^(?i)machine\\', 'Machine\' -replace '^(?i)user\\', 'User\' -replace '^(Machine|User)\\(?i)registry\.pol$', '$1\registry.pol'
            $name = $name -replace '^(?i)Machine\\Microsoft\\Windows NT\\SecEdit\\GptTmpl\.inf$', 'Machine\microsoft\windows nt\SecEdit\GptTmpl.inf'
            # One spelling for a folder, the first one met.
            $parts = $name -split '\\'
            for ($i = 0; $i -lt $parts.Count - 1; $i++) {
                $parent = $parts[0..$i] -join '\'
                if ($folderNames.ContainsKey($parent)) { $parts[$i] = ($folderNames[$parent] -split '\\')[-1] } else { $folderNames[$parent] = $parent }
            }
            $paths[($parts -join '\')] = [byte[]]$files[$path]
        }
        foreach ($name in $paths.Keys) {
            $file = Join-Path $content ($name -replace '\\', [System.IO.Path]::DirectorySeparatorChar)
            $null = [System.IO.Directory]::CreateDirectory((Split-Path -Parent $file))
            [System.IO.File]::WriteAllBytes($file, $paths[$name])
        }

        $entry = -join @(foreach ($name in $info.Keys) { "<$name>$(ConvertTo-PSGPOGpmcText -Text $info[$name])</$name>" })
        [System.IO.File]::WriteAllText((Join-Path $folder 'bkupInfo.xml'), "<BackupInst xmlns=""$script:PSGPOGpmcManifestNamespace"">$entry</BackupInst>", $utf8)

        $versions = @{ User = [long]$Gpo.GetUserVersion(); Machine = [long]$Gpo.GetComputerVersion() }
        $optional = { param([string]$Name, [string]$Value) if ($Value) { "<$Name>$(ConvertTo-PSGPOGpmcText -Text $Value)</$Name>" } else { "<$Name/>" } }
        $filter = $Directory.GetWmiFilter($Gpo)
        $wmi = if ($filter) {
            (& $optional 'WMIFilter' ([PSGPOWmiFilter]::new($filter, $Directory.DomainName)).Path) + (& $optional 'WMIFilterName' $filter.Name)
        } else { '<WMIFilter/>' }
        $source = if ($Directory -is [GPOToolsLdapDirectory]) { $Directory.Server } else { $Directory.DomainName }
        $source = "\\$source\sysvol\$($Directory.DomainName)\Policies\$($info.GPOGuid)"
        $backup = [System.Text.StringBuilder]::new()
        [void]$backup.Append('<?xml version="1.0" encoding="utf-8"?>')
        [void]$backup.Append("<GroupPolicyBackupScheme bkp:version=""2.0"" bkp:type=""GroupPolicyBackupTemplate"" xmlns:bkp=""$script:PSGPOGpmcBackupNamespace"" xmlns=""$script:PSGPOGpmcBackupNamespace"">`r`n")
        [void]$backup.Append('    <GroupPolicyObject><SecurityGroups>')
        foreach ($group in @(Get-PSGPOGpmcSecurityGroup -Directory $Directory -Files $files -Descriptor $descriptor)) { [void]$backup.Append($group) }
        [void]$backup.Append('</SecurityGroups><FilePaths/><GroupPolicyCoreSettings>')
        [void]$backup.Append((& $optional 'ID' $info.GPOGuid) + (& $optional 'Domain' $Directory.DomainName))
        [void]$backup.Append("<SecurityDescriptor>$(ConvertTo-PSGPOGpmcDescriptor -Descriptor $descriptor)</SecurityDescriptor>")
        [void]$backup.Append((& $optional 'DisplayName' $Gpo.DisplayName) + (& $optional 'Options' "$($Gpo.Flags -band 3)"))
        # The version in the directory and the one in SYSVOL, in one number.
        [void]$backup.Append((& $optional 'UserVersionNumber' "$(($versions.User -shl 16) -bor $versions.User)"))
        [void]$backup.Append((& $optional 'MachineVersionNumber' "$(($versions.Machine -shl 16) -bor $versions.Machine)"))
        [void]$backup.Append((& $optional 'MachineExtensionGuids' $Gpo.MachineExtensionNames) + (& $optional 'UserExtensionGuids' $Gpo.UserExtensionNames))
        [void]$backup.Append("$wmi</GroupPolicyCoreSettings> `r`n")
        [void]$backup.Append(@(Get-PSGPOGpmcExtensionXml -SourcePath $source -Path @($paths.Keys)) -join "`r`n")
        [void]$backup.Append("</GroupPolicyObject>`r`n</GroupPolicyBackupScheme>")
        [System.IO.File]::WriteAllText((Join-Path $folder 'Backup.xml'), $backup.ToString(), $utf8)

        # The report is for whoever reads the backup: without it, the backup is restored all the same.
        try {
            $report = New-PSGPOGpoReport -Directory $Directory -Gpo $Gpo -ReportType Xml -Files $files -Descriptor $descriptor
            Save-PSGPOGpoReport -Text $report -ReportType Xml -Path (Join-Path $folder 'gpreport.xml')
        } catch {
            Write-Warning "The report of the backup of '$($Gpo.DisplayName)' is not written: $($_.Exception.GetBaseException().Message)"
        }
        Add-PSGPOGpmcManifestEntry -Path $root -Info $info
    } catch {
        Remove-Item -LiteralPath $folder -Recurse -Force -ErrorAction SilentlyContinue -WhatIf:$false -Confirm:$false
        throw
    }

    $result = [PSGPOGpoBackup]::new()
    $result.DisplayName = $Gpo.DisplayName
    $result.GpoId = $Gpo.Id
    $result.Id = $id
    $result.BackupDirectory = $root
    $result.CreationTime = $now.ToLocalTime()
    $result.DomainName = $Directory.DomainName
    $result.Comment = $Comment
    $result.PSObject.TypeNames.Insert(1, 'Microsoft.GroupPolicy.GpoBackup')
    $result
}

# The folder of a backup of GPMC in a folder of backups, whatever the case of its name; $null when
# there is none.
function Find-PSGPOGpmcBackupFolder {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [guid]$Id
    )

    foreach ($name in "{$($Id.ToString().ToUpperInvariant())}", "{$Id}") {
        $folder = Join-Path $Path $name
        if (Test-Path -LiteralPath (Join-Path $folder 'bkupInfo.xml') -PathType Leaf) { return (Get-Item -LiteralPath $folder).FullName }
    }
}

# The report kept with a backup of GPMC.
function Read-PSGPOGpmcBackupReport {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [guid]$Id
    )

    $folder = Find-PSGPOGpmcBackupFolder -Path $Path -Id $Id
    $file = if ($folder) { Join-Path $folder 'gpreport.xml' }
    if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "The backup {$Id} of '$Path' has no report." }
    (ConvertFrom-PSGPOFileByte -Bytes ([System.IO.File]::ReadAllBytes($file))).Text.TrimStart([char]0xFEFF)
}

# Deletes a backup of GPMC: its folder and its entry of manifest.xml.
function Remove-PSGPOGpmcBackup {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [guid]$Id
    )

    $folder = Find-PSGPOGpmcBackupFolder -Path $Path -Id $Id
    if (-not $folder) { throw "The backup {$Id} is not in '$Path'." }
    Remove-Item -LiteralPath $folder -Recurse -Force -ErrorAction Stop
    $file = Join-Path $Path 'manifest.xml'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return }
    $document = [System.Xml.XmlDocument]::new()
    $document.XmlResolver = $null
    $document.LoadXml((ConvertFrom-PSGPOFileByte -Bytes ([System.IO.File]::ReadAllBytes($file))).Text.TrimStart([char]0xFEFF))
    foreach ($entry in @($document.DocumentElement.SelectNodes("*[local-name()='BackupInst']"))) {
        if ("$(Get-PSGPOXmlChildText $entry 'ID')".Trim('{', '}') -eq "$Id") { [void]$document.DocumentElement.RemoveChild($entry) }
    }
    Save-PSGPOGpmcManifest -Path $file -Document $document
}

# The backups of a folder, of GPMC and of HGPM, the newest first, in the form Import-PSGPO reads them
# (Get-PSGPOImportSource, which gives the newest one of HGPM for each GPO only). -BackupId: the ID of a
# backup of GPMC, or the name of the folder of one of HGPM; -GpoId and -Name: those of a GPO, its exact
# name.
function Get-PSGPOGpoBackupSource {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [string]$BackupId,
        [Nullable[guid]]$GpoId,
        [string]$Name
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { throw "The folder '$Path' does not exist." }
    $id = [guid]::Empty
    $isGuid = $BackupId -and [guid]::TryParse($BackupId.Trim(), [ref]$id)
    if ($isGuid) {
        # Its folder alone: the others may be hundreds.
        $folder = Find-PSGPOGpmcBackupFolder -Path $Path -Id $id
        if ($folder) { return @(Get-PSGPOGpmcBackupEntry -Path $folder) }
    }
    $own = @(Get-PSGPOBackupEntry -Path $Path | ForEach-Object {
            [pscustomobject]@{
                PSTypeName = 'PSGPOTools.ImportSource'
                Kind = 'PSGPOTools'; DisplayName = $_.DisplayName; Id = $_.Id; Domain = $_.Domain; BackedUp = $_.BackedUp; Comment = $_.Comment
                BackupId = Split-Path $_.Path -Leaf
                Path = $_.Path; SecurityGroups = @(); MachineExtensionNames = $_.MachineExtensionNames; UserExtensionNames = $_.UserExtensionNames; Backup = $_
            }
        })
    $all = @(@(Get-PSGPOGpmcBackupEntry -Path $Path) + $own | Sort-Object { if ($_.BackedUp) { ([datetime]$_.BackedUp).ToUniversalTime() } else { [datetime]::MinValue } } -Descending)
    if ($BackupId) { $all = @($all | Where-Object { if ($isGuid) { "$($_.BackupId)" -eq "$id" } else { "$($_.BackupId)" -eq $BackupId } }) }
    if ($GpoId) { $all = @($all | Where-Object { $_.Id -eq $GpoId }) }
    if ($Name) { $all = @($all | Where-Object { [string]::Equals($_.DisplayName, $Name, [System.StringComparison]::OrdinalIgnoreCase) }) }
    $all
}

# What a backup says of the GPO beyond its files: Flags, WmiFilterId, WmiFilterName (Id $null: none),
# HasWmiFilter, Descriptor (its DACL) or Permissions (the rows of a backup of HGPM), Machine and User
# (its extensions), Files.
function Read-PSGPOGpoBackupState {
    [CmdletBinding()]
    param([Parameter(Mandatory)] $Source)

    $state = [pscustomobject]@{
        Files = Read-PSGPOImportFile -Source $Source
        Flags = 0; HasWmiFilter = $true; WmiFilterId = $null; WmiFilterName = $null; Descriptor = $null; Permissions = $null
        Machine = "$($Source.MachineExtensionNames)"; User = "$($Source.UserExtensionNames)"
    }
    if ($Source.Kind -eq 'GPMC') {
        $document = [System.Xml.XmlDocument]::new()
        $document.XmlResolver = $null
        $document.LoadXml([System.IO.File]::ReadAllText((Join-Path $Source.Path 'Backup.xml')))
        $core = $document.SelectSingleNode("//*[local-name()='GroupPolicyCoreSettings']")
        $flags = 0
        if ([int]::TryParse("$(Get-PSGPOXmlChildText $core 'Options')", [ref]$flags)) { $state.Flags = $flags -band 3 }
        if ("$(Get-PSGPOXmlChildText $core 'WMIFilter')" -match 'ID="\{?([0-9a-fA-F-]{36})\}?"') { $state.WmiFilterId = [guid]$Matches[1] }
        $state.WmiFilterName = Get-PSGPOXmlChildText $core 'WMIFilterName'
        $hex = "$(Get-PSGPOXmlChildText $core 'SecurityDescriptor')" -replace '\s'
        if ($hex -match '^([0-9a-fA-F]{2})+$') { $state.Descriptor = [GPOToolsSecurityDescriptor]::Parse([System.Convert]::FromHexString($hex)) }
    } else {
        $backup = $Source.Backup
        $state.Flags = [int]$backup.Flags -band 3
        $state.HasWmiFilter = [bool]$backup.HasWmiFilter
        if ($backup.WmiFilter) { $state.WmiFilterId = [guid]$backup.WmiFilter.Id; $state.WmiFilterName = $backup.WmiFilter.Name }
        # Its rows have the level only: the security filtering, kept beside them, says which editors apply.
        $filtering = $backup.SecurityFiltering
        if ($backup.HasPermissions -and $null -ne $backup.Permissions) {
            $state.Permissions = @(foreach ($row in @($backup.Permissions)) {
                    [pscustomobject]@{
                        Sid = $row.Sid; Name = $row.Name; Permission = $row.Permission; Inherited = [bool]$row.Inherited; Denied = [bool]$row.Denied
                        Applies = $(if ($null -ne $filtering) { $row.Name -in @($filtering) -or $row.Sid -in @($filtering) })
                    }
                })
        }
        $names = Get-PSGPOBackupExtensionName -Backup $backup -Files $state.Files
        $state.Machine = $names.Machine
        $state.User = $names.User
    }
    if (-not $state.Machine) { $state.Machine = Get-PSGPOFileExtensionName -Files $state.Files -Scope Machine }
    if (-not $state.User) { $state.User = Get-PSGPOFileExtensionName -Files $state.Files -Scope User }
    $state
}

# Restores a GPO of the domain from a backup, as Restore-GPO of Microsoft: its name, its settings, its
# status, its WMI filter and its permissions. Not its links, which a backup does not hold. Returns
# what could not be restored, in words.
function Restore-PSGPOGpoBackup {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] $Source
    )

    # Read, and checked, before anything is changed.
    $state = Read-PSGPOGpoBackupState -Source $Source
    $name = "$($Source.DisplayName)".Trim()
    $other = if ($name) { $Directory.FindGpo($name) }
    if ($other -and $other.Id -ne $Gpo.Id) { throw "Another GPO is named '$name' in $($Directory.DomainName), {$($other.Id)}: rename one of them first." }

    $Directory.RestoreGpo($Gpo, $state.Files, $state.Flags, $state.Machine, $state.User)
    if ($name -and $name -cne $Gpo.DisplayName) {
        try { $Directory.RenameGpo($Gpo, $name) } catch { "its name '$name' ($($_.Exception.GetBaseException().Message))" }
    }
    if ($state.HasWmiFilter -and "$($state.WmiFilterId)" -ne "$($Gpo.WmiFilterId)") {
        $filter = $null
        if ($state.WmiFilterId) {
            $filter = $Directory.FindWmiFilter("$($state.WmiFilterId)")
            if (-not $filter -and $state.WmiFilterName) { $filter = $Directory.FindWmiFilter($state.WmiFilterName) }
        }
        if ($state.WmiFilterId -and -not $filter) {
            "its WMI filter '$(if ($state.WmiFilterName) { $state.WmiFilterName } else { $state.WmiFilterId })', which is not in the domain anymore"
        } else {
            try { $Directory.SetWmiFilter($Gpo, $filter) } catch { "its WMI filter ($($_.Exception.GetBaseException().Message))" }
        }
    }
    try {
        Restore-PSGPOGpoPermission -Directory $Directory -Gpo $Gpo -Descriptor $state.Descriptor -Permission $state.Permissions
    } catch {
        "its permissions ($($_.Exception.GetBaseException().Message))"
    }
}

# Gives a GPO the permissions of a backup: the DACL itself ($Descriptor, a backup of GPMC), or a level
# for each account ($Permission, one of HGPM, or the source of a copy) with whether it is in the
# security filtering (Applies, $null when it is not known). Nothing is written when they are those of
# the GPO.
function Restore-PSGPOGpoPermission {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [AllowNull()] [GPOToolsSecurityDescriptor]$Descriptor,
        [AllowNull()] [object[]]$Permission
    )

    if (-not $Descriptor -and $null -eq $Permission) { return }
    $current = $Directory.LoadGpoDescriptor($Gpo)
    $editors = 'GpoEdit', 'GpoEditDeleteModifySecurity'
    if ($Descriptor) {
        # Entry by entry: a level does not say the security filtering of an editor, the right on one
        # property, nor a second denial.
        $text = { param($Of) @($Of.Dacl | Where-Object { -not ($_.Flags -band [GPOToolsAce]::Inherited) } | ForEach-Object { if ($_.IsKnown()) { $_.ToSddl() } else { [Convert]::ToHexString($_.Raw) } } | Sort-Object) -join "`n" }
        if ((& $text $current) -ceq (& $text $Descriptor)) { return }
    } else {
        $before = @(Get-PSGPOPermissionFromDescriptor -Descriptor $current | Where-Object { -not $_.Inherited })
        $rows = @($Permission | Where-Object { -not $_.Inherited })
        $text = { param($Of) @($Of | ForEach-Object { "$($_.Sid)|$($_.Permission)|$([bool]$_.Denied)" } | Sort-Object) -join "`n" }
        # The editors whose security filtering is not the one wanted. A level given to an account takes
        # its denials away and lets it apply the GPO as before, even where a denial prevented it.
        $filtered = @($rows | Where-Object { $null -ne $_.Applies -and -not $_.Denied -and $_.Permission -in $editors } | Where-Object {
                $row = $_
                $row.Applies -ne (@($before | Where-Object { $_.Sid -eq $row.Sid -and $_.Applies }).Count -gt 0)
            })
        if (-not $filtered.Count -and (& $text $before) -eq (& $text $rows)) { return }
    }
    # The approval gives a GPO its permissions: a backup does not go round it.
    if ($Directory.Workflow -and $Directory.Workflow.Enabled) { return 'its permissions, which the approval workflow gives' }
    $Directory.AssertCanChangePermissions($Gpo)

    if (-not $Descriptor) {
        $levels = 'GpoRead', 'GpoApply', 'GpoEdit', 'GpoEditDeleteModifySecurity'
        $kept = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($row in $rows) {
            [void]$kept.Add($row.Sid)
            if (@($before | Where-Object { $_.Sid -eq $row.Sid -and $_.Permission -eq $row.Permission -and [bool]$_.Denied -eq [bool]$row.Denied }).Count) { continue }
            if ($row.Denied -or $row.Permission -notin $levels) { "the permission of $($row.Name) ($($row.Permission)$(if ($row.Denied) { ', denied' }))"; continue }
            $Directory.SetGpoPermission($Gpo, $row.Sid, $row.Permission)
        }
        # An editor is in the security filtering, or not, whatever its level.
        foreach ($row in $filtered) { $Directory.SetGpoSecurityFiltering($Gpo, $row.Sid, [bool]$row.Applies) }
        foreach ($row in @($before | Where-Object { -not $kept.Contains($_.Sid) })) {
            if (-not $row.Denied -and $row.Permission -in $levels) { $Directory.SetGpoPermission($Gpo, $row.Sid, 'None'); continue }
            $name = $Directory.ResolveAccountNames([string[]]@($row.Sid))[$row.Sid]
            "the removal of the permission of $name ($($row.Permission)$(if ($row.Denied) { ', denied' })), given since"
        }
        return
    }

    # The DACL of the backup, the owner of the GPO.
    $explicit = Get-PSGPOExplicitDescriptor -Descriptor $Descriptor
    if ($Directory -isnot [GPOToolsLdapDirectory]) {
        $explicit.Owner = $current.Owner
        $explicit.Group = $current.Group
        $Directory.GpoDescriptors["$($Gpo.Id)"] = $explicit
        $Directory.UpdateSecurityFiltering($Gpo, $explicit)
        return
    }
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        Set-PSGPODomainDacl -Connection $connection -DistinguishedName $Gpo.DistinguishedName -Descriptor $explicit -Name "the GPO '$($Gpo.DisplayName)'"
        $written = Get-PSGPODomainSecurityDescriptor -Connection $connection -DistinguishedName $Gpo.DistinguishedName
    } finally {
        $connection.Dispose()
    }
    $Directory.UpdateSecurityFiltering($Gpo, $written)
    Write-PSGPOAuditEntry -Directory $Directory -Action 'SetGpoPermission' -Target $Gpo.DistinguishedName -Gpo $Gpo -Details ([ordered]@{ Value = 'Restored from a backup'; Descriptor = $explicit.ToSddl() })
    Set-PSGPOGpoFolderAcl -Directory $Directory -Gpo $Gpo -Descriptor $written
}
