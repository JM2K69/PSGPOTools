function Add-PSGPODhcpOptionDefinition {
    <#
    .SYNOPSIS
        Defines an option on a DHCP server: its code, its name, the type of its values.
    .DESCRIPTION
        As "Set Predefined Options > Add" of the DHCP console of Windows: once defined, the option
        is given a value as the standard ones (Set-PSGPODhcpOption). The definition is checked (a
        code from 1 to 254 not defined yet, a name, a type of the server), asked to the add-ons of
        the domain, written to the server and to the audit log. Windows: a standard option or one of
        a vendor class. Kea: an option-def of its space dhcp4, the configuration written
        (config-write). ISC dhcpd: its definitions are those of dhcpd.conf, changed in the file.
    .PARAMETER DhcpServer
        The server (Get-PSGPODhcpServer).
    .PARAMETER OptionId
        Its code, from 1 to 254: one the server does not define yet.
    .PARAMETER Name
        Its name. Kea: letters, digits, - and _ (wpad-url).
    .PARAMETER Type
        The type of its values: UInt8, UInt16, UInt32, IPv4Address, String, Binary (Windows: also
        UInt64, Encapsulated, IPv6Address; Kea: also Int8, Int16, Int32, Boolean, Fqdn, IPv6Address,
        Record).
    .PARAMETER Multiple
        It takes a list of values.
    .PARAMETER Description
        What it is for.
    .PARAMETER VendorClass
        Windows: the vendor class it belongs to (Get-PSGPODhcpClass -Type Vendor).
    .PARAMETER RecordType
        Kea, a Record: the types of its fields (uint8, ipv4-address, string...).
    .PARAMETER DefaultValue
        Windows: its value when it is given without one.
    .PARAMETER PassThru
        Gives the definition written.
    .EXAMPLE
        $server | Add-PSGPODhcpOptionDefinition -OptionId 252 -Name WPAD -Type String -Description 'Web Proxy Auto-Discovery'
    .EXAMPLE
        $kea | Add-PSGPODhcpOptionDefinition -OptionId 224 -Name site-servers -Type IPv4Address -Multiple
    .OUTPUTS
        GPOToolsDhcpOptionDefinition
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/add-psgpodhcpoptiondefinition/
    .LINK
        Get-PSGPODhcpOptionDefinition
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([GPOToolsDhcpOptionDefinition])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpServer]$DhcpServer,

        [Parameter(Mandatory)]
        [ValidateRange(1, 254)]
        [int]$OptionId,

        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [ValidateSet('UInt8', 'UInt16', 'UInt32', 'UInt64', 'Int8', 'Int16', 'Int32', 'IPv4Address', 'String', 'Binary', 'Encapsulated', 'IPv6Address', 'Boolean', 'Fqdn', 'Record')]
        [string]$Type,

        [switch]$Multiple,

        [string]$Description,

        [string]$VendorClass,

        [string[]]$RecordType,

        [string[]]$DefaultValue,

        [switch]$PassThru
    )

    process {
        try {
            $definition = [GPOToolsDhcpOptionDefinition]@{
                OptionId = $OptionId
                Name = $Name.Trim()
                Type = $Type
                Multiple = [bool]$Multiple
                Description = "$Description"
                VendorClass = "$VendorClass"
                RecordTypes = [string[]]@($RecordType | Where-Object { $_ })
                DefaultValue = [string[]]@($DefaultValue | Where-Object { $null -ne $_ })
            }
            $where = if ($VendorClass) { "$($DhcpServer.Name) ($VendorClass)" } else { $DhcpServer.Name }
            if (-not $PSCmdlet.ShouldProcess($where, "Define the option $OptionId ($Name, $Type)")) { return }
            $written = $DhcpServer.SetOptionDefinition($null, $definition)
            if ($PassThru) { $written }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOAddDhcpOptionDefinition', 'WriteError', $DhcpServer))
        }
    }
}
