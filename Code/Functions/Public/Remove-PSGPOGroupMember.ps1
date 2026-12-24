function Remove-PSGPOGroupMember {
    <#
    .SYNOPSIS
        Removes users, groups, computers or contacts from a group, as Remove of the page Members of
        Active Directory Users and Computers.
    .DESCRIPTION
        Removes members from a group; those no longer members are left as they are. An account is
        not removed from its primary group: set another primary group first. Written to the domain
        controller the domain is read from, then to the audit log; an add-on may refuse it
        (BeforeChange).

        It asks to confirm: -Confirm:$false not to.
    .PARAMETER Identity
        The group: distinguished name, account name (DOMAIN\name too) or name; or the groups of
        Get-PSGPOObject or Find-PSGPOObject, piped.
    .PARAMETER Members
        The members to remove: distinguished names, account names or names.
    .PARAMETER PassThru
        Gives the members removed.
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
        Remove-PSGPOGroupMember -Identity 'GL-Paris-Share-RW' -Members amartin -Confirm:$false
    .OUTPUTS
        GPOToolsObject
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgpogroupmember/
    .LINK
        Add-PSGPOGroupMember
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', DefaultParameterSetName = 'Domain')]
    [OutputType('GPOToolsObject')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [Parameter(Mandatory, Position = 1)]
        [string[]]$Members,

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
            $group = $Directory.FindObject($Identity)
            $found = @(foreach ($name in $Members) { $Directory.FindObject($name) })
            if ($PSCmdlet.ShouldProcess($group.DistinguishedName, "Remove $(@($found.Name) -join ', ')")) {
                $removed = $Directory.RemoveGroupMember($group, $found)
                if ($PassThru) { $removed }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveGroupMember', 'WriteError', $Identity))
        }
    }
}
