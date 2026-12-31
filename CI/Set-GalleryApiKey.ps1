#Requires -Version 7.4
<#
.SYNOPSIS
    Protects the environment psgallery of the repository on GitHub, then gives it the API key of the
    PowerShell Gallery.
.DESCRIPTION
    Run by an administrator of the repository on GitHub, where gh is signed in (gh auth login), once and
    each time the key is renewed (a key of the Gallery expires after a year at most).

    1. The environment psgallery serves the tags v* only: without a rule, the workflow of any branch
       reads its secrets (this key, and the certificate that signs the module). The reviewers and the
       timer it has are kept.
    2. gh asks for the key, without showing it, and writes it in the secret PSGALLERY_API_KEY of this
       environment. It is on no command line, and kept nowhere on this computer.

    The key, on https://www.powershellgallery.com/account/apikeys: the scope "Push new packages and
    package versions", and the glob pattern HMAD, so that it publishes nothing else.
.PARAMETER Reviewer
    The users of GitHub who can approve a release: each job that reads the secrets waits for one of them.
.PARAMETER Repository
    The repository on GitHub; by default the one of this checkout (its remote origin, as gh sees it),
    whatever its name: JM2K69/PSGPOTools before it was renamed JM2K69/HMAD. Its environments and their
    secrets go with it when it is renamed.
.EXAMPLE
    ./CI/Set-GalleryApiKey.ps1
#>
[CmdletBinding()]
param(
    [string[]]$Reviewer = @(),

    [string]$Repository
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$environment = 'psgallery'
$secret = 'PSGALLERY_API_KEY'
$tags = 'v*'

if (-not (Get-Command -Name gh -CommandType Application -ErrorAction Ignore)) { throw 'gh is missing.' }

# The repository of this checkout: GitHub answers with its current name.
if (-not $Repository) {
    Push-Location -LiteralPath $PSScriptRoot
    try { $Repository = gh repo view --json nameWithOwner --jq .nameWithOwner } finally { Pop-Location }
}
$address = "repos/$Repository/environments/$environment"

# The rules the environment has: a rule that is not sent again is removed.
$rules = @(if (@(gh api "repos/$Repository/environments" --jq '.environments[].name') -contains $environment) { (gh api $address | ConvertFrom-Json).protection_rules })
$approval = $rules | Where-Object type -EQ 'required_reviewers' | Select-Object -First 1
$reviewers = @(foreach ($item in $approval.reviewers) { @{ type = $item.type; id = $item.reviewer.id } })
foreach ($login in $Reviewer) {
    $id = [long](gh api "users/$login" --jq .id)
    if ($id -notin $reviewers.id) { $reviewers += @{ type = 'User'; id = $id } }
}
$timer = $rules | Where-Object type -EQ 'wait_timer' | Select-Object -First 1
@{
    wait_timer               = [int]$timer.wait_timer
    prevent_self_review      = [bool]$approval.prevent_self_review
    reviewers                = $reviewers
    deployment_branch_policy = @{ protected_branches = $false; custom_branch_policies = $true }
} | ConvertTo-Json -Depth 4 | gh api --silent --method PUT $address --input -
$policies = @(gh api "$address/deployment-branch-policies" --jq '.branch_policies[] | "\(.type) \(.name)"')
if ($policies -notcontains "tag $tags") {
    gh api --silent --method POST "$address/deployment-branch-policies" -f "name=$tags" -f type=tag
    $policies += "tag $tags"
}
Write-Host "The environment $environment of $Repository serves: $($policies -join ', '); reviewers: $($reviewers.Count)."

gh secret set $secret --repo $Repository --env $environment
Write-Host "The secret $secret is in the environment $environment of $Repository."
