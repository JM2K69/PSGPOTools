function Add-PSGPOGroupMember {
    <#
    .SYNOPSIS
        Adds users, groups, computers or contacts to a group, as Add to a group of Active Directory
        Users and Computers.
    .DESCRIPTION
        Adds members to a group: those its scope can hold (a global group: users, computers and
        global groups; a universal group: global and universal groups too; a domain local group:
        any of them), a group not to itself. Those already members are left as they are. Written to
        the domain controller the domain is read from, then to the audit log; an add-on may refuse
        it (BeforeChange).
    .PARAMETER Identity
        The group: distinguished name, account name (DOMAIN\name too) or name; or the groups of
        Get-PSGPOObject or Find-PSGPOObject, piped.
    .PARAMETER Members
        The members to add: distinguished names, account names or names.
    .PARAMETER PassThru
        Gives the members added.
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
        Add-PSGPOGroupMember -Identity 'GL-Paris-Share-RW' -Members amartin, bdurand
    .EXAMPLE
        # Every user of a container in a group
        $users = Get-PSGPOObject -Directory $domain -Container "OU=Users,OU=Paris,OU=Sites,$($domain.Domain.DistinguishedName)" -Type User
        Add-PSGPOGroupMember -Directory $domain -Identity 'Paris - All' -Members $users.DistinguishedName
    .OUTPUTS
        GPOToolsObject
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/add-psgpogroupmember/
    .LINK
        Remove-PSGPOGroupMember
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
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
    }
    process {
        Use-PSGPODomainConfiguration -Directory $Directory
        try {
            $group = $Directory.FindObject($Identity)
            $found = @(foreach ($name in $Members) { $Directory.FindObject($name) })
            if ($PSCmdlet.ShouldProcess($group.DistinguishedName, "Add $(@($found.Name) -join ', ')")) {
                $added = $Directory.AddGroupMember($group, $found)
                if ($PassThru) { $added }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOAddGroupMember', 'WriteError', $Identity))
        }
    }
}
