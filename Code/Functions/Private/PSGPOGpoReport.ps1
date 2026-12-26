<#
    The reports of a GPO as Get-GPOReport of Microsoft gives them. The XML one follows the schema of
    GPMC (http://www.microsoft.com/GroupPolicy/Settings), which scripts read: the GPO, its permissions,
    its links, and the settings of the extensions HGPM knows, under the names GPMC gives them. The HTML
    one is the report of HGPM (Get-PSGPOReport).
#>

# The name of each type of preferences in the report of GPMC: the type and the namespace of its
# extension, its name, the element that holds its items.
$script:PSGPOGpoReportPreference = @{
    Applications = 'ApplicationsSettings', 'Applications', 'Applications', 'Applications'
    Drives = 'DriveMapSettings', 'DriveMaps', 'Drive Maps', 'DriveMapSettings'
    EnvironmentVariables = 'EnvironmentVariablesSettings', 'EnvironmentVariables', 'Environment Variables', 'EnvironmentVariables'
    Files = 'FilesSettings', 'Files', 'Files', 'FilesSettings'
    Folders = 'FoldersSettings', 'Folders', 'Folders', 'Folders'
    IniFiles = 'IniFilesSettings', 'IniFiles', 'Ini Files', 'IniFiles'
    Registry = 'RegistrySettings', 'Windows/Registry', 'Windows Registry', 'RegistrySettings'
    NetworkShares = 'NetworkSharesSettings', 'NetworkShares', 'Network Shares', 'NetworkShares'
    Shortcuts = 'ShortcutSettings', 'Shortcuts', 'Shortcuts', 'ShortcutSettings'
    DataSources = 'DataSourcesSettings', 'DataSources', 'Data Sources', 'DataSources'
    Devices = 'DevicesSettings', 'Devices', 'Devices', 'Devices'
    FolderOptions = 'FolderOptionsSettings', 'FolderOptions', 'Folder Options', 'FolderOptions'
    InternetSettings = 'InternetOptionsSettings', 'InternetOptions', 'Internet Options', 'InternetSettings'
    Groups = 'LugsSettings', 'Lugs', 'Local Users and Groups', 'LocalUsersAndGroups'
    NetworkOptions = 'NetworkOptionsSettings', 'NetworkOptions', 'Network Options', 'NetworkOptions'
    PowerOptions = 'PowerOptionsSettings', 'PowerOptions', 'Power Options', 'PowerOptions'
    Printers = 'PrintersSettings', 'Printers', 'Printers', 'Printers'
    RegionalOptions = 'RegionalOptionsSettings', 'RegionalOptions', 'Regional Options', 'RegionalOptions'
    ScheduledTasks = 'ScheduledTasksSettings', 'ScheduledTasks', 'Scheduled Tasks', 'ScheduledTasks'
    Services = 'ServiceSettings', 'Services', 'Services', 'NTServices'
    StartMenu = 'StartMenuSettings', 'StartMenu', 'Start Menu', 'StartMenuTaskbar'
}

# What the report calls the levels of permission.
$script:PSGPOGpoReportAccess = @{
    GpoRead = 'Read'; GpoApply = 'Apply Group Policy'; GpoEdit = 'Edit'; GpoEditDeleteModifySecurity = 'Edit, delete, modify security'; GpoCustom = 'Custom'
}

# The keys of [System Access] and [Kerberos Policy] the report shows as an account policy, by type; the
# other ones of [System Access] are security options.
$script:PSGPOGpoReportAccountPolicy = @{
    MinimumPasswordAge = 'Password'; MaximumPasswordAge = 'Password'; MinimumPasswordLength = 'Password'; PasswordComplexity = 'Password'; PasswordHistorySize = 'Password'; ClearTextPassword = 'Password'
    LockoutBadCount = 'Account Lockout'; ResetLockoutCount = 'Account Lockout'; LockoutDuration = 'Account Lockout'; AllowAdministratorLockout = 'Account Lockout'
    MaxTicketAge = 'Kerberos'; MaxRenewAge = 'Kerberos'; MaxServiceAge = 'Kerberos'; MaxClockSkew = 'Kerberos'; TicketValidateClient = 'Kerberos'
}

# Whether the ADMX files were looked for already in this session (Initialize-PSGPOGpoReportAdmx).
$script:PSGPOGpoReportAdmxTried = $false

# The report of a GPO as text: Xml or Html. $Files and $Descriptor: what was read of it already.
function New-PSGPOGpoReport {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [GPOToolsGpo[]]$Gpo,
        [Parameter(Mandatory)] [string]$ReportType,
        [System.Collections.IDictionary]$Files,
        [GPOToolsSecurityDescriptor]$Descriptor,
        # Several GPOs in one report, under one root
        [switch]$All
    )

    if ($ReportType -notin 'Xml', 'Html') { throw "Unknown type of report '$ReportType': Xml or Html." }
    Initialize-PSGPOGpoReportAdmx -Directory $Directory
    if ($ReportType -eq 'Html') {
        $reports = @(foreach ($item in $Gpo) {
                try { Get-PSGPOReportData -Directory $Directory -Gpo $item }
                catch { if (-not $All) { throw }; Write-Warning "The report leaves out the GPO '$($item.DisplayName)': $($_.Exception.GetBaseException().Message)" }
            })
        return ConvertTo-PSGPOReportHtml -Report $reports
    }
    $writer = [PSGPOGpoReportWriter]::new()
    if ($All) { $writer.StartRoot('report') }
    $detail = [PSGPOGpoDetail]::new($Directory, $Gpo)
    foreach ($item in $Gpo) {
        # Read before it is written: a GPO that cannot be read does not leave the report cut.
        try {
            $itemFiles = if ($Files) { $Files } else { $Directory.ReadGpoFolder($item) }
            $itemDescriptor = if ($Descriptor) { $Descriptor } else { $Directory.LoadGpoDescriptor($item) }
            $container = $detail.GetContainer($item)
        } catch {
            if (-not $All) { throw }
            Write-Warning "The report leaves out the GPO '$($item.DisplayName)': $($_.Exception.GetBaseException().Message)"
            continue
        }
        if ($All) { $writer.OpenElement('GPO') } else { $writer.StartRoot('GPO') }
        Write-PSGPOGpoReportGpo -Writer $writer -Directory $Directory -Gpo $item -Files $itemFiles -Descriptor $itemDescriptor -Created $container.Created
        $writer.CloseElement()
    }
    if ($All) { $writer.CloseElement() }
    $writer.ToString()
}

# Writes a report in a file: the XML in UTF-16 as its declaration says, the HTML as HGPM does.
function Save-PSGPOGpoReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Text,
        [Parameter(Mandatory)] [string]$ReportType,
        [Parameter(Mandatory)] [string]$Path
    )

    if ($ReportType -eq 'Html') { $null = Write-PSGPOReportHtmlFile -Html $Text -Path $Path; return }
    [System.IO.File]::WriteAllText($Path, $Text, [System.Text.Encoding]::Unicode)
}

# The names of the Administrative Templates come from the ADMX files: loaded once in the session, those
# the console loads by itself, when none are. Without them the report shows the registry values.
function Initialize-PSGPOGpoReportAdmx {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    if ([GPOToolsUtility]::Policies.Count -or $script:PSGPOGpoReportAdmxTried -or $Directory -isnot [GPOToolsLdapDirectory]) { return }
    $script:PSGPOGpoReportAdmxTried = $true
    try {
        $source = Get-PSGPOAdmxStartSource -DomainName $Directory.DomainName -Server $Directory.Server
        if (-not $source.Path) { Write-Verbose 'No ADMX files found: the report shows the Administrative Templates as registry values.'; return }
        $culture = if ($source.UICulture) { @{ UICulture = $source.UICulture } } else { @{} }
        Initialize-PSGPOAdmx -Path $source.Path @culture -WarningAction SilentlyContinue -Verbose:$false
    } catch {
        Write-Verbose "The ADMX files are not loaded, the report shows the Administrative Templates as registry values: $($_.Exception.GetBaseException().Message)"
    }
}

# The name of a scope as the report writes it: contoso.com/Paris/Workstations.
function ConvertTo-PSGPOGpoSomPath {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$DistinguishedName)

    $names = [System.Collections.Generic.List[string]]::new()
    $domain = [System.Collections.Generic.List[string]]::new()
    foreach ($part in [regex]::Split($DistinguishedName, '(?<!\\),')) {
        $type, $value = $part.Trim() -split '=', 2
        $value = [regex]::Replace("$value", '\\([0-9a-fA-F]{2}|.)', { param($Match) if ($Match.Groups[1].Length -eq 2) { [string][char][System.Convert]::ToInt32($Match.Groups[1].Value, 16) } else { $Match.Groups[1].Value } })
        if ($type -eq 'DC') { $domain.Add($value) } else { $names.Insert(0, $value.Replace('/', '\/')) }
    }
    (@($domain -join '.') + $names) -join '/'
}

# The content of the GPO element.
function Write-PSGPOGpoReportGpo {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [PSGPOGpoReportWriter]$Writer,
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [System.Collections.IDictionary]$Files,
        [Parameter(Mandatory)] [GPOToolsSecurityDescriptor]$Descriptor,
        [Nullable[datetime]]$Created
    )

    $date = { param($Value) if ($Value) { ([datetime]$Value).ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss", [cultureinfo]::InvariantCulture) } }
    $Writer.OpenElement('Identifier')
    $Writer.Enter([PSGPOGpoReportWriter]::Types)
    $Writer.Value('Identifier', '{' + $Gpo.Id.ToString().ToUpperInvariant() + '}')
    $Writer.Value('Domain', $Directory.DomainName)
    $Writer.Leave()
    $Writer.CloseElement()
    $Writer.Value('Name', $Gpo.DisplayName)
    $comment = ConvertFrom-PSGPOCommentByte -Bytes ([byte[]]$Files['GPO.cmt'])
    if ($comment) { $Writer.Value('Comment', $comment) }
    $Writer.Value('IncludeComments', $true)
    foreach ($pair in @('CreatedTime', $Created), @('ModifiedTime', $Gpo.Modified)) { if ($pair[1]) { $Writer.Value($pair[0], (& $date $pair[1])) } }
    $Writer.Value('ReadTime', [datetime]::UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss.fffffff'Z'", [cultureinfo]::InvariantCulture))
    Write-PSGPOGpoReportSecurity -Writer $Writer -Directory $Directory -Descriptor $Descriptor
    $Writer.Value('FilterDataAvailable', $true)
    $filter = $Directory.GetWmiFilter($Gpo)
    if ($filter) {
        $Writer.Value('FilterName', $filter.Name)
        if ($filter.Description) { $Writer.Value('FilterDescription', $filter.Description) }
    }

    # In memory there is no GPT.INI: the version of the GPO.
    $sysvol = if ($Files['GPT.INI']) { Get-PSGPOGptIniVersion -Bytes ([byte[]]$Files['GPT.INI']) }
    if ($null -eq $sysvol) { $sysvol = $Gpo.Version }
    foreach ($scope in 'Computer', 'User') {
        $isUser = $scope -eq 'User'
        $Writer.OpenElement($scope)
        $Writer.Value('VersionDirectory', $(if ($isUser) { $Gpo.GetUserVersion() } else { $Gpo.GetComputerVersion() }))
        $Writer.Value('VersionSysvol', $(if ($isUser) { ([long]$sysvol -shr 16) -band 0xFFFF } else { [long]$sysvol -band 0xFFFF }))
        $Writer.Value('Enabled', -not ($Gpo.Flags -band $(if ($isUser) { 1 } else { 2 })))
        Write-PSGPOGpoReportSetting -Writer $Writer -Directory $Directory -Gpo $Gpo -Files $Files -Scope $(if ($isUser) { 'User' } else { 'Machine' })
        $Writer.CloseElement()
    }

    $links = foreach ($pair in @($Directory.GetLinksOf($Gpo))) { [pscustomobject]@{ Pair = $pair; Path = ConvertTo-PSGPOGpoSomPath -DistinguishedName $pair.Som.DistinguishedName } }
    foreach ($link in @($links | Sort-Object Path)) {
        $Writer.OpenElement('LinksTo')
        # The domain is named by its first label.
        $Writer.Value('SOMName', $(if ($link.Pair.Som.DistinguishedName -eq $Directory.Domain.DistinguishedName) { ($Directory.DomainName -split '\.')[0] } else { $link.Pair.Som.Name }))
        $Writer.Value('SOMPath', $link.Path)
        $Writer.Value('Enabled', [bool]$link.Pair.Link.Enabled)
        $Writer.Value('NoOverride', [bool]$link.Pair.Link.Enforced)
        $Writer.CloseElement()
    }
}

# The owner and the permissions of a GPO.
function Write-PSGPOGpoReportSecurity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [PSGPOGpoReportWriter]$Writer,
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsSecurityDescriptor]$Descriptor
    )

    $rows = @(Get-PSGPOPermissionFromDescriptor -Descriptor $Descriptor)
    $accounts = Get-PSGPOGpoAccount -Directory $Directory -Sid @(@($rows | ForEach-Object { $_.Sid }) + $Descriptor.Owner + $Descriptor.Group | Where-Object { $_ })
    $Writer.OpenElement('SecurityDescriptor')
    $Writer.Enter([PSGPOGpoReportWriter]::Security)
    $Writer.Value('SDDL', $Descriptor.ToSddl())
    foreach ($pair in @('Owner', $Descriptor.Owner), @('Group', $Descriptor.Group)) { if ($pair[1]) { $Writer.Account($pair[0], $pair[1], $accounts[$pair[1]].QualifiedName) } }
    $Writer.Value('PermissionsPresent', $true)
    $Writer.OpenElement('Permissions')
    $Writer.Value('InheritsFromParent', -not ($Descriptor.Control -band [GPOToolsSecurityDescriptor]::DaclProtected))
    foreach ($row in $rows) {
        $access = @(if ($row.Denied) {
                # Denied to an account: the application of the GPO as a rule.
                $deny = @($Descriptor.Dacl | Where-Object { $_.IsKnown() -and $_.IsDeny() -and $_.Sid -eq $row.Sid -and $_.ObjectType -eq [GPOToolsSecurityDescriptor]::ApplyGroupPolicy })
                if ($deny.Count) { 'Apply Group Policy' } else { 'Custom' }
            } else {
                $script:PSGPOGpoReportAccess[$row.Permission]
                # An editor the GPO applies to: both, or the security filtering would not show it.
                if ($row.Applies -and $row.Permission -ne 'GpoApply') { 'Apply Group Policy' }
            })
        foreach ($name in $access) {
            $Writer.OpenElement('TrusteePermissions')
            $Writer.Account('Trustee', $row.Sid, $accounts[$row.Sid].QualifiedName)
            $Writer.OpenElement('Type')
            $Writer.SetType('PermissionType')
            $Writer.Value('PermissionType', $(if ($row.Denied) { 'Deny' } else { 'Allow' }))
            $Writer.CloseElement()
            $Writer.Value('Inherited', [bool]$row.Inherited)
            $Writer.OpenElement('Applicability')
            foreach ($pair in @('ToSelf', $true), @('ToDescendantObjects', $false), @('ToDescendantContainers', $true), @('ToDirectDescendantsOnly', $false)) { $Writer.Value($pair[0], $pair[1]) }
            $Writer.CloseElement()
            $Writer.OpenElement('Standard')
            $Writer.Value('GPOGroupedAccessEnum', $name)
            $Writer.CloseElement()
            $Writer.Value('AccessMask', 0)
            $Writer.CloseElement()
        }
    }
    $Writer.CloseElement()
    $Writer.Value('AuditingPresent', $false)
    $Writer.Leave()
    $Writer.CloseElement()
}

# The settings of a configuration of a GPO, an ExtensionData for each extension. A file that cannot be
# read is left out with a warning: the rest of the report is right.
function Write-PSGPOGpoReportSetting {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [PSGPOGpoReportWriter]$Writer,
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [System.Collections.IDictionary]$Files,
        [Parameter(Mandatory)] [ValidateSet('Machine', 'User')] [string]$Scope
    )

    $read = {
        param([string]$Path, [scriptblock]$Parse)
        if (-not $Files.Contains($Path)) { return }
        try { , (& $Parse ([byte[]]$Files[$Path])) }
        catch { Write-Warning "The report of '$($Gpo.DisplayName)' does not hold ${Path}: $($_.Exception.GetBaseException().Message)" }
    }
    if ($Scope -eq 'Machine') {
        $template = & $read ([GPOToolsDirectory]::SecurityTemplatePath) { param($Bytes) [GPOToolsSecurityTemplate]::Parse($Bytes) }
        # A template with nothing but its header is not a setting: GPMC does not report it.
        if ($template -and @($template.GetSectionNames() | Where-Object { $_ -notin 'Unicode', 'Version' -and @($template.GetEntries($_)).Count }).Count) { Write-PSGPOGpoReportSecurityTemplate -Writer $Writer -Directory $Directory -Template $template }
        $audit = & $read ([GPOToolsDirectory]::AuditPolicyPath) { param($Bytes) [GPOToolsAuditPolicyFile]::Parse($Bytes) }
        $lines = @(if ($audit) { $audit.Lines | Where-Object { $_ -isnot [string] } })
        if ($lines.Count) {
            $Writer.StartExtension('AuditSettings', 'Auditing')
            foreach ($line in $lines) {
                $Writer.OpenElement('AuditSetting')
                $Writer.Value('PolicyTarget', 'System')
                $Writer.Value('SubcategoryName', $(if ($line.Name -like 'Audit *') { $line.Name } else { "Audit $($line.Name)" }))
                $Writer.Value('SubcategoryGuid', $line.Guid)
                $Writer.Value('SettingValue', $line.Value)
                $Writer.CloseElement()
            }
            $Writer.EndExtension('Advanced Audit Configuration')
        }
    }

    $scripts = @(Get-PSGPOScript -Files $Files -Scope $Scope)
    if ($scripts.Count) {
        $order = [GPOToolsScriptsFile]::Parse([byte[]]$Files[(Get-PSGPOScriptFilePath -Scope $Scope -PowerShell)])
        $Writer.StartExtension('Scripts', 'Scripts')
        foreach ($item in $scripts) {
            $Writer.OpenElement('Script')
            $Writer.Value('Command', $item.CmdLine)
            if ($item.Parameters) { $Writer.Value('Parameters', $item.Parameters) }
            $Writer.Value('Type', $item.Kind)
            $Writer.Value('Order', $item.Order - 1)
            $Writer.Value('RunOrder', $(switch (Get-PSGPOScriptOrder -PowerShellFile $order -Kind $item.Kind) { 'First' { 'RunPSFirst' } 'Last' { 'RunPSSecond' } default { 'PSNotConfigured' } }))
            $Writer.CloseElement()
        }
        $Writer.EndExtension('Scripts')
    }

    $pol = & $read "$Scope\Registry.pol" { param($Bytes) [GPOToolsRegistryPol]::Parse($Bytes) }
    if ($pol -and $pol.Entries.Count) { Write-PSGPOGpoReportRegistry -Writer $Writer -Pol $pol -Scope $Scope }

    foreach ($extension in @(Get-PSGPOPreferenceExtension -Scope $Scope)) {
        $file = & $read (Get-PSGPOPreferencePath -Extension $extension -Scope $Scope) { param($Bytes) [GPOToolsPreferenceFile]::Parse($Bytes) }
        $names = $script:PSGPOGpoReportPreference[$extension.Id]
        if (-not $file -or -not $names) { continue }
        $root = $file.GetRoot()
        if (-not $root -or -not $root.HasChildNodes) { continue }
        $Writer.StartExtension($names[0], $names[1])
        $Writer.OpenElement($names[3])
        foreach ($attribute in $root.Attributes) { if (-not $attribute.NamespaceURI) { $Writer.Attribute($attribute.LocalName, $attribute.Value) } }
        Write-PSGPOGpoReportPreferenceItem -Writer $Writer -Node $root
        $Writer.CloseElement()
        $Writer.EndExtension($names[2])
    }
}

# The items below an element of a preference file, as they are, each one with its order, and its
# item-level targeting (Filters) even when it has none.
function Write-PSGPOGpoReportPreferenceItem {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [PSGPOGpoReportWriter]$Writer,
        [Parameter(Mandatory)] [System.Xml.XmlElement]$Node
    )

    $order = 0
    foreach ($child in $Node.ChildNodes) {
        if ($child -isnot [System.Xml.XmlElement]) {
            if ($child -is [System.Xml.XmlText] -or $child -is [System.Xml.XmlCDataSection]) { $Writer.Writer.WriteString([PSGPOGpoReportWriter]::Clean($child.Value)) }
            continue
        }
        $Writer.OpenElement($child.LocalName)
        foreach ($attribute in $child.Attributes) { if (-not $attribute.NamespaceURI) { $Writer.Attribute($attribute.LocalName, $attribute.Value) } }
        $isItem = $child.HasAttribute('clsid')
        if ($isItem) { $order++; $Writer.Value('GPOSettingOrder', $order) }
        Write-PSGPOGpoReportPreferenceItem -Writer $Writer -Node $child
        if ($isItem -and -not $child.SelectSingleNode("*[local-name()='Filters']")) { $Writer.Value('Filters', $null) }
        $Writer.CloseElement()
    }
}

# The security settings (GptTmpl.inf).
function Write-PSGPOGpoReportSecurityTemplate {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [PSGPOGpoReportWriter]$Writer,
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsSecurityTemplate]$Template
    )

    $catalog = @{}
    foreach ($setting in @(Get-PSGPOSecuritySetting)) { $catalog["$($setting.Section)|$($setting.Key)"] = $setting }
    # Accounts of the user rights and of the restricted groups: *SID, or a name.
    $accountsOf = { param([string]$Text) @("$Text" -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
    $sids = foreach ($section in 'Privilege Rights', 'Group Membership') {
        foreach ($entry in $Template.GetEntries($section)) { & $accountsOf $entry.Value; "$($entry.Key)" -replace '__Mem(bers|berof)$' }
    }
    $accounts = Get-PSGPOGpoAccount -Directory $Directory -Sid @($sids | Where-Object { $_ -match '^\*?S-1-' } | ForEach-Object { $_.TrimStart('*') })
    $member = {
        param([string]$Element, [string]$Text)
        $sid = if ($Text -match '^\*?(S-1-[\d-]+)$') { $Matches[1] }
        $Writer.Account($Element, $sid, $(if ($sid) { $accounts[$sid].QualifiedName } else { $Text }))
    }
    $number = { param([string]$Text) $value = 0L; if ([long]::TryParse($Text.Trim('"'), [ref]$value)) { $value } }

    $Writer.StartExtension('SecuritySettings', 'Security')
    foreach ($section in 'System Access', 'Kerberos Policy') {
        foreach ($entry in $Template.GetEntries($section)) {
            $value = & $number "$($entry.Value)"
            $type = $script:PSGPOGpoReportAccountPolicy[$entry.Key]
            if (-not $type) { continue }
            $Writer.OpenElement('Account')
            $Writer.Value('Name', $entry.Key)
            if ($entry.Key -in 'PasswordComplexity', 'ClearTextPassword', 'TicketValidateClient', 'AllowAdministratorLockout') { $Writer.Value('SettingBoolean', [bool]$value) }
            else { $Writer.Value('SettingNumber', $(if ($null -ne $value) { $value } else { $entry.Value })) }
            $Writer.Value('Type', $type)
            $Writer.CloseElement()
        }
    }
    foreach ($entry in $Template.GetEntries('Event Audit')) {
        $value = & $number "$($entry.Value)"
        $Writer.OpenElement('Audit')
        $Writer.Value('Name', $entry.Key)
        $Writer.Value('SuccessAttempts', [bool]($value -band 1))
        $Writer.Value('FailureAttempts', [bool]($value -band 2))
        $Writer.CloseElement()
    }
    foreach ($entry in $Template.GetEntries('Privilege Rights')) {
        $Writer.OpenElement('UserRightsAssignment')
        $Writer.Value('Name', $entry.Key)
        foreach ($text in (& $accountsOf $entry.Value)) { & $member 'Member' $text }
        $Writer.CloseElement()
    }
    foreach ($entry in $Template.GetEntries('System Access')) {
        if ($script:PSGPOGpoReportAccountPolicy.ContainsKey($entry.Key)) { continue }
        $value = & $number "$($entry.Value)"
        $Writer.OpenElement('SecurityOptions')
        $Writer.Value('SystemAccessPolicyName', $entry.Key)
        if ("$($entry.Value)".StartsWith('"') -or $null -eq $value) { $Writer.Value('SettingString', "$($entry.Value)".Trim('"')) } else { $Writer.Value('SettingNumber', $value) }
        $Writer.CloseElement()
    }
    foreach ($entry in $Template.GetEntries('Registry Values')) {
        # type,value: 1 and 2 text, 3 binary, 4 number, 7 several texts.
        $type, $raw = "$($entry.Value)" -split ',', 2
        $value = & $number "$raw"
        $setting = $catalog["Registry Values|$($entry.Key)"]
        $Writer.OpenElement('SecurityOptions')
        $Writer.Value('KeyName', $entry.Key)
        if ("$type".Trim() -eq '4' -and $null -ne $value) { $Writer.Value('SettingNumber', $value) } else { $Writer.Value('SettingString', "$raw".Trim('"')) }
        if ($setting) {
            $Writer.OpenElement('Display')
            $Writer.Value('Name', $setting.Name)
            $Writer.Value('Units', $setting.Unit)
            $choice = @($setting.Choices | Where-Object { $_ -and $_.Value -eq "$raw".Trim('"') })[0]
            if ("$type".Trim() -eq '7') {
                $Writer.OpenElement('DisplayStrings')
                foreach ($text in @("$raw" -split ',' | Where-Object { $_ })) { $Writer.Value('Value', $text.Trim('"')) }
                $Writer.CloseElement()
            } elseif ($choice) { $Writer.Value('DisplayString', $choice.Text) }
            elseif ($setting.Display -eq 'Boolean') { $Writer.Value('DisplayBoolean', [bool]$value) }
            elseif ($null -ne $value) { $Writer.Value('DisplayNumber', $value) }
            else { $Writer.Value('DisplayString', "$raw".Trim('"')) }
            $Writer.CloseElement()
        }
        $Writer.CloseElement()
    }
    foreach ($log in 'System', 'Security', 'Application') {
        foreach ($entry in $Template.GetEntries("$log Log")) {
            $Writer.OpenElement('EventLog')
            $Writer.Value('Name', $entry.Key)
            $Writer.Value('Log', $log)
            $Writer.Value('SettingNumber', $entry.Value)
            $Writer.CloseElement()
        }
    }
    foreach ($group in @($Template.GetEntries('Group Membership') | Group-Object { $_.Key -replace '__Mem(bers|berof)$' })) {
        $Writer.OpenElement('RestrictedGroups')
        & $member 'GroupName' $group.Name
        foreach ($entry in $group.Group) {
            $element = if ($entry.Key -match '__Memberof$') { 'Memberof' } else { 'Member' }
            foreach ($text in (& $accountsOf $entry.Value)) { & $member $element $text }
        }
        $Writer.CloseElement()
    }
    # Lines "name",mode,"SDDL".
    foreach ($part in @('Service General Setting', 'SystemServices', 'Name'), @('File Security', 'File', 'Path'), @('Registry Keys', 'Registry', 'Path')) {
        foreach ($entry in $Template.GetEntries($part[0])) {
            $line = if ($null -ne $entry.Value -and $entry.Value -ne '') { "$($entry.Key)=$($entry.Value)" } else { "$($entry.Key)" }
            if ($line -notmatch '^\s*"?([^",]+)"?\s*,\s*(\d+)\s*(?:,\s*"?([^"]*)"?)?') { continue }
            $name, $mode, $sddl = $Matches[1], $Matches[2], $Matches[3]
            $Writer.OpenElement($part[1])
            $Writer.Value($part[2], $name)
            if ($part[1] -eq 'SystemServices') { $Writer.Value('StartupMode', $(switch ($mode) { '2' { 'Automatic' } '3' { 'Manual' } '4' { 'Disabled' } default { $mode } })) }
            else { $Writer.Value('Mode', $mode) }
            $Writer.OpenElement('SecurityDescriptor')
            $Writer.Enter([PSGPOGpoReportWriter]::Security)
            if ($sddl) { $Writer.Value('SDDL', $sddl) }
            $Writer.Value('PermissionsPresent', [bool]($sddl -match 'D:'))
            $Writer.Value('AuditingPresent', [bool]($sddl -match 'S:'))
            $Writer.Leave()
            $Writer.CloseElement()
            $Writer.CloseElement()
        }
    }
    $Writer.Value('Blocked', $false)
    $Writer.EndExtension('Security')
}

# The Administrative Templates (Registry.pol): the policies of the ADMX files loaded, then the values
# no policy explains.
function Write-PSGPOGpoReportRegistry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [PSGPOGpoReportWriter]$Writer,
        [Parameter(Mandatory)] [GPOToolsRegistryPol]$Pol,
        [Parameter(Mandatory)] [ValidateSet('Machine', 'User')] [string]$Scope
    )

    $known = [System.Collections.Generic.HashSet[object]]::new([System.Collections.Generic.ReferenceEqualityComparer]::Instance)
    $category = {
        param($Item)
        $names = [System.Collections.Generic.List[string]]::new()
        while ($Item) { $names.Insert(0, $Item.DisplayName); $Item = $Item.ParentCategory }
        $names -join '/'
    }
    $Writer.StartExtension('RegistrySettings', 'Registry')
    $found = if ([GPOToolsUtility]::Policies.Count) { @(Get-PSGPOConfiguredPolicy -Pol $Pol -Scope $Scope | Sort-Object { & $category $_.Policy.Category }, { $_.Policy.DisplayName }) }
    foreach ($item in $found) {
        foreach ($entry in $item.Entries) { [void]$known.Add($entry) }
        $Writer.OpenElement('Policy')
        $Writer.Value('Name', $item.Policy.DisplayName)
        $Writer.Value('State', $item.Read.State)
        $Writer.Value('Explain', $item.Policy.Description)
        $Writer.Value('Supported', $item.Policy.SupportedOn.DisplayName)
        $Writer.Value('Category', (& $category $item.Policy.Category))
        if ($item.Read.State -eq 'Enabled') { Write-PSGPOGpoReportPolicyElement -Writer $Writer -Policy $item.Policy -Value $item.Read.Value }
        $Writer.CloseElement()
    }
    foreach ($entry in $Pol.Entries) {
        if ($known.Contains($entry)) { continue }
        $Writer.OpenElement('RegistrySetting')
        $Writer.Value('KeyPath', $entry.Key)
        $Writer.Value('AdmSetting', $false)
        if ($entry.ValueName) {
            $Writer.OpenElement('Value')
            $Writer.Value('Name', $entry.ValueName)
            $value = $entry.GetValue()
            if ($value -is [byte[]]) { $Writer.Value('Binary', (@($value | ForEach-Object { $_.ToString('X2') }) -join '')) }
            elseif ($value -is [array]) { $Writer.OpenElement('Strings'); foreach ($text in $value) { $Writer.Value('Value', $text) }; $Writer.CloseElement() }
            elseif ($value -is [ValueType]) { $Writer.Value('Number', $value) }
            else { $Writer.Value('String', $value) }
            $Writer.CloseElement()
        }
        $Writer.CloseElement()
    }
    $Writer.Value('Blocked', $false)
    $Writer.EndExtension('Registry')
}

# The elements of an enabled policy with their values, in the order the editor shows them.
function Write-PSGPOGpoReportPolicyElement {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [PSGPOGpoReportWriter]$Writer,
        [Parameter(Mandatory)] [GPOToolsPolicy]$Policy,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [System.Collections.IDictionary]$Value
    )

    $elements = @{}
    foreach ($element in $Policy.Elements) { $elements[$element.Id] = $element }
    $shown = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $items = @(foreach ($line in $Policy.Layout) {
            if ($line.RefId -and $elements.ContainsKey($line.RefId)) { [void]$shown.Add($line.RefId); $elements[$line.RefId] }
            elseif (-not $line.RefId -and $line.Label) { $line.Label }
        }) + @($Policy.Elements | Where-Object { -not $shown.Contains($_.Id) })
    foreach ($item in $items) {
        if ($item -is [string]) { $Writer.OpenElement('Text'); $Writer.Value('Name', $item); $Writer.CloseElement(); continue }
        $read = $Value[$item.Id]
        $name = if ($item.Label) { $item.Label } else { $item.Id }
        $element = switch ($item.Type) { 'Boolean' { 'CheckBox' } 'Enum' { 'DropDownList' } 'Text' { 'EditText' } 'MultiText' { 'MultiText' } 'List' { 'ListBox' } default { 'Numeric' } }
        $Writer.OpenElement($element)
        $Writer.Value('Name', $name)
        $Writer.Value('State', $(if ($null -eq $read) { 'Not Configured' } elseif ($element -eq 'CheckBox' -and -not $read) { 'Disabled' } else { 'Enabled' }))
        if ($null -ne $read) {
            switch ($element) {
                'DropDownList' { $Writer.OpenElement('Value'); $Writer.Value('Name', $item.Items[[int]$read].DisplayName); $Writer.CloseElement() }
                'MultiText' { $Writer.OpenElement('Value'); foreach ($text in $read) { $Writer.Value('String', $text) }; $Writer.CloseElement() }
                'ListBox' {
                    $Writer.Value('ExplicitValue', [bool]$item.ExplicitValue)
                    $Writer.Value('Additive', [bool]$item.Additive)
                    $Writer.Value('ValuePrefix', $item.ValuePrefix)
                    $Writer.OpenElement('Value')
                    foreach ($text in $read) {
                        $Writer.OpenElement('Element')
                        if ($text -is [System.Collections.IDictionary]) { $Writer.Value('Name', $text.Name); $Writer.Value('Data', $text.Value) } else { $Writer.Value('Data', $text) }
                        $Writer.CloseElement()
                    }
                    $Writer.CloseElement()
                }
                'EditText' { $Writer.Value('Value', $read) }
                'Numeric' { $Writer.Value('Value', $read) }
            }
        }
        $Writer.CloseElement()
    }
}
