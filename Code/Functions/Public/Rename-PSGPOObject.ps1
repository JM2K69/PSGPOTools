function Rename-PSGPOObject {
    <#
    .SYNOPSIS
        Renames an object or a container, as Rename of Active Directory Users and Computers.
    .DESCRIPTION
        Gives an object (a user, a group, a computer, a contact) or a container (an organizational
        unit) a new name: the name of its object (CN, OU), so its distinguished name, and those of
        what it holds. Its account names, its display name stay as they are. The domain controller
        keeps the links: the groups follow. Written to the domain controller the domain is read
        from, then to the audit log; an add-on may refuse it (BeforeChange).
    .PARAMETER Identity
        The object: distinguished name, account name (DOMAIN\name too), user principal name or name;
        or an object of Get-PSGPOObject or Find-PSGPOObject, piped.
    .PARAMETER NewName
        The new name.
    .PARAMETER PassThru
        Gives the object renamed.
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
        Rename-PSGPOObject -Identity "OU=Lyon,OU=Sites,$($domain.Domain.DistinguishedName)" -NewName 'Lyon Part-Dieu'
    .OUTPUTS
        GPOToolsObject
        GPOToolsContainer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/rename-psgpoobject/
    .LINK
        Move-PSGPOObject
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType('GPOToolsObject', 'GPOToolsContainer')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [Parameter(Mandatory, Position = 1)]
        [string]$NewName,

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
            if ($PSCmdlet.ShouldProcess($item.DistinguishedName, "Rename to '$NewName'")) {
                $renamed = $Directory.RenameObject($item, $NewName)
                if ($PassThru) { $renamed }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORenameObject', 'WriteError', $Identity))
        }
    }
}
