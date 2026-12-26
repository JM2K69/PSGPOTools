function Get-ADGroupMember {
    <#
    .SYNOPSIS
        Gets the members of a group, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Gets the users, the groups, the computers and the service accounts of a group, those whose
        primary group it is included; not the contacts, as with Microsoft's module (the property
        Members of Get-ADGroup has them). With -Recursive, what the groups in it hold too, once
        each, and not these groups. A member of another domain of the forest is not found: HGPM
        searches the domain of the group.

    .PARAMETER Identity
        The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an
        object another command returned.

    .PARAMETER Recursive
        The members of the groups in the group too, at any depth, without these groups.

    .PARAMETER Partition
        Distinguished name of the naming context where -Identity is looked for when it is not a
        distinguished name. By default, the domain.

    .PARAMETER Server
        Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or
        the name of its domain. By default, the domain controller HGPM finds for this computer.

    .PARAMETER Credential
        Account to connect with. By default, the one of the session (Kerberos). Outside Windows its
        password goes over LDAPS, which this parameter turns on.

    .PARAMETER AuthType
        Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential,
        over LDAPS).

    .EXAMPLE
        Get-ADGroupMember -Identity 'Domain Admins' -Recursive

        Every account that is an administrator of the domain, by any group.

    .EXAMPLE
        Get-ADGroupMember 'Sales' | Where-Object ObjectClass -EQ 'user' | Get-ADUser -Properties Office

        The users of a group, with their office.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adgroupmember/

    .LINK
        Get-PSGPOObjectProperty

    .LINK
        Add-ADGroupMember
    #>
    [CmdletBinding()]
    [OutputType('Microsoft.ActiveDirectory.Management.ADPrincipal')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [switch]$Recursive,

        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Group -Attribute 'objectSid'
        if (-not $target) { return }
        try {
            $plan = New-PSGPOActiveDirectoryPlan -Directory $target.Directory -Type Principal
            $results = @(foreach ($entry in (Get-PSGPOActiveDirectoryMember -Directory $target.Directory -Group $target.Entry -Attribute $plan.Attribute -Recursive:$Recursive)) { ConvertTo-PSGPOActiveDirectoryObject -Entry $entry -Plan $plan -Directory $target.Directory })
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $Identity
            return
        }
        $results
    }
}
