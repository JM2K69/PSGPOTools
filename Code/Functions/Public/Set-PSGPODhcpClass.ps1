function Set-PSGPODhcpClass {
    <#
    .SYNOPSIS
        Changes a user or vendor class of a DHCP server of Windows: its description, its data.
    .DESCRIPTION
        As "Define User Classes > Edit" of the DHCP console of Windows. Its name and its kind stay:
        to change them, add another class. The change is asked to the add-ons of the domain,
        written to the server and to the audit log.
    .PARAMETER Class
        The class (Get-PSGPODhcpClass).
    .PARAMETER Description
        Its new description.
    .PARAMETER Data
        What the clients send, as text (ASCII).
    .PARAMETER DataHex
        What the clients send, in hexadecimal.
    .PARAMETER PassThru
        Gives the class written.
    .EXAMPLE
        $server | Get-PSGPODhcpClass -Name 'IP Phones' | Set-PSGPODhcpClass -Description 'The phones of the sites'
    .OUTPUTS
        GPOToolsDhcpClass
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgpodhcpclass/
    .LINK
        Get-PSGPODhcpClass
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([GPOToolsDhcpClass])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpClass]$Class,

        [AllowEmptyString()]
        [string]$Description,

        [string]$Data,

        [string]$DataHex,

        [switch]$PassThru
    )

    process {
        try {
            if ($PSBoundParameters.ContainsKey('Data') -and $PSBoundParameters.ContainsKey('DataHex')) { throw 'Give the data of the class as text (-Data) or in hexadecimal (-DataHex), not both.' }
            $server = Get-PSGPODhcpObjectServer -InputObject $Class
            $old = @($server.ReadClasses() | Where-Object Name -EQ $Class.Name)[0]
            if (-not $old) { throw "$($server.Name) has no class $($Class.Name)." }
            $new = Copy-PSGPODhcpItem -Item $old
            if ($PSBoundParameters.ContainsKey('Description')) { $new.Description = "$Description" }
            if ($PSBoundParameters.ContainsKey('Data')) { $new.Data = $Data; $new.DataHex = '' }
            if ($PSBoundParameters.ContainsKey('DataHex')) { $new.DataHex = $DataHex; $new.Data = '' }
            if (-not $PSCmdlet.ShouldProcess("$($server.Name) $($old.Name)", 'Change the class')) { return }
            $written = $server.SetClass($old, $new)
            if ($PassThru) { $written }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetDhcpClass', 'WriteError', $Class))
        }
    }
}
