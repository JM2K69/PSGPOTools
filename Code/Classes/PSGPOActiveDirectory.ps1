<#
    The classes of the commands of the ActiveDirectory module (Get-ADUser, Set-ADGroup...) of
    HGPM: an entry a search gives, and a SID where .NET has none.
#>

# A SID as the property SID of an account gives it. Windows has its own type
# (System.Security.Principal.SecurityIdentifier), refused by .NET on Linux and macOS: this one has
# the same properties, the same text, and compares the same way. It calls nothing of the module: its
# methods run in the runspace that asks, for an object made in ForEach-Object -Parallel too.
[NoRunspaceAffinity()]
class PSGPOSecurityIdentifier : System.IComparable {
    [int]$BinaryLength
    # The SID of the domain of an account; $null for a SID of no domain
    [PSGPOSecurityIdentifier]$AccountDomainSid
    [string]$Value

    PSGPOSecurityIdentifier([string]$Sid) {
        if ($Sid -notmatch '^[Ss]-1-\d+(-\d+)+$') { throw [System.ArgumentException]::new("'$Sid' is not a SID.", 'sddlForm') }
        $this.Value = $Sid.ToUpperInvariant()
        $this.BinaryLength = 8 + 4 * ($this.Value.Split('-').Count - 3)
        if ($this.Value -match '^(S-1-5-21-\d+-\d+-\d+)-\d+$') { $this.AccountDomainSid = [PSGPOSecurityIdentifier]::new($Matches[1]) }
    }

    [void] GetBinaryForm([byte[]]$Bytes, [int]$Offset) {
        $Parts = $this.Value.Split('-')
        $Bytes[$Offset] = 1
        $Bytes[$Offset + 1] = $Parts.Count - 3
        # The authority: 6 bytes, the most significant first; then each sub-authority, 4 bytes, the least first.
        $Authority = [BitConverter]::GetBytes([uint64]$Parts[2])
        for ($i = 0; $i -lt 6; $i++) { $Bytes[$Offset + 2 + $i] = $Authority[5 - $i] }
        for ($i = 3; $i -lt $Parts.Count; $i++) { [BitConverter]::GetBytes([uint32]$Parts[$i]).CopyTo($Bytes, $Offset + 8 + 4 * ($i - 3)) }
    }

    [bool] IsAccountSid() { return $null -ne $this.AccountDomainSid }
    [bool] IsEqualDomainSid([object]$Sid) { return $this.AccountDomainSid -and "$($this.AccountDomainSid)" -eq "$($Sid.AccountDomainSid)" }
    [bool] Equals([object]$Other) { return $null -ne $Other -and [string]::Equals($this.Value, "$Other", [System.StringComparison]::OrdinalIgnoreCase) }
    [int] GetHashCode() { return $this.Value.GetHashCode() }
    [int] CompareTo([object]$Other) { return [string]::Compare($this.Value, "$Other", [System.StringComparison]::OrdinalIgnoreCase) }
    [string] ToString() { return $this.Value }
}

# An object a command returns, its properties added to it. Its text is its distinguished name (or the
# one given to New-PSGPOActiveDirectoryEntity): what Select-Object -Unique, Sort-Object -Unique,
# Get-Unique and Group-Object compare, where all the [pscustomobject] are the same one. Its method
# calls nothing of the module: it runs in the runspace that asks, ForEach-Object -Parallel included.
[NoRunspaceAffinity()]
class PSGPOActiveDirectoryEntity {
    [string] ToString() {
        $Text = $this.PSObject.Methods['ToString']
        if ($Text -is [System.Management.Automation.PSScriptMethod]) { return "$($Text.Invoke())" }
        $Name = $this.PSObject.Properties['DistinguishedName']
        if ($Name -and $Name.Value) { return "$($Name.Value)" }
        return $this.PSObject.TypeNames[0]
    }
}

# An entry of a search: its DN and its values by attribute, whatever the case of its name. Over
# LDAP the values stay those of the answer (read as texts or as bytes when they are converted); in
# memory they are the texts of the directory.
class PSGPOActiveDirectoryEntry {
    [string]$DistinguishedName
    # An attribute of an LDAP answer (DirectoryAttribute), or an array
    hidden [System.Collections.Generic.Dictionary[string, object]]$Values

    PSGPOActiveDirectoryEntry([string]$DistinguishedName) {
        $this.DistinguishedName = $DistinguishedName
        $this.Values = [System.Collections.Generic.Dictionary[string, object]]::new([System.StringComparer]::OrdinalIgnoreCase)
    }

    [string[]] GetNames() { return [string[]]@($this.Values.Keys) }
    [bool] Has([string]$Name) { return $this.Values.ContainsKey($Name) }

    # The values of an attribute as texts; none when it has none.
    [string[]] GetText([string]$Name) {
        $Found = $null
        if (-not $this.Values.TryGetValue($Name, [ref]$Found)) { return [string[]]@() }
        if ($Found -is [array]) { return [string[]]$Found }
        return [string[]]$Found.GetValues([string])
    }

    # The first value of an attribute as a text; $null when it has none.
    [object] GetFirst([string]$Name) {
        $Found = $this.GetText($Name)
        if ($Found.Count) { return $Found[0] }
        return $null
    }

    # The values of an attribute as bytes over LDAP, as the directory has them in memory.
    [object[]] GetRaw([string]$Name) {
        $Found = $null
        if (-not $this.Values.TryGetValue($Name, [ref]$Found)) { return [object[]]@() }
        if ($Found -is [array]) { return [object[]]$Found }
        return [object[]]$Found.GetValues([byte[]])
    }

    [string] ToString() { return $this.DistinguishedName }
}

# The values of an enumeration of Microsoft with several of them in one text ('AES128, AES256'), as
# PowerShell reads it for the commands of the ActiveDirectory module.
class PSGPOFlagList : System.Management.Automation.ArgumentTransformationAttribute {
    [object] Transform([System.Management.Automation.EngineIntrinsics]$Engine, [object]$InputData) {
        if ($null -eq $InputData) { return $InputData }
        $Names = foreach ($Each in @($InputData)) { foreach ($Name in "$Each" -split ',') { if ($Name.Trim()) { $Name.Trim() } } }
        return [string[]]@($Names)
    }
}
