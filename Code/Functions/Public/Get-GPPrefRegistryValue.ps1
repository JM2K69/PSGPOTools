Function Get-GPPrefRegistryValue {
    <#
    .SYNOPSIS
        Gets the Registry preference items of a GPO for a key or for one of its values.
    .DESCRIPTION
        Same name, parameters and output as Get-GPPrefRegistryValue of the GroupPolicy module of
        Microsoft. With -ValueName, the items of this value: there may be several ones. Without it, the
        items of the key and of its values, then its subkeys that have items, or under which some have.

        Order is the place of the item among all the Registry items of the configuration, those of the
        collections too; DisabledByAncestor says that its collection is disabled.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER Context
        Computer or User: the configuration of the GPO. Each one may have keys of any hive.
    .PARAMETER Key
        The registry key, of any hive: HKLM\..., HKCU\..., HKCR\..., HKU\..., HKCC\... or their long names.
    .PARAMETER ValueName
        The value; '' or (default) for the default value of the key.
    .PARAMETER Order
        The item of this place only.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to read; the PDC emulator of the domain by default.
    .EXAMPLE
        Get-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode
    .EXAMPLE
        Get-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software'

        The items of the key, and the subkeys to look into.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-gpprefregistryvalue/
    .LINK
        Get-PSGPOPolicyRuleSet
    #>
    [CmdletBinding(DefaultParameterSetName = 'GetByGUID')]
    [OutputType('PSGPOPreferenceRegistrySetting')]
    param(
        [Parameter(ParameterSetName = 'GetByGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'GetByName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory)]
        [ValidateSet('User', 'Computer')]
        [string]$Context,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('FullKeyPath')]
        [ValidateNotNullOrEmpty()]
        [string]$Key,

        [AllowEmptyString()]
        [string]$ValueName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Order,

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
            $path = ConvertTo-PSGPORegistryKey -Key $Key -AllowRoot
        } catch {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message $_.Exception.Message -Id 'GpoRegistryKeyNotValid' -Category InvalidArgument -Target $Key))
            return
        }
        try {
            $items = (Read-PSGPOGpoPrefRegistry -Directory $directory -Gpo $gpo -Context $Context).Items
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'GetGpoPrefRegistryValueFailed' -Target $gpo.DisplayName))
            return
        }
        $value = if ($PSBoundParameters.ContainsKey('ValueName')) { ConvertTo-PSGPORegistryValueName -Name $ValueName }
        $found = @(
            foreach ($selected in @(Select-PSGPOPrefRegistryItem -Item $items -Key $path -ValueName $value)) {
                if (-not $Order -or $selected.Order -eq $Order) { ConvertTo-PSGPOPrefRegistrySetting -Key $path -Selected $selected }
            }
            if ($null -eq $value -and -not $Order) {
                $keys = @($items | ForEach-Object { Get-PSGPOPrefRegistryTarget -Item $_ } | Where-Object HiveName -EQ $path.HiveName | ForEach-Object { $_.KeyPath })
                foreach ($child in Get-PSGPORegistrySubKey -Key $path.KeyPath -Among $keys) { New-PSGPORegistryKeyItem -Key $path -KeyPath $child -TypeName PSGPOPreferenceRegistryKey }
            }
        )
        if (-not $found.Count) { $PSCmdlet.WriteError((New-PSGPORegistryNotFoundError -Gpo $gpo -Key $path -ValueName $value -What "Registry preference item ($Context)")); return }
        $found
    }
}
