<#
    What the commands of the ActiveDirectory module of HGPM (Get-ADUser, New-ADGroup,
    Move-ADObject...) share: the directory of a command, from its -Server, -Credential and
    -AuthType, and its errors, as those of Microsoft's module.

    These commands do what those of HGPM do (Get-PSGPOObject, Set-PSGPOObject...), over LDAP: no Active Directory Web Services (ADWS), which a
    Samba domain controller does not have. Each one takes the directory here, resolves what it is
    given (PSGPOActiveDirectoryObject.ps1) and calls the commands of HGPM, which ask the add-ons,
    check the protections and write the audit log.
#>

# The directories read in this session, by server, port, encryption and account: reading one takes
# about a second, and a script calls these commands by hundreds.
$script:PSGPOActiveDirectoryCache = @{}
# How long a directory is used again without being read. Only how to reach the domain is kept: each
# object a command returns is read when it is asked for.
$script:PSGPOActiveDirectoryCacheMinutes = 5
# The number of the user of the session, in the name of the file of its Kerberos tickets
$script:PSGPOUserId = ''

# The principal of the Kerberos tickets of the session (admin@EXAMPLE.COM) on Linux and macOS, read
# in their file: another kinit is another account. Empty when they are not in a file.
function Get-PSGPOKerberosPrincipal {
    [CmdletBinding()]
    [OutputType([string])]
    param([string]$CacheName = $env:KRB5CCNAME)

    if ($CacheName -match '^(?!FILE:)[A-Z]{3,}:') { return '' }
    $path = $CacheName -replace '^FILE:', ''
    if (-not $path) {
        if (-not $script:PSGPOUserId) { $script:PSGPOUserId = "$(& id -u 2>$null)".Trim() }
        $path = "/tmp/krb5cc_$script:PSGPOUserId"
    }
    # Not an exception that is caught: it would be in the -ErrorVariable of a command that worked.
    if (-not [System.IO.File]::Exists($path)) { return '' }
    try {
        $bytes = [System.IO.File]::ReadAllBytes($path)
        # The file format: 0x05, its version, a header for the version 4, then the principal: its
        # type, the number of its components, its realm and its components (a length, a text).
        if ($bytes.Length -lt 8 -or $bytes[0] -ne 5 -or $bytes[1] -lt 3) { return '' }
        $position = 2
        if ($bytes[1] -eq 4) { $position += 2 + ([int]$bytes[2] -shl 8) + $bytes[3] }
        $number = { param([int]$At) ([int]$bytes[$At] -shl 24) + ([int]$bytes[$At + 1] -shl 16) + ([int]$bytes[$At + 2] -shl 8) + $bytes[$At + 3] }
        $count = & $number ($position + 4)
        $position += 8
        $parts = @(for ($i = 0; $i -le $count; $i++) {
                $length = & $number $position
                [System.Text.Encoding]::UTF8.GetString($bytes, $position + 4, $length)
                $position += 4 + $length
            })
        '{0}@{1}' -f ($parts[1..$count] -join '/'), $parts[0]
    } catch {
        Write-Verbose "The Kerberos tickets are not read: $($_.Exception.GetBaseException().Message)"
        ''
    }
}

# What a directory is kept under: the server, how it is reached and who asks. A password is kept as
# its hash: a wrong one is not served the directory of the right one.
function Get-PSGPOActiveDirectoryCacheKey {
    [CmdletBinding()]
    [OutputType([string])]
    param([string]$Server, [int]$Port, [bool]$UseSsl, [AllowNull()] [pscredential]$Credential)

    $account = if ($Credential) {
        $secret = [System.Text.Encoding]::UTF8.GetBytes($Credential.GetNetworkCredential().Password)
        "$($Credential.UserName):$([Convert]::ToHexString([System.Security.Cryptography.SHA256]::HashData($secret)))"
    } elseif ($IsWindows) {
        [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
    } else {
        "$env:KRB5CCNAME $(Get-PSGPOKerberosPrincipal)"
    }
    "$Server|$Port|$UseSsl|$account".ToLowerInvariant()
}

# The parameters a command was called with, to give to a helper: without some, with others set.
function Copy-PSGPOBoundParameter {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters, [string[]]$Except = @(), [hashtable]$Set = @{})

    $copy = @{}
    foreach ($name in $BoundParameters.Keys) { if ($name -notin $Except) { $copy[$name] = $BoundParameters[$name] } }
    foreach ($name in $Set.Keys) { $copy[$name] = $Set[$name] }
    $copy
}

# $WhatIfPreference and $ConfirmPreference of the script that calls a command, in the scope of the
# command: a compiled command obeys them, a function of a module only sees those of the session. A
# script run with -WhatIf would change the domain, one with -Confirm:$false would stop at a question.
function Use-PSGPOActiveDirectoryCallerPreference {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet)

    foreach ($name in 'WhatIf', 'Confirm') {
        # A parameter of the command wins over the variable.
        if ($Cmdlet.MyInvocation.BoundParameters.ContainsKey($name)) { continue }
        $value = $Cmdlet.SessionState.PSVariable.GetValue("${name}Preference")
        if ($null -ne $value) { Set-Variable -Name "${name}Preference" -Value $value -Scope 1 -WhatIf:$false -Confirm:$false }
    }
}

# Takes from $PSBoundParameters, once an object of the pipeline is done, what it gave by its
# properties: PowerShell keeps it there, and the next user of a CSV file without a department would
# get the one of the user before. -Keep: the parameters of the command line.
function Clear-PSGPOPipelineParameter {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters, [Parameter(Mandatory)] [AllowEmptyCollection()] [string[]]$Keep)

    foreach ($name in @($BoundParameters.Keys)) { if ($name -notin $Keep) { $null = $BoundParameters.Remove($name) } }
}

# Forgets the directories read in this session: the next command reads its own again.
function Clear-PSGPOActiveDirectoryCache {
    [CmdletBinding()]
    param()

    $script:PSGPOActiveDirectoryCache.Clear()
}

# The directory of a command, from its -Server (a domain controller, its domain, host:port),
# -Credential and -AuthType: read once, then used again for the same server and account for a few
# minutes. An error that cannot be caught by its message only: ADServerDownException.
function Get-PSGPOActiveDirectory {
    [CmdletBinding()]
    [OutputType([GPOToolsDirectory])]
    param(
        # The parameters the command was called with
        [Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters
    )

    # Reading is not a change: nothing is asked, nor skipped, whatever the preferences of the command.
    $WhatIfPreference = $false
    $ConfirmPreference = 'None'
    $server = "$($BoundParameters['Server'])".Trim()
    $credential = $BoundParameters['Credential']
    if ($credential -eq [pscredential]::Empty) { $credential = $null }
    $port = 0
    $useSsl = $false
    if ($server -match '^(?<name>[^:]+|\[[^\]]+\]):(?<port>\d+)$') { $server = $Matches.name; $port = [int]$Matches.port }
    # The ports of LDAPS and of the global catalog over TLS; the port of ADWS is not one of LDAP.
    if ($port -in 636, 3269) { $useSsl = $true }
    elseif ($port -eq 9389) { throw (New-PSGPOActiveDirectoryException -Type 'ADException' -Message 'The port 9389 is the one of Active Directory Web Services: HGPM reads the directory over LDAP. Give the domain controller without a port, or 389, 636, 3268, 3269.') }
    # A password goes over LDAPS only, but for Windows (Negotiate, signed and sealed).
    if ($credential -and (-not $IsWindows -or "$($BoundParameters['AuthType'])" -in 'Basic', '1')) { $useSsl = $true }
    if (-not $credential -and "$($BoundParameters['AuthType'])" -in 'Basic', '1') { throw (New-PSGPOActiveDirectoryException -Type 'ADException' -Message '-AuthType Basic needs -Credential.') }

    $key = Get-PSGPOActiveDirectoryCacheKey -Server $server -Port $port -UseSsl $useSsl -Credential $credential
    $known = $script:PSGPOActiveDirectoryCache[$key]
    if ($known -and ([datetime]::UtcNow - $known.Read).TotalMinutes -lt $script:PSGPOActiveDirectoryCacheMinutes) {
        $directory = $known.Directory
        # What these stores hold is what other commands return: read again when they are asked for.
        $directory.PasswordPolicyStore = $null
        $directory.ReplicationTopology = $null
        $directory.DnsZones = $null
    } else {
        $read = @{}
        if ($server) { $read.Server = $server }
        if ($port) { $read.Port = $port }
        if ($useSsl) { $read.UseSsl = $true }
        if ($credential) { $read.Credential = $credential }
        try { $directory = Get-PSGPODirectory @read -SkipGpo -ErrorAction Stop }
        catch { throw (New-PSGPOActiveDirectoryException -Type 'ADServerDownException' -Message $_.Exception.GetBaseException().Message -InnerException $_.Exception) }
        $script:PSGPOActiveDirectoryCache[$key] = @{ Directory = $directory; Read = [datetime]::UtcNow }
    }
    # The audit log and the add-ons are those of the domain of this directory.
    Use-PSGPODomainConfiguration -Directory $directory
    $directory
}

# The exceptions of Microsoft's module a script may catch by their type (catch
# [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException]), with what each one extends.
$script:PSGPOActiveDirectoryExceptionType = [ordered]@{
    ADException = 'System.Exception'
    ADServerDownException = 'ADException'
    ADFilterParsingException = 'ADException'
    ADInvalidOperationException = 'ADException'
    ADIdentityResolutionException = 'ADException'
    ADIdentityNotFoundException = 'ADIdentityResolutionException'
    ADIdentityAlreadyExistsException = 'ADIdentityResolutionException'
    ADMultipleMatchingIdentitiesException = 'ADIdentityResolutionException'
    ADPasswordException = 'ADException'
    ADInvalidPasswordException = 'ADPasswordException'
    ADPasswordComplexityException = 'ADPasswordException'
}

# An exception of the type Microsoft's module throws. The types are made at the first error of the
# session (half a second), and only when Microsoft's own module is not loaded: a catch clause that
# names one finds it by then. Where a type cannot be compiled, an InvalidOperationException.
function New-PSGPOActiveDirectoryException {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An exception made, not thrown.')]
    [OutputType([System.Exception])]
    param(
        [Parameter(Mandatory)] [string]$Type,
        [Parameter(Mandatory)] [string]$Message,
        [AllowNull()] [System.Exception]$InnerException
    )

    $name = "Microsoft.ActiveDirectory.Management.$Type"
    $found = $name -as [type]
    if (-not $found -and -not ('Microsoft.ActiveDirectory.Management.ADException' -as [type])) {
        $source = foreach ($each in $script:PSGPOActiveDirectoryExceptionType.Keys) {
            "public class $each : $($script:PSGPOActiveDirectoryExceptionType[$each]) { public $each() { } public $each(string message) : base(message) { } public $each(string message, System.Exception innerException) : base(message, innerException) { } }"
        }
        try {
            Add-Type -TypeDefinition "namespace Microsoft.ActiveDirectory.Management { $($source -join ' ') }" -ErrorAction Stop
            $found = $name -as [type]
        } catch {
            Write-Verbose "The types of the exceptions of the ActiveDirectory module are not made: $($_.Exception.Message)"
        }
    }
    $exception = if ($found) { try { [System.Activator]::CreateInstance($found, [object[]]@($Message, $InnerException)) } catch { $null } }
    if (-not $exception) { $exception = [System.InvalidOperationException]::new($Message, $InnerException) }
    $exception.Data['PSGPOType'] = $Type
    $exception
}

# The error record of an exception, as Microsoft's module writes it: its category, and a
# FullyQualifiedErrorId that starts with ActiveDirectoryCmdlet: and the type of the exception.
function New-PSGPOActiveDirectoryErrorRecord {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An error record made, not written.')]
    [OutputType([System.Management.Automation.ErrorRecord])]
    param([Parameter(Mandatory)] [System.Exception]$Exception, [AllowNull()] [object]$TargetObject)

    # The message of a command of HGPM, under the wrapping of a method or of a command.
    $base = $Exception
    while ($base -isnot [System.ArgumentException] -and -not $base.Data.Contains('PSGPOType') -and $base.InnerException) { $base = $base.InnerException }
    $type = "$($base.Data['PSGPOType'])"
    if (-not $type -and $base -isnot [System.ArgumentException]) {
        $message = $base.Message
        $type = switch -Regex ($message) {
            'already exists|exists already|is already the one of|is the one of .+ already' { 'ADIdentityAlreadyExistsException'; break }
            'password .*(was refused|does not meet)' { 'ADPasswordComplexityException'; break }
            '^LDAP connection to' { 'ADServerDownException'; break }
            default { 'ADException' }
        }
        $base = New-PSGPOActiveDirectoryException -Type $type -Message $message -InnerException $Exception
    }
    $category = switch ($type) {
        'ADIdentityNotFoundException' { 'ObjectNotFound'; break }
        'ADIdentityAlreadyExistsException' { 'ResourceExists'; break }
        'ADServerDownException' { 'ResourceUnavailable'; break }
        'ADPasswordComplexityException' { 'InvalidData'; break }
        'ADFilterParsingException' { 'ParserError'; break }
        '' { 'InvalidArgument'; break }
        default { if ($base.Message -match 'has not the right|protected from accidental deletion|is read only') { 'PermissionDenied' } else { 'NotSpecified' } }
    }
    $name = if ($type) { "Microsoft.ActiveDirectory.Management.$type" } else { $base.GetType().FullName }
    [System.Management.Automation.ErrorRecord]::new($base, "ActiveDirectoryCmdlet:$name", $category, $TargetObject)
}

# Writes the error of a command. As with Microsoft's module, an error stops the command: a script
# that says try { Get-ADUser $name } catch { New-ADUser $name }, without -ErrorAction Stop, works.
# With another -ErrorAction it is an error like those of PowerShell: nothing with SilentlyContinue
# or Ignore, and the next object of the pipeline with Continue.
function Write-PSGPOActiveDirectoryError {
    [CmdletBinding()]
    param(
        # The command ($PSCmdlet) that failed
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        # What it caught ($_), or an exception
        [Parameter(Mandatory)] [object]$ErrorObject,
        [AllowNull()] [object]$TargetObject,
        # The command goes on with the rest, whatever -ErrorAction (one domain controller of several)
        [switch]$NonTerminating
    )

    $exception = if ($ErrorObject -is [System.Management.Automation.ErrorRecord]) { $ErrorObject.Exception } else { $ErrorObject }
    $record = New-PSGPOActiveDirectoryErrorRecord -Exception $exception -TargetObject $TargetObject
    # The domain controller may be another one by now.
    if ("$($record.CategoryInfo.Category)" -eq 'ResourceUnavailable') { Clear-PSGPOActiveDirectoryCache }
    $asked = $Cmdlet.MyInvocation.BoundParameters['ErrorAction']
    if ($NonTerminating -or ($null -ne $asked -and "$asked" -ne 'Stop')) { $Cmdlet.WriteError($record) } else { $Cmdlet.ThrowTerminatingError($record) }
}
