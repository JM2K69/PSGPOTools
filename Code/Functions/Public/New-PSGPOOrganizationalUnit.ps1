function New-PSGPOOrganizationalUnit {
    <#
    .SYNOPSIS
        Creates an organizational unit, as New Organizational Unit of Active Directory Users and
        Computers.
    .DESCRIPTION
        Makes an organizational unit below the domain or another one, protected from accidental
        deletion by default (as dsa.msc does: Everyone is denied to delete it, and to delete the
        objects of its container). Written to the domain controller the domain is read from, then
        to the audit log; an add-on may refuse it (BeforeChange). It is added to the tree of the
        directory.
    .PARAMETER Name
        The name of the organizational unit.
    .PARAMETER Path
        The distinguished name of its parent: the domain, or an organizational unit.
    .PARAMETER Description
        Description.
    .PARAMETER ProtectedFromAccidentalDeletion
        Protected from accidental deletion: $true by default.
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
        New-PSGPOOrganizationalUnit -Path "OU=Sites,$($domain.Domain.DistinguishedName)" -Name 'Lyon' -Description 'The site of Lyon'
    .OUTPUTS
        GPOToolsContainer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgpoorganizationalunit/
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsContainer])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string]$Path,

        [string]$Description,

        [bool]$ProtectedFromAccidentalDeletion = $true,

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
    $target = 'OU={0},{1}' -f [GPOToolsDirectory]::EscapeRdnValue($Name.Trim()), $Path
    if (-not $PSCmdlet.ShouldProcess($target, 'Create the organizational unit')) { return }
    try {
        $Directory.NewOrganizationalUnit($Path, $Name, $Description, $ProtectedFromAccidentalDeletion)
    } catch {
        $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPONewOrganizationalUnit', 'WriteError', $target))
    }
}
