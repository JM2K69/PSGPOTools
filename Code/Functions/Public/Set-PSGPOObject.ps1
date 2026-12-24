function Set-PSGPOObject {
    <#
    .SYNOPSIS
        Changes an object or a container: its attributes, its protection from accidental deletion.
    .DESCRIPTION
        Changes its attributes, as its property pages and the Attribute Editor of Active Directory
        Users and Computers do, and as Set-ADObject: -Replace gives an attribute its values (an
        empty one clears it), -Add and -Remove add values to an attribute of several values or
        remove some, -Clear clears attributes. Over LDAP in one request, the domain controller
        checking each value; the names, the groups, the passwords and what the domain controller
        keeps are not changed here (Rename-PSGPOObject, Add-PSGPOGroupMember,
        Set-PSGPOAccountPassword).

        Protects an object or a container from accidental deletion, or no longer, as "Protect object
        from accidental deletion" of its properties in Active Directory Users and Computers: an
        explicit ACE denies Everyone to delete it (and the objects of its container). Written to the
        domain controller the domain is read from, then to the audit log; an add-on may refuse it
        (BeforeChange).
    .PARAMETER Identity
        The object: distinguished name, account name (DOMAIN\name too), user principal name or name;
        or the objects of Get-PSGPOObject or Find-PSGPOObject, piped.
    .PARAMETER Replace
        The attributes and their new values: @{ description = 'Helpdesk'; otherTelephone = '01 02', '03 04' }.
    .PARAMETER Add
        Values added to attributes of several values: @{ otherTelephone = '05 06' }.
    .PARAMETER Remove
        Values removed from attributes of several values.
    .PARAMETER Clear
        The attributes cleared: their values removed.
    .PARAMETER ProtectedFromAccidentalDeletion
        $true: protected from accidental deletion; $false: no longer.
    .PARAMETER PassThru
        Gives the object changed.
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
        Set-PSGPOObject -Identity "OU=Staging,$($domain.Domain.DistinguishedName)" -ProtectedFromAccidentalDeletion $false
    .EXAMPLE
        Set-PSGPOObject -Identity amartin -Replace @{ title = 'Accountant'; department = 'Finance' } -Clear pager
    .EXAMPLE
        Get-PSGPOObject -Container 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Type User | Set-PSGPOObject -Replace @{ company = 'Contoso' } -WhatIf
    .OUTPUTS
        GPOToolsObject
        GPOToolsContainer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgpoobject/
    .LINK
        Remove-PSGPOObject
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType('GPOToolsObject', 'GPOToolsContainer')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [hashtable]$Replace,

        [hashtable]$Add,

        [hashtable]$Remove,

        [string[]]$Clear,

        [bool]$ProtectedFromAccidentalDeletion,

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
            $protection = $PSBoundParameters.ContainsKey('ProtectedFromAccidentalDeletion')
            $replaced = @{}
            if ($Replace) { foreach ($name in $Replace.Keys) { $replaced[$name] = $Replace[$name] } }
            foreach ($name in $Clear) { $replaced[$name] = @() }
            if (-not $protection -and -not $replaced.Count -and -not $Add -and -not $Remove) { throw 'Give what changes: -Replace, -Add, -Remove, -Clear or -ProtectedFromAccidentalDeletion.' }
            $item = $Directory.FindObject($Identity)
            $names = @($replaced.Keys) + @(if ($Add) { $Add.Keys }) + @(if ($Remove) { $Remove.Keys }) | Select-Object -Unique
            if ($names.Count -and $PSCmdlet.ShouldProcess($item.DistinguishedName, "Change $($names -join ', ')")) {
                $Directory.SetAttributes($item, $replaced, $(if ($Add) { $Add } else { @{} }), $(if ($Remove) { $Remove } else { @{} }))
            }
            $what = if ($ProtectedFromAccidentalDeletion) { 'Protect from accidental deletion' } else { 'Clear the protection from accidental deletion' }
            if ($protection -and $PSCmdlet.ShouldProcess($item.DistinguishedName, $what)) {
                $Directory.SetDeletionProtection($item, $ProtectedFromAccidentalDeletion)
            }
            if ($PassThru) { $Directory.FindObject($item.DistinguishedName) }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetObject', 'WriteError', $Identity))
        }
    }
}
