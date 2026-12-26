Function Set-GPRegistryValue {
    <#
    .SYNOPSIS
        Sets registry values in a GPO, or makes it delete them from the clients.
    .DESCRIPTION
        Same name, parameters and output (the GPO) as Set-GPRegistryValue of the GroupPolicy module of
        Microsoft. The values are written in the Registry.pol of the GPO, its computer configuration for
        HKLM\... and its user configuration for HKCU\..., and its version increases: the clients apply it.

        One value: -ValueName, -Type and -Value. Several ones: as many names as values, of the type String
        or ExpandString. A list: -Value and -Type without -ValueName, each value named by its own text, or
        by -ValuePrefix and its number; the values the list had are replaced, and the clients delete those
        of the key first unless -Additive is given. -Disable: the clients delete the values of -ValueName,
        or all the values of the key without it.

        What differs: a value of the type Binary may be given by its hexadecimal digits, a number as
        0x1F.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER Key
        The registry key: HKLM\..., HKEY_LOCAL_MACHINE\..., HKCU\... or HKEY_CURRENT_USER\... .
    .PARAMETER ValueName
        The value, or several ones; '' or (default) for the default value of the key.
    .PARAMETER Value
        The data: a text, a number, bytes for Binary, an array of texts for MultiString, for a list or for
        several names.
    .PARAMETER Type
        String, ExpandString, Binary, DWord, MultiString or QWord. Unknown and None are refused.
    .PARAMETER ValuePrefix
        The start of the names of the values of a list: Site gives Site1, Site2...
    .PARAMETER Additive
        The clients keep the values the key has, and add those of the list.
    .PARAMETER Disable
        The clients delete the values: not the same as Remove-GPRegistryValue, after which the GPO says
        nothing of them.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Set-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Microsoft\Windows NT\DNSClient' -ValueName EnableMulticast -Type DWord -Value 0

        Turns off LLMNR.
    .EXAMPLE
        Set-GPRegistryValue -Name 'Browser' -Key 'HKCU\Software\Policies\Contoso\Sites' -ValuePrefix Site -Type String -Value 'https://a.contoso.com', 'https://b.contoso.com'

        The list Site1, Site2.
    .EXAMPLE
        Get-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Contoso' | Set-GPRegistryValue -Name 'Laptops'

        Copies the values of a key, set or deleted, to another GPO.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-gpregistryvalue/
    .LINK
        Get-PSGPOPolicyRuleSet
    #>
    [CmdletBinding(DefaultParameterSetName = 'ByGUID', SupportsShouldProcess)]
    [OutputType('PSGPOGpo')]
    param(
        [Parameter(ParameterSetName = 'ByGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'ByName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('FullKeyPath')]
        [ValidateNotNullOrEmpty()]
        [string]$Key,

        [Parameter(ValueFromPipelineByPropertyName)]
        [AllowNull()]
        [AllowEmptyString()]
        [string[]]$ValueName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [AllowNull()]
        [psobject]$Value,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Microsoft.Win32.RegistryValueKind]$Type,

        [AllowEmptyString()]
        [string]$ValuePrefix,

        [switch]$Additive,

        [switch]$Disable,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server
    )

    begin {
        Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet
        $given = @($PSBoundParameters.Keys)
    }
    process {
        # A value another GPO deletes, given by the pipeline, is deleted by this one too.
        $piped = Get-PSGPOPipedRegistrySetting -Cmdlet $PSCmdlet -InputObject $_ -TypeName PSGPOPolicyRegistrySetting
        $isDeletion = [bool]($piped -and $piped.PolicyState -eq 'Delete')
        $hasName = (Test-PSGPOParameterGiven -Cmdlet $PSCmdlet -Given $given -InputObject $_ -Name ValueName) -and $null -ne $ValueName
        $hasPrefix = $PSBoundParameters.ContainsKey('ValuePrefix')
        $hasValue = Test-PSGPOParameterGiven -Cmdlet $PSCmdlet -Given $given -InputObject $_ -Name Value
        $hasType = Test-PSGPOParameterGiven -Cmdlet $PSCmdlet -Given $given -InputObject $_ -Name Type
        $delete = $Disable -or $isDeletion
        $names = @(if ($hasName) { $ValueName | ForEach-Object { ConvertTo-PSGPORegistryValueName -Name $_ } })
        $problem = if ($Disable -and (($hasValue -or $hasType) -and -not $piped -or $hasPrefix -or $Additive)) { '-Disable does not go with -Value, -Type, -ValuePrefix or -Additive.' }
            # A variable without value: without name, all the values of the key would be deleted on the clients.
            elseif ('ValueName' -in $given -and $null -eq $ValueName) { '-ValueName is $null: give a name, or '''' for the default value of the key.' }
            elseif ($hasName -and $hasPrefix) { '-ValueName does not go with -ValuePrefix.' }
            elseif (-not $delete -and -not ($hasValue -and $hasType)) { "Give -Type and -Value to set a value of $Key, or -Disable to make the GPO delete it." }
            elseif (-not $delete -and -not $hasName -and "$Type" -notin 'String', 'ExpandString') { "Give -ValueName: a list of values without names has the type String or ExpandString, not $Type." }
            elseif (-not $delete -and $names.Count -gt 1 -and "$Type" -notin 'String', 'ExpandString') { "Several values at once have the type String or ExpandString, not $Type." }
            elseif (-not $delete -and $names.Count -gt 1 -and @($Value).Count -ne $names.Count) { "$($names.Count) value names for $(@($Value).Count) values." }
        try {
            if ($problem) { throw $problem }
            $path = ConvertTo-PSGPORegistryKey -Key $Key -PolicyOnly
            $entries = @(
                if ($delete) {
                    foreach ($one in $names) { [GPOToolsPolEntry]::FromRegistryValue([GPOToolsRegistryValue]::new($path.KeyPath, $one, [GPOToolsRegistryValueType]::Delete, $null)) }
                } elseif ($names.Count -eq 1) {
                    ConvertTo-PSGPOPolicyEntry -Key $path.KeyPath -ValueName $names[0] -Type $Type -Value $Value
                } elseif ($names.Count) {
                    for ($i = 0; $i -lt $names.Count; $i++) { ConvertTo-PSGPOPolicyEntry -Key $path.KeyPath -ValueName $names[$i] -Type $Type -Value @($Value)[$i] }
                }
            )
        } catch {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message $_.Exception.Message -Id 'GpoRegistryValueNotValid' -Category InvalidArgument -Target $Key))
            return
        }
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $gpo = Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name
        if (-not $gpo) { return }
        $shown = @($names | ForEach-Object { if ($_) { $_ } else { '(default)' } }) -join ', '
        $what = if ($delete -and $names.Count) { "Delete from the clients $($path.FullKeyPath): $shown" }
            elseif ($delete) { "Delete from the clients all the values of $($path.FullKeyPath)" }
            elseif ($names.Count) { "Set $($path.FullKeyPath): $shown" }
            else { "Set the list of $(@($Value).Count) values of $($path.FullKeyPath)" }
        if (-not $PSCmdlet.ShouldProcess("GPO '$($gpo.DisplayName)' of $($directory.DomainName)", $what)) { return }
        try {
            $read = Read-PSGPOGpoPolicy -Directory $directory -Gpo $gpo -Hive $path.Hive
            if ($entries.Count) {
                foreach ($entry in $entries) { Set-PSGPOPolicyEntry -Policy $read.Policy -Entry $entry }
            } elseif ($delete) {
                # The one of a list, given by the pipeline, does not take away the values already copied.
                if (-not $isDeletion) { [void]$read.Policy.Entries.RemoveAll([Predicate[GPOToolsPolEntry]] { param($Entry) $Entry.Key -eq $path.KeyPath }) }
                Set-PSGPOPolicyKeyDeletion -Policy $read.Policy -Key $path.KeyPath -Delete $true
            } else {
                Set-PSGPOPolicyList -Policy $read.Policy -Key $path.KeyPath -Prefix $(if ($hasPrefix) { $ValuePrefix } else { $null }) -Value @($Value | ForEach-Object { "$_" }) -Type $Type -Additive:$Additive
            }
            $directory.WritePolicyFile($gpo, $read.Scope, $read.Policy.ToBytes())
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'SetGpoRegistryValueFailed' -Target $gpo.DisplayName))
            return
        }
        ConvertTo-PSGPOGpo -Directory $directory -Gpo $gpo
    }
}
