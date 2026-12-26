function Clear-ADAccountExpiration {
    <#
    .SYNOPSIS
        Removes the expiration of an account, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        The account no longer expires. The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The account: a distinguished name, a GUID, a SID or an account name (sAMAccountName; that of
        a computer ends with $), or an object another command returned.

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
        Clear-ADAccountExpiration -Identity jdoe

        The account no longer expires.

    .EXAMPLE
        Search-ADAccount -AccountExpired -UsersOnly | Clear-ADAccountExpiration

        Removes the expiration of the users that have expired.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/clear-adaccountexpiration/

    .LINK
        Set-PSGPOObject

    .LINK
        Set-ADAccountExpiration
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADAccount')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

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
        $given = Copy-PSGPOBoundParameter -BoundParameters $PSBoundParameters -Set @{ AccountExpirationDate = $null }
        $target = Resolve-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -BoundParameters $given -Identity $Identity -Type Account
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
