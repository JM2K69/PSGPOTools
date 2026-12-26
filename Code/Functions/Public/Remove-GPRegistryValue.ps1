Function Remove-GPRegistryValue {
    <#
    .SYNOPSIS
        Removes registry values from a GPO, which then says nothing of them.
    .DESCRIPTION
        Same name, parameters and output (the GPO) as Remove-GPRegistryValue of the GroupPolicy module of
        Microsoft: the value of -ValueName, set or deleted by the GPO, or all the values of the key
        without it. A key under which subkeys are configured is an error, and nothing is removed, as with
        Microsoft's command.

        The clients put back what they had before; Set-GPRegistryValue -Disable makes them delete the
        value instead.

        No confirmation is asked, as with Microsoft's command: use -WhatIf or -Confirm.

        What differs: a subkey given by the pipeline of Get-GPRegistryValue is refused: it is only a
        way to go down.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER Key
        The registry key: HKLM\..., HKEY_LOCAL_MACHINE\..., HKCU\... or HKEY_CURRENT_USER\... .
    .PARAMETER ValueName
        The value; '' or (default) for the default value of the key. All the values of the key without it.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Remove-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Contoso' -ValueName Mode
    .EXAMPLE
        Get-GPO -All | Remove-GPRegistryValue -Key 'HKCU\Software\Policies\Contoso' -ErrorAction SilentlyContinue -WhatIf

        Says from which GPOs the values of a key would be removed.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-gpregistryvalue/
    .LINK
        Get-PSGPOPolicyRuleSet
    #>
    [CmdletBinding(DefaultParameterSetName = 'GetByGUID', SupportsShouldProcess)]
    [OutputType('PSGPOGpo')]
    param(
        [Parameter(ParameterSetName = 'GetByGUID', Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'GetByName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory, Position = 1, ValueFromPipelineByPropertyName)]
        [Alias('FullKeyPath')]
        [ValidateNotNullOrEmpty()]
        [string]$Key,

        [Parameter(Position = 2, ValueFromPipelineByPropertyName)]
        [AllowEmptyString()]
        [string]$ValueName,

        [Parameter(Position = 3, ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Parameter(Position = 4)]
        [Alias('DC')]
        [string]$Server
    )

    begin {
        Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet
        $given = @($PSBoundParameters.Keys)
    }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $gpo = Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name
        if (-not $gpo) { return }
        try {
            if (Get-PSGPOPipedRegistrySetting -Cmdlet $PSCmdlet -InputObject $_ -TypeName PSGPOPolicyRegistryKey) { throw "$Key is only a key with subkeys: its values are given by Get-GPRegistryValue." }
            $path = ConvertTo-PSGPORegistryKey -Key $Key -PolicyOnly
        } catch {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message $_.Exception.Message -Id 'GpoRegistryKeyNotValid' -Category InvalidArgument -Target $Key))
            return
        }
        try {
            $read = Read-PSGPOGpoPolicy -Directory $directory -Gpo $gpo -Hive $path.Hive
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'RemoveGpoRegistryValueFailed' -Target $gpo.DisplayName))
            return
        }
        $value = if (Test-PSGPOParameterGiven -Cmdlet $PSCmdlet -Given $given -InputObject $_ -Name ValueName) { ConvertTo-PSGPORegistryValueName -Name $ValueName }
        # The deletion of all the values of the key, given by the pipeline: this entry alone.
        $piped = Get-PSGPOPipedRegistrySetting -Cmdlet $PSCmdlet -InputObject $_ -TypeName PSGPOPolicyRegistrySetting
        $entries = @(
            if ($null -ne $value) { $found = $read.Policy.FindValue($path.KeyPath, $value); if ($found) { $found } }
            elseif ($piped) { $read.Policy.GetEntries($path.KeyPath) | Where-Object { $_.IsDeleteAllValues() } }
            else { $read.Policy.GetEntries($path.KeyPath) }
        )
        if ($null -eq $value -and -not $piped) {
            # Not ForEach-Object Key: under -WhatIf it gives nothing, and the subkeys would not be seen.
            $children = @(Get-PSGPORegistrySubKey -Key $path.KeyPath -Among @($read.Policy.Entries | ForEach-Object { $_.Key }))
            if ($children.Count) {
                $PSCmdlet.WriteError((New-PSGPOGpoError -Message "Nothing is removed: the GPO '$($gpo.DisplayName)' has settings under $($path.FullKeyPath) too, in $($children -join ', '). Remove them first, or give -ValueName." -Id 'GpoRegistryKeyHasSubKeys' -Category InvalidOperation -Target $Key))
                return
            }
        }
        if (-not $entries.Count) { $PSCmdlet.WriteError((New-PSGPORegistryNotFoundError -Gpo $gpo -Key $path -ValueName $value)); return }
        $what = if ($null -ne $value) { "Remove $($path.FullKeyPath): $(if ($value) { $value } else { '(default)' })" } else { "Remove the $($entries.Count) settings of $($path.FullKeyPath)" }
        if (-not $PSCmdlet.ShouldProcess("GPO '$($gpo.DisplayName)' of $($directory.DomainName)", $what)) { return }
        try {
            foreach ($entry in $entries) { [void]$read.Policy.Entries.Remove($entry) }
            $directory.WritePolicyFile($gpo, $read.Scope, $read.Policy.ToBytes())
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'RemoveGpoRegistryValueFailed' -Target $gpo.DisplayName))
            return
        }
        ConvertTo-PSGPOGpo -Directory $directory -Gpo $gpo
    }
}
