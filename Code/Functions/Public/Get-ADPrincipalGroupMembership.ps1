function Get-ADPrincipalGroupMembership {
    <#
    .SYNOPSIS
        Gets the groups an account is in, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Gets the groups a user, a computer, a service account or a group is a member of, its primary
        group included; not the groups these groups are in. The groups of the domain only.

    .PARAMETER Identity
        The account or the group: a distinguished name, a GUID, a SID or an account name (that of a
        computer ends with $), or an object another command returned.

    .PARAMETER ResourceContextPartition
        Distinguished name of the naming context whose groups are searched. By default, the domain.

    .PARAMETER ResourceContextServer
        Domain controller whose groups are searched. By default, -Server.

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
        Get-ADPrincipalGroupMembership -Identity jdoe

        The groups of a user.

    .EXAMPLE
        Get-ADPrincipalGroupMembership jdoe | Where-Object Name -NE 'Domain Users' | Add-ADGroupMember -Members asmith

        Puts a user in the groups of another one.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adprincipalgroupmembership/

    .LINK
        Get-PSGPOObjectProperty

    .LINK
        Add-ADPrincipalGroupMembership
    #>
    [CmdletBinding()]
    [OutputType('Microsoft.ActiveDirectory.Management.ADGroup')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [string]$ResourceContextPartition,

        [string]$ResourceContextServer,

        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Principal -Attribute 'objectSid', 'primaryGroupID'
        if (-not $target) { return }
        try {
            $directory = if ($ResourceContextServer) { Get-PSGPOActiveDirectory -BoundParameters (Copy-PSGPOBoundParameter -BoundParameters $PSBoundParameters -Set @{ Server = $ResourceContextServer }) } else { $target.Directory }
            $plan = New-PSGPOActiveDirectoryPlan -Directory $directory -Type Group
            $filter = "(member=$(ConvertTo-PSGPOLdapFilterValue -Value $target.DistinguishedName))"
            $rid = $target.Entry.GetFirst('primaryGroupID')
            $sid = $target.Entry.GetRaw('objectSid')
            if ($rid -and $sid.Count) {
                $sidText = if ($sid[0] -is [byte[]]) { ConvertFrom-PSGPOBinarySid -Bytes ([byte[]]$sid[0]) } else { "$($sid[0])" }
                $filter = "(|$filter(objectSid=$(ConvertTo-PSGPOLdapIdentifier -Kind Sid -Value ($sidText -replace '-\d+$', "-$rid") -Directory $directory)))"
            }
            $base = if ($ResourceContextPartition) { $ResourceContextPartition } else { $directory.Domain.DistinguishedName }
            $results = @(foreach ($entry in (Search-PSGPOActiveDirectoryEntry -Directory $directory -SearchBase $base -Filter "(&(objectClass=group)$filter)" -Attribute $plan.Attribute)) { ConvertTo-PSGPOActiveDirectoryObject -Entry $entry -Plan $plan -Directory $directory })
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $Identity
            return
        }
        $results
    }
}
