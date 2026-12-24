function Set-PSGPODhcpOptionDefinition {
    <#
    .SYNOPSIS
        Changes the definition of an option: its name, its description, its default value.
    .DESCRIPTION
        As "Set Predefined Options > Edit" of the DHCP console of Windows. The code, the type and
        the vendor class stay: to change them, delete the definition and define it again. A
        standard option keeps its name; on Kea and ISC dhcpd it does not change at all. The change
        is asked to the add-ons of the domain, written to the server and to the audit log.
    .PARAMETER Definition
        The definition (Get-PSGPODhcpOptionDefinition).
    .PARAMETER Name
        Its new name.
    .PARAMETER Description
        Its new description.
    .PARAMETER DefaultValue
        Windows: its new default value.
    .PARAMETER PassThru
        Gives the definition written.
    .EXAMPLE
        $server | Get-PSGPODhcpOptionDefinition -OptionId 252 | Set-PSGPODhcpOptionDefinition -Description 'Proxy of the sites'
    .OUTPUTS
        GPOToolsDhcpOptionDefinition
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgpodhcpoptiondefinition/
    .LINK
        Get-PSGPODhcpOptionDefinition
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([GPOToolsDhcpOptionDefinition])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpOptionDefinition]$Definition,

        [string]$Name,

        [AllowEmptyString()]
        [string]$Description,

        [AllowEmptyCollection()]
        [string[]]$DefaultValue,

        [switch]$PassThru
    )

    process {
        try {
            $server = Get-PSGPODhcpObjectServer -InputObject $Definition
            $old = $server.FindOptionDefinition($Definition.OptionId, $Definition.VendorClass)
            if (-not $old) { throw "$($server.Name) does not define the option $($Definition.OptionId)." }
            $new = Copy-PSGPODhcpItem -Item $old
            if ($PSBoundParameters.ContainsKey('Name')) { $new.Name = $Name.Trim() }
            if ($PSBoundParameters.ContainsKey('Description')) { $new.Description = "$Description" }
            if ($PSBoundParameters.ContainsKey('DefaultValue')) { $new.DefaultValue = [string[]]@($DefaultValue | Where-Object { $null -ne $_ }) }
            if (-not $PSCmdlet.ShouldProcess("$($server.Name) $($old.OptionId)", "Change the definition of the option $($old.OptionId) ($($old.Name))")) { return }
            $written = $server.SetOptionDefinition($old, $new)
            if ($PassThru) { $written }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetDhcpOptionDefinition', 'WriteError', $Definition))
        }
    }
}
