<#
    What Get-GPResultantSetOfPolicy and Invoke-GPUpdate share: the computer they are asked, and the
    report of the policy a computer applied. On Windows this report is the one of gpresult, which
    Microsoft's command gives too; on Linux it is written here from what samba-gpupdate --rsop says
    (Get-PSGPOResult), an XML with the elements of gpresult for what is known, or a page.
#>

# A computer as the commands of Microsoft take it (host, host.contoso.com, CONTOSO\host,
# contoso.com\host): the name to reach it, or '' for this one.
function Resolve-PSGPOGpoComputer {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [AllowEmptyString()] [string]$Name)

    $text = "$Name".Trim().TrimEnd('$')
    $domain, $computer = if ($text -match '^([^\\]+)\\(.+)$') { $Matches[1], $Matches[2] } else { '', $text }
    if ($computer -in '', '.', 'localhost') { return '' }
    # Its NetBIOS domain says nothing of its DNS name.
    if ($domain -match '\.' -and $computer -notmatch '\.') { $computer = "$computer.$domain" }
    $own = [System.Net.Dns]::GetHostName()
    $names = @($own, ($own -split '\.')[0], [Environment]::MachineName)
    $full = try { [System.Net.Dns]::GetHostEntry($own).HostName } catch { '' }
    if ($full) { $names += $full }
    if ($computer -in $names) { return '' }
    $computer
}

# The arguments of gpresult.exe for a report; -Mode: Computer, User or UserAndComputer.
function Get-PSGPOGpresultArgument {
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [ValidateSet('Xml', 'Html')] [string]$ReportType,
        [Parameter(Mandatory)] [ValidateSet('Computer', 'User', 'UserAndComputer')] [string]$Mode,
        [AllowEmptyString()] [string]$Computer,
        [AllowEmptyString()] [string]$User
    )

    if ($Computer) { '/s'; $Computer }
    if ($User) { '/user'; $User }
    if ($Mode -ne 'UserAndComputer') { '/scope'; $Mode.ToLowerInvariant() }
    if ($ReportType -eq 'Xml') { '/x' } else { '/h' }
    $Path
    '/f'
}

# A result of Get-PSGPOResult as the XML of gpresult /x, with what it has: its reader takes it back.
# The settings samba-gpupdate gives have no place there: in elements of HGPM.
function ConvertTo-PSGPORsopXml {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] $Result)

    $rsop = 'http://www.microsoft.com/GroupPolicy/Rsop'
    $types = 'http://www.microsoft.com/GroupPolicy/Types'
    $own = 'https://github.com/JM2K69/PSGPOTools/rsop'
    $settings = [System.Xml.XmlWriterSettings]::new()
    $settings.Indent = $true
    $settings.CheckCharacters = $false
    $text = [System.IO.StringWriter]::new()
    $writer = [System.Xml.XmlWriter]::Create($text, $settings)
    try {
        $element = { param([string]$Name, $Value) if ($null -ne $Value -and "$Value" -ne '') { $writer.WriteElementString($Name, $rsop, $(if ($Value -is [bool]) { "$Value".ToLowerInvariant() } else { "$Value" })) } }
        $writer.WriteStartDocument()
        $writer.WriteStartElement('Rsop', $rsop)
        $writer.WriteAttributeString('xmlns', 'h', $null, $own)
        & $element 'ReadTime' $Result.ReadTime
        & $element 'DataType' 'LoggedData'
        foreach ($part in 'User', 'Computer') {
            if (-not $Result.$part) { continue }
            $writer.WriteStartElement("${part}Results", $rsop)
            & $element 'Name' $Result.$part
            & $element 'SOM' $Result."${part}Som"
            & $element 'Site' $Result.Site
            foreach ($gpo in $Result."${part}Gpos") {
                $writer.WriteStartElement('GPO', $rsop)
                & $element 'Name' $gpo.Name
                if ($gpo.Id) {
                    $writer.WriteStartElement('Path', $rsop)
                    $writer.WriteElementString('Identifier', $types, "{$("$($gpo.Id)".ToUpperInvariant())}")
                    $writer.WriteEndElement()
                }
                & $element 'VersionDirectory' $gpo.VersionDirectory
                & $element 'VersionSysvol' $gpo.VersionSysvol
                $writer.WriteStartElement('Link', $rsop)
                & $element 'SOMPath' $gpo.Link
                & $element 'AppliedOrder' $gpo.AppliedOrder
                & $element 'LinkOrder' $gpo.LinkOrder
                & $element 'NoOverride' $gpo.Enforced
                $writer.WriteEndElement()
                $writer.WriteEndElement()
            }
            foreach ($setting in @($Result.Settings | Where-Object Scope -EQ $part)) {
                $writer.WriteStartElement('h', 'Setting', $own)
                foreach ($name in 'Gpo', 'Extension', 'PolicyType', 'Name') { $writer.WriteAttributeString($name, "$($setting.$name)") }
                $writer.WriteString("$($setting.Value)")
                $writer.WriteEndElement()
            }
            $writer.WriteEndElement()
        }
        $writer.WriteEndElement()
        $writer.WriteEndDocument()
    } finally {
        $writer.Dispose()
    }
    $text.ToString()
}

# The same as a page: the GPOs of each part by precedence, and their settings.
function ConvertTo-PSGPORsopHtml {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] $Result)

    $encode = { param($Text) [System.Security.SecurityElement]::Escape("$Text") }
    $table = {
        param([string[]]$Header, [object[]]$Rows)
        "<table><thead><tr>$(-join ($Header | ForEach-Object { "<th>$(& $encode $_)</th>" }))</tr></thead><tbody>"
        foreach ($cells in $Rows) { "<tr>$(-join ($cells | ForEach-Object { "<td>$(& $encode $_)</td>" }))</tr>" }
        '</tbody></table>'
    }
    $lines = @(
        "<!DOCTYPE html>`n<html lang=`"en-US`">`n<head>`n<meta charset=`"utf-8`">`n<title>Group Policy Results</title>"
        @'
<style>
  :root { color-scheme: light dark; --text: #1b1b1b; --muted: #616161; --line: #d1d1d1; --head: #f3f3f3; --accent: #0f6cbd; --bg: #ffffff; }
  @media (prefers-color-scheme: dark) { :root { --text: #f0f0f0; --muted: #b5b5b5; --line: #3d3d3d; --head: #262626; --accent: #62abf5; --bg: #1b1b1b; } }
  body { font-family: 'Segoe UI', system-ui, sans-serif; color: var(--text); background: var(--bg); margin: 24px; line-height: 1.4; }
  h1 { font-size: 22px; margin: 0 0 4px; } h2 { font-size: 17px; margin: 24px 0 8px; color: var(--accent); }
  h3 { font-size: 13px; font-weight: 600; margin: 14px 0 6px; color: var(--muted); }
  .sub, .none { color: var(--muted); }
  table { border-collapse: collapse; width: 100%; font-size: 13px; margin-bottom: 8px; }
  th, td { border: 1px solid var(--line); padding: 5px 8px; text-align: left; vertical-align: top; }
  th { background: var(--head); }
</style>
</head>
<body>
'@
        '<h1>Group Policy Results</h1>'
        "<p class=`"sub`">$(& $encode (@($Result.Computer, $Result.User | Where-Object { $_ }) -join ' - ')), $(& $encode $Result.ReadTime), $(& $encode $Result.Source)</p>"
        foreach ($part in 'Computer', 'User') {
            if (-not $Result.$part) { continue }
            "<h2>$part configuration: $(& $encode $Result.$part)</h2>"
            $gpos = @($Result."${part}Gpos")
            if (-not $gpos.Count) { '<p class="none">No GPO.</p>'; continue }
            '<h3>GPOs</h3>'
            & $table @('Precedence', 'GPO', 'State', 'Link') @(foreach ($gpo in $gpos) { , @("$($gpo.Precedence)", "$($gpo.Name)", "$($gpo.Reason)", "$($gpo.Link)") })
            foreach ($group in @($Result.Settings | Where-Object Scope -EQ $part | Group-Object Gpo)) {
                "<h3>Settings of $(& $encode $group.Name)</h3>"
                & $table @('Extension', 'Type', 'Setting', 'Value') @(foreach ($row in $group.Group) { , @("$($row.Extension)", "$($row.PolicyType)", "$($row.Name)", "$($row.Value)") })
            }
        }
        '</body></html>'
    )
    ($lines -join "`n") + "`n"
}
