function Set-PSGPOLapsPasswordExpiration {
    <#
    .SYNOPSIS
        Sets when the LAPS password of computers expires: now, to have a new one at once.
    .DESCRIPTION
        As "Expire now" of the LAPS tab of Active Directory Users and Computers and
        Set-LapsADPasswordExpirationTime: the expiration time of the LAPS password of the computer
        (msLAPS-PasswordExpirationTime for Windows LAPS, ms-Mcs-AdmPwdExpirationTime for legacy
        LAPS). Once it is past, the computer sets a new password at its next processing cycle
        (every hour by default), or at once with Invoke-LapsPolicyProcessing on it.

        The time is written to the domain controller the domain is read from, then to the audit log
        (SetLapsPasswordExpiration); an add-on may refuse it. A computer without LAPS is an error.
    .PARAMETER Identity
        The computers: their distinguished name, account name (PC01$) or name; the objects of
        Get-PSGPOObject and Find-PSGPOObject, piped.
    .PARAMETER WhenEffective
        When the password expires; now by default.
    .PARAMETER PassThru
        Gives the computers changed.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from and write to: its DNS name. By default, the domain
        of the computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Set-PSGPOLapsPasswordExpiration -Identity PAR-WS-001
    .EXAMPLE
        # Every computer of an organizational unit, tonight
        Get-PSGPOObject -Container 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Type Computer |
            Where-Object LapsKind | Set-PSGPOLapsPasswordExpiration -WhenEffective (Get-Date).Date.AddHours(22)
    .OUTPUTS
        GPOToolsComputer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgpolapspasswordexpiration/
    .LINK
        Get-PSGPOLapsPassword
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType('GPOToolsComputer')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DistinguishedName')]
        [string]$Identity,

        [datetime]$WhenEffective = [datetime]::Now,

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
        Use-PSGPODomainConfiguration -Directory $Directory
    }
    process {
        try {
            $computer = $Directory.FindObject($Identity)
            if ($PSCmdlet.ShouldProcess($computer.DistinguishedName, "Expire the LAPS password on $($WhenEffective.ToString('g'))")) {
                $null = $Directory.SetLapsExpiration($computer, $WhenEffective)
                if ($PassThru) { $computer }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetLapsPasswordExpiration', 'WriteError', $Identity))
        }
    }
}
