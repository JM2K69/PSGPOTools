<#
    The forms of HMAD that Forms.json can change, and their fields (Get-PSGPOForm shows them).

    A form: Name (its name in Forms.json), Title, Mode (New: an object is made; Edit: one is
    changed; Both; Action: something is done, without values of its own), Class (any attribute of this class of objects can be added to the form),
    Fields. A field: Name (the attribute it writes, or a name for the others), IsAttribute, Label
    (the English text of the window, without its colon), Kind, Control (the name of its control in
    the window), and:
        With       the names of the controls hidden with it
        LabelName  the name of its label, when the window changes its text, or when it is not the text before
                   the control; LabelVaries: the window writes another text by what is chosen
        NoLabel    the window has no label for it: one is added when the form gives it one
        Values     what a choice or radio buttons give, in the order of the window: the same names
                   whatever its language; Buttons: the name of each radio button. A list the window
                   makes (the Starter GPOs of the domain) has no Values: its names are in the Tag of
                   the control when it shows translated texts
        Needed     the form cannot do without a value: hidden only with a default
        Filled     the window fills it from the others (the full name, the logon name before
                   Windows 2000): hidden or read only, it still has a value

    Kind: Text, Number, Check, Choice (a drop-down list), Radio, Password (never given to a
    command), Reference (an object chosen, its DN), Date, Values (an attribute of several values, one
    a line), Other (its label, and whether it is shown, only).

    The properties of the objects of the directory and the items of the Group Policy Preferences
    are windows made from a model: their fields come from it. A test compares this file with the
    windows.
#>

$script:PSGPOFormCatalog = $null

# A field of the catalog. An attribute: -Attribute.
function New-PSGPOFormField {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Makes an object in memory.')]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory, Position = 0)] [string]$Name,
        [Parameter(Mandatory, Position = 1)] [AllowEmptyString()] [string]$Label,
        [Parameter(Mandatory, Position = 2)] [ValidateSet('Text', 'Number', 'Check', 'Choice', 'Radio', 'Password', 'Reference', 'Date', 'Values', 'Other')] [string]$Kind,
        [Parameter(Position = 3)] [string]$Control,
        [Parameter(Position = 4)] [hashtable]$More = @{},
        [switch]$Attribute
    )

    $field = @{ Name = $Name; Label = $Label; Kind = $Kind; Control = $Control; IsAttribute = [bool]$Attribute; With = @(); LabelName = ''; LabelVaries = $false; NoLabel = $false; Values = @(); Buttons = @(); Needed = $false; Filled = $false; EditOnly = $false; Page = '' }
    foreach ($key in $More.Keys) { $field[$key] = $More[$key] }
    $field
}

# The fields of the password settings: the same form in the two windows that edit them, where the
# names of the controls begin with $Prefix or not.
function Get-PSGPOFormPasswordSettingField {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string]$Prefix)

    $of = { param([string]$Control) if ($Prefix) { $Prefix + $Control.Substring(0, 1).ToUpperInvariant() + $Control.Substring(1) } else { $Control } }
    New-PSGPOFormField name 'Name' Text (& $of 'nameTextBox') @{ Needed = $true }
    New-PSGPOFormField precedence 'Precedence' Number (& $of 'precedenceUpDown') @{ Needed = $true }
    New-PSGPOFormField enforceLength 'Enforce minimum password length' Check (& $of 'enforceLengthCheckBox')
    New-PSGPOFormField minimumLength 'Minimum password length (characters)' Number (& $of 'minLengthUpDown')
    New-PSGPOFormField enforceHistory 'Enforce password history' Check (& $of 'enforceHistoryCheckBox')
    New-PSGPOFormField historyCount 'Number of passwords remembered' Number (& $of 'historyUpDown')
    New-PSGPOFormField complexity 'Password must meet complexity requirements' Check (& $of 'complexityCheckBox')
    New-PSGPOFormField reversibleEncryption 'Store password using reversible encryption' Check (& $of 'reversibleCheckBox')
    New-PSGPOFormField protected 'Protect from accidental deletion' Check (& $of 'protectCheckBox')
    New-PSGPOFormField description 'Description' Text (& $of 'descriptionTextBox')
    New-PSGPOFormField enforceMinimumAge 'Enforce minimum password age' Check (& $of 'enforceMinAgeCheckBox')
    New-PSGPOFormField minimumAge 'User cannot change the password within (days)' Number (& $of 'minAgeUpDown')
    New-PSGPOFormField enforceMaximumAge 'Enforce maximum password age' Check (& $of 'enforceMaxAgeCheckBox')
    New-PSGPOFormField maximumAge 'User must change the password after (days)' Number (& $of 'maxAgeUpDown')
    New-PSGPOFormField enforceLockout 'Enforce account lockout policy' Check (& $of 'enforceLockoutCheckBox')
    New-PSGPOFormField lockoutThreshold 'Number of failed logon attempts allowed' Number (& $of 'thresholdUpDown')
    New-PSGPOFormField lockoutObservation 'Reset failed logon attempts count after (mins)' Number (& $of 'observationUpDown')
    New-PSGPOFormField lockoutDuration 'For a duration of (mins)' Number (& $of 'durationUpDown') @{ LabelName = (& $of 'lockForDurationRadio'); With = @((& $of 'lockForDurationRadio'), (& $of 'lockUntilUnlockRadio')) }
}

# The conditions of a policy of the DHCP, as its window names them.
$script:PSGPOFormPolicyLabel = @{
    VendorClass = 'Vendor Class'; UserClass = 'User Class'; MacAddress = 'MAC Address'; ClientId = 'Client Identifier'; Fqdn = 'Fully Qualified Domain Name'
    RelayAgent = 'Relay Agent Information'; CircuitId = 'Agent Circuit ID'; RemoteId = 'Agent Remote ID'; SubscriberId = 'Subscriber ID'
}

# The names of the options of an account on its Account page, by their text in the window.
$script:PSGPOFormFlagName = @{
    'Unlock account. This account is currently locked out' = 'unlockAccount'
    'User must change password at next logon' = 'mustChangePassword'
    'Password never expires' = 'passwordNeverExpires'
    'Store password using reversible encryption' = 'reversibleEncryption'
    'Account is disabled' = 'accountDisabled'
    'Smart card is required for interactive logon' = 'smartCardRequired'
    'Account is sensitive and cannot be delegated' = 'notDelegated'
    'Do not require Kerberos preauthentication' = 'noPreauthentication'
}

# The fields of the properties of an object of $Class, from the pages of the window
# (New-PSGPOPropertyPage): those that say their attribute, and the options of the account.
function Get-PSGPOFormPropertyField {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [string]$Class)

    $attributes = [System.Collections.Generic.Dictionary[string, object[]]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $attributes['objectClass'] = [object[]]@($(if ($Class -eq 'computer') { 'user', 'computer' } else { $Class }))
    foreach ($page in @(New-PSGPOPropertyPage -Attributes $attributes -DomainName 'contoso.com')) {
        if ($page.Name -eq 'Attributes') { continue }
        foreach ($field in $page.Fields) { ConvertTo-PSGPOFormPropertyField -Field $field -Page $page.Name }
    }
}

# A field of a page of the properties as a field of the catalog; nothing when it only shows
# something (the times of the object, its SID...).
function ConvertTo-PSGPOFormPropertyField {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsPropertyField]$Field, [Parameter(Mandatory)] [string]$Page)

    if (-not $Field.Attribute) { return }
    if ($Field.IsFlag) {
        if (-not $script:PSGPOFormFlagName.ContainsKey($Field.Label)) { return }
        return New-PSGPOFormField $script:PSGPOFormFlagName[$Field.Label] $Field.Label Check '' @{ Page = $Page }
    }
    $kind = switch ($Field.Kind) { 'Expires' { 'Date' } 'Reference' { 'Reference' } 'Values' { 'Values' } default { 'Text' } }
    New-PSGPOFormField $Field.Attribute $Field.Label $kind '' @{ Page = $Page } -Attribute
}

# The forms of the items of the Group Policy Preferences, from their catalog (Resources/
# Preferences.json): Preference and the name of the element of the item (PreferenceRegistry).
function Get-PSGPOFormPreferenceCatalog {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($extension in @(Get-PSGPOPreferenceCatalog)) {
        foreach ($type in @($extension.Items)) {
            if (-not $type.Properties -or $type.IsCollection -or -not $seen.Add("$($type.Element)")) { continue }
            $fields = @(foreach ($property in @($type.Properties)) {
                    $label = "$($property.Label)"
                    switch ($property.Type) {
                        'Action' { New-PSGPOFormField $property.Name $label Choice $property.Name @{ Values = @('Create', 'Replace', 'Update', 'Delete') } }
                        'Bool' { New-PSGPOFormField $property.Name $label Check $property.Name }
                        # The names of the file, whatever the language; (none) is the empty one.
                        'Choice' { New-PSGPOFormField $property.Name $label Choice $property.Name @{ Values = [string[]]@($property.Choices | ForEach-Object { if ($_) { $_ } else { '(none)' } }) } }
                        'Password' { }
                        'Xml' { New-PSGPOFormField $property.Name $label Other $property.Name }
                        'Members' { New-PSGPOFormField $property.Name $label Other $property.Name @{ With = @("$($property.Name)Picker", "$($property.Name)Add") } }
                        default { New-PSGPOFormField $property.Name $label Text $property.Name @{ Needed = [bool]$property.Required } }
                    }
                }
                New-PSGPOFormField bypassErrors 'Continue processing the other items of this type after an error' Check 'bypassErrors'
                New-PSGPOFormField userContext "Run in the logged-on user's security context" Check 'userContext'
                New-PSGPOFormField removePolicy 'Remove this item when it is no longer applied' Check 'removePolicy'
                New-PSGPOFormField desc 'Description' Text 'desc')
            @{ Name = "Preference$($type.Element)"; Title = "Preferences - $($type.Label)"; Mode = 'Both'; Class = ''; Fields = $fields }
        }
    }
}

# The forms, by their name whatever its case, made once.
function Get-PSGPOFormCatalog {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param()

    if ($script:PSGPOFormCatalog) { return $script:PSGPOFormCatalog }
    $catalog = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::OrdinalIgnoreCase)
    $add = {
        param([string]$Name, [string]$Title, [string]$Mode, [string]$Class, [object[]]$Fields)
        $catalog[$Name] = @{ Name = $Name; Title = $Title; Mode = $Mode; Class = $Class; Fields = [hashtable[]]@($Fields) }
    }

    # The users and computers.
    $password = @{ With = @('newConfirmTextBox', 'newPasswordButtonPanel') }
    & $add 'NewUser' 'New Object - User' 'New' 'user' @(
        New-PSGPOFormField givenName 'First name' Text 'newFirstNameTextBox' -Attribute
        New-PSGPOFormField sn 'Last name' Text 'newLastNameTextBox' -Attribute
        New-PSGPOFormField cn 'Full name' Text 'newFullNameTextBox' @{ Filled = $true } -Attribute
        New-PSGPOFormField userPrincipalName 'User logon name' Text 'newLogonTextBox' @{ With = @('newSuffixTextBlock') } -Attribute
        New-PSGPOFormField sAMAccountName 'User logon name (pre-Windows 2000)' Text 'newSamTextBox' @{ Filled = $true; LabelName = 'newSamLabel'; With = @('newSamPrefixTextBlock') } -Attribute
        New-PSGPOFormField password 'Password' Password 'newPasswordTextBox' $password
        New-PSGPOFormField mustChangePassword 'User must change password at next logon' Check 'newMustChangeCheckBox'
        New-PSGPOFormField passwordNeverExpires 'Password never expires' Check 'newNeverExpiresCheckBox'
        New-PSGPOFormField accountDisabled 'Account is disabled' Check 'newDisabledCheckBox'
    )
    & $add 'NewGroup' 'New Object - Group' 'New' 'group' @(
        New-PSGPOFormField cn 'Group name' Text 'newGroupNameTextBox' @{ Needed = $true } -Attribute
        New-PSGPOFormField sAMAccountName 'Group name (pre-Windows 2000)' Text 'newGroupSamTextBox' @{ Filled = $true } -Attribute
        New-PSGPOFormField groupScope 'Group scope' Radio 'newScopeGlobalRadio' @{ Values = @('DomainLocal', 'Global', 'Universal'); Buttons = @('newScopeDomainLocalRadio', 'newScopeGlobalRadio', 'newScopeUniversalRadio') }
        New-PSGPOFormField groupType 'Group type' Radio 'newTypeSecurityRadio' @{ Values = @('Security', 'Distribution'); Buttons = @('newTypeSecurityRadio', 'newTypeDistributionRadio') }
    )
    & $add 'NewComputer' 'New Object - Computer' 'New' 'computer' @(
        New-PSGPOFormField cn 'Computer name' Text 'newComputerNameTextBox' @{ Needed = $true } -Attribute
        New-PSGPOFormField sAMAccountName 'Computer name (pre-Windows 2000)' Text 'newComputerSamTextBox' @{ Filled = $true } -Attribute
    )
    & $add 'NewContact' 'New Object - Contact' 'New' 'contact' @(
        New-PSGPOFormField givenName 'First name' Text 'newContactFirstTextBox' -Attribute
        New-PSGPOFormField sn 'Last name' Text 'newContactLastTextBox' -Attribute
        New-PSGPOFormField cn 'Full name' Text 'newContactFullTextBox' @{ Filled = $true } -Attribute
        New-PSGPOFormField displayName 'Display name' Text 'newContactDisplayTextBox' @{ Filled = $true } -Attribute
    )
    & $add 'NewOrganizationalUnit' 'New Object - Organizational unit' 'New' 'organizationalUnit' @(
        New-PSGPOFormField ou 'Name' Text 'newUnitNameTextBox' @{ Needed = $true } -Attribute
        New-PSGPOFormField protected 'Protect container from accidental deletion' Check 'newUnitProtectCheckBox'
    )
    foreach ($kind in @(@('User', 'user'), @('Group', 'group'), @('Computer', 'computer'), @('Contact', 'contact'), @('OrganizationalUnit', 'organizationalUnit'))) {
        & $add "$($kind[0])Properties" "Properties - $(if ($kind[0] -eq 'OrganizationalUnit') { 'Organizational unit' } else { $kind[0] })" 'Edit' $kind[1] @(Get-PSGPOFormPropertyField -Class $kind[1])
    }
    & $add 'ResetPassword' 'Reset Password' 'Action' '' @(
        New-PSGPOFormField password 'New password' Password 'resetPasswordTextBox' @{ With = @('resetConfirmTextBox'); Needed = $true }
        New-PSGPOFormField mustChangePassword 'User must change password at next logon' Check 'resetMustChangeCheckBox'
        New-PSGPOFormField unlockAccount "Unlock the user's account" Check 'resetUnlockCheckBox' @{ With = @('resetLockoutTextBlock') }
    )
    & $add 'RenameObject' 'Rename' 'Edit' '' @(
        New-PSGPOFormField name 'New name' Text 'actionNameTextBox' @{ NoLabel = $true; Needed = $true }
    )
    & $add 'NewDirectoryEntry' 'AD editor - New Object' 'New' '' @(
        New-PSGPOFormField class 'Class' Choice 'newEntryClassComboBox' @{ Needed = $true }
        New-PSGPOFormField name 'Value' Text 'newEntryNameTextBox' @{ LabelName = 'newEntryNameLabel'; LabelVaries = $true; Needed = $true }
    )
    & $add 'DelegationRole' 'Delegation role' 'Both' '' @(
        New-PSGPOFormField name 'Name' Text 'roleNameTextBox' @{ Needed = $true }
        New-PSGPOFormField description 'Description' Text 'roleDescriptionTextBox'
    )
    & $add 'PasswordSettings' 'Password Settings' 'Both' '' @(Get-PSGPOFormPasswordSettingField -Prefix 'editor')

    # The DNS.
    & $add 'DnsRecord' 'DNS - Resource record' 'Both' '' @(
        New-PSGPOFormField type 'Select a resource record type' Choice 'recordTypeComboBox' @{ Values = @('A', 'AAAA', 'CNAME', 'MX', 'NS', 'PTR', 'SRV', 'TXT') }
        New-PSGPOFormField name 'Name (uses parent domain name if blank)' Text 'recordNameTextBox' @{ LabelName = 'recordNameLabel'; LabelVaries = $true }
        New-PSGPOFormField priority 'Priority' Number 'recordPriorityUpDown'
        New-PSGPOFormField weight 'Weight' Number 'recordWeightUpDown'
        New-PSGPOFormField port 'Port number' Number 'recordPortUpDown'
        New-PSGPOFormField data 'IP address' Text 'recordDataTextBox' @{ LabelName = 'recordDataLabel'; LabelVaries = $true; Needed = $true }
        New-PSGPOFormField preference 'Mail server priority' Number 'recordPreferenceUpDown'
        New-PSGPOFormField createPointer 'Create associated pointer (PTR) record' Check 'recordPtrCheckBox'
        New-PSGPOFormField deleteWhenStale 'Delete this record when it becomes stale' Check 'recordAgeCheckBox'
        New-PSGPOFormField timeToLive 'Time to live (TTL), in seconds' Number 'recordTtlUpDown'
    )
    # A new zone, or connection, is made without them: its properties have them.
    $later = @{ EditOnly = $true }
    & $add 'DnsZone' 'DNS - Zone' 'Both' '' @(
        New-PSGPOFormField direction '' Radio 'zoneForwardRadio' @{ NoLabel = $true; Values = @('Forward', 'Reverse'); Buttons = @('zoneForwardRadio', 'zoneReverseRadio') }
        New-PSGPOFormField name 'Zone name' Text 'zoneNameTextBox'
        New-PSGPOFormField network 'Network ID (10.0.2.0/24, or an IPv6 prefix fd00:10::/64)' Text 'zoneNetworkTextBox'
        New-PSGPOFormField replicationScope 'Active Directory Zone Replication Scope' Choice 'zonePartitionComboBox' @{ Values = @('Forest', 'Domain', 'Legacy') }
        New-PSGPOFormField dynamicUpdate 'Dynamic updates' Choice 'zoneUpdateComboBox' @{ Values = @('Secure', 'NonsecureAndSecure', 'None') }
        New-PSGPOFormField aging 'Scavenge stale resource records' Check 'zoneAgingCheckBox' $later
        New-PSGPOFormField noRefreshInterval 'No-refresh interval (hours)' Number 'zoneNoRefreshUpDown' $later
        New-PSGPOFormField refreshInterval 'Refresh interval (hours)' Number 'zoneRefreshIntervalUpDown' $later
        New-PSGPOFormField primaryServer 'Primary server' Text 'zonePrimaryTextBox' $later
        New-PSGPOFormField responsiblePerson 'Responsible person' Text 'zoneResponsibleTextBox' $later
        New-PSGPOFormField soaRefresh 'Refresh interval (seconds)' Number 'zoneSoaRefreshUpDown' $later
        New-PSGPOFormField soaRetry 'Retry interval (seconds)' Number 'zoneSoaRetryUpDown' $later
        New-PSGPOFormField soaExpire 'Expires after (seconds)' Number 'zoneSoaExpireUpDown' $later
        New-PSGPOFormField soaMinimum 'Minimum (default) TTL (seconds)' Number 'zoneSoaMinimumUpDown' $later
    )

    # The DHCP.
    & $add 'DhcpScope' 'DHCP - Scope' 'Both' '' @(
        New-PSGPOFormField name 'Name' Text 'scopeNameTextBox' @{ Needed = $true }
        New-PSGPOFormField description 'Description' Text 'scopeDescriptionTextBox'
        New-PSGPOFormField startAddress 'Start IP address' Text 'scopeStartTextBox' @{ Needed = $true }
        New-PSGPOFormField endAddress 'End IP address' Text 'scopeEndTextBox' @{ Needed = $true }
        New-PSGPOFormField prefixLength 'Length' Number 'scopeLengthUpDown'
        New-PSGPOFormField exclusions 'Excluded addresses (one range a line: 192.168.250.150 - 192.168.250.159)' Text 'scopeExclusionTextBox'
        New-PSGPOFormField leaseDays 'Days' Number 'scopeDaysUpDown'
        New-PSGPOFormField leaseHours 'Hours' Number 'scopeHoursUpDown'
        New-PSGPOFormField leaseMinutes 'Minutes' Number 'scopeMinutesUpDown'
        New-PSGPOFormField active 'Activate this scope' Check 'scopeActiveCheckBox'
    )
    & $add 'DhcpReservation' 'DHCP - Reservation' 'Both' '' @(
        New-PSGPOFormField name 'Reservation name' Text 'reservationNameTextBox'
        New-PSGPOFormField address 'IP address' Text 'reservationAddressTextBox' @{ Needed = $true }
        New-PSGPOFormField macAddress 'MAC address' Text 'reservationClientTextBox' @{ Needed = $true }
        New-PSGPOFormField description 'Description' Text 'reservationDescriptionTextBox'
        New-PSGPOFormField supportedType 'Supported types' Radio 'reservationBothRadio' @{ Values = @('Both', 'DHCP', 'BOOTP'); Buttons = @('reservationBothRadio', 'reservationDhcpRadio', 'reservationBootpRadio') }
    )
    & $add 'DhcpExclusion' 'DHCP - Add Exclusion' 'New' '' @(
        New-PSGPOFormField startAddress 'Start IP address' Text 'fieldFirstTextBox' @{ LabelName = 'fieldFirstTextBlock'; Needed = $true }
        New-PSGPOFormField endAddress 'End IP address' Text 'fieldSecondTextBox' @{ LabelName = 'fieldSecondTextBlock' }
    )
    & $add 'DhcpServer' 'DHCP - Authorize a DHCP Server' 'New' '' @(
        New-PSGPOFormField name 'DNS name of the server' Text 'fieldFirstTextBox' @{ LabelName = 'fieldFirstTextBlock'; Needed = $true }
        New-PSGPOFormField address 'IP address' Text 'fieldSecondTextBox' @{ LabelName = 'fieldSecondTextBlock' }
    )
    & $add 'DhcpOption' 'DHCP - Option' 'Both' '' @(
        New-PSGPOFormField vendorClass 'Vendor class' Choice 'optionVendorComboBox'
        New-PSGPOFormField userClass 'User class' Choice 'optionUserComboBox'
        New-PSGPOFormField option 'Option' Choice 'optionComboBox' @{ Needed = $true }
        New-PSGPOFormField value 'Values (one per line)' Text 'optionValueTextBox' @{ Needed = $true; Filled = $true }
    )
    & $add 'DhcpPolicy' 'DHCP - Policy' 'Both' '' @(
        New-PSGPOFormField name 'Policy name' Text 'policyNameTextBox' @{ Needed = $true }
        New-PSGPOFormField description 'Description' Text 'policyDescriptionTextBox'
        New-PSGPOFormField enabled 'Enable this policy' Check 'policyEnabledCheckBox'
        New-PSGPOFormField condition 'Conditions' Choice 'policyConditionComboBox' @{ Values = @('And', 'Or') }
        foreach ($type in $script:PSGPODhcpPolicyConditionType.Keys) {
            New-PSGPOFormField ($type.Substring(0, 1).ToLowerInvariant() + $type.Substring(1)) $script:PSGPOFormPolicyLabel[$type] Text "policy$($type)TextBox" @{ LabelName = "policy$($type)Label"; With = @("policy$($type)OperatorComboBox") }
        }
        New-PSGPOFormField ranges 'Address ranges of the policy (one range a line: 192.168.250.120 - 192.168.250.129)' Text 'policyRangeTextBox'
        New-PSGPOFormField setLease 'Set the lease duration for the clients of this policy' Check 'policyLeaseCheckBox'
        New-PSGPOFormField leaseDays 'Days' Number 'policyDaysUpDown'
        New-PSGPOFormField leaseHours 'Hours' Number 'policyHoursUpDown'
        New-PSGPOFormField leaseMinutes 'Minutes' Number 'policyMinutesUpDown'
    )
    & $add 'DhcpClass' 'DHCP - Class' 'Both' '' @(
        New-PSGPOFormField name 'Display name' Text 'classNameTextBox' @{ Needed = $true }
        New-PSGPOFormField type 'Type' Choice 'classTypeComboBox' @{ Values = @('User', 'Vendor') }
        New-PSGPOFormField description 'Description' Text 'classDescriptionTextBox'
        New-PSGPOFormField data 'ID (what its clients send)' Text 'classDataTextBox' @{ Needed = $true }
        New-PSGPOFormField format 'As' Choice 'classFormatComboBox' @{ Values = @('Text', 'Hexadecimal') }
    )
    & $add 'DhcpDefinition' 'DHCP - Option definition' 'Both' '' @(
        New-PSGPOFormField vendorClass 'Vendor class' Choice 'definitionVendorComboBox'
        New-PSGPOFormField code 'Code' Number 'definitionCodeUpDown'
        New-PSGPOFormField name 'Name' Text 'definitionNameTextBox' @{ Needed = $true }
        New-PSGPOFormField type 'Data type' Choice 'definitionTypeComboBox'
        New-PSGPOFormField multiple 'Array' Check 'definitionMultipleCheckBox'
        New-PSGPOFormField record 'Fields of the record (uint8, ipv4-address, string...)' Text 'definitionRecordTextBox'
        New-PSGPOFormField description 'Description' Text 'definitionDescriptionTextBox'
        New-PSGPOFormField default 'Default value (one a line)' Text 'definitionDefaultTextBox'
    )

    # The sites and services: their window is made from a model, the names of its fields in Control.
    $name = New-PSGPOFormField name 'Name' Text 'Name' @{ Needed = $true }
    $description = New-PSGPOFormField description 'Description' Text 'Description'
    $location = New-PSGPOFormField location 'Location' Text 'Location'
    $schedule = New-PSGPOFormField schedule 'Schedule' Other 'Schedule'
    & $add 'Site' 'Sites - Site' 'Both' '' @($name, (New-PSGPOFormField siteLinks 'Site links' Other 'SiteLink'), $description, $location)
    & $add 'Subnet' 'Sites - Subnet' 'Both' '' @((New-PSGPOFormField prefix 'Prefix' Text 'Name' @{ Needed = $true }), (New-PSGPOFormField site 'Site' Choice 'Site'), $description, $location)
    & $add 'SiteLink' 'Sites - Site link' 'Both' '' @($name, (New-PSGPOFormField sites 'Sites in this site link' Other 'Site'), (New-PSGPOFormField cost 'Cost' Number 'Cost'),
        (New-PSGPOFormField replicationInterval 'Replicate every (minutes)' Number 'ReplicationInterval'), (New-PSGPOFormField changeNotification 'Notify the changes at once' Check 'ChangeNotification'), $schedule, $description)
    & $add 'SiteLinkBridge' 'Sites - Site link bridge' 'Both' '' @($name, (New-PSGPOFormField siteLinks 'Site links in this site link bridge' Other 'SiteLink'), $description)
    & $add 'SiteTransport' 'Sites - Inter-site transport' 'Edit' '' @((New-PSGPOFormField bridgeAllSiteLinks 'Bridge all site links' Check 'BridgeAllSiteLinks'), (New-PSGPOFormField ignoreSchedules 'Ignore schedules' Check 'IgnoreSchedules'))
    & $add 'SiteSettings' 'Sites - NTDS Site Settings' 'Edit' '' @(New-PSGPOFormField universalGroupCaching 'Enable Universal Group Membership Caching' Check 'UniversalGroupCaching')
    & $add 'SiteServer' 'Sites - Server' 'Edit' '' @($description, (New-PSGPOFormField bridgeheadTransports 'Preferred bridgehead server for' Other 'BridgeheadTransport'))
    & $add 'SiteServerSettings' 'Sites - NTDS Settings' 'Edit' '' @(New-PSGPOFormField globalCatalog 'Global catalog' Check 'GlobalCatalog')
    & $add 'SiteConnection' 'Sites - Connection' 'Both' '' @((New-PSGPOFormField name 'Name' Text 'Name'), (New-PSGPOFormField fromServer 'Replicate from' Choice 'FromServer'), (New-PSGPOFormField enabled 'Enabled' Check 'Enabled' $later), $schedule, (New-PSGPOFormField description 'Description' Text 'Description' $later))

    # The Group Policy.
    & $add 'NewGpo' 'Group Policy - New GPO' 'New' '' @(
        New-PSGPOFormField name 'Name' Text 'newGpoNameTextBox' @{ NoLabel = $true; Needed = $true }
        New-PSGPOFormField status 'GPO status' Choice 'newGpoStatusComboBox' @{ Values = @('Enabled', 'ComputerOnly', 'UserOnly') }
        New-PSGPOFormField template 'Start from' Choice 'newGpoTemplateComboBox'
        New-PSGPOFormField createGroups 'Create the security filtering groups' Check 'newGpoGroupsCheckBox'
        New-PSGPOFormField groupContainer 'Groups in' Choice 'newGpoGroupsContainerComboBox'
    )
    & $add 'ApproveGpo' 'Group Policy - Approve' 'Action' '' @(
        New-PSGPOFormField creatorRights 'The creators' Choice 'approveGpoRightsComboBox' @{ Values = @('ReadOnly', 'EditSettings') }
        New-PSGPOFormField createGroups 'Create the security filtering groups' Check 'approveGpoGroupsCheckBox'
        New-PSGPOFormField applyTo 'Applies to' Text 'approveGpoApplyToTextBox'
        New-PSGPOFormField denyTo 'Denied to' Text 'approveGpoDenyToTextBox'
    )
    & $add 'RenameGpo' 'Group Policy - Rename' 'Edit' '' @(New-PSGPOFormField name 'New name' Text 'renameTextBox' @{ NoLabel = $true; Needed = $true })
    & $add 'CopyGpo' 'Group Policy - Copy a GPO' 'New' '' @(
        New-PSGPOFormField name 'Name of the new GPO' Text 'gpoCopyNameTextBox' @{ NoLabel = $true; Needed = $true }
        New-PSGPOFormField permissions 'Permissions' Choice 'gpoCopyPermissionComboBox' @{ Values = @('Default', 'Preserve') }
    )
    & $add 'ImportGpo' 'Group Policy - Import Settings' 'Action' '' @(
        New-PSGPOFormField folder 'Folder of the backups (GPMC or HMAD)' Text 'importGpoPathTextBox'
        New-PSGPOFormField migrationTable 'Migration table (.migtable), optional' Text 'importGpoTableTextBox'
        New-PSGPOFormField exclusiveTable 'Use the migration table exclusively: every account and path of the settings must be in it' Check 'importGpoExclusiveCheckBox'
    )
    & $add 'NewStarterGpo' 'Group Policy - New Starter GPO' 'New' '' @(
        New-PSGPOFormField name 'Name of the new Starter GPO' Text 'starterGpoNameTextBox' @{ NoLabel = $true; Needed = $true }
        New-PSGPOFormField description 'Description' Text 'starterGpoDescriptionTextBox' @{ NoLabel = $true }
        New-PSGPOFormField source 'Settings' Choice 'starterGpoSourceComboBox'
    )
    & $add 'NewWmiFilter' 'Group Policy - New WMI filter, Edit' 'Both' '' @(
        New-PSGPOFormField name 'Name' Text 'newWmiFilterNameTextBox' @{ Needed = $true }
        New-PSGPOFormField description 'Description' Text 'newWmiFilterDescriptionTextBox'
        New-PSGPOFormField namespace 'Namespace' Text 'newWmiFilterNamespaceTextBox'
        New-PSGPOFormField queries 'WQL queries, one per line (namespace: query for another namespace)' Text 'newWmiFilterQueryTextBox' @{ Needed = $true }
    )
    & $add 'ImportWmiFilter' 'Group Policy - Import a WMI filter' 'New' '' @(
        New-PSGPOFormField path 'File (.mof) exported by GPMC or HMAD' Text 'importWmiFilterPathTextBox' @{ With = @('importWmiFilterBrowseButton') }
        New-PSGPOFormField name 'Name' Text 'importWmiFilterNameTextBox' @{ Filled = $true }
    )
    & $add 'ExportWmiFilter' 'Group Policy - Export a WMI filter' 'Action' '' @(New-PSGPOFormField path 'File (.mof), in the format of GPMC' Text 'exportWmiFilterPathTextBox' @{ With = @('exportWmiFilterBrowseButton'); Filled = $true })
    & $add 'GpoScript' 'Group Policy - Script' 'Both' '' @(
        New-PSGPOFormField type '' Choice 'scriptsTypeComboBox' @{ NoLabel = $true; Values = @('Script', 'PowerShell') }
        New-PSGPOFormField name 'Script name' Text 'scriptsNameTextBox' @{ Needed = $true }
        New-PSGPOFormField parameters 'Script parameters' Text 'scriptsParametersTextBox'
        New-PSGPOFormField copyFrom 'Copy a file of this computer into the GPO, under the script name (optional)' Text 'scriptsCopyPathTextBox' @{ With = @('scriptsCopyBrowseButton') }
    )
    foreach ($form in @(Get-PSGPOFormPreferenceCatalog)) { $catalog[$form.Name] = $form }

    $script:PSGPOFormCatalog = $catalog
    $catalog
}
