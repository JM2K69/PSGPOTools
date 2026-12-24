function Add-PSGPODhcpClass {
    <#
    .SYNOPSIS
        Adds a user or a vendor class to a DHCP server of Windows.
    .DESCRIPTION
        As "Define User Classes > Add" of the DHCP console of Windows: its name, and what the
        clients of the class send (their option 77, or 60 for a vendor class), as text or in
        hexadecimal. The class is checked, asked to the add-ons of the domain, written to the
        server and to the audit log. Kea and ISC dhcpd have no classes of their own: their policies
        test what the clients send.
    .PARAMETER DhcpServer
        The server (Get-PSGPODhcpServer).
    .PARAMETER Name
        Its name.
    .PARAMETER Type
        User or Vendor.
    .PARAMETER Data
        What the clients send, as text (ASCII): MSFT 5.0.
    .PARAMETER DataHex
        What the clients send, in hexadecimal: 4d-53-46-54.
    .PARAMETER Description
        What it is for.
    .PARAMETER PassThru
        Gives the class written.
    .EXAMPLE
        $server | Add-PSGPODhcpClass -Name 'IP Phones' -Type Vendor -Data 'Cisco Systems, Inc. IP Phone'
    .OUTPUTS
        GPOToolsDhcpClass
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/add-psgpodhcpclass/
    .LINK
        Get-PSGPODhcpClass
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Text')]
    [OutputType([GPOToolsDhcpClass])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpServer]$DhcpServer,

        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [ValidateSet('User', 'Vendor')]
        [string]$Type,

        [Parameter(Mandatory, ParameterSetName = 'Text')]
        [string]$Data,

        [Parameter(Mandatory, ParameterSetName = 'Hex')]
        [string]$DataHex,

        [string]$Description,

        [switch]$PassThru
    )

    process {
        try {
            $class = [GPOToolsDhcpClass]@{ Name = $Name.Trim(); Type = $Type; Description = "$Description"; Data = "$Data"; DataHex = "$DataHex" }
            if (-not $PSCmdlet.ShouldProcess($DhcpServer.Name, "Add the $($Type.ToLowerInvariant()) class $Name")) { return }
            $written = $DhcpServer.SetClass($null, $class)
            if ($PassThru) { $written }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOAddDhcpClass', 'WriteError', $DhcpServer))
        }
    }
}
