#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# Get-GPResultantSetOfPolicy and Invoke-GPUpdate, named as those of the GroupPolicy module of Microsoft
# (Code/HGPM): the arguments they give to gpresult, samba-gpupdate and Invoke-PSGPOUpdate, mocked, and
# the report written from a result of Samba (Fixtures/Rsop).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $Fixtures = Join-Path $PSScriptRoot 'Fixtures' 'Rsop'
        # A command that must fail without stopping: its errors.
        function Get-CommandError {
            param([scriptblock]$Script)
            # A test stops at its errors: the commands obey the preference of what calls them.
            $ErrorActionPreference = 'Continue'
            @(& $Script 2>&1 | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] })
        }
    }

    Describe 'The computer they are asked' {
        It 'Takes <_> for this computer' -ForEach @('', '.', 'localhost', [Environment]::MachineName, "CONTOSO\$([Environment]::MachineName)`$") {
            Resolve-PSGPOGpoComputer -Name $_ | Should -Be ''
        }

        It 'Reaches <Name> as <Expected>' -ForEach @(
            @{ Name = 'PC-NOT-ME'; Expected = 'PC-NOT-ME' }
            @{ Name = 'CONTOSO\PC-NOT-ME'; Expected = 'PC-NOT-ME' }
            @{ Name = 'contoso.com\PC-NOT-ME'; Expected = 'PC-NOT-ME.contoso.com' }
            @{ Name = 'pc-not-me.contoso.com'; Expected = 'pc-not-me.contoso.com' }
        ) {
            Resolve-PSGPOGpoComputer -Name $Name | Should -Be $Expected
        }
    }

    Describe 'Get-GPResultantSetOfPolicy' {
        It 'Asks gpresult for <Text>' -ForEach @(
            @{ With = @{ ReportType = 'Xml'; Mode = 'UserAndComputer' }; Text = '/x r.out /f' }
            @{ With = @{ ReportType = 'Html'; Mode = 'Computer'; Computer = 'PC01' }; Text = '/s PC01 /scope computer /h r.out /f' }
            @{ With = @{ ReportType = 'Xml'; Mode = 'User'; User = 'CONTOSO\anna' }; Text = '/user CONTOSO\anna /scope user /x r.out /f' }
            @{ With = @{ ReportType = 'Xml'; Mode = 'UserAndComputer'; Computer = 'PC01'; User = 'CONTOSO\anna' }; Text = '/s PC01 /user CONTOSO\anna /x r.out /f' }
        ) {
            @(Get-PSGPOGpresultArgument -Path 'r.out' @With) -join ' ' | Should -Be $Text
        }

        It 'Writes an XML the reader of gpresult takes back: the same GPOs in the same order' {
            $Result = Get-PSGPOResult -Path (Join-Path $Fixtures 'rsop-computer.txt') -Scope Computer
            $Result.Computer = 'dc1 & "co"'
            $Xml = ConvertTo-PSGPORsopXml -Result $Result
            $Read = ConvertFrom-PSGPOGpresultXml -Xml $Xml
            $Read.Computer | Should -Be 'dc1 & "co"'
            $Read.User | Should -BeNullOrEmpty
            @($Read.ComputerGpos | ForEach-Object { "$($_.Precedence) $($_.Name) $($_.Applied)" }) | Should -Be @($Result.ComputerGpos | ForEach-Object { "$($_.Precedence) $($_.Name) $($_.Applied)" })
            # The settings too, in elements of HGPM.
            @(([xml]$Xml).SelectNodes("//*[local-name()='Setting']")).Count | Should -Be @($Result.Settings).Count
        }

        It 'Writes a page with the GPOs and their settings, its texts escaped' {
            $Result = Get-PSGPOResult -Path (Join-Path $Fixtures 'rsop-computer.txt') -Scope Computer
            $Result.Computer = 'dc1'
            $Result.ComputerGpos[0].Name = '<b>GPO</b>'
            $Html = ConvertTo-PSGPORsopHtml -Result $Result
            $Html | Should -BeLike '<!DOCTYPE html>*MinimumPasswordLength*</html>*'
            $Html | Should -BeLike '*&lt;b&gt;GPO&lt;/b&gt;*'
            $Html | Should -Not -BeLike '*<b>GPO*'
        }

        Describe 'On Linux' -Skip:$IsWindows {
            BeforeEach {
                Mock Get-PSGPOResult {
                    # As the command does: this computer is named whatever the part asked.
                    $Read = @{ Computer = 'dc1'; User = $User }
                    if ($Scope -ne 'User') { $Read.ComputerLine = Get-Content -LiteralPath (Join-Path $Fixtures 'rsop-computer.txt') }
                    if ($Scope -ne 'Computer') { $Read.UserLine = Get-Content -LiteralPath (Join-Path $Fixtures 'rsop-user.txt') }
                    New-PSGPOSambaResult @Read
                }
            }

            It 'Writes the report, over the one before, and gives what Microsoft gives' {
                $File = Join-Path $TestDrive 'r.xml'
                'before' | Set-Content -LiteralPath $File
                $Rsop = Get-GPResultantSetOfPolicy -ReportType Xml -Path $File -User 'CONTOSO\anna' -WarningVariable Said
                $Said | Should -BeNullOrEmpty
                $Rsop.RsopMode | Should -Be 'Logging'
                $Rsop.LoggingUser | Should -Be 'CONTOSO\anna'
                $Rsop.LoggingMode | Should -Be 'User'
                $Rsop.LoggingComputer | Should -Be ([Environment]::MachineName)
                $Rsop.PSObject.TypeNames | Should -Contain 'Microsoft.GroupPolicy.GPRsop'
                $Read = ConvertFrom-PSGPOGpresultXml -Xml (Get-Content -LiteralPath $File -Raw)
                $Read.User | Should -Be 'CONTOSO\anna'
                $Read.Computer | Should -BeNullOrEmpty -Because '-User alone is the user part'
                Should -Invoke Get-PSGPOResult -Times 1 -Exactly -ParameterFilter { $Scope -eq 'User' -and $User -eq 'CONTOSO\anna' }
            }

            It 'Gives both parts for this computer and a user, and the computer part without a user, with a warning' {
                $File = Join-Path $TestDrive 'r.html'
                (Get-GPResultantSetOfPolicy -ReportType Html -Path $File -Computer localhost -User anna).LoggingMode | Should -Be 'UserAndComputer'
                Get-Content -LiteralPath $File -Raw | Should -BeLike '*Computer configuration*User configuration*'
                (Get-GPResultantSetOfPolicy -ReportType Html -Path $File -WarningVariable Said -WarningAction SilentlyContinue).LoggingMode | Should -Be 'Computer'
                "$Said" | Should -BeLike '*-User*'
                $null = Get-GPResultantSetOfPolicy -ReportType Html -Path $File -Computer localhost -WarningVariable Quiet
                $Quiet | Should -BeNullOrEmpty
            }

            It 'Says that another computer, or a user without root, cannot be read, and writes no file' {
                $File = Join-Path $TestDrive 'none.xml'
                $Problem = Get-CommandError { Get-GPResultantSetOfPolicy -ReportType Xml -Path $File -Computer PC-NOT-ME }
                $Problem[0].FullyQualifiedErrorId | Should -BeLike 'GetGpoResultFailed*'
                $Problem[0].Exception.Message | Should -BeLike '*this computer only*'
                Mock Get-PSGPOResult { throw 'samba-gpupdate needs root: run it as root (sudo pwsh), or give -Path.' }
                (Get-CommandError { Get-GPResultantSetOfPolicy -ReportType Xml -Path $File -Computer localhost })[0].Exception.Message | Should -Not -BeLike '*-Path*'
                Test-Path -LiteralPath $File | Should -BeFalse
            }
        }

        It 'Gives the report of gpresult on Windows, and its failure' -Skip:(-not $IsWindows) {
            $File = Join-Path $TestDrive 'w.xml'
            Mock Invoke-PSGPONativeCommand { 'x' | Set-Content -LiteralPath $File; [pscustomobject]@{ ExitCode = 0; Output = @(); Error = '' } }
            (Get-GPResultantSetOfPolicy -ReportType Xml -Path $File -Computer PC-NOT-ME).LoggingMode | Should -Be 'Computer'
            Should -Invoke Invoke-PSGPONativeCommand -Times 1 -Exactly -ParameterFilter { $ArgumentList -contains 'PC-NOT-ME' -and $ArgumentList -contains '/x' }
            Mock Invoke-PSGPONativeCommand { [pscustomobject]@{ ExitCode = 1; Output = @(); Error = 'The RPC server is unavailable.' } }
            (Get-CommandError { Get-GPResultantSetOfPolicy -ReportType Xml -Path $File -Computer PC-NOT-ME })[0].Exception.Message | Should -BeLike '*RPC server*'
        }
    }

    Describe 'Invoke-GPUpdate' {
        BeforeEach { Mock Invoke-PSGPOUpdate { [pscustomobject]@{ Computer = 'here'; Target = $Target; Succeeded = $true; Output = 'done' } } }

        It 'Applies the GPOs of this computer, and gives nothing as Microsoft' {
            Invoke-GPUpdate | Should -BeNullOrEmpty
            Should -Invoke Invoke-PSGPOUpdate -Times 1 -Exactly -ParameterFilter { $Target -eq 'All' -and -not $Force -and -not $ComputerName }
            Invoke-GPUpdate -Computer localhost -Target Computer -Force
            Should -Invoke Invoke-PSGPOUpdate -Times 1 -Exactly -ParameterFilter { $Target -eq 'Computer' -and $Force -and -not $ComputerName }
        }

        It 'Warns once about what it does not honour' {
            '', '' | Invoke-GPUpdate -RandomDelayInMinutes 0 -Boot -LogOff -WarningVariable Said -WarningAction SilentlyContinue
            @($Said).Count | Should -Be 1
            "$Said" | Should -BeLike '-Boot, -LogOff are not honoured*'
            Invoke-GPUpdate -RandomDelayInMinutes 0 -WarningVariable Quiet
            $Quiet | Should -BeNullOrEmpty
            { Invoke-GPUpdate -Sync -Force } | Should -Throw -ErrorId 'AmbiguousParameterSet*'
        }

        It 'Gives the failure of a computer as an error' {
            Mock Invoke-PSGPOUpdate { [pscustomobject]@{ Computer = 'here'; Target = 'All'; Succeeded = $false; Output = 'no domain controller' } }
            $Problem = Get-CommandError { Invoke-GPUpdate }
            $Problem[0].FullyQualifiedErrorId | Should -BeLike 'InvokeGpoUpdateFailed*'
            $Problem[0].Exception.Message | Should -BeLike '*no domain controller*'
        }

        It 'Applies nothing with -WhatIf' {
            Invoke-GPUpdate -WhatIf
            Should -Invoke Invoke-PSGPOUpdate -Times 0
        }

        It 'Refuses another computer and the user part alone on Linux' -Skip:$IsWindows {
            $Problem = Get-CommandError { [pscustomobject]@{ DNSHostName = 'pc-not-me.contoso.com' } | Invoke-GPUpdate }
            $Problem[0].Exception.Message | Should -BeLike '*pc-not-me.contoso.com*run the command there*'
            (Get-CommandError { Invoke-GPUpdate -Target User })[0].Exception.Message | Should -BeLike '*Invoke-PSGPOUpdate -Target User -User*'
            Should -Invoke Invoke-PSGPOUpdate -Times 0
        }

        It 'Gives a job for each computer with -AsJob, whose error is the one of the command' -Skip:$IsWindows {
            $Jobs = @('pc-1.contoso.com', 'pc-2.contoso.com' | Invoke-GPUpdate -AsJob)
            $Jobs.Count | Should -Be 2
            $Jobs[0] | Should -BeOfType ([System.Management.Automation.Job])
            Should -Invoke Invoke-PSGPOUpdate -Times 0
            $null = $Jobs | Wait-Job -Timeout 60
            $Problem = Get-CommandError { $Jobs | Receive-Job }
            $Problem.Count | Should -Be 2
            $Problem[0].Exception.Message | Should -BeLike '*run the command there*'
            $Jobs | Remove-Job -Force
        }

        It 'Reaches the computers of the pipeline on Windows' -Skip:(-not $IsWindows) {
            [pscustomobject]@{ DNSHostName = 'pc-not-me.contoso.com' } | Invoke-GPUpdate
            Should -Invoke Invoke-PSGPOUpdate -Times 1 -Exactly -ParameterFilter { $ComputerName -eq 'pc-not-me.contoso.com' }
        }
    }
}
