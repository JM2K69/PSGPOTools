function Set-ADAccountExpiration {
    <#
    .SYNOPSIS
        Sets when an account expires, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Sets when an account expires: at a time (-DateTime), or in a time from now (-TimeSpan).
        Clear-ADAccountExpiration removes it. The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The account: a distinguished name, a GUID, a SID or an account name (sAMAccountName; that of
        a computer ends with $), or an object another command returned.

    .PARAMETER DateTime
        When the account expires, in local time; a date alone is its midnight, so that its last day
        is the day before.

    .PARAMETER TimeSpan
        Time from now to the expiration of the account: 90.00:00:00 for 90 days.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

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
        Set-ADAccountExpiration -Identity jdoe -DateTime '12/31/2027'

        The account expires at the beginning of December 31, 2027.

    .EXAMPLE
        Set-ADAccountExpiration -Identity trainee1 -TimeSpan 90.00:00:00

        The account expires in 90 days.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adaccountexpiration/

    .LINK
        Set-PSGPOObject

    .LINK
        Clear-ADAccountExpiration
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADAccount')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Position = 1)]
        [Nullable[datetime]]$DateTime,

        [Nullable[timespan]]$TimeSpan,

        [switch]$PassThru,

        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        if ($null -eq $DateTime -and $null -eq $TimeSpan) {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -TargetObject $Identity -ErrorObject ([System.ArgumentException]::new('Give when the account expires: -DateTime or -TimeSpan.', 'DateTime'))
            return
        }
        $given = Copy-PSGPOBoundParameter -BoundParameters $PSBoundParameters -Except 'DateTime', 'TimeSpan' -Set @{ AccountExpirationDate = $(if ($null -ne $DateTime) { $DateTime } else { [datetime]::Now + $TimeSpan }) }
        $target = Resolve-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -BoundParameters $given -Identity $Identity -Type Account
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
