#Requires -Version 7.4
<#
.SYNOPSIS
    Makes the key that signs the APT repository of HMAD, and gives it to the Documentation workflow.
.DESCRIPTION
    Run once, by an administrator of the repository on GitHub, where gh is signed in (gh auth login):
    - the environment apt of the repository, which serves the default branch only: the workflow of
      another branch, or of a pull request, cannot read the key;
    - the private key, in the secret APT_SIGNING_KEY of this environment. It is made in a temporary
      folder, never shown, and kept nowhere else;
    - the public key, in CI/debian/hmad-archive-keyring.asc, to commit: the repository is published once
      it is on the default branch, and signed with this key only;
    - its fingerprint, in the pages of the installation (docs/en and docs/fr), to commit too: the
      computers check the key they download with it.

    The computers that install HMAD trust the public key they downloaded, for this repository only: with
    another one, each of them has to download it again. So the key never expires (nobody could extend
    it, the secret cannot be read back), and the command refuses to replace it.
.PARAMETER Repository
    The repository on GitHub; by default the one of this checkout (its remote origin, as gh sees it),
    whatever its name: JM2K69/PSGPOTools before it was renamed JM2K69/HMAD. Its environments and their
    secrets go with it when it is renamed.
.EXAMPLE
    ./CI/New-AptSigningKey.ps1
#>
[CmdletBinding()]
param(
    [string]$Repository
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$environment = 'apt'
$secret = 'APT_SIGNING_KEY'
$identity = 'HMAD APT repository (JM2K69)'
$publicKey = Join-Path $PSScriptRoot 'debian' 'hmad-archive-keyring.asc'
# Where the pages of the installation give the fingerprint, until the key is made.
$marker = 'APT-KEY-FINGERPRINT'

foreach ($command in 'gh', 'gpg', 'gpgconf') {
    if (-not (Get-Command -Name $command -CommandType Application -ErrorAction Ignore)) { throw "$command is missing." }
}

# The repository of this checkout: GitHub answers with its current name.
if (-not $Repository) {
    Push-Location -LiteralPath $PSScriptRoot
    try { $Repository = gh repo view --json nameWithOwner --jq .nameWithOwner } finally { Pop-Location }
}
if (Test-Path -LiteralPath $publicKey) { throw "$publicKey is there: the repository has its key." }
$branch = gh api "repos/$Repository" --jq .default_branch
# A secret of the repository is read by the workflow of any branch.
if (@(gh secret list --repo $Repository --json name --jq '.[].name') -contains $secret) { throw "$Repository has a secret $secret that the workflows of every branch can read: delete it first (gh secret delete $secret --repo $Repository)." }

# The environment, for the default branch only.
@{ deployment_branch_policy = @{ protected_branches = $false; custom_branch_policies = $true } } | ConvertTo-Json |
    gh api --silent --method PUT "repos/$Repository/environments/$environment" --input -
$policies = @(gh api "repos/$Repository/environments/$environment/deployment-branch-policies" --jq '.branch_policies[].name')
if ($policies -notcontains $branch) { gh api --silent --method POST "repos/$Repository/environments/$environment/deployment-branch-policies" -f "name=$branch" -f type=branch }
if (@(gh secret list --repo $Repository --env $environment --json name --jq '.[].name') -contains $secret) { throw "The environment $environment of $Repository has a secret $secret already: the repository has its key." }

$former = $env:GNUPGHOME
$folder = Join-Path ([System.IO.Path]::GetTempPath()) "hmad-key-$([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path $folder
# The gpg of Git for Windows (MSYS) reads a path of its own (/tmp/..., /c/...), not C:\...
$env:GNUPGHOME = if ($IsWindows -and (Get-Command -Name cygpath -CommandType Application -ErrorAction Ignore)) { cygpath -u $folder } else { $folder }
Write-Host "The key of the APT repository of $Repository is made (RSA 4096, a minute at most)."
try {
    if (-not $IsWindows) { chmod 700 $folder }
    gpg --batch --quiet --passphrase '' --quick-generate-key $identity rsa4096 sign never 2>$null
    $fingerprint = @(gpg --batch --with-colons --list-secret-keys 2>$null | Where-Object { $_ -like 'fpr:*' } | ForEach-Object { ($_ -split ':')[9] })[0]
    gpg --batch --armor --export-secret-keys $fingerprint | gh secret set $secret --repo $Repository --env $environment
    [System.IO.File]::WriteAllText($publicKey, ((gpg --batch --armor --export $fingerprint) -join "`n") + "`n")
} finally {
    gpgconf --kill all
    Remove-Item -LiteralPath $folder -Recurse -Force
    $env:GNUPGHOME = $former
}

# The fingerprint, where the pages of the installation say to check the key.
foreach ($language in 'en', 'fr') {
    $page = Join-Path $PSScriptRoot '..' 'docs' $language 'getting-started' 'installation.md'
    $text = [System.IO.File]::ReadAllText($page)
    if (-not $text.Contains($marker)) { Write-Warning "$page does not have $marker`: write the fingerprint there yourself."; continue }
    [System.IO.File]::WriteAllText($page, $text.Replace($marker, $fingerprint), [System.Text.UTF8Encoding]::new($false))
}

Write-Host "The key of the APT repository: $fingerprint"
Write-Host "Its private part is in the secret $secret of the environment $environment of $Repository. Commit $publicKey and the pages of the installation, which give its fingerprint."
