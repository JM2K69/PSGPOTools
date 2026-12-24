function Enable-PSGPOAccount {
    <#
    .SYNOPSIS
        Enables an account, as Enable Account of Active Directory Users and Computers.
    .DESCRIPTION
        Clears ACCOUNTDISABLE in the userAccountControl of a user or a computer: it can log on
        again. Written to the domain controller the domain is read from, then to the audit log; an
        add-on may refuse it (BeforeChange). The domain refuses to enable a user without a password
        when its policy asks one: reset its password first (Set-PSGPOAccountPassword).
    .PARAMETER Identity
        The account: distinguished name, account name (DOMAIN\name too), user principal name or
        name; or an object of Get-PSGPOObject or Find-PSGPOObject, piped.
    .PARAMETER PassThru
        Gives the account changed.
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
        Enable-PSGPOAccount -Identity 'CORP\amartin'
    .OUTPUTS
        GPOToolsUser
        GPOToolsComputer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/enable-psgpoaccount/
    .LINK
        Disable-PSGPOAccount
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsObject])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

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
            $account = $Directory.FindAccount($Identity)
            if ($PSCmdlet.ShouldProcess($account.DistinguishedName, 'Enable the account')) {
                $Directory.SetAccountEnabled($account, $true)
                if ($PassThru) { $account }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOEnableAccount', 'WriteError', $Identity))
        }
    }
}
