<#
    The password policies for the commands of the ActiveDirectory module of HGPM: the fine-grained
    ones (PSO), changed by the store of HGPM (GPOToolsPasswordPolicyStore: its checks, its rights, its
    audit log), and the one of the domain, which is attributes of its head.
#>

# The settings of a password policy, as Microsoft's parameters and the class of HGPM both name them
$script:PSGPOPasswordPolicySetting = @(
    'ComplexityEnabled', 'LockoutDuration', 'LockoutObservationWindow', 'LockoutThreshold', 'MaxPasswordAge', 'MinPasswordAge', 'MinPasswordLength', 'PasswordHistoryCount', 'Precedence',
    'ReversibleEncryptionEnabled'
)

# The PSO of the store that a target is, read now.
function Get-PSGPOPasswordPolicy {
    [CmdletBinding()]
    [OutputType([GPOToolsPasswordPolicy])]
    param([Parameter(Mandatory)] [GPOToolsPasswordPolicyStore]$Store, [Parameter(Mandatory)] [string]$DistinguishedName)

    $found = @($Store.Policies | Where-Object { [string]::Equals($_.DistinguishedName, $DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase) })[0]
    if ($found) { return $found }
    throw (New-PSGPOActiveDirectoryException -Type 'ADException' -Message "The settings of the password policy $DistinguishedName are not read with this account.")
}

# Properties given for a PSO shared out: the settings put in $Policy, the others added to $Change.
# True when a setting was given.
function Set-PSGPOPasswordPolicyProperty {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The properties of an object in memory.')]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsPasswordPolicy]$Policy,
        [Parameter(Mandatory)] [hashtable]$Property,
        [Parameter(Mandatory)] [hashtable]$Change
    )

    $settings = @{}
    foreach ($name in $Property.Keys) {
        if ($name -in $script:PSGPOPasswordPolicySetting -or $name -in 'Description', 'ProtectedFromAccidentalDeletion') { if ($null -ne $Property[$name]) { $settings[$name] = $Property[$name] } elseif ($name -eq 'Description') { $settings[$name] = '' } }
        else { Add-PSGPOActiveDirectoryPropertyChange -Change $Change -Directory $Directory -Type FineGrainedPasswordPolicy -Name $name -Value $Property[$name] }
    }
    # A duration may be a text of an object read from a file.
    foreach ($name in 'LockoutDuration', 'LockoutObservationWindow', 'MaxPasswordAge', 'MinPasswordAge') { if ($settings.ContainsKey($name)) { $settings[$name] = [timespan]$settings[$name] } }
    if ($settings.Count) { Set-PSGPOPasswordPolicySetting -Policy $Policy -BoundParameters $settings }
    $settings.Count -gt 0
}

# A change that writes something
function Test-PSGPOActiveDirectoryChange {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [hashtable]$Change)

    ($Change.Replace.Count + $Change.Add.Count + $Change.Remove.Count) -gt 0
}

# What Set-ADFineGrainedPasswordPolicy changes: its target with Store, Policy, Changed (nothing when
# no setting is given) and Change (the attributes that are not a setting). The error of the command,
# and nothing, when something is not found or not right.
function Resolve-PSGPOPasswordPolicyChange {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet, [Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters, [AllowNull()] [object]$Identity)

    if ($null -ne $BoundParameters['Instance']) { $Identity = $BoundParameters['Instance'] }
    $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $Cmdlet -BoundParameters $BoundParameters -Identity $Identity -Type FineGrainedPasswordPolicy
    if (-not $target) { return }
    try {
        $given = Get-PSGPOActiveDirectoryGivenChange -Directory $target.Directory -BoundParameters $BoundParameters -Type FineGrainedPasswordPolicy
        $target.Store = Get-PSGPOPasswordPolicyStore -Directory $target.Directory
        $target.Policy = Get-PSGPOPasswordPolicy -Store $target.Store -DistinguishedName $target.DistinguishedName
        $changed = $target.Policy.Clone()
        $isChanged = Set-PSGPOPasswordPolicyProperty -Directory $target.Directory -Policy $changed -Property $given.Property -Change $given.Change
        if ($isChanged) {
            # Said before the question, not after.
            $problems = @(Test-PSGPOPasswordPolicy -Policy $changed)
            if ($problems.Count) { throw [System.ArgumentException]::new($problems -join ' ') }
            # The same settings: nothing to write, nothing in the audit log.
            if (@($script:PSGPOPasswordPolicySetting + 'Description', 'ProtectedFromAccidentalDeletion' | Where-Object { $changed.$_ -cne $target.Policy.$_ }).Count) { $target.Changed = $changed }
        }
        $target.Change = $given.Change
        $target.Instance = $BoundParameters['Instance']
    } catch {
        Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject $_ -TargetObject $target.DistinguishedName
        return
    }
    $target
}

# Writes the settings of a PSO, then its other attributes; nothing is asked here.
function Write-PSGPOPasswordPolicyChange {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it ask first.')]
    param([Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet, [Parameter(Mandatory)] [hashtable]$Target, [switch]$PassThru)

    Invoke-PSGPOActiveDirectoryCommand -Cmdlet $Cmdlet -Target $Target -PassThru:$PassThru -Command {
        param($Target)
        if ($Target.Changed) { $null = $Target.Store.SetPolicy($Target.Policy, $Target.Changed) }
        if (Test-PSGPOActiveDirectoryChange -Change $Target.Change) { Set-PSGPOActiveDirectoryEntry -Target $Target -Change $Target.Change }
    }
}

# What New-ADFineGrainedPasswordPolicy makes: a target whose object is not there yet, with Store,
# Policy and Change. The error of the command, and nothing, when something is not right.
function Resolve-PSGPOPasswordPolicyNewObject {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet, [Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters)

    $name = "$($BoundParameters['Name'])"
    try {
        $directory = Get-PSGPOActiveDirectory -BoundParameters $BoundParameters
        $properties = @{}
        if ($null -ne $BoundParameters['Instance']) { $properties = (Get-PSGPOActiveDirectoryInstanceChange -Instance $BoundParameters['Instance'] -Type FineGrainedPasswordPolicy -Template).Property }
        foreach ($key in $BoundParameters.Keys) { if ($key -notin $script:PSGPOActiveDirectoryCommonParameter) { $properties[$key] = $BoundParameters[$key] } }
        $change = New-PSGPOActiveDirectoryChange
        Add-PSGPOActiveDirectoryAttributeChange -Change $change -Directory $directory -Kind Replace -Value $BoundParameters['OtherAttributes']
        $policy = [GPOToolsPasswordPolicy]::NewDefault()
        $policy.Name = $name
        $null = Set-PSGPOPasswordPolicyProperty -Directory $directory -Policy $policy -Property $properties -Change $change
        $problems = @(Test-PSGPOPasswordPolicy -Policy $policy)
        if ($problems.Count) { throw [System.ArgumentException]::new($problems -join ' ') }
        $store = Get-PSGPOPasswordPolicyStore -Directory $directory
        $dn = 'CN={0},{1}' -f [GPOToolsDirectory]::EscapeRdnValue($name), $store.GetContainer()
    } catch {
        Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject $_ -TargetObject $name
        return
    }
    @{ Directory = $directory; DistinguishedName = $dn; Type = 'FineGrainedPasswordPolicy'; Name = $name; Class = 'msDS-PasswordSettings'; Guid = $null; Store = $store; Policy = $policy; Change = $change }
}

# Makes a PSO, then writes its other attributes; deleted again when these are refused, as nothing
# was made. Nothing is asked here.
function New-PSGPOPasswordPolicy {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the command that calls it asks first.')]
    param([Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet, [Parameter(Mandatory)] [hashtable]$Target, [switch]$PassThru)

    Invoke-PSGPOActiveDirectoryCommand -Cmdlet $Cmdlet -Target $Target -PassThru:$PassThru -Command {
        param($Target)
        $made = $Target.Store.NewPolicy($Target.Policy)
        if (-not (Test-PSGPOActiveDirectoryChange -Change $Target.Change)) { return }
        try { Set-PSGPOActiveDirectoryEntry -Target $Target -Change $Target.Change }
        catch {
            $refused = $_
            try {
                if ($made.ProtectedFromAccidentalDeletion) { $clear = $made.Clone(); $clear.ProtectedFromAccidentalDeletion = $false; $null = $Target.Store.SetPolicy($made, $clear) }
                $Target.Store.RemovePolicy($made)
            } catch { Write-Warning "The password policy $($Target.Name) was made without its other attributes, and is not deleted: $($_.Exception.GetBaseException().Message)" }
            throw $refused
        }
    }
}

# Applies a PSO to users and groups, or no longer, in one change of HGPM. The error of the command
# when one of them is not found: then nothing is changed.
function Set-PSGPOPasswordPolicySubject {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it ask first.')]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [Parameter(Mandatory)] [hashtable]$Target,
        [Parameter(Mandatory)] [PSGPOActiveDirectoryEntry[]]$Subject,
        [switch]$Remove,
        [switch]$PassThru
    )

    $Target.Subject = $Subject
    $Target.Remove = [bool]$Remove
    Invoke-PSGPOActiveDirectoryCommand -Cmdlet $Cmdlet -Target $Target -PassThru:$PassThru -Command {
        param($Target)
        $store = Get-PSGPOPasswordPolicyStore -Directory $Target.Directory
        $policy = Get-PSGPOPasswordPolicy -Store $store -DistinguishedName $Target.DistinguishedName
        $changed = $policy.Clone()
        foreach ($entry in $Target.Subject) {
            $dn = $entry.DistinguishedName
            if ($Target.Remove) { $null = $changed.AppliesTo.RemoveAll([Predicate[string]] { param($Each) [string]::Equals($Each, $dn, [System.StringComparison]::OrdinalIgnoreCase) }); continue }
            $classes = $entry.GetText('objectClass')
            $account = if ($classes -notcontains 'computer' -and @($classes | Where-Object { $_ -in 'user', 'group' }).Count) { $store.GetAccount($dn) }
            if (-not $account) { throw (New-PSGPOActiveDirectoryException -Type 'ADInvalidOperationException' -Message "A password policy applies to users and groups: $dn is neither.") }
            if ($account.Kind -eq 'Group' -and -not $store.PassesPasswordPolicy($account)) {
                $kind = if ($store.GroupRule -eq 'Security') { 'security groups that are not built in' } else { 'global security groups' }
                Write-Warning "The members of the group $($account.Name) do not get the password policy $($policy.Name): the domain controllers of this domain apply one through $kind."
            }
            if (-not $changed.AppliesDirectlyTo($dn)) { $changed.AppliesTo.Add($dn) }
        }
        if ($changed.AppliesTo.Count -ne $policy.AppliesTo.Count) { $null = $store.SetPolicy($policy, $changed) }
    }
}

# The PSO a user gets: as its domain controller says it (msDS-ResultantPSO), else as HGPM computes
# it. $null when it is the policy of the domain.
function Get-PSGPOAdResultantPasswordPolicy {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string]$DistinguishedName)

    $store = Get-PSGPOPasswordPolicyStore -Directory $Directory
    $account = $store.GetAccount($DistinguishedName)
    if (-not $account) { throw (New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message "Cannot find an object with identity: '$DistinguishedName' under: '$($Directory.Domain.DistinguishedName)'.") }
    $resultant = $store.GetServerResultant($account)
    if ($null -ne $resultant) { return $(if ("$resultant") { "$resultant" }) }
    $found = $store.FindPolicy((Resolve-PSGPOPasswordPolicy -Store $store -Account $account).AppliedPolicy)
    if ($found) { $found.DistinguishedName }
}

# The attributes of the head of a domain that Set-ADDefaultDomainPasswordPolicy changes, checked as
# HGPM checks a PSO: a target (Resolve-PSGPOActiveDirectoryTarget) with Change.
function Resolve-PSGPODomainPasswordPolicyChange {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet, [Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters, [Parameter(Mandatory)] [object]$Identity)

    try {
        $directory = Resolve-PSGPOActiveDirectoryDomain -BoundParameters $BoundParameters -Identity $Identity
        $dn = $directory.Domain.DistinguishedName
        $plan = New-PSGPOActiveDirectoryPlan -Directory $directory -Type DefaultDomainPasswordPolicy
        $entry = @(Search-PSGPOActiveDirectoryEntry -Directory $directory -SearchBase $dn -Scope Base -Attribute $plan.Attribute)[0]
        $current = ConvertTo-PSGPOActiveDirectoryObject -Entry $entry -Plan $plan -Directory $directory
        $target = New-PSGPOActiveDirectoryTarget -Directory $directory -Entry $entry -Type DefaultDomainPasswordPolicy
        $change = New-PSGPOActiveDirectoryChange
        # The policy as it would be, to check the settings together.
        $policy = [GPOToolsPasswordPolicy]::new()
        $policy.Name = 'Default domain password policy'
        $policy.Precedence = 1
        $properties = [long]"0$($entry.GetFirst('pwdProperties'))"
        $before = $properties
        foreach ($name in $script:PSGPOPasswordPolicySetting) {
            if ($name -eq 'Precedence') { continue }
            # Not given, or $null: as it is.
            if ($null -eq $BoundParameters[$name]) { if ($null -ne $current.$name) { $policy.$name = $current.$name }; continue }
            $value = $BoundParameters[$name]
            $policy.$name = $value
            $definition = Get-PSGPOActiveDirectoryProperty -Name $name -Type DefaultDomainPasswordPolicy
            if ($definition.Kind -eq 'Flag') { $properties = if ($value) { $properties -bor $definition.Bit } else { $properties -band -bnot $definition.Bit }; continue }
            if ($null -ne $current.$name -and $value -eq $current.$name) { continue }
            $change.Replace[$definition.Attribute] = [object[]]@($(if ($value -is [timespan]) { ConvertTo-PSGPODirectoryInterval -Value $value -ZeroIsNever:($name -in 'MaxPasswordAge', 'LockoutDuration') } else { "$value" }))
        }
        if ($properties -ne $before) { $change.Replace['pwdProperties'] = [object[]]@("$properties") }
        $problems = @(Test-PSGPOPasswordPolicy -Policy $policy)
        if ($problems.Count) { throw [System.ArgumentException]::new($problems -join ' ') }
        $target.Change = $change
    } catch {
        Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject $_ -TargetObject $Identity
        return
    }
    $target
}

# The password policy of a domain, as Get-ADDefaultDomainPasswordPolicy returns it.
function Get-PSGPODomainPasswordPolicy {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $plan = New-PSGPOActiveDirectoryPlan -Directory $Directory -Type DefaultDomainPasswordPolicy
    $entry = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $Directory.Domain.DistinguishedName -Scope Base -Attribute $plan.Attribute)[0]
    ConvertTo-PSGPOActiveDirectoryObject -Entry $entry -Plan $plan -Directory $Directory
}
