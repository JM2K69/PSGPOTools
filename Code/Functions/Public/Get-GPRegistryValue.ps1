Function Get-GPRegistryValue {
    <#
    .SYNOPSIS
        Gets the registry values a GPO sets or deletes (its administrative templates).
    .DESCRIPTION
        Same name, parameters and output as Get-GPRegistryValue of the GroupPolicy module of Microsoft,
        from the Registry.pol of the GPO: HKLM\... is its computer configuration, HKCU\... its user
        configuration. With -ValueName, this value. Without it, all the values of the key, then its
        subkeys that have something, or under which something has: they have no value, and one can go down
        with them. PolicyState is Set, or Delete for a value the GPO deletes from the clients.

        What differs: the entry that deletes all the values of the key first, which a list writes, is
        given too, without a value name and with the state Delete.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER Key
        The registry key: HKLM\..., HKEY_LOCAL_MACHINE\..., HKCU\... or HKEY_CURRENT_USER\... . HKLM or
        HKCU alone gives the first subkeys.
    .PARAMETER ValueName
        The value; '' or (default) for the default value of the key.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to read; the PDC emulator of the domain by default.
    .EXAMPLE
        Get-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Microsoft\Windows NT\DNSClient' -ValueName EnableMulticast
    .EXAMPLE
        Get-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies' | Get-GPRegistryValue -Name 'Workstations'

        What the GPO has two levels under a key: the subkeys go through the pipeline.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-gpregistryvalue/
    .LINK
        Get-PSGPOPolicyRuleSet
    #>
    [CmdletBinding(DefaultParameterSetName = 'GetByGUID')]
    [OutputType('PSGPOPolicyRegistrySetting')]
    param(
        [Parameter(ParameterSetName = 'GetByGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'GetByName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('FullKeyPath')]
        [ValidateNotNullOrEmpty()]
        [string]$Key,

        [AllowEmptyString()]
        [string]$ValueName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $gpo = Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name
        if (-not $gpo) { return }
        try {
            $path = ConvertTo-PSGPORegistryKey -Key $Key -PolicyOnly -AllowRoot
        } catch {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message $_.Exception.Message -Id 'GpoRegistryKeyNotValid' -Category InvalidArgument -Target $Key))
            return
        }
        try {
            $policy = (Read-PSGPOGpoPolicy -Directory $directory -Gpo $gpo -Hive $path.Hive).Policy
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'GetGpoRegistryValueFailed' -Target $gpo.DisplayName))
            return
        }
        $value = if ($PSBoundParameters.ContainsKey('ValueName')) { ConvertTo-PSGPORegistryValueName -Name $ValueName }
        $found = if ($null -ne $value) {
            $entry = $policy.FindValue($path.KeyPath, $value)
            if ($entry) { ConvertTo-PSGPOPolicySetting -Key $path -Entry $entry }
        } else {
            foreach ($entry in $policy.GetEntries($path.KeyPath)) { ConvertTo-PSGPOPolicySetting -Key $path -Entry $entry }
            foreach ($child in Get-PSGPORegistrySubKey -Key $path.KeyPath -Among @($policy.Entries | ForEach-Object { $_.Key })) { New-PSGPORegistryKeyItem -Key $path -KeyPath $child -TypeName PSGPOPolicyRegistryKey }
        }
        if (-not $found) { $PSCmdlet.WriteError((New-PSGPORegistryNotFoundError -Gpo $gpo -Key $path -ValueName $value)); return }
        $found
    }
}
