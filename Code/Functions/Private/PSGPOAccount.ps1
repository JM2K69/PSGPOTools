<#
    The actions of Active Directory Users and Computers on an account: Enable Account, Disable
    Account, Unlock, Reset Password. Written over LDAP to the domain controller the directory was
    read from (a ModifyRequest of the attributes concerned), then to the audit log; refused before
    by a directory read only and by the add-ons (GPOToolsDirectory.AssertWritable).

    A password goes in unicodePwd, between quotes, in UTF-16: the domain controller takes it only
    over an encrypted connection, as the sessions of HMAD are (Kerberos signed and sealed, or
    LDAPS), and checks it against the policy of the account (its PSO, else the policy of the
    domain). It is never written to a log: the audit log says that it was reset, and how.
#>

# The accounts (users, computers) of a directory whose DN, account name, user principal name or
# name is $Identity: one for a DN or an account name.
function Find-PSGPOLdapAccount {
    [CmdletBinding()]
    [OutputType([GPOToolsObject])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Identity
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        if ($Identity -match '^\w+=') {
            $entries = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Identity -Scope Base -Filter '(objectClass=user)' -AllowMissing `
                    -Attribute $script:PSGPOObjectAttribute -BinaryAttribute 'objectGUID', 'objectSid')
        } else {
            $name = ConvertTo-PSGPOLdapFilterValue -Value (($Identity -split '\\')[-1])
            $filter = "(&(objectClass=user)(|(sAMAccountName=$name)(sAMAccountName=$name`$)(userPrincipalName=$name)(cn=$name)))"
            $entries = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Directory.Domain.DistinguishedName -Scope Subtree -Filter $filter `
                    -Attribute $script:PSGPOObjectAttribute -BinaryAttribute 'objectGUID', 'objectSid' -First 50)
        }
    } finally {
        $connection.Dispose()
    }
    $found = @($entries | Where-Object { $_ } | ForEach-Object { ConvertTo-PSGPODirectoryObject -Entry $_ })
    $name = ($Identity -split '\\')[-1]
    # An account name is one account, a name may be several.
    $exact = @($found | Where-Object { [string]::Equals($_.SamAccountName, $name, [System.StringComparison]::OrdinalIgnoreCase) })
    if ($exact.Count -eq 1) { return $exact[0] }
    $found
}

# Writes the values of attributes of an object (each one replaced): a text or bytes.
function Invoke-PSGPOLdapModify {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $Connection,
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [Parameter(Mandatory)] [System.Collections.Specialized.OrderedDictionary]$Replace
    )

    $request = [System.DirectoryServices.Protocols.ModifyRequest]::new()
    $request.DistinguishedName = $DistinguishedName
    foreach ($name in $Replace.Keys) {
        $modification = [System.DirectoryServices.Protocols.DirectoryAttributeModification]::new()
        $modification.Name = $name
        $modification.Operation = [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Replace
        $value = $Replace[$name]
        if ($value -is [byte[]]) { [void]$modification.Add([byte[]]$value) } else { [void]$modification.Add([string]$value) }
        [void]$request.Modifications.Add($modification)
    }
    Send-PSGPOLdapChange -Connection $Connection -Request $request
}

# Why the domain controller refused a change, with what it means.
function Get-PSGPOLdapChangeErrorMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.ErrorRecord]$ErrorRecord,
        # What was refused: "The password of Alice Martin"
        [Parameter(Mandatory)] [string]$Change,
        [GPOToolsLdapDirectory]$Directory
    )

    $base = $ErrorRecord.Exception.GetBaseException()
    $response = if ($base.PSObject.Properties['Response']) { $base.Response }
    $code = if ($response) { "$($response.ResultCode)" }
    $detail = if ($response -and "$($response.ErrorMessage)".Trim()) { "$($response.ErrorMessage)".Trim() } else { $base.Message }
    # Samba 4.25 refuses a password the policy does not take as something it does not make: the
    # error of Windows in its message (0000052D, ERROR_PASSWORD_RESTRICTION) says which it is.
    if ($code -eq 'UnwillingToPerform' -and $detail -match '\b0000052D\b') { $code = 'ConstraintViolation' }
    $hint = switch ($code) {
        'ConstraintViolation' { 'a value does not meet the rules of the domain (for a password: the length, the complexity, the history or the minimum age of the policy of the account)' }
        'InsufficientAccessRights' { "the account $(if ($Directory -and $Directory.Account) { $Directory.Account } else { 'of the console' }) has not the right to make it" }
        'UnwillingToPerform' { 'the domain controller does not make it (a password needs an encrypted connection: Kerberos, or -UseSsl)' }
        'NoSuchObject' { 'the object is no longer in the directory' }
        default { $null }
    }
    if ($hint) { "$Change was refused: $hint. $detail" } else { "$Change was refused: $detail" }
}

# Enables or disables an account on the domain controller: ACCOUNTDISABLE of its
# userAccountControl as the domain has it now. Returns the userAccountControl written.
function Write-PSGPOLdapAccountEnabled {
    [CmdletBinding()]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsObject]$Account,
        [Parameter(Mandatory)] [bool]$Enabled
    )

    $action = if ($Enabled) { 'EnableAccount' } else { 'DisableAccount' }
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $entry = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Account.DistinguishedName -Scope Base -Attribute 'userAccountControl' -AllowMissing
        if (-not $entry) { throw "$($Account.DistinguishedName) is not in the directory." }
        $before = [int](Get-PSGPOLdapValue $entry 'userAccountControl')
        $after = if ($Enabled) { $before -band -bnot 0x2 } else { $before -bor 0x2 }
        if ($after -ne $before) {
            Invoke-PSGPOLdapModify -Connection $connection -DistinguishedName $Account.DistinguishedName -Replace ([ordered]@{ userAccountControl = "$after" })
        }
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "$action of $($Account.DistinguishedName) on $($Directory.Server) failed." -ErrorRecord $_
        throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change "$(if ($Enabled) { 'Enabling' } else { 'Disabling' }) $($Account.Name)" -Directory $Directory)
    } finally {
        $connection.Dispose()
    }
    if ($after -ne $before) {
        Write-PSGPOAuditEntry -Directory $Directory -Action $action -Target $Account.DistinguishedName -ObjectClass $Account.ObjectClass -ObjectName $Account.Name `
            -Details ([ordered]@{ UserAccountControl = [ordered]@{ Before = $before; After = $after } })
    }
    $after
}

# Unlocks a user on the domain controller: its lockoutTime set to 0.
function Write-PSGPOLdapAccountUnlock {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsObject]$Account
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        Invoke-PSGPOLdapModify -Connection $connection -DistinguishedName $Account.DistinguishedName -Replace ([ordered]@{ lockoutTime = '0' })
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "UnlockAccount of $($Account.DistinguishedName) on $($Directory.Server) failed." -ErrorRecord $_
        throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change "Unlocking $($Account.Name)" -Directory $Directory)
    } finally {
        $connection.Dispose()
    }
    Write-PSGPOAuditEntry -Directory $Directory -Action 'UnlockAccount' -Target $Account.DistinguishedName -ObjectClass $Account.ObjectClass -ObjectName $Account.Name
}

# Resets the password of a user on the domain controller, in one request: unicodePwd, and
# pwdLastSet set to 0 (to change at the next logon) and lockoutTime to 0 (unlocked) when asked.
# Refused as a whole when the password does not meet the policy of the account.
function Write-PSGPOLdapAccountPassword {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsObject]$Account,
        [Parameter(Mandatory)] [securestring]$Password,
        [bool]$MustChange,
        [bool]$Unlock
    )

    $bytes = [System.Text.Encoding]::Unicode.GetBytes('"' + [System.Net.NetworkCredential]::new('', $Password).Password + '"')
    $values = [ordered]@{ unicodePwd = $bytes }
    if ($MustChange) { $values.pwdLastSet = '0' }
    if ($Unlock) { $values.lockoutTime = '0' }
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        Invoke-PSGPOLdapModify -Connection $connection -DistinguishedName $Account.DistinguishedName -Replace $values
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "ResetPassword of $($Account.DistinguishedName) on $($Directory.Server) failed." -ErrorRecord $_
        throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change "The password of $($Account.Name)" -Directory $Directory)
    } finally {
        [Array]::Clear($bytes, 0, $bytes.Length)
        $connection.Dispose()
    }
    Write-PSGPOAuditEntry -Directory $Directory -Action 'ResetPassword' -Target $Account.DistinguishedName -ObjectClass $Account.ObjectClass -ObjectName $Account.Name `
        -Details ([ordered]@{ MustChangePassword = $MustChange; Unlocked = $Unlock })
}

# The password policy that applies to an account: its PSO, else the policy of the domain (also
# when its PSO cannot be read, or the account is not a user the policies know).
function Get-PSGPOAccountPasswordPolicy {
    [CmdletBinding()]
    [OutputType([GPOToolsPasswordPolicy])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsObject]$Account
    )

    $store = Get-PSGPOPasswordPolicyStore -Directory $Directory
    # In memory, the accounts and their groups as the directory has them now.
    if ($store -isnot [GPOToolsLdapPasswordPolicyStore]) { $store.Refresh() }
    $known = $store.GetAccount($Account.DistinguishedName)
    if (-not $known) { return $store.DomainPolicy }
    $resultant = Resolve-PSGPOPasswordPolicy -Store $store -Account $known
    if ($resultant.Settings) { return $resultant.Settings }
    $store.DomainPolicy
}

# In memory, a password is checked as a domain controller would: the length and the complexity of
# the policy of the account (at least three of uppercase letters, lowercase letters, digits and
# symbols, and not its account name nor a part of its name).
function Assert-PSGPOMemoryPassword {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsObject]$Account,
        [Parameter(Mandatory)] [securestring]$Password
    )

    $policy = Get-PSGPOAccountPasswordPolicy -Directory $Directory -Account $Account
    $text = [System.Net.NetworkCredential]::new('', $Password).Password
    if ($text.Length -lt $policy.MinPasswordLength) {
        throw "The password of $($Account.Name) was refused: the policy '$($policy.Name)' of the account asks $($policy.MinPasswordLength) characters at least."
    }
    if (-not $policy.ComplexityEnabled) { return }
    $classes = @('\p{Lu}', '\p{Ll}', '\d', '[^\p{L}\d]' | Where-Object { $text -cmatch $_ }).Count
    $names = @($Account.SamAccountName, $Account.Name) + @(if ($Account -is [GPOToolsUser]) { $Account.DisplayName })
    if ($classes -lt 3 -or (Test-PSGPOPasswordNamePart -Text $text -NamePart (Get-PSGPOAccountNamePart -AccountName $names))) {
        throw "The password of $($Account.Name) was refused: the policy '$($policy.Name)' of the account asks three of uppercase letters, lowercase letters, digits and symbols, and not a name of the account."
    }
}

# The directory of a command: the one given (-Directory), else the domain read (-Server,
# -Credential, -UseSsl, else the domain of the computer).
function Resolve-PSGPOCommandDirectory {
    [CmdletBinding()]
    [OutputType([GPOToolsDirectory])]
    param(
        [AllowNull()] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [hashtable]$BoundParameters
    )

    if ($Directory) { return $Directory }
    $read = @{}
    foreach ($name in 'Server', 'Credential', 'UseSsl') { if ($BoundParameters.ContainsKey($name)) { $read[$name] = $BoundParameters[$name] } }
    Get-PSGPODirectory @read -SkipGpo -ErrorAction Stop
}
