function Get-PSGPODhcpOptionDefinition {
    <#
    .SYNOPSIS
        Gets the definitions of the options a DHCP server knows: the standard ones and those of
        its administrator.
    .DESCRIPTION
        As "Set Predefined Options" of the DHCP console of Windows shows them: the code, name and
        type of each option, whether it takes a list of values, its description. Windows: the
        definitions of the server, those of its vendor classes too (Microsoft Windows 2000 Options).
        Kea: its standard options and those of its option-def. ISC dhcpd: its standard options and
        those of dhcpd.conf (option ... code ...).
    .PARAMETER DhcpServer
        The server (Get-PSGPODhcpServer).
    .PARAMETER OptionId
        Only these codes.
    .PARAMETER VendorClass
        Only the options of this vendor class (Windows); an empty string: the standard options.
    .PARAMETER Custom
        Only the options its administrator defined.
    .EXAMPLE
        Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpOptionDefinition -OptionId 6, 15
    .EXAMPLE
        $server | Get-PSGPODhcpOptionDefinition -Custom
    .OUTPUTS
        GPOToolsDhcpOptionDefinition
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpodhcpoptiondefinition/
    .LINK
        Add-PSGPODhcpOptionDefinition
    #>
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpOptionDefinition])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpServer]$DhcpServer,

        [int[]]$OptionId,

        [AllowEmptyString()]
        [string]$VendorClass,

        [switch]$Custom
    )

    process {
        try {
            foreach ($definition in @($DhcpServer.ReadOptionDefinitions())) {
                if ($OptionId -and $definition.OptionId -notin $OptionId) { continue }
                if ($PSBoundParameters.ContainsKey('VendorClass') -and -not [string]::Equals("$($definition.VendorClass)", $VendorClass, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
                if ($Custom -and $definition.IsStandard) { continue }
                $definition
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOGetDhcpOptionDefinition', 'ReadError', $DhcpServer))
        }
    }
}
