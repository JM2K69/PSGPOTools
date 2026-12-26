function Remove-ADGroup {
    <#
    .SYNOPSIS
        Deletes a group, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Deletes a group of the domain; its members stay. It asks for a confirmation; a script passes
        -Confirm:$false. An object protected from accidental deletion is refused: clear its
        protection first. The deletion is written to the audit log of HGPM.

    .PARAMETER Identity
        The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an
        object another command returned.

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
        Remove-ADGroup -Identity 'Old project'

        Deletes a group, after a confirmation.

    .EXAMPLE
        Get-ADGroup -Filter 'Name -like "tmp-*"' | Remove-ADGroup -WhatIf

        Says which groups would be deleted.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-adgroup/

    .LINK
        Remove-PSGPOObject

    .LINK
        Get-ADGroup
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Group
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Remove')) { Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command Remove-PSGPOObject }
    }
}
