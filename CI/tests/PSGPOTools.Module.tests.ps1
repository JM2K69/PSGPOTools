#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# HGPM as a module: what it exports of its sources (Code/), and the rules every file of them
# follows so that its commands and those Microsoft named live in one module.
BeforeAll {
    $Root = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
    $ModuleManifest = Join-Path $Root 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
    $Sources = Get-ChildItem -LiteralPath (Join-Path $Root 'Code') -Recurse -File -Filter '*.ps1'
}

Describe 'HGPM as a module' {
    It 'Targets PowerShell 7.4+ Core' {
        $Manifest = Test-ModuleManifest -Path $ModuleManifest
        $Manifest.PowerShellVersion | Should -Be ([version]'7.4')
        $Manifest.CompatiblePSEditions | Should -Be @('Core')
    }

    It 'Exports the function of each file of the folders Public, and nothing else' {
        $Public = @($Sources | Where-Object { $_.Directory.Name -eq 'Public' } | ForEach-Object BaseName | Sort-Object)
        $Module = Get-Module HGPM
        @($Module.ExportedFunctions.Keys | Sort-Object) | Should -Be $Public
        $Module.ExportedVariables.Count | Should -Be 0
        $Module.ExportedCmdlets.Count | Should -Be 0
    }

    It 'Defines each function and each class once: the build would keep the last one of a name' {
        $Names = @($Sources | ForEach-Object { [regex]::Matches((Get-Content -LiteralPath $_.FullName -Raw), '(?m)^(?:function|class|enum) ([\w-]+)') | ForEach-Object { $_.Groups[1].Value } })
        $Names.Count | Should -BeGreaterThan 1000
        @($Names | Group-Object | Where-Object Count -GT 1 | ForEach-Object { $_.Name }) | Should -BeNullOrEmpty
    }

    It 'Sets the variables of the module once' {
        $Set = @($Sources | ForEach-Object { [regex]::Matches((Get-Content -LiteralPath $_.FullName -Raw), '(?m)^\$script:(\w+)\s*=') | ForEach-Object { $_.Groups[1].Value } })
        @($Set | Group-Object | Where-Object Count -GT 1 | ForEach-Object { $_.Name }) | Should -BeNullOrEmpty
    }

    It 'Does not use the member form of ForEach-Object: under -WhatIf it gives nothing' {
        $Used = foreach ($Source in $Sources) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Source.FullName, [ref]$null, [ref]$null)
            $Ast.FindAll({
                    param($Node)
                    $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -in 'ForEach-Object', '%' -and
                    $Node.CommandElements.Count -gt 1 -and $Node.CommandElements[1] -is [System.Management.Automation.Language.StringConstantExpressionAst]
                }, $true) | ForEach-Object { "$($Source.Name):$($_.Extent.StartLineNumber) $($_.Extent.Text)" }
        }
        $Used | Should -BeNullOrEmpty
    }

    It 'Names the module of a command that Microsoft has too: inside HGPM, New-GPO is the one of HGPM or of RSAT' {
        $Used = foreach ($Source in $Sources) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Source.FullName, [ref]$null, [ref]$null)
            $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -cmatch '^[A-Z][a-z]+-(GP|AD)[A-Z][a-zA-Z]+$' }, $true) |
                ForEach-Object { "$($Source.Name):$($_.Extent.StartLineNumber) $($_.GetCommandName())" }
        }
        $Used | Should -BeNullOrEmpty
    }

    It 'Has a section of CHANGELOG.md for its version, which the release publishes' {
        $Data = Import-PowerShellDataFile -Path $ModuleManifest
        $Prerelease = "$($Data.PrivateData.PSData.Prerelease)".Trim()
        $Heading = '## {0}{1}' -f $Data.ModuleVersion, $(if ($Prerelease) { " - $Prerelease" })
        @(Get-Content -LiteralPath (Join-Path $Root 'CHANGELOG.md')) | Should -Contain $Heading -Because 'CI/04_Publish.ps1 refuses a version without its notes'
    }
}
