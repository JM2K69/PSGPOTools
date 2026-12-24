function New-PSGPOComputer {
    <#
    .SYNOPSIS
        Creates a computer account, as New Computer of Active Directory Users and Computers.
    .DESCRIPTION
        Makes the account of a computer in a container before it joins the domain: its name and
        its pre-Windows 2000 name (the name in capitals, 15 characters at most, and $). The computer
        sets its password when it joins. Written to the domain controller the domain is read from,
        then to the audit log; an add-on may refuse it (BeforeChange).
    .PARAMETER Name
        The name of the computer: the name of its object (CN) in the container.
    .PARAMETER Path
        The distinguished name of the container: an organizational unit, CN=Computers...
    .PARAMETER SamAccountName
        Computer name (pre-Windows 2000), with or without its $; by default, the name in capitals,
        15 characters at most.
    .PARAMETER Description
        Description.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        New-PSGPOComputer -Path "OU=Workstations,OU=Paris,$($domain.Domain.DistinguishedName)" -Name 'PAR-WS-003'
    .OUTPUTS
        GPOToolsComputer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgpocomputer/
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsComputer])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string]$Path,

        [string]$SamAccountName,
        [string]$Description,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    Use-PSGPODomainConfiguration -Directory $Directory
    $account = if ($SamAccountName) { $SamAccountName.TrimEnd('$') } else { $Name.Trim().ToUpperInvariant() -replace '\s', '' }
    if (-not $SamAccountName -and $account.Length -gt 15) { $account = $account.Substring(0, 15) }
    $computer = [GPOToolsComputer]@{ Name = $Name.Trim(); ObjectClass = 'computer'; SamAccountName = "$account`$"; Description = $Description }
    $target = 'CN={0},{1}' -f [GPOToolsDirectory]::EscapeRdnValue($computer.Name), $Path
    if (-not $PSCmdlet.ShouldProcess($target, 'Create the computer')) { return }
    try {
        $Directory.NewObject($Path, $computer, $null, $false)
    } catch {
        $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPONewComputer', 'WriteError', $target))
    }
}
