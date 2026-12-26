Function Get-GPPermission {
    <#
    .SYNOPSIS
        Gets the permission level of the accounts on a GPO.
    .DESCRIPTION
        Same name, alias (Get-GPPermissions), parameters and output as Get-GPPermission of the
        GroupPolicy module of Microsoft: Trustee (Name, Domain, Sid, SidType, DSPath), Permission
        (GpoRead, GpoApply, GpoEdit, GpoEditDeleteModifySecurity, GpoCustom), Inherited and Denied.
        An account with no permission of its own on the GPO is an error, not terminating.

        What differs: Sid is a text, with its Value property, as the class of Windows does not exist on
        Linux; an account of another domain is given by its SID; -TargetType may be left out.
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER TargetName
        The account: name, DOMAIN\name, name@domain, NT AUTHORITY\name or its SID; a computer with or
        without its final $.
    .PARAMETER TargetType
        User, Group or Computer: an account of another type is an error.
    .PARAMETER All
        The permissions of all the accounts.
    .PARAMETER DomainName
        DNS name of the domain of the GPO; the one of the computer by default.
    .PARAMETER Server
        Domain controller to read; the PDC emulator of the domain by default.
    .EXAMPLE
        Get-GPPermission -Name 'Servers - Baseline' -TargetName 'Domain Admins' -TargetType Group
    .EXAMPLE
        Get-GPO -All | ForEach-Object { $gpo = $_; $gpo | Get-GPPermission -All | Select-Object @{ n = 'Gpo'; e = { $gpo.DisplayName } }, Trustee, Permission }

        The permissions of all the GPOs of the domain.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-gppermission/
    .LINK
        Get-PSGPOPermission
    #>
    [CmdletBinding(DefaultParameterSetName = 'SourcebyGUID')]
    [Alias('Get-GPPermissions')]
    [OutputType('PSGPOGpoPermission')]
    param(
        [Parameter(ParameterSetName = 'SourcebyGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'SourcebyName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [ValidateNotNullOrEmpty()]
        [string]$TargetName,

        [ValidateSet('Computer', 'User', 'Group')]
        [string]$TargetType,

        [switch]$All,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('Domain')]
        [string]$DomainName,

        [Alias('DC')]
        [string]$Server
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        if (-not $All -and -not $TargetName) {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message 'Give the account with -TargetName and -TargetType, or -All for all of them.' -Id 'GpoTrusteeRequired' -Category InvalidArgument -Target $null))
            return
        }
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $DomainName -Server $Server
        $gpo = Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name
        if (-not $gpo) { return }
        try {
            $trustee = if (-not $All) { Resolve-PSGPOGpoTrustee -Directory $directory -Name $TargetName -Type $TargetType }
            if ($trustee -and $trustee.Error) { $PSCmdlet.WriteError($trustee.Error); return }
            $rows = @(Get-PSGPOGpoPermission -Directory $directory -Gpo $gpo)
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'GetGpoPermissionFailed' -Target $gpo.DisplayName))
            return
        }
        if ($All) { return $rows }
        # Its own permission first, else the one it inherits: the rows are in this order.
        $row = @($rows | Where-Object { $_.Trustee.Sid -eq $trustee.Sid })[0]
        if ($row) { return $row }
        $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The account '$TargetName' has no permission on the GPO '$($gpo.DisplayName)'." -Id 'GpoPermissionNotFound' -Category ObjectNotFound -Target $TargetName))
    }
}
