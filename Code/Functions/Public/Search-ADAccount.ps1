function Search-ADAccount {
    <#
    .SYNOPSIS
        Finds accounts by their state, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Finds the users, the computers and the service accounts that are disabled, expired, about to
        expire, inactive, locked out, or whose password has expired or never expires. HGPM reads the
        directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers
        as a Windows one.

        LockedOut and PasswordExpired are what the domain controller computes now. An account is
        inactive by lastLogonTimestamp, replicated up to two weeks late, and one that never logged
        on is inactive too. Without -DateTime nor -TimeSpan, -AccountExpiring looks 10 days ahead,
        -AccountInactive 15 days back.

    .PARAMETER AccountDisabled
        The disabled accounts.

    .PARAMETER AccountExpired
        The accounts that have expired.

    .PARAMETER AccountExpiring
        The accounts that expire before -DateTime, or within -TimeSpan (10 days by default).

    .PARAMETER AccountInactive
        The accounts that have not logged on since -DateTime, or for -TimeSpan (15 days by default).

    .PARAMETER LockedOut
        The accounts locked out.

    .PARAMETER PasswordExpired
        The accounts whose password has expired, or must be changed at the next logon.

    .PARAMETER PasswordNeverExpires
        The accounts whose password never expires.

    .PARAMETER DateTime
        A time, in local time, for -AccountExpiring and -AccountInactive.

    .PARAMETER TimeSpan
        A time from now for -AccountExpiring, before now for -AccountInactive: 90.00:00:00 for 90
        days.

    .PARAMETER ComputersOnly
        The computers only.

    .PARAMETER UsersOnly
        The users only.

    .PARAMETER ResultPageSize
        Number of objects the domain controller gives at a time. By default, 500.

    .PARAMETER ResultSetSize
        Number of objects to return at most. By default ($null), all of them.

    .PARAMETER SearchBase
        Distinguished name of the container to search. By default, the domain.

    .PARAMETER SearchScope
        Base (or 0: -SearchBase only), OneLevel (or 1: what is directly in it) or Subtree (or 2, the
        default: all that is below it).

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
        Search-ADAccount -LockedOut

        The accounts locked out.

    .EXAMPLE
        Search-ADAccount -AccountInactive -TimeSpan 90.00:00:00 -UsersOnly | Where-Object Enabled

        The enabled users that have not logged on for 90 days.

    .EXAMPLE
        Search-ADAccount -AccountExpiring -DateTime '1/31/2027' -SearchBase 'OU=Trainees,DC=example,DC=com'

        The accounts of an organizational unit that expire before a date.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/search-adaccount/

    .LINK
        Find-PSGPOObject

    .LINK
        Unlock-ADAccount
    #>
    [CmdletBinding()]
    [OutputType('Microsoft.ActiveDirectory.Management.ADAccount')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'AccountDisabled')]
        [switch]$AccountDisabled,

        [Parameter(Mandatory, ParameterSetName = 'AccountExpired')]
        [switch]$AccountExpired,

        [Parameter(Mandatory, ParameterSetName = 'AccountExpiring')]
        [switch]$AccountExpiring,

        [Parameter(Mandatory, ParameterSetName = 'AccountInactive')]
        [switch]$AccountInactive,

        [Parameter(Mandatory, ParameterSetName = 'LockedOut')]
        [switch]$LockedOut,

        [Parameter(Mandatory, ParameterSetName = 'PasswordExpired')]
        [switch]$PasswordExpired,

        [Parameter(Mandatory, ParameterSetName = 'PasswordNeverExpires')]
        [switch]$PasswordNeverExpires,

        [Parameter(ParameterSetName = 'AccountExpiring')]
        [Parameter(ParameterSetName = 'AccountInactive')]
        [Nullable[datetime]]$DateTime,

        [Parameter(ParameterSetName = 'AccountExpiring')]
        [Parameter(ParameterSetName = 'AccountInactive')]
        [Nullable[timespan]]$TimeSpan,

        [switch]$ComputersOnly,

        [switch]$UsersOnly,

        [int]$ResultPageSize,

        [Nullable[int]]$ResultSetSize,

        [string]$SearchBase,

        [ValidateSet('Base', 'OneLevel', 'Subtree', '0', '1', '2')]
        [string]$SearchScope,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        $now = [datetime]::Now
        $test = $null
        $filter = switch ($PSCmdlet.ParameterSetName) {
            'AccountDisabled' { 'Enabled -eq $false' }
            'AccountExpired' { "AccountExpirationDate -le $($now.ToFileTime())" }
            'AccountExpiring' {
                $until = if ($null -ne $DateTime) { $DateTime } elseif ($null -ne $TimeSpan) { $now + $TimeSpan } else { $now.AddDays(10) }
                "AccountExpirationDate -gt $($now.ToFileTime()) -and AccountExpirationDate -le $($until.ToFileTime())"
            }
            'AccountInactive' {
                # A time from now, whatever its sign.
                $since = if ($null -ne $DateTime) { $DateTime } elseif ($null -ne $TimeSpan) { $now - $TimeSpan.Duration() } else { $now.AddDays(-15) }
                "LastLogonDate -le $($since.ToFileTime()) -or LastLogonDate -notlike '*'"
            }
            # What the domain controller computes is not searched: the likely ones, then their state.
            'LockedOut' { $test = { $_.LockedOut }; 'LockedOut -eq $true' }
            'PasswordExpired' { $test = { $_.PasswordExpired }; 'PasswordNeverExpires -eq $false' }
            'PasswordNeverExpires' { 'PasswordNeverExpires -eq $true' }
        }
        if ($UsersOnly) { $filter = "($filter) -and -not (ObjectClass -eq 'computer')" }
        if ($ComputersOnly) { $filter = "($filter) -and ObjectClass -eq 'computer'" }
        $given = Copy-PSGPOBoundParameter -BoundParameters $PSBoundParameters -Set @{ LDAPFilter = ConvertTo-PSGPOLdapFilter -Filter $filter -Type Account -SessionState $ExecutionContext.SessionState }
        Invoke-PSGPOActiveDirectoryGet -Cmdlet $PSCmdlet -BoundParameters $given -Type Account -Test $test
    }
}
