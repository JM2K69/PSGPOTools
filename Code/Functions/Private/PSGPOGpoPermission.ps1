<#
    What Get-GPPermission and Set-GPPermission share: the account of -TargetName, whatever way it is
    written, and the change of its level on a GPO.
#>

# The levels of a GPO, from the lowest to the highest, as GPMC orders them.
$script:PSGPOGpoPermissionLevels = 'None', 'GpoRead', 'GpoApply', 'GpoEdit', 'GpoEditDeleteModifySecurity'

# The SID of the account a filter finds in the domain; $null when there is none.
function Find-PSGPOGpoAccountSid {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Filter
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $entry = @(Invoke-PSGPOLdapBinarySearch -Connection $connection -SearchBase $Directory.Domain.DistinguishedName -Filter "(&(objectSid=*)$Filter)" -Attribute 'objectSid')[0]
        if ($entry -and $entry.Values['objectSid']) { ConvertFrom-PSGPOBinarySid -Bytes ([byte[]]$entry.Values['objectSid'][0]) }
    } finally {
        $connection.Dispose()
    }
}

# The account of -TargetName: @{ Sid; Name; Error }, Error an error record when it is not found or is
# not of the type asked. Written as DOMAIN\name (the NetBIOS or the DNS name of the domain),
# NT AUTHORITY\name, BUILTIN\name, name, name@domain or a SID; a computer with or without its final $.
function Resolve-PSGPOGpoTrustee {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Name,
        # User, Group or Computer; empty for any
        [AllowEmptyString()] [string]$Type
    )

    $fail = {
        param([string]$Message, [string]$Id = 'GpoTrusteeNotFound', [string]$Category = 'ObjectNotFound')
        @{ Sid = $null; Name = $null; Error = (New-PSGPOGpoError -Message $Message -Id $Id -Category $Category -Target $Name) }
    }
    $text = $Name.Trim()
    if ($text -match '^\*?(S-1-\d+(?:-\d+)+)$') {
        $sid = $Matches[1]
    } else {
        # Authenticated Users, SYSTEM...: the accounts of every computer, in English or in French.
        $known = [GPOToolsWellKnownSid]::FindByName($text, $false)
        if ($known) {
            if ($Type -eq 'Computer') { return & $fail "'$Name' is not a computer." 'GpoTrusteeTypeMismatch' 'InvalidArgument' }
            return @{ Sid = $known.Sid; Name = $known.Name; Error = $null }
        }
        $identity = Get-PSGPOGpoDomainIdentity -Directory $Directory
        $own = @($identity.NetBiosName, $identity.DnsName)
        $account = $text
        $prefix = ''
        if ($text -match '^([^\\]+)\\(.+)$') {
            $prefix = $Matches[1]
            $account = $Matches[2]
            # Never looked for by its name alone here: it would be the account of someone else.
            if ($prefix -notin $own) {
                return & $fail "The account '$Name' is not one of the domain $($identity.DnsName) ($($identity.NetBiosName)): HGPM looks for the accounts of this domain by their name. Give the SID of an account of another domain."
            }
        }
        # In memory, a name stands for its SID.
        if ($Directory -isnot [GPOToolsLdapDirectory]) { return @{ Sid = $account; Name = $account; Error = $null } }

        $value = ConvertTo-PSGPOLdapFilterValue $account
        $sid = $null
        if (-not $prefix -and $account -match '^([^@]+)@([^@]+)$') {
            $left, $right = $Matches[1], $Matches[2]
            $sid = Find-PSGPOGpoAccountSid -Directory $Directory -Filter "(userPrincipalName=$value)"
            if (-not $sid -and $right -in $own) { $sid = Find-PSGPOGpoAccountSid -Directory $Directory -Filter "(sAMAccountName=$(ConvertTo-PSGPOLdapFilterValue $left))" }
        } elseif ($Type -eq 'Computer') {
            $sid = Find-PSGPOGpoAccountSid -Directory $Directory -Filter "(objectClass=computer)(sAMAccountName=$(ConvertTo-PSGPOLdapFilterValue "$($account.TrimEnd('$'))$"))"
        } else {
            $sid = Find-PSGPOGpoAccountSid -Directory $Directory -Filter "(sAMAccountName=$value)"
            # Domain Admins, in a domain where its name is in another language.
            if (-not $sid) {
                $known = [GPOToolsWellKnownSid]::FindByName($account, $true)
                if ($known -and $known.IsDomainAccount() -and $identity.Sid) { $sid = $known.GetSid($identity.Sid) }
            }
        }
        if (-not $sid) { return & $fail "The $(if ($Type) { $Type.ToLowerInvariant() } else { 'account' }) '$Name' was not found in the domain $($identity.DnsName)." }
    }

    $found = (Get-PSGPOGpoAccount -Directory $Directory -Sid @($sid))[$sid]
    $is = switch ($found.SidType) { { $_ -in 'Group', 'Alias', 'WellKnownGroup' } { 'Group' } 'User' { 'User' } 'Computer' { 'Computer' } }
    # A SID the domain does not know: an account of another domain, its type is the one said.
    if ($Type -and $is -and $is -ne $Type -and $found.SidType -ne 'WellKnownGroup') {
        return & $fail "'$Name' is a $($is.ToLowerInvariant()), not a $($Type.ToLowerInvariant()): give -TargetType $is." 'GpoTrusteeTypeMismatch' 'InvalidArgument'
    }
    @{ Sid = $sid; Name = $found.Name; Error = $null }
}

# What Set-GPPermission does to the permission an account has on a GPO: Set (to write it), Same
# (nothing), or Keep with the reason to say (Reason). As Microsoft, a lower level than the one it has
# needs -Replace.
function Get-PSGPOGpoPermissionChange {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        # The rows of Get-PSGPOPermissionFromDescriptor
        [AllowEmptyCollection()] [object[]]$Permission = @(),
        [Parameter(Mandatory)] [string]$Sid,
        [Parameter(Mandatory)] [string]$Level,
        [switch]$Replace
    )

    $current = @($Permission | Where-Object { $_.Sid -eq $Sid -and -not $_.Inherited })[0]
    if ($Level -eq 'None') { return @{ Action = $(if ($current) { 'Set' } else { 'Same' }); StopApply = $false; Reason = '' } }
    # HGPM keeps "Apply group policy" of an account that gets the right to edit; -Replace does not.
    $stopApply = [bool]($Replace -and $current -and $current.Applies -and $Level -in 'GpoEdit', 'GpoEditDeleteModifySecurity')
    if ($Replace -or -not $current) { return @{ Action = 'Set'; StopApply = $stopApply; Reason = '' } }
    $rank = [array]::IndexOf($script:PSGPOGpoPermissionLevels, [string]$current.Permission)
    if ($rank -lt 0 -or $current.Denied) {
        return @{ Action = 'Keep'; StopApply = $false; Reason = "has $(if ($current.Denied) { 'a denied right' } else { 'custom permissions' }) there, which are not changed without -Replace" }
    }
    @{ Action = $(if ($rank -ge [array]::IndexOf($script:PSGPOGpoPermissionLevels, $Level)) { 'Same' } else { 'Set' }); StopApply = $false; Reason = '' }
}

# Gives an account its level on a GPO, and returns what there is to say of the result.
function Set-PSGPOGpoTrusteePermission {
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [string]$Sid,
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [string]$Level,
        [switch]$StopApply,
        # The rows before the change
        [AllowEmptyCollection()] [object[]]$Before = @()
    )

    $Directory.SetGpoPermission($Gpo, $Sid, $Level)
    if ($StopApply) { $Directory.SetGpoSecurityFiltering($Gpo, $Sid, $false) }

    $after = @(Get-PSGPOPermissionFromDescriptor -Descriptor $Directory.LoadGpoDescriptor($Gpo))
    if ((Test-PSGPOComputerReadable -Permission $Before) -and -not (Test-PSGPOComputerReadable -Permission $after)) {
        "The computers cannot read the GPO '$($Gpo.DisplayName)' anymore: its user settings no longer apply (MS16-072). Give GpoRead to Authenticated Users or Domain Computers."
    }
    if ($Level -eq 'None') {
        $left = @($after | Where-Object Sid -EQ $Sid)[0]
        if ($left) { "$Name still has $($left.Permission) on the GPO '$($Gpo.DisplayName)', inherited from the container of the GPOs." }
    }
}
