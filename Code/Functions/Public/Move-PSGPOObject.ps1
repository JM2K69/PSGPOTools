function Move-PSGPOObject {
    <#
    .SYNOPSIS
        Moves an object or a container to another container, as Move of Active Directory Users and
        Computers.
    .DESCRIPTION
        Moves an object (a user, a group, a computer, a contact) or a container (an organizational
        unit, with what it holds) to a container of the tree of the domain: its distinguished name
        changes, the domain controller keeps the links (the groups follow). A container is not
        moved below itself. Written to the domain controller the domain is read from, then to the
        audit log; an add-on may refuse it (BeforeChange).
    .PARAMETER Identity
        The object: distinguished name, account name (DOMAIN\name too), user principal name or name;
        or the objects of Get-PSGPOObject or Find-PSGPOObject, piped.
    .PARAMETER TargetPath
        The distinguished name of the container to move it to.
    .PARAMETER PassThru
        Gives the object moved.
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
        Move-PSGPOObject -Identity amartin -TargetPath "OU=Disabled Objects,$($domain.Domain.DistinguishedName)"
    .EXAMPLE
        # The computers of CN=Computers to the workstations of Paris
        Get-PSGPOObject -Directory $domain -Container "CN=Computers,$($domain.Domain.DistinguishedName)" -Type Computer |
            Move-PSGPOObject -Directory $domain -TargetPath "OU=Workstations,OU=Paris,OU=Sites,$($domain.Domain.DistinguishedName)"
    .OUTPUTS
        GPOToolsObject
        GPOToolsContainer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/move-psgpoobject/
    .LINK
        Rename-PSGPOObject
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType('GPOToolsObject', 'GPOToolsContainer')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [Parameter(Mandatory, Position = 1)]
        [string]$TargetPath,

        [switch]$PassThru,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    begin {
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
        Use-PSGPODomainConfiguration -Directory $Directory
    }
    process {
        try {
            $item = $Directory.FindObject($Identity)
            if ($PSCmdlet.ShouldProcess($item.DistinguishedName, "Move to $TargetPath")) {
                $moved = $Directory.MoveObject($item, $TargetPath)
                if ($PassThru) { $moved }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOMoveObject', 'WriteError', $Identity))
        }
    }
}
