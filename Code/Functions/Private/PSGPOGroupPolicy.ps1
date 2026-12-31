<#
    What the commands named as those of the GroupPolicy module of Microsoft share: the domain of
    -Domain and -Server, one GPO by its exact name or its GUID, the objects they give.

    They call the private functions of HGPM, never one another nor those of Microsoft by their bare
    name: New-GPO is the one of HGPM here, GroupPolicy\New-GPO the one of RSAT.
#>

# The domains read, by server and domain: @{ Directory; Usn; Read }. See Get-PSGPOGpoDirectory.
$script:PSGPOGpoDirectories = @{}
# How long a domain read is kept, brought up to date at each command: after that it is read again.
$script:PSGPOGpoDirectoryLifetime = [timespan]::FromMinutes(5)
# More changes than this at once: reading the whole domain is as fast.
$script:PSGPOGpoDirectoryMaxChange = 50

# An error of the commands. The ids and the categories are those of Microsoft for what it reports too.
function New-PSGPOGpoError {
    [CmdletBinding()]
    [OutputType([System.Management.Automation.ErrorRecord])]
    param(
        [Parameter(Mandatory)] [string]$Message,
        [Parameter(Mandatory)] [string]$Id,
        [System.Management.Automation.ErrorCategory]$Category = 'NotSpecified',
        [AllowNull()] $Target,
        [AllowNull()] [System.Exception]$InnerException
    )

    # The exception Microsoft gives for what is not found or refused: catch [ArgumentException].
    $exception = if ($Category -in 'ObjectNotFound', 'InvalidArgument', 'ResourceExists') { [System.ArgumentException]::new($Message, $InnerException) }
        else { [System.InvalidOperationException]::new($Message, $InnerException) }
    [System.Management.Automation.ErrorRecord]::new($exception, $Id, $Category, $Target)
}

# The error of a command for what failed in HGPM ($ErrorRecord): its message, its exception inside.
function ConvertTo-PSGPOGpoError {
    [CmdletBinding()]
    [OutputType([System.Management.Automation.ErrorRecord])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.ErrorRecord]$ErrorRecord,
        [string]$Id = 'GpoOperationFailed',
        [AllowNull()] $Target
    )

    $base = $ErrorRecord.Exception.GetBaseException()
    $category = if ($base -is [System.UnauthorizedAccessException] -or $base.Message -match 'access (is )?denied|cannot (edit|create|delete|rename|change)|ACCESS_DENIED') { 'PermissionDenied' } else { 'OperationStopped' }
    New-PSGPOGpoError -Message $base.Message -Id $Id -Category $category -Target $Target -InnerException $ErrorRecord.Exception
}

# The preference variables of the script that calls a command of HGPM, in the scope of the command:
# a cmdlet of Microsoft obeys $ErrorActionPreference = 'Stop' or $WhatIfPreference = $true set by the
# script, a function of a module sees those of the session only. Called first in the begin block.
#
# The confirmation is the one of the command alone: with -Confirm, or in a command that only reads, the
# temporary files of HGPM would be asked for one by one ($ConfirmPreference goes down to what is
# called). The command still asks for its own change, which it knows from its parameter.
function Use-PSGPOGpoCallerPreference {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet)

    foreach ($name in 'ErrorAction', 'Warning', 'Verbose', 'Debug', 'Information', 'WhatIf', 'Confirm') {
        # A parameter of the command wins over the variable.
        $parameter = if ($name -in 'Warning', 'Information') { "${name}Action" } else { $name }
        if ($Cmdlet.MyInvocation.BoundParameters.ContainsKey($parameter)) { continue }
        $value = $Cmdlet.SessionState.PSVariable.GetValue("${name}Preference")
        if ($null -ne $value) { Set-Variable -Name "${name}Preference" -Value $value -Scope 1 -WhatIf:$false -Confirm:$false }
    }
    if ($Cmdlet.MyInvocation.BoundParameters.ContainsKey('Confirm') -or -not $Cmdlet.MyInvocation.MyCommand.Parameters.ContainsKey('Confirm')) {
        Set-Variable -Name ConfirmPreference -Value 'None' -Scope 1 -WhatIf:$false -Confirm:$false
    }
}

# Whether a parameter of a command has a value for this object of the pipeline: from the command line
# ($Given, the keys of $PSBoundParameters in its begin block), or from a property of the object. In
# process, $PSBoundParameters keeps what the objects before gave.
function Test-PSGPOParameterGiven {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [string[]]$Given,
        [AllowNull()] $InputObject,
        [Parameter(Mandatory)] [string]$Name
    )

    if ($Name -in $Given) { return $true }
    if (-not $Cmdlet.MyInvocation.ExpectingInput -or $null -eq $InputObject) { return $false }
    $property = $InputObject.PSObject.Properties[$Name]
    [bool]($property -and $null -ne $property.Value)
}

# The domain controller a command works on: @{ Server; DomainName; DistinguishedName; Configuration; Usn }.
# As GPMC, the PDC emulator of the domain, or the one of -Server. Usn is its highestCommittedUSN, the
# number of its last change, read before the domain is.
function Find-PSGPOGpoServer {
    [CmdletBinding()]
    param(
        [string]$Domain,
        [string]$Server
    )

    # Another domain than the one of the computer is reached by its name.
    $target = if ($Server) { $Server } else { Resolve-PSGPODomainServer -Server $Domain }
    for ($attempt = 0; $attempt -lt 2; $attempt++) {
        $connection = New-PSGPOLdapConnection -Server $target
        try {
            $root = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase '' -Scope Base -Attribute 'defaultNamingContext', 'configurationNamingContext', 'dnsHostName', 'highestCommittedUSN'
            $domainDN = Get-PSGPOLdapValue $root 'defaultNamingContext'
            if (-not $domainDN) { throw "$target did not give its default naming context: is it a domain controller?" }
            $reached = Get-PSGPOLdapValue $root 'dnsHostName'
            if (-not $reached) { $reached = $target }
            $found = @{
                Server = $reached
                DomainName = (@([regex]::Matches($domainDN, '(?i)(?:^|,)DC=([^,]+)') | ForEach-Object { $_.Groups[1].Value }) -join '.').ToLowerInvariant()
                DistinguishedName = $domainDN
                Configuration = Get-PSGPOLdapValue $root 'configurationNamingContext'
                Usn = [long](Get-PSGPOLdapValue $root 'highestCommittedUSN')
            }
            if ($Server -or $attempt) { return $found }
            $entry = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $domainDN -Scope Base -Attribute 'fSMORoleOwner'
            $pdc = if ($entry) { Get-PSGPOPdcEmulator -Connection $connection -DomainEntry $entry }
        } finally {
            $connection.Dispose()
        }
        if (-not $pdc -or [string]::Equals($pdc, $found.Server, [System.StringComparison]::OrdinalIgnoreCase)) { return $found }
        $target = $pdc
    }
}

# The domain a command works on, from its -Domain and -Server (both may be empty: the domain of the
# computer, its PDC emulator).
#
# Reading a domain takes seconds, and a script calls these commands hundreds of times: the domain
# read is kept in the session for five minutes. It is never served as it was: each command asks the
# domain controller for the number of its last change (highestCommittedUSN, one request), and when
# there is one, whoever made it (HGPM, another console, samba-tool), Update-PSGPOGpoDirectory reads
# what changed. With the approval workflow, whose states are kept elsewhere, the domain is read each time.
function Get-PSGPOGpoDirectory {
    [CmdletBinding()]
    [OutputType([GPOToolsDirectory])]
    param(
        [AllowEmptyString()] [string]$Domain,
        [AllowEmptyString()] [string]$Server
    )

    # The domain of the computer has one entry, named or not.
    $own = "$((Get-PSGPOPlatform).DomainName)"
    $asked = "$Domain".Trim().TrimEnd('.')
    if ($own -and ($asked -eq $own -or $asked -eq ($own -split '\.')[0])) { $asked = '' }
    $key = "$Server|$asked".ToLowerInvariant()

    $kept = $script:PSGPOGpoDirectories[$key]
    if ($kept) {
        $current = $false
        if ([datetime]::UtcNow - $kept.Read -lt $script:PSGPOGpoDirectoryLifetime) {
            try { $current = Update-PSGPOGpoDirectory -Entry $kept }
            catch { Write-Verbose "The domain is read again: $($_.Exception.GetBaseException().Message)" }
        }
        if ($current) {
            Use-PSGPODomainConfiguration -Directory $kept.Directory
            return $kept.Directory
        }
        $script:PSGPOGpoDirectories.Remove($key)
    }

    $found = Find-PSGPOGpoServer -Domain $asked -Server $Server
    if ($asked -and $asked -ne $found.DomainName) {
        # -Domain CONTOSO: the NetBIOS name.
        $netBios = if ($asked -notmatch '\.') { Get-PSGPONetBiosName -Server $found.Server -DistinguishedName $found.DistinguishedName -Configuration $found.Configuration }
        if ($asked -ne $netBios) { throw "The domain controller $($found.Server) is in the domain $($found.DomainName), not in $Domain." }
    }
    $read = [datetime]::UtcNow
    $directory = Get-PSGPODirectory -Server $found.Server
    if ($directory -is [GPOToolsLdapDirectory] -and -not ($directory.Workflow -and $directory.Workflow.Enabled)) {
        $script:PSGPOGpoDirectories[$key] = @{ Directory = $directory; Usn = $found.Usn; Read = $read; Configuration = $found.Configuration }
    }
    $directory
}

# Forgets the domains read, and the accounts: the next command reads them.
function Clear-PSGPOGpoDirectoryCache {
    [CmdletBinding()]
    param()

    $script:PSGPOGpoDirectories.Clear()
    $script:PSGPOGpoAccounts.Clear()
}

# Brings a domain read earlier ($Entry of Get-PSGPOGpoDirectory) up to date: $true when it is the
# domain as it is now, $false when it has to be read again. In place, so that the GPOs a script holds
# in variables follow.
function Update-PSGPOGpoDirectory {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [hashtable]$Entry)

    $directory = $Entry.Directory
    $domainDN = $directory.Domain.DistinguishedName
    $connection = New-PSGPODirectoryConnection -Directory $directory
    try {
        # Before the changes are read: one made meanwhile is seen by the next command.
        $usn = [long](Get-PSGPOLdapValue (Invoke-PSGPOLdapSearch -Connection $connection -SearchBase '' -Scope Base -Attribute 'highestCommittedUSN') 'highestCommittedUSN')
        if ($usn -eq $Entry.Usn) { return $true }
        # Lower: another database behind the same name (a domain controller restored).
        if ($usn -lt $Entry.Usn) { return $false }

        $stamps = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $domainDN -Attribute 'uSNChanged', 'objectClass' `
                -Filter '(|(objectClass=groupPolicyContainer)(objectClass=organizationalUnit)(objectClass=domainDNS)(objectClass=msWMI-Som))')
        $gpos = @{}
        foreach ($gpo in $directory.Gpos) { $gpos[$gpo.DistinguishedName] = $gpo }
        $soms = Get-PSGPOGpoSomTable -Directory $directory
        $present = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
        $changed = @{ groupPolicyContainer = @(); organizationalUnit = @(); 'msWMI-Som' = @() }
        $count = 0
        foreach ($stamp in $stamps) {
            [void]$present.Add($stamp.DistinguishedName)
            if ([long](Get-PSGPOLdapValue $stamp 'uSNChanged') -le $Entry.Usn) { continue }
            $class = @('groupPolicyContainer', 'msWMI-Som' | Where-Object { $stamp.Attributes['objectClass'] -contains $_ })[0]
            if (-not $class) { $class = 'organizationalUnit' }
            $changed[$class] += $stamp.DistinguishedName
            $count++
        }
        # Something deleted, renamed or moved by another program: its links and its children too.
        foreach ($name in @($gpos.Keys) + @($soms.Keys)) { if (-not $present.Contains($name)) { return $false } }
        foreach ($filter in $directory.WmiFilters) { if (-not $present.Contains($filter.DistinguishedName)) { $changed['msWMI-Som'] += $filter.DistinguishedName } }
        if ($count -gt $script:PSGPOGpoDirectoryMaxChange) { return $false }
        if ($Entry.Configuration) {
            foreach ($site in @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase "CN=Sites,$($Entry.Configuration)" -Scope OneLevel -Filter '(objectClass=site)' -Attribute 'uSNChanged')) {
                if ([long](Get-PSGPOLdapValue $site 'uSNChanged') -gt $Entry.Usn) { return $false }
            }
        }

        # The GPOs first: a link is to one of them.
        foreach ($name in $changed.groupPolicyContainer) {
            if (-not (Update-PSGPOGpoFromDomain -Connection $connection -Directory $directory -Gpo $gpos[$name] -DistinguishedName $name)) { return $false }
        }
        if ($changed.groupPolicyContainer.Count) { $directory.SortGpos() }
        # Parents before children, for the new organizational units.
        foreach ($name in @($changed.organizationalUnit | Sort-Object Length)) {
            if (-not (Update-PSGPOGpoSomFromDomain -Connection $connection -Directory $directory -Som $soms -DistinguishedName $name)) { return $false }
        }
        if ($changed['msWMI-Som'].Count) { Read-PSGPODomainWmiFilter -Connection $connection -Directory $directory }
    } finally {
        $connection.Dispose()
    }
    $Entry.Usn = $usn
    $true
}

# The domain and its organizational units, by distinguished name.
function Get-PSGPOGpoSomTable {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $table = @{}
    $stack = [System.Collections.Generic.Stack[GPOToolsSom]]::new()
    $stack.Push($Directory.Domain)
    while ($stack.Count) {
        $som = $stack.Pop()
        $table[$som.DistinguishedName] = $som
        foreach ($child in $som.Children) { $stack.Push($child) }
    }
    $table
}

# A GPO as the domain has it now, in the directory: updated, or added when it is new ($Gpo $null).
# $false when it cannot be read so.
function Update-PSGPOGpoFromDomain {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] $Connection,
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [AllowNull()] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [string]$DistinguishedName
    )

    $entry = Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $DistinguishedName -Scope Base -AllowMissing `
        -Attribute 'cn', 'displayName', 'versionNumber', 'flags', 'gPCFileSysPath', 'whenChanged', 'gPCMachineExtensionNames', 'gPCUserExtensionNames', 'gPCWQLFilter', 'allowedAttributesEffective'
    if (-not $entry) { return $false }
    # Converted by the reader of the domain, in a directory of one GPO.
    $one = ConvertTo-PSGPOLdapDirectory -Server $Directory.Server -EffectiveRights -GpoEntry $entry `
        -DomainEntry ([pscustomobject]@{ DistinguishedName = $Directory.Domain.DistinguishedName; Attributes = @{} })
    # A container that is not a GPO, left out of the domain too.
    if (-not $one.Gpos.Count) { return $true }
    $read = $one.Gpos[0]
    if ($Gpo) {
        foreach ($name in 'DisplayName', 'FileSysPath', 'Version', 'Flags', 'CanEdit', 'Modified', 'MachineExtensionNames', 'UserExtensionNames', 'WmiFilterId') { $Gpo.$name = $read.$name }
    } else {
        $Gpo = $Directory.AddExistingGpo($read)
    }
    # As the reading of the domain: a DACL that cannot be read is not a failure.
    try {
        $Directory.UpdateSecurityFiltering($Gpo, $Directory.LoadGpoDescriptor($Gpo))
    } catch {
        $Gpo.SecurityFiltering = $null
        $Gpo.DeniedTo = $null
    }
    $true
}

# The links and the block of inheritance of the domain or of an organizational unit as the domain has
# them now, in the directory; a new organizational unit is added ($Som: Get-PSGPOGpoSomTable).
function Update-PSGPOGpoSomFromDomain {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] $Connection,
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [hashtable]$Som,
        [Parameter(Mandatory)] [string]$DistinguishedName
    )

    $entry = Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $DistinguishedName -Scope Base -Attribute 'name', 'ou', 'gPLink', 'gPOptions', 'allowedAttributesEffective' -AllowMissing
    if (-not $entry) { return $false }
    $item = $Som[$DistinguishedName]
    if (-not $item) {
        $parent = $Som["$([GPOToolsDirectory]::GetParentDistinguishedName($DistinguishedName))"]
        # Below a container: not a scope of GPMC, left out of the domain too.
        if (-not $parent) { return $true }
        $name = Get-PSGPOLdapValue $entry 'name'
        if (-not $name) { $name = Get-PSGPOLdapValue $entry 'ou' }
        $item = $Directory.AddOrganizationalUnit($parent, $name, $entry.DistinguishedName)
        $parent.Children.Sort([System.Comparison[GPOToolsSom]] { param($a, $b) [string]::Compare($a.Name, $b.Name, $true) })
        $Som[$DistinguishedName] = $item
    }
    $item.CanLink = @($entry.Attributes['allowedAttributesEffective']) -contains 'gPLink'
    $item.BlockInheritance = ([int](Get-PSGPOLdapValue $entry 'gPOptions') -band 1) -eq 1
    Set-PSGPOSomLinkFromDomain -Directory $Directory -Som $item -GpLink "$(Get-PSGPOLdapValue $entry 'gPLink')"
    $true
}

# The domain of a command (Get-PSGPOGpoDirectory). A domain that cannot be read stops the command: it
# is not a GPO that does not exist, which a script may ignore with -ErrorAction SilentlyContinue.
function Resolve-PSGPOGpoDirectory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [AllowEmptyString()] [string]$Domain,
        [AllowEmptyString()] [string]$Server
    )

    try {
        Get-PSGPOGpoDirectory -Domain $Domain -Server $Server
    } catch {
        $where = if ($Domain) { "The domain $Domain" } else { 'The domain' }
        if ($Server) { $where += " on $Server" }
        $Cmdlet.ThrowTerminatingError((New-PSGPOGpoError -Message "$where cannot be read: $($_.Exception.GetBaseException().Message)" -Id 'DomainNotReachable' -Category ConnectionError -Target $Domain -InnerException $_.Exception))
    }
}

# One GPO of a directory by its GUID or its exact name, without its case, never a pattern or the start
# of a name: @{ Gpo; Error }, Error an error record when there is none, or several of that name.
function Find-PSGPOGpo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Nullable[guid]]$Guid,
        [AllowEmptyString()] [string]$Name
    )

    if ($Guid) {
        foreach ($gpo in $Directory.Gpos) { if ($gpo.Id -eq $Guid) { return @{ Gpo = $gpo; Error = $null } } }
        return @{ Gpo = $null; Error = (New-PSGPOGpoError -Message "The GPO with the ID {$Guid} was not found in the domain $($Directory.DomainName)." -Id 'GpoWithIdNotFound' -Category ObjectNotFound -Target $Guid) }
    }
    $found = @($Directory.Gpos | Where-Object { [string]::Equals($_.DisplayName, $Name, [System.StringComparison]::OrdinalIgnoreCase) })
    if ($found.Count -eq 1) { return @{ Gpo = $found[0]; Error = $null } }
    # A [guid] given by the pipeline is bound to the name of the commands.
    $id = [guid]::Empty
    if (-not $found.Count -and [guid]::TryParse($Name, [ref]$id)) { return Find-PSGPOGpo -Directory $Directory -Guid $id }
    $problem = if ($found.Count) {
        New-PSGPOGpoError -Message "$($found.Count) GPOs are named '$Name' in the domain $($Directory.DomainName): give the GUID of one of them ($(@($found | ForEach-Object { "{$($_.Id)}" }) -join ', '))." -Id 'GpoNameNotUnique' -Category InvalidArgument -Target $Name
    } else {
        New-PSGPOGpoError -Message "The GPO '$Name' was not found in the domain $($Directory.DomainName)." -Id 'GpoWithNameNotFound' -Category ObjectNotFound -Target $Name
    }
    @{ Gpo = $null; Error = $problem }
}

# The same for a command: the GPO, or its error written by the command ($Cmdlet), not terminating.
function Resolve-PSGPOGpo {
    [CmdletBinding()]
    [OutputType([GPOToolsGpo])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Nullable[guid]]$Guid,
        [AllowEmptyString()] [string]$Name
    )

    # A name after a GPO in the same pipeline: $PSBoundParameters of the command still has the GUID of
    # this GPO, which is not the one asked.
    if ($Name) { $Guid = $null }
    $found = Find-PSGPOGpo -Directory $Directory -Guid $Guid -Name $Name
    if ($found.Gpo) { return $found.Gpo }
    $Cmdlet.WriteError($found.Error)
}

# The objects of Get-GPO for GPOs of a directory. What takes time (owners, comments, versions in
# SYSVOL) is read when it is asked for, for all of them at once.
function ConvertTo-PSGPOGpo {
    [CmdletBinding()]
    [OutputType('PSGPOGpo')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [GPOToolsGpo[]]$Gpo
    )

    $detail = [PSGPOGpoDetail]::new($Directory, $Gpo)
    foreach ($item in $Gpo) {
        $object = [PSGPOGpo]::new($Directory, $item, $detail)
        # For the scripts that look at the name of the type.
        $object.PSObject.TypeNames.Insert(1, 'Microsoft.GroupPolicy.Gpo')
        $object
    }
}

# The owner and the creation date of GPOs, from their containers in one search: by Id, @{ OwnerSid;
# Owner; Created }.
function Read-PSGPOGpoContainer {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [GPOToolsGpo[]]$Gpo
    )

    $result = @{}
    foreach ($item in $Gpo) { $result["$($item.Id)"] = @{ OwnerSid = $null; Owner = $null; Created = $(if ($item.Modified) { $item.Modified.ToLocalTime() }) } }
    if ($Directory -is [GPOToolsLdapDirectory]) {
        $filter = '(objectClass=groupPolicyContainer)'
        # A few of them only: by their name.
        if ($Gpo.Count -le 20) { $filter = "(&$filter(|$(-join ($Gpo | ForEach-Object { "(cn={$($_.Id)})" }))))" }
        $connection = New-PSGPODirectoryConnection -Directory $Directory
        try {
            foreach ($entry in @(Invoke-PSGPOLdapBinarySearch -Connection $connection -SearchBase "CN=Policies,CN=System,$($Directory.Domain.DistinguishedName)" -Scope OneLevel `
                        -Filter $filter -Attribute 'cn', 'whenCreated', 'nTSecurityDescriptor' -SecurityMasks Owner)) {
                if (-not $entry.Values['cn']) { continue }
                $values = $result[[System.Text.Encoding]::UTF8.GetString($entry.Values['cn'][0]).Trim('{', '}').ToLowerInvariant()]
                if (-not $values) { continue }
                if ($entry.Values['whenCreated']) {
                    $created = ConvertFrom-PSGPOGeneralizedTime -Value ([System.Text.Encoding]::ASCII.GetString($entry.Values['whenCreated'][0]))
                    if ($created) { $values.Created = $created.ToLocalTime() }
                }
                if ($entry.Values['nTSecurityDescriptor']) { $values.OwnerSid = [GPOToolsSecurityDescriptor]::Parse([byte[]]$entry.Values['nTSecurityDescriptor'][0]).Owner }
            }
        } finally {
            $connection.Dispose()
        }
    } else {
        foreach ($item in $Gpo) { $result["$($item.Id)"].OwnerSid = $Directory.LoadGpoDescriptor($item).Owner }
    }
    $accounts = Get-PSGPOGpoAccount -Directory $Directory -Sid @($result.Values | ForEach-Object { $_.OwnerSid } | Where-Object { $_ })
    foreach ($values in $result.Values) { if ($values.OwnerSid) { $values.Owner = $accounts[$values.OwnerSid].QualifiedName } }
    $result
}

# The version in GPT.INI and the comment (GPO.cmt) of GPOs: by Id, @{ ReadAt; Version; Comment }, ReadAt
# the version in the directory they were read at; Version $null when the folder cannot be read. On
# Linux, in one smbclient for fifty GPOs.
function Read-PSGPOGpoFolderDetail {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [GPOToolsGpo[]]$Gpo
    )

    $result = @{}
    foreach ($item in $Gpo) { $result["$($item.Id)"] = @{ ReadAt = $item.Version; Version = $null; Comment = '' } }
    if ($Directory -isnot [GPOToolsLdapDirectory]) {
        foreach ($item in $Gpo) {
            $values = $result["$($item.Id)"]
            $values.Version = $item.Version
            $values.Comment = $Directory.ReadGpoComment($item)
        }
        return $result
    }
    # A redirected GPO is not read: its folder may be the one of someone else.
    $wanted = @($Gpo | Where-Object { -not $Directory.IsGpoRedirected($_) } | ForEach-Object {
            $location = Get-PSGPOSysvolLocation -Directory $Directory -Gpo $_
            [pscustomobject]@{ Key = "$($_.Id)"; Share = $location.Share; Path = $location.Path }
        })
    $read = {
        param($Item, [byte[]]$GptIni, [byte[]]$Comment)
        $values = $result[$Item.Key]
        if ($GptIni) { $values.Version = Get-PSGPOGptIniVersion -Bytes $GptIni }
        if ($Comment) { $values.Comment = ConvertFrom-PSGPOCommentByte -Bytes $Comment }
    }
    if ($IsWindows) {
        foreach ($item in $wanted) {
            $files = foreach ($name in 'GPT.INI', 'GPO.cmt') {
                try { , (Read-PSGPOSysvolItem -Directory $Directory -Share $item.Share -Path "$($item.Path)\$name") } catch { , $null }
            }
            & $read $item $files[0] $files[1]
        }
        return $result
    }
    if (-not $wanted.Count) { return $result }
    Assert-PSGPOKerberosOnly -Directory $Directory
    $local = Join-Path ([System.IO.Path]::GetTempPath()) "PSGPOTools-$([guid]::NewGuid())"
    $null = New-Item -ItemType Directory -Path $local -WhatIf:$false -Confirm:$false
    try {
        foreach ($share in @($wanted | Group-Object -Property Share)) {
            $items = @($share.Group)
            for ($start = 0; $start -lt $items.Count; $start += 50) {
                $batch = @($items[$start..([math]::Min($start + 50, $items.Count) - 1)])
                $commands = foreach ($item in $batch) {
                    'get "{0}\GPT.INI" "{1}"' -f $item.Path, (Join-Path $local "$($item.Key).ini")
                    'get "{0}\GPO.cmt" "{1}"' -f $item.Path, (Join-Path $local "$($item.Key).cmt")
                }
                # A file that is missing or refused is one of its GPO only.
                $null = Invoke-PSGPOSmbClient -Server $Directory.Server -Share $share.Name -IgnoreExitCode -Command ($commands -join '; ') `
                    -IgnoreStatus 'NT_STATUS_OBJECT_NAME_NOT_FOUND', 'NT_STATUS_OBJECT_PATH_NOT_FOUND', 'NT_STATUS_NO_SUCH_FILE', 'NT_STATUS_ACCESS_DENIED'
                foreach ($item in $batch) {
                    $files = foreach ($name in 'ini', 'cmt') {
                        $file = Join-Path $local "$($item.Key).$name"
                        if (Test-Path -LiteralPath $file) { , [System.IO.File]::ReadAllBytes($file) } else { , $null }
                    }
                    & $read $item $files[0] $files[1]
                }
            }
        }
    } finally {
        Remove-Item -LiteralPath $local -Recurse -Force -ErrorAction SilentlyContinue -WhatIf:$false -Confirm:$false
    }
    $result
}

# Deletes a GPO, as Remove-GPO of Microsoft: its links in the domain first, those the account can
# delete, then the GPO, then its links to the sites of the forest; with -KeepLinks, no link. Returns
# the names of the scopes whose link remains, to a GPO that does not exist anymore.
function Remove-PSGPOGpoObject {
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [switch]$KeepLinks
    )

    $Directory.AssertWritable()
    if (-not $Directory.Gpos.Contains($Gpo)) { throw "The GPO '$($Gpo.DisplayName)' is not in $($Directory.DomainName)." }
    if ([GPOToolsDirectory]::DefaultGpoIds -contains $Gpo.Id) {
        throw "The GPO '$($Gpo.DisplayName)' is a default GPO of the domain: it is not deleted (change its settings instead)."
    }
    if (-not $Gpo.CanEdit) { throw "The account $($Directory.Account) cannot delete the GPO '$($Gpo.DisplayName)'." }

    # As the domain has them now: a link nobody knows of would stay without a word.
    $links = @($Directory.FindLinksOf($Gpo))
    $left = [System.Collections.Generic.List[object]]::new()
    $dropped = [System.Collections.Generic.List[string]]::new()
    # What the deletion needs, before a link is touched: a GPO that stays keeps its links.
    if (-not $KeepLinks) { $Directory.AssertGpoRemoval() }
    try {
        foreach ($pair in $links) {
            if ($pair.Som.Kind -eq [GPOToolsSomKind]::Site) { continue }
            if ($KeepLinks -or -not $pair.CanDelete) { $left.Add($pair); continue }
            try {
                $Directory.DropLink($pair.Som, $pair.Link)
                $dropped.Add($pair.Som.Name)
            } catch {
                Write-Verbose "The link of $($pair.Som.Name) is not deleted: $($_.Exception.GetBaseException().Message)"
                $left.Add($pair)
            }
        }
        if ($left.Count -and $Directory -is [GPOToolsLdapDirectory]) {
            # samba-tool and RSAT delete the links themselves, or refuse.
            Remove-PSGPOGpoContainer -Directory $Directory -Gpo $Gpo -KeepLinks:$KeepLinks
        } else {
            $Directory.SaveRemovedGpo($Gpo)
        }
    } catch {
        if (-not $dropped.Count) { throw }
        throw "$($_.Exception.GetBaseException().Message) Its links to $($dropped -join ', ') are deleted already: link it there again, or delete it again."
    }
    [void]$Directory.Gpos.Remove($Gpo)
    foreach ($pair in $links) {
        if ($pair.Som.Kind -ne [GPOToolsSomKind]::Site) { continue }
        if ($KeepLinks -or -not $Directory.TryDropLink($pair)) { $left.Add($pair) }
    }
    foreach ($pair in $left) { $pair.Link.Gpo = $null }
    @($left | ForEach-Object { if ($_.Som.Kind -eq [GPOToolsSomKind]::Site) { "the site $($_.Som.Name)" } else { $_.Som.Name } })
}

# Deletes a GPO of the domain without its links: its container, then its folder in SYSVOL.
# -KeepLinks: asked, for the audit log.
function Remove-PSGPOGpoContainer {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [switch]$KeepLinks
    )

    # Its folder and no other one: a redirected GPO gets its own back first, as when samba-tool deletes it.
    Reset-PSGPODomainFileSysPath -Directory $Directory -Gpo $Gpo
    $location = Get-PSGPOSysvolLocation -Directory $Directory -Gpo $Gpo
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $request = [System.DirectoryServices.Protocols.DeleteRequest]::new($Gpo.DistinguishedName)
        # With its children (CN=Machine, CN=User).
        [void]$request.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new())
        Send-PSGPOLdapChange -Connection $connection -Request $request
    } catch {
        throw "The GPO '$($Gpo.DisplayName)' cannot be deleted: $($_.Exception.GetBaseException().Message)"
    } finally {
        $connection.Dispose()
    }
    Write-PSGPOAuditEntry -Directory $Directory -Action 'RemoveGpo' -Target $Gpo.DistinguishedName -Gpo $Gpo -Details @{ KeepLinks = [bool]$KeepLinks }
    try {
        Remove-PSGPOSysvolTree -Directory $Directory -Share $location.Share -Path $location.Path
    } catch {
        Write-Warning "The GPO '$($Gpo.DisplayName)' is deleted, but not its folder in SYSVOL, $($location.Path): $($_.Exception.GetBaseException().Message)"
    }
}

# Whether the folder of a GPO in SYSVOL has the permissions of the GPO in the directory.
function Test-PSGPOGpoAclConsistent {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo
    )

    # In memory, a GPO has one descriptor.
    if ($Directory -isnot [GPOToolsLdapDirectory]) { return $true }
    -not @(Get-PSGPOSysvolPermissionProblem -Directory $Directory -Gpo $Gpo).Count
}

# Writes the permissions of the folder of a GPO again, from those of the GPO in the directory.
function Reset-PSGPOGpoFolderAcl {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo
    )

    $Directory.AssertCanChangePermissions($Gpo)
    if ($Directory -isnot [GPOToolsLdapDirectory]) { return }
    Set-PSGPOGpoFolderAcl -Directory $Directory -Gpo $Gpo -Descriptor $Directory.LoadGpoDescriptor($Gpo)
}
