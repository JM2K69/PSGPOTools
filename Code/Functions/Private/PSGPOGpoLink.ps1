<#
    What the commands of the links share (New-GPLink, Set-GPLink, Remove-GPLink, Get-GPInheritance,
    Set-GPInheritance): where a GPO is linked, from the text of -Target, and the objects they give.
#>

# A distinguished name written as the directory writes it: no space around its commas nor its first
# "=", the special characters escaped by a backslash and not by their code (OU=Sales\2C Paris).
function ConvertTo-PSGPOGpoTargetName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [AllowEmptyString()] [string]$Target)

    # LDAP://dc1.contoso.com/OU=Servers,DC=contoso,DC=com, as gPLink and ADSI write it.
    $text = $Target.Trim() -replace '^LDAP://(?:[^/=,]+/)?', ''
    $text = [regex]::Replace($text, '(?:\\[0-9A-Fa-f]{2})+', {
            param($Found)
            $bytes = [byte[]]@($Found.Value.Split('\', [System.StringSplitOptions]::RemoveEmptyEntries) | ForEach-Object { [Convert]::ToByte($_, 16) })
            [System.Text.Encoding]::UTF8.GetString($bytes) -replace '([,\\#+<>;"=])', '\$1'
        })
    @($text -split '(?<!\\),' | ForEach-Object { $_.Trim() -replace '^([A-Za-z]+)\s*=\s*', '$1=' }) -join ','
}

# The domain, the organizational unit or the site of -Target, or its error written by the command
# ($Cmdlet), not terminating.
function Resolve-PSGPOGpoTarget {
    [CmdletBinding()]
    [OutputType([GPOToolsSom])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Target,
        # The command changes it: a site is refused, HGPM reads the links of the sites only.
        [switch]$ForChange
    )

    $name = ConvertTo-PSGPOGpoTargetName -Target $Target
    $som = $Directory.FindSom($Target.Trim())
    if (-not $som) { $som = $Directory.FindSom($name) }
    if (-not $som) { $som = $Directory.FindSite($name) }
    if (-not $som) {
        $why = if ($name -notmatch '=') { 'give the distinguished name of the domain or of an organizational unit, or the name of a site' }
            elseif ($name -notmatch "(?i)(?:^|,)$([regex]::Escape($Directory.Domain.DistinguishedName))$") { 'it is in another domain, and HGPM links the GPOs of a domain in this domain only' }
            else { 'no such domain or organizational unit there' }
        $Cmdlet.WriteError((New-PSGPOGpoError -Message "The target '$Target' was not found in the domain $($Directory.DomainName): $why." -Id 'GpoTargetNotFound' -Category ObjectNotFound -Target $Target))
        return
    }
    if ($ForChange -and $som.Kind -eq [GPOToolsSomKind]::Site) {
        $Cmdlet.WriteError((New-PSGPOGpoError -Message "HGPM reads the links of the sites and does not change them: change those of the site $($som.Name) with the console of Microsoft (GPMC)." -Id 'GpoSiteTargetNotSupported' -Category NotImplemented -Target $Target))
        return
    }
    $som
}

# The link of a GPO to a scope, or its error written by the command, not terminating.
function Resolve-PSGPOGpoLink {
    [CmdletBinding()]
    [OutputType([GPOToolsGpoLink])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [Parameter(Mandatory)] [GPOToolsSom]$Som,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo
    )

    $link = @($Som.Links | Where-Object { [object]::ReferenceEquals($_.Gpo, $Gpo) })[0]
    if ($link) { return $link }
    $Cmdlet.WriteError((New-PSGPOGpoError -Message "The GPO '$($Gpo.DisplayName)' is not linked to $($Som.DistinguishedName)." -Id 'GpoLinkNotFound' -Category ObjectNotFound -Target $Som.DistinguishedName))
}

# Links a GPO to a scope with its options in one write: a GPO linked first, then disabled, could
# apply meanwhile. $Order 0: the last link order, as GPMC.
function Add-PSGPOGpoLink {
    [CmdletBinding()]
    [OutputType([GPOToolsGpoLink])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsSom]$Som,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [bool]$Enabled = $true,
        [bool]$Enforced = $false,
        [int]$Order = 0
    )

    $Directory.AssertWritable()
    $Directory.AssertCanLink($Som)
    $link = [GPOToolsGpoLink]::new()
    $link.GpoDistinguishedName = $Gpo.DistinguishedName
    $link.Gpo = $Gpo
    $link.Enabled = $Enabled
    $link.Enforced = $Enforced
    $link.Order = $Som.Links.Count + 1
    $Som.Links.Add($link)
    try {
        $Directory.SaveNewLink($Som, $link)
    } catch {
        [void]$Som.Links.Remove($link)
        throw
    }
    if ($Order -and $Order -lt $link.Order) {
        try { $Directory.MoveLink($Som, $link, $Order) }
        catch { throw "The GPO '$($Gpo.DisplayName)' is linked to $($Som.DistinguishedName) with the link order $($link.Order), but could not be moved to ${Order}: $($_.Exception.GetBaseException().Message)" }
    }
    $link
}

# The object of New-GPLink for a link of HGPM; $Order in place of its link order.
function ConvertTo-PSGPOGpoLink {
    [CmdletBinding()]
    [OutputType('PSGPOGpoLink')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsSom]$Som,
        [Parameter(Mandatory)] [GPOToolsGpoLink]$Link,
        [int]$Order = 0
    )

    $object = [PSGPOGpoLink]::new($Directory, $Som, $Link)
    if ($Order) { $object.Order = $Order }
    $object.PSObject.TypeNames.Insert(1, 'Microsoft.GroupPolicy.GpoLink')
    $object
}

# The object of Get-GPInheritance for a scope: its links by link order, and what applies there by
# precedence. As Microsoft, the inherited links have neither the disabled links nor those of the sites.
function ConvertTo-PSGPOSom {
    [CmdletBinding()]
    [OutputType('PSGPOSom')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsSom]$Som
    )

    $object = [PSGPOSom]::new($Directory, $Som)
    $object.GpoLinks = @($Som.Links | Sort-Object Order | ForEach-Object { ConvertTo-PSGPOGpoLink -Directory $Directory -Som $Som -Link $_ })
    $object.InheritedGpoLinks = @(
        foreach ($row in @(Get-PSGPOSomPrecedence -Som $Som -IncludeDisabledGpo)) {
            $link = @($row.Som.Links | Where-Object { [object]::ReferenceEquals($_.Gpo, $row.Gpo) -and $_.Enabled })[0]
            ConvertTo-PSGPOGpoLink -Directory $Directory -Som $row.Som -Link $link -Order $row.Precedence
        }
    )
    $object.PSObject.TypeNames.Insert(1, 'Microsoft.GroupPolicy.Som')
    $object
}
