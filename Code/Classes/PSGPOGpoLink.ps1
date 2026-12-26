<#
    The links of the GPOs as the commands of the GroupPolicy module of Microsoft give them: a link
    (New-GPLink, Set-GPLink) and a scope of management (Get-GPInheritance), with the values of
    their parameters.

    The properties a script sets are script properties, declared in Private/PSGPOGpoType.ps1.
#>

# -LinkEnabled and -Enforced
enum PSGPOLinkState {
    Unspecified = 0
    No = 1
    Yes = 2
}

# -IsBlocked
enum PSGPOBlockInheritance {
    No = 0
    Yes = 1
}

# Takes $true and $false for Yes and No: scripts give them, and an enumeration refuses them.
class PSGPOYesNo : System.Management.Automation.ArgumentTransformationAttribute {
    [object] Transform([System.Management.Automation.EngineIntrinsics]$Engine, [object]$InputData) {
        $Value = if ($InputData -is [psobject]) { $InputData.PSObject.BaseObject } else { $InputData }
        if ($Value -is [bool]) { if ($Value) { return 'Yes' } else { return 'No' } }
        return $InputData
    }
}

# The link of a GPO to the domain, to an organizational unit or to a site, as it was when the command
# read it. Script properties: Enabled and Enforced, which change the link of the domain when a script
# sets them.
class PSGPOGpoLink {
    [guid]$GpoId
    [string]$DisplayName
    [string]$GpoDomainName
    [string]$Target
    # Its link order there; in the InheritedGpoLinks of a scope, its precedence: 1 wins
    [int]$Order
    hidden [bool]$IsEnabled
    hidden [bool]$IsEnforced
    hidden [string]$GpoDistinguishedName
    hidden [GPOToolsDirectory]$Directory

    PSGPOGpoLink([GPOToolsDirectory]$Directory, [GPOToolsSom]$Som, [GPOToolsGpoLink]$Link) {
        $this.Directory = $Directory
        $this.Target = $Som.DistinguishedName
        $this.Order = $Link.Order
        $this.IsEnabled = $Link.Enabled
        $this.IsEnforced = $Link.Enforced
        $this.GpoDistinguishedName = $Link.GpoDistinguishedName
        $this.GpoDomainName = (@([regex]::Matches($Link.GpoDistinguishedName, '(?i)(?:^|,)DC=([^,]+)') | ForEach-Object { $_.Groups[1].Value }) -join '.').ToLowerInvariant()
        if ($Link.Gpo) {
            $this.GpoId = $Link.Gpo.Id
            $this.DisplayName = $Link.Gpo.DisplayName
        } elseif ($Link.GpoDistinguishedName -match '^CN=(\{[0-9A-F-]{36}\}),') {
            # Deleted, or of another domain: its name is not known here.
            $this.GpoId = $Matches[1]
        }
    }

    # The scope and the link of HGPM it stands for, as they are now.
    hidden [object] Find() {
        $Som = $this.Directory.FindSom($this.Target)
        if (-not $Som) { $Som = $this.Directory.FindSite($this.Target) }
        $Link = if ($Som) { @($Som.Links | Where-Object { $_.GpoDistinguishedName -eq $this.GpoDistinguishedName })[0] }
        if (-not $Link) { throw "The GPO '$this' is not linked to $($this.Target) anymore." }
        return [pscustomobject]@{ Som = $Som; Link = $Link }
    }

    [bool] GetEnabled() { return $this.IsEnabled }
    [bool] GetEnforced() { return $this.IsEnforced }

    [void] SetEnabled([bool]$Enabled) {
        $Found = $this.Find()
        $this.Directory.SetLink($Found.Som, $Found.Link, $Enabled, $Found.Link.Enforced)
        $this.IsEnabled = $Enabled
    }

    [void] SetEnforced([bool]$Enforced) {
        $Found = $this.Find()
        $this.Directory.SetLink($Found.Som, $Found.Link, $Found.Link.Enabled, $Enforced)
        $this.IsEnforced = $Enforced
    }

    # Deletes the link, not the GPO.
    [void] Delete() {
        $Found = $this.Find()
        $this.Directory.RemoveLink($Found.Som, $Found.Link)
    }

    [bool] Equals([object]$Other) { return $Other -is [PSGPOGpoLink] -and $Other.GpoId -eq $this.GpoId -and $Other.Target -eq $this.Target }
    [int] GetHashCode() { return "$($this.GpoId)|$($this.Target)".ToLowerInvariant().GetHashCode() }

    [string] ToString() { if ($this.DisplayName) { return $this.DisplayName } else { return "{$($this.GpoId)}" } }
}

# The domain, an organizational unit or a site, with its links and the ones it inherits. Script
# property: GpoInheritanceBlocked, which changes the domain when a script sets it.
class PSGPOSom {
    [string]$Name
    # Domain, OU or Site
    [string]$ContainerType
    [string]$Path
    [PSGPOGpoLink[]]$GpoLinks
    # The enabled links that apply there, its own ones too, the highest precedence first
    [PSGPOGpoLink[]]$InheritedGpoLinks
    hidden [GPOToolsDirectory]$Directory
    hidden [GPOToolsSom]$Source

    PSGPOSom([GPOToolsDirectory]$Directory, [GPOToolsSom]$Source) {
        $this.Directory = $Directory
        $this.Source = $Source
        $this.Name = $Source.Name
        $this.Path = $Source.DistinguishedName
        $this.ContainerType = switch ("$($Source.Kind)") { 'OrganizationalUnit' { 'OU' } default { $_ } }
    }

    [bool] GetBlocked() { return $this.Source.BlockInheritance }
    [void] SetBlocked([bool]$Blocked) { $this.Directory.SetBlockInheritance($this.Source, $Blocked) }

    [string] ToString() { return $this.Name }
}
