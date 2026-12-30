<#
    The accounts the settings of a GPO name by their SID, as GPMC shows them: DOMAIN\name. A security
    template writes the user rights and the restricted groups with SIDs (*S-1-5-21-...-1105), those a
    migration table gave them included: shown as they are written, a GPO imported with its groups
    looks as if they were missing.

    The names are for what is shown only. Two versions of a GPO are compared by SID: a group renamed
    is the same, and a domain controller that does not answer changes nothing.
#>

# The SID of an account of a domain.
$script:PSGPODomainAccountSidPattern = 'S-1-5-21-\d+-\d+-\d+-\d+'

# The names of the accounts of the domain that texts, or the security template among the files of a
# GPO, name by their SID: a hashtable, SID -> DOMAIN\name, without those the domain does not have
# (deleted, or of another domain). $null when they cannot be read: a directory in memory, a domain
# controller that does not answer.
function Get-PSGPOAccountName {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [System.Collections.IDictionary]$Files,
        [AllowEmptyCollection()] [AllowEmptyString()] [string[]]$Text = @()
    )

    if ($Directory -isnot [GPOToolsLdapDirectory]) { return $null }
    $sids = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $read = {
        param([string]$Content)
        foreach ($match in [regex]::Matches($Content, "(?<![\w-])$script:PSGPODomainAccountSidPattern(?![\w-])", 'IgnoreCase')) { [void]$sids.Add($match.Value.ToUpperInvariant()) }
    }
    foreach ($item in $Text) { & $read "$item" }
    if ($Files) { foreach ($path in @($Files.Keys)) { if ($path -match '\.inf$') { & $read (ConvertFrom-PSGPOFileByte -Bytes ([byte[]]$Files[$path])).Text } } }
    $names = @{}
    if (-not $sids.Count) { return $names }
    try {
        $accounts = Get-PSGPOGpoAccount -Directory $Directory -Sid ([string[]]@($sids))
    } catch {
        Write-PSGPOLogEntry -Level Warning -Source 'Accounts' -Message 'The names of the accounts are not read: their SID is shown.' -ErrorRecord $_
        return $null
    }
    foreach ($sid in $sids) { if ($accounts[$sid] -and $accounts[$sid].Name -ne $sid) { $names[$sid] = $accounts[$sid].QualifiedName } }
    $names
}

# A text about settings with the names of the accounts (Get-PSGPOAccountName) in place of their SID.
# Permissions written in SDDL keep their SIDs, which are part of what they say.
function Convert-PSGPOAccountText {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()] [AllowEmptyString()] [string]$Text,
        [AllowNull()] [System.Collections.IDictionary]$AccountName
    )

    if (-not $AccountName -or -not $AccountName.Count -or $Text -notmatch 'S-1-5-21-' -or $Text -match '\((?:O?[AD]|O?A[UL]|X[ADU]|ZA|ML|RA|SP|TL|FL);') { return $Text }
    foreach ($sid in $AccountName.Keys) {
        # Domain Admins (S-1-5-21-...-512), as a comparison writes it.
        $known = [GPOToolsWellKnownSid]::FindBySid($sid)
        if ($known) { $Text = $Text.Replace("$($known.Name) ($sid)", $AccountName[$sid]) }
        $Text = [regex]::Replace($Text, "(?<![\w(*-])$([regex]::Escape($sid))(?![\w-])", $AccountName[$sid].Replace('$', '$$'), 'IgnoreCase')
    }
    $Text
}
