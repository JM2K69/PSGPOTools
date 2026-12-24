function Remove-PSGPODhcpClass {
    <#
    .SYNOPSIS
        Deletes a user or vendor class of a DHCP server of Windows.
    .DESCRIPTION
        As "Define User Classes > Remove" of the DHCP console of Windows. A class the conditions of
        a policy name is refused: change the policy first. The deletion is asked to the add-ons of
        the domain, made on the server and written to the audit log.
    .PARAMETER Class
        The class (Get-PSGPODhcpClass).
    .EXAMPLE
        $server | Get-PSGPODhcpClass -Name 'IP Phones' | Remove-PSGPODhcpClass
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgpodhcpclass/
    .LINK
        Add-PSGPODhcpClass
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpClass]$Class
    )

    process {
        try {
            $server = Get-PSGPODhcpObjectServer -InputObject $Class
            $old = @($server.ReadClasses() | Where-Object Name -EQ $Class.Name)[0]
            if (-not $old) { throw "$($server.Name) has no class $($Class.Name)." }
            if (-not $PSCmdlet.ShouldProcess("$($server.Name) $($old.Name)", "Delete the $($old.Type.ToLowerInvariant()) class")) { return }
            $null = $server.SetClass($old, $null)
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveDhcpClass', 'WriteError', $Class))
        }
    }
}
