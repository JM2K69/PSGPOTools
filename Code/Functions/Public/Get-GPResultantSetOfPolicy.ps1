Function Get-GPResultantSetOfPolicy {
    <#
    .SYNOPSIS
        Writes in a file the report of the policy a computer and a user applied (RSoP).
    .DESCRIPTION
        Same name, parameters and output as Get-GPResultantSetOfPolicy of the GroupPolicy module of
        Microsoft: with -Computer its computer part, with -User the part of this user, with both or with
        none of them the two parts. As with Microsoft's command it is what was logged, not a modeling.

        On Windows the report is the one of gpresult. The part of a computer needs an administrator, and
        the firewall of another computer has to let RSoP through.

        On Linux this computer only is read, by samba-gpupdate as root, and the user part needs -User. The
        XML has the elements of the one of gpresult for what samba-gpupdate says: the GPOs applied and
        their order, not the denied ones, nor the versions, the links, the groups and the extensions; the
        settings are in elements of HGPM. Html is a page of HGPM. Namespace is empty.
    .PARAMETER ReportType
        Xml or Html.
    .PARAMETER Path
        File to write the report in; it is overwritten.
    .PARAMETER Computer
        The computer: name, DNS name, DOMAIN\name or contoso.com\name; this one by default.
    .PARAMETER User
        The user: name or DOMAIN\name; the one of the session by default, on Windows.
    .EXAMPLE
        Get-GPResultantSetOfPolicy -ReportType Html -Path ./rsop.html -Computer srv1.contoso.com
    .EXAMPLE
        Get-GPResultantSetOfPolicy -ReportType Xml -Path ./rsop.xml -User 'CONTOSO\anna'

        Get-PSGPOResult -Path ./rsop.xml reads this file.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-gpresultantsetofpolicy/
    .LINK
        Get-PSGPOResult
    #>
    [CmdletBinding(PositionalBinding = $false)]
    [OutputType('PSGPOGpoResult')]
    param(
        [string]$Computer,

        [string]$User,

        [Parameter(Mandatory)]
        [Alias('FilePath')]
        [ValidateNotNullOrEmpty()]
        [string]$Path,

        [Parameter(Mandatory)]
        [ValidateSet('Xml', 'Html')]
        [string]$ReportType
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $file = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path)
        $mode = if ($Computer -and -not $User) { 'Computer' } elseif ($User -and -not $Computer) { 'User' } else { 'UserAndComputer' }
        $target = Resolve-PSGPOGpoComputer -Name $Computer
        $account = $User
        try {
            if ($IsWindows) {
                $run = Invoke-PSGPONativeCommand -FilePath (Join-Path ([Environment]::SystemDirectory) 'gpresult.exe') -TimeoutSeconds 300 `
                    -ArgumentList @(Get-PSGPOGpresultArgument -Path $file -ReportType $ReportType -Mode $mode -Computer $target -User $User)
                if ($run.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $file)) { throw "gpresult failed (exit code $($run.ExitCode)): $((@($run.Error) + @($run.Output) | Where-Object { $_ }) -join ' ')" }
                if (-not $account) { $account = "$([Environment]::UserDomainName)\$([Environment]::UserName)" }
            } else {
                if ($target) { throw "On Linux the policy of this computer only is read, not the one of $target`: run the command there." }
                if (-not $User) {
                    if ($mode -eq 'UserAndComputer') { Write-Warning 'The report has the computer part only: on Linux the user part needs -User.' }
                    $mode = 'Computer'
                }
                $scope = if ($mode -eq 'UserAndComputer') { 'All' } else { $mode }
                $read = @{ Scope = $scope }
                if ($User) { $read.User = $User }
                try {
                    $result = Get-PSGPOResult @read
                } catch {
                    # The -Path the message of HGPM speaks of is not the one of this command.
                    if ($_.Exception.Message -match 'run it as root') { throw 'samba-gpupdate reads the policy with the account of this computer: run the command as root (sudo pwsh).' }
                    throw
                }
                # The user part alone: its GPOs are not those of the computer.
                if ($mode -eq 'User') { $result.Computer = '' }
                $text = if ($ReportType -eq 'Xml') { ConvertTo-PSGPORsopXml -Result $result } else { ConvertTo-PSGPORsopHtml -Result $result }
                Save-PSGPOGpoReport -Text $text -ReportType $ReportType -Path $file
            }
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'GetGpoResultFailed' -Target $(if ($Computer) { $Computer } else { [Environment]::MachineName })))
            return
        }
        $object = [pscustomobject]@{
            RsopMode = 'Logging'
            Namespace = ''
            LoggingComputer = $(if ($Computer) { $Computer } else { [Environment]::MachineName })
            LoggingUser = $account
            LoggingMode = $mode
        }
        $object.PSObject.TypeNames.Insert(0, 'Microsoft.GroupPolicy.GPRsop')
        $object.PSObject.TypeNames.Insert(0, 'PSGPOGpoResult')
        $object
    }
}
