Function Remove-GPPrefRegistryValue {
    <#
    .SYNOPSIS
        Removes the Registry preference items of a GPO for a key or for one of its values.
    .DESCRIPTION
        Same name, parameters and output as Remove-GPPrefRegistryValue of the GroupPolicy module of
        Microsoft: all the items of the value of -ValueName, or those of the key and of its values without
        it; those of its subkeys are kept. The GPO is given back only when an item was removed, so that
        the pipeline goes on with the GPOs that had one; the others are an error each, not terminating.

        No confirmation is asked, as with Microsoft's command: use -WhatIf or -Confirm.

        What differs: an item of Get-GPPrefRegistryValue given by the pipeline is removed alone, not
        the others of its value; a subkey given so is refused.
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
        The item of this place only, when it is given on the command line.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Remove-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode
    .EXAMPLE
        Get-GPO -All | Remove-GPPrefRegistryValue -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode -ErrorAction SilentlyContinue |
            Set-GPPrefRegistryValue -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode -Action Update -Type DWord -Value 1

        Replaces the items of a value in all the GPOs that have one.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-gpprefregistryvalue/
    .LINK
        Get-PSGPOPolicyRuleSet
    #>
    [CmdletBinding(DefaultParameterSetName = 'GetByGUID', SupportsShouldProcess)]
    [OutputType('PSGPOGpo')]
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

        [Parameter(ValueFromPipelineByPropertyName)]
        [AllowEmptyString()]
        [string]$ValueName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Order,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Parameter(Position = 6)]
        [Alias('DC')]
        [string]$Server
    )

    begin {
        Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet
        $given = @($PSBoundParameters.Keys)
        # Not the one of an item of the pipeline: the places change as items are removed.
        $place = if ($PSBoundParameters.ContainsKey('Order')) { $Order } else { 0 }
    }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $gpo = Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name
        if (-not $gpo) { return }
        try {
            if (Get-PSGPOPipedRegistrySetting -Cmdlet $PSCmdlet -InputObject $_ -TypeName PSGPOPreferenceRegistryKey) { throw "$Key is only a key with subkeys: its items are given by Get-GPPrefRegistryValue." }
            $path = ConvertTo-PSGPORegistryKey -Key $Key
        } catch {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message $_.Exception.Message -Id 'GpoRegistryKeyNotValid' -Category InvalidArgument -Target $Key))
            return
        }
        try {
            $read = Read-PSGPOGpoPrefRegistry -Directory $directory -Gpo $gpo -Context $Context
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'RemoveGpoPrefRegistryValueFailed' -Target $gpo.DisplayName))
            return
        }
        $value = if (Test-PSGPOParameterGiven -Cmdlet $PSCmdlet -Given $given -InputObject $_ -Name ValueName) { ConvertTo-PSGPORegistryValueName -Name $ValueName }
        $selected = @(Select-PSGPOPrefRegistryItem -Item $read.Items -Key $path -ValueName $value)
        $piped = Get-PSGPOPipedRegistrySetting -Cmdlet $PSCmdlet -InputObject $_ -TypeName PSGPOPreferenceRegistrySetting
        if ($piped) {
            # The item itself when it is the one of this GPO, else those of its key or of its value.
            $same = @($selected | Where-Object { $piped.Uid -and $_.Item.Uid -eq $piped.Uid })
            if ($same.Count) { $selected = $same }
            elseif ($null -eq $value) { $selected = @($selected | Where-Object { $null -eq $_.Target.ValueName }) }
        }
        if ($place) { $selected = @($selected | Where-Object Order -EQ $place) }
        if (-not $selected.Count) { $PSCmdlet.WriteError((New-PSGPORegistryNotFoundError -Gpo $gpo -Key $path -ValueName $value -What "Registry preference item ($Context)")); return }
        $what = "Remove $($selected.Count) Registry preference item$(if ($selected.Count -ne 1) { 's' }) of $($path.FullKeyPath)$(if ($null -ne $value) { ": $(if ($value) { $value } else { '(default)' })" }) from its $($Context.ToLowerInvariant()) configuration"
        if (-not $PSCmdlet.ShouldProcess("GPO '$($gpo.DisplayName)' of $($directory.DomainName)", $what)) { return }
        try {
            foreach ($one in $selected) { Remove-PSGPOPreferenceElement -Element $one.Item.Element }
            Write-PSGPOGpoPrefRegistry -Directory $directory -Gpo $gpo -Preference $read
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'RemoveGpoPrefRegistryValueFailed' -Target $gpo.DisplayName))
            return
        }
        ConvertTo-PSGPOGpo -Directory $directory -Gpo $gpo
    }
}
