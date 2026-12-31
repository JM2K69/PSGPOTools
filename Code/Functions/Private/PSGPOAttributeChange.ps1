<#
    The attributes of an object changed, as its property pages and the Attribute Editor of Active
    Directory Users and Computers change them: Replace (an attribute and its new values; none: it is
    cleared), Add and Remove (values added to, or removed from, an attribute of several values).
    Over LDAP, one modify request, the domain controller checking each value (its syntax, the rights
    of the account, a name used twice); in memory, the properties of the object, else attributes of
    its own. Each change is asked first to the add-ons, then written to the audit log
    (SetAttributes): the attributes changed, their values before and after.
#>

# The attributes never changed here: those the domain controller keeps (its identity, its name: a
# rename; its groups: their members; when it changed), and the passwords (Set-PSGPOAccountPassword,
# the LAPS page).
$script:PSGPOSystemAttribute = @(
    'objectGUID', 'objectSid', 'objectClass', 'objectCategory', 'distinguishedName', 'name', 'cn', 'ou', 'dc', 'instanceType', 'nTSecurityDescriptor',
    'whenCreated', 'whenChanged', 'uSNCreated', 'uSNChanged', 'memberOf', 'canonicalName', 'dSCorePropagationData', 'sAMAccountType', 'isCriticalSystemObject',
    'lastLogon', 'lastLogoff', 'lastLogonTimestamp', 'logonCount', 'badPwdCount', 'badPasswordTime', 'directReports', 'allowedAttributes', 'allowedAttributesEffective',
    'allowedChildClasses', 'allowedChildClassesEffective', 'msDS-User-Account-Control-Computed', 'tokenGroups', 'unicodePwd', 'userPassword', 'dBCSPwd', 'ntPwdHistory',
    'lmPwdHistory', 'supplementalCredentials', 'objectVersion', 'systemFlags'
)

# Why an attribute is not changed here; nothing when it can be.
function Test-PSGPOAttributeChangeable {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Name)

    if ($Name -in 'unicodePwd', 'userPassword', 'dBCSPwd') { return "'$Name' is a password: Set-PSGPOAccountPassword (Reset Password) changes it." }
    if ($Name -in 'name', 'cn', 'ou', 'distinguishedName') { return "'$Name' is the name of the object: Rename-PSGPOObject (Rename) changes it." }
    if ($Name -eq 'memberOf') { return "'memberOf' is kept by the domain controller from the members of the groups: Add-PSGPOGroupMember changes it." }
    if ($Name -in $script:PSGPOLapsSecretAttribute) { return "'$Name' holds a LAPS password: its client writes it." }
    if ($Name -in $script:PSGPOSystemAttribute) { return "'$Name' is kept by the domain controller." }
    $null
}

# The values an attribute will have: Replace gives them; Add and Remove change those it has.
function Get-PSGPOAttributeChange {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)] [System.Collections.Generic.Dictionary[string, object[]]]$Current,
        [hashtable]$Replace = @{},
        [hashtable]$Add = @{},
        [hashtable]$Remove = @{}
    )

    $after = [ordered]@{}
    $values = { param($Value) , [string[]]@(@($Value) | Where-Object { $null -ne $_ -and "$_" -ne '' } | ForEach-Object { "$_" }) }
    foreach ($name in @($Replace.Keys) + @($Add.Keys) + @($Remove.Keys) | Select-Object -Unique) {
        $problem = Test-PSGPOAttributeChangeable -Name $name
        if ($problem) { throw $problem }
    }
    foreach ($name in $Replace.Keys) { $after[$name] = & $values $Replace[$name] }
    foreach ($name in $Add.Keys) {
        $now = if ($after.Contains($name)) { $after[$name] } elseif ($Current.ContainsKey($name)) { & $values $Current[$name] }
        # An attribute without a value yet: an empty array, unrolled, is nothing.
        if ($null -eq $now) { $now = [string[]]@() }
        $list = [System.Collections.Generic.List[string]]::new([string[]]$now)
        foreach ($value in (& $values $Add[$name])) { if (-not @($list | Where-Object { [string]::Equals($_, $value, [System.StringComparison]::OrdinalIgnoreCase) }).Count) { $list.Add($value) } }
        $after[$name] = $list.ToArray()
    }
    foreach ($name in $Remove.Keys) {
        $now = if ($after.Contains($name)) { $after[$name] } elseif ($Current.ContainsKey($name)) { & $values $Current[$name] }
        if ($null -eq $now) { $now = [string[]]@() }
        $gone = & $values $Remove[$name]
        $after[$name] = [string[]]@($now | Where-Object { $value = $_; -not @($gone | Where-Object { [string]::Equals($_, $value, [System.StringComparison]::OrdinalIgnoreCase) }).Count })
    }
    $after
}

# The details of a change of attributes for the audit log: each attribute, its values before and
# after.
function Get-PSGPOAttributeAuditDetail {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)] [System.Collections.Generic.Dictionary[string, object[]]]$Current, [Parameter(Mandatory)] [System.Collections.IDictionary]$After)

    $details = [ordered]@{}
    foreach ($name in $After.Keys) {
        $details[$name] = [ordered]@{ Before = @(if ($Current.ContainsKey($name)) { $Current[$name] | ForEach-Object { "$_" } }) -join '; '; After = @($After[$name]) -join '; ' }
    }
    $details
}

# The attributes of an object of a directory in memory changed: the properties they are (its
# names, its account, its control flags), else attributes of its own; refused as a domain
# controller would (an account name or a logon name used twice).
function Set-PSGPOMemoryAttribute {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [hashtable]$Replace = @{},
        [hashtable]$Add = @{},
        [hashtable]$Remove = @{}
    )

    $current = $Directory.ReadAttributes($Item.DistinguishedName)
    $after = Get-PSGPOAttributeChange -Current $current -Replace $Replace -Add $Add -Remove $Remove
    # An entry of the configuration, of the schema or of an application partition: the entry kept
    # in memory changed, its new values replacing the old ones.
    if ($null -ne $Directory.MemoryEntries -and $Directory.MemoryEntries.ContainsKey($Item.DistinguishedName)) {
        $values = [ordered]@{}
        foreach ($name in $after.Keys) { $values[$name] = [string[]]@($after[$name]) }
        Set-PSGPOMemoryEntryChange -Directory $Directory -Change ([hashtable[]]@(New-PSGPOEntryChange -Kind Modify -DistinguishedName $Item.DistinguishedName -Replace $values))
        $Directory.ReplicationTopology = $null
        Write-PSGPOAuditEntry -Directory $Directory -Action 'SetAttributes' -Target $Item.DistinguishedName -ObjectClass $Directory.MemoryEntries[$Item.DistinguishedName].ObjectClass -ObjectName $Item.Name -Details (Get-PSGPOAttributeAuditDetail -Current $current -After $after)
        return
    }
    foreach ($name in $after.Keys) {
        $value = @($after[$name])
        if ($name -in 'sAMAccountName', 'userPrincipalName' -and $value.Count) {
            foreach ($list in @(if ($Directory.MemoryObjects) { $Directory.MemoryObjects.Values })) {
                foreach ($object in $list) {
                    if ([object]::ReferenceEquals($object, $Item) -or -not $object.PSObject.Properties[$(if ($name -eq 'sAMAccountName') { 'SamAccountName' } else { 'UserPrincipalName' })]) { continue }
                    $other = if ($name -eq 'sAMAccountName') { $object.SamAccountName } else { $object.UserPrincipalName }
                    if ([string]::Equals($other, $value[0], [System.StringComparison]::OrdinalIgnoreCase)) { throw "The $name '$($value[0])' is the one of $($object.Name) already." }
                }
            }
        }
        if ($name -in 'userAccountControl', 'pwdLastSet', 'lockoutTime', 'accountExpires' -and $value.Count -and -not ($value[0] -match '^-?\d+$')) { throw "The value of $name is a number, not '$($value[0])'." }
    }
    # The attributes that are properties of the object, else of its own.
    $properties = @{ description = 'Description'; displayName = 'DisplayName'; givenName = 'GivenName'; sn = 'Surname'; mail = 'Mail'; sAMAccountName = 'SamAccountName'; userPrincipalName = 'UserPrincipalName'; managedBy = 'ManagedBy'; dNSHostName = 'DnsHostName'; operatingSystem = 'OperatingSystem'; operatingSystemVersion = 'OperatingSystemVersion' }
    if ($null -eq $Item.MemoryAttributes) { $Item.MemoryAttributes = @{} }
    foreach ($name in $after.Keys) {
        $value = @($after[$name])
        $property = $properties[$name]
        if ($property -and $Item.PSObject.Properties[$property]) { $Item.$property = $(if ($value.Count) { $value[0] } else { $null }); continue }
        if ($name -eq 'userAccountControl' -and $Item.PSObject.Properties['UserAccountControl']) {
            $control = if ($value.Count) { [int]$value[0] } else { 0 }
            $Item.UserAccountControl = $control
            if ($Item.PSObject.Properties['IsDisabled']) { $Item.IsDisabled = ($control -band 0x2) -ne 0 }
            if ($Item.PSObject.Properties['PasswordNeverExpires']) { $Item.PasswordNeverExpires = ($control -band 0x10000) -ne 0 }
            continue
        }
        if ($name -eq 'lockoutTime' -and $Item.PSObject.Properties['LockoutTime']) {
            $Item.LockoutTime = if ($value.Count -and [long]$value[0] -gt 0) { [datetime]::FromFileTimeUtc([long]$value[0]) } else { $null }
            continue
        }
        if ($name -eq 'pwdLastSet' -and $Item.PSObject.Properties['PasswordLastSet']) {
            # -1: now, as a domain controller writes it; 0: to change at the next logon.
            $Item.PasswordLastSet = if ($value.Count -and [long]$value[0] -eq -1) { [datetime]::UtcNow } elseif ($value.Count -and [long]$value[0] -gt 0) { [datetime]::FromFileTimeUtc([long]$value[0]) } else { $null }
            $Item.MemoryAttributes[$name] = [string[]]@(if ($value.Count -and [long]$value[0] -eq -1) { "$([datetime]::UtcNow.ToFileTimeUtc())" } else { $value })
            continue
        }
        $Item.MemoryAttributes[$name] = [string[]]$value
    }
    Write-PSGPOAuditEntry -Directory $Directory -Action 'SetAttributes' -Target $Item.DistinguishedName -ObjectClass (Get-PSGPOItemClass -Item $Item) -ObjectName $Item.Name -Details (Get-PSGPOAttributeAuditDetail -Current $current -After $after)
}

# The attributes of an object over LDAP changed in one modify request (Replace, Add, Delete of
# values), then the audit log; why the domain controller refused it, in words.
function Set-PSGPOLdapAttribute {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Item,
        [hashtable]$Replace = @{},
        [hashtable]$Add = @{},
        [hashtable]$Remove = @{}
    )

    $current = $Directory.ReadAttributes($Item.DistinguishedName)
    $after = Get-PSGPOAttributeChange -Current $current -Replace $Replace -Add $Add -Remove $Remove
    $request = [System.DirectoryServices.Protocols.ModifyRequest]::new()
    $request.DistinguishedName = $Item.DistinguishedName
    # Each operation a pair, added one by one: an array of one pair per line in @() is flattened.
    $operations = [System.Collections.Generic.List[object[]]]::new()
    $operations.Add([object[]]@($Replace, [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Replace))
    $operations.Add([object[]]@($Add, [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Add))
    $operations.Add([object[]]@($Remove, [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Delete))
    foreach ($operation in $operations) {
        foreach ($name in $operation[0].Keys) {
            $modification = [System.DirectoryServices.Protocols.DirectoryAttributeModification]::new()
            $modification.Name = $name
            $modification.Operation = $operation[1]
            # Replace without a value clears the attribute.
            foreach ($value in @($operation[0][$name] | Where-Object { $null -ne $_ -and "$_" -ne '' })) { [void]$modification.Add([string]$value) }
            if ($operation[1] -ne [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Replace -and -not $modification.Count) { continue }
            # Clearing an attribute that has no value: nothing to send.
            if ($operation[1] -eq [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Replace -and -not $modification.Count -and -not $current.ContainsKey($name)) { continue }
            [void]$request.Modifications.Add($modification)
        }
    }
    if (-not $request.Modifications.Count) { return }
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        Send-PSGPOLdapChange -Connection $connection -Request $request
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The attributes of $($Item.DistinguishedName) cannot be changed on $($Directory.Server)." -ErrorRecord $_
        $base = $_.Exception.GetBaseException()
        if ($base.PSObject.Properties['Response'] -and $base.Response) { throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change "The change of $($Item.Name) ($(@($after.Keys) -join ', '))" -Directory $Directory) }
        throw
    } finally {
        $connection.Dispose()
    }
    Write-PSGPOAuditEntry -Directory $Directory -Action 'SetAttributes' -Target $Item.DistinguishedName -ObjectClass (Get-PSGPOItemClass -Item $Item) -ObjectName $Item.Name -Details (Get-PSGPOAttributeAuditDetail -Current $current -After $after)
}
