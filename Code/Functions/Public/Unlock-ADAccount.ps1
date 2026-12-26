function Unlock-ADAccount {
    <#
    .SYNOPSIS
        Unlocks an account, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Unlocks an account the wrong passwords locked out. The change is written to the audit log of
        HGPM.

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
        Unlock-ADAccount -Identity jdoe

        Unlocks a user.

    .EXAMPLE
        Search-ADAccount -LockedOut | Unlock-ADAccount

        Unlocks every account locked out.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/unlock-adaccount/

    .LINK
        Unlock-PSGPOAccount

    .LINK
        Search-ADAccount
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
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Account
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Unlock')) { Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command {
                param($Locked)
                # HGPM unlocks the users: a computer by its attribute.
                if ($Locked.Entry.GetText('objectClass') -contains 'computer') { Set-PSGPOObject -Identity $Locked.DistinguishedName -Replace @{ lockoutTime = '0' } -Directory $Locked.Directory -Confirm:$false -ErrorAction Stop }
                else { Unlock-PSGPOAccount -Identity $Locked.DistinguishedName -Directory $Locked.Directory -Confirm:$false -ErrorAction Stop }
            } -PassThru:$PassThru }
    }
}
