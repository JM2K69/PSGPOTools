<#
    The password of the local administrator of a computer, as LAPS keeps it in the directory:
    Windows LAPS (msLAPS-Password: a JSON object with the account, the time of the update and the
    password; msLAPS-EncryptedPassword: the same, encrypted with DPAPI-NG for the readers the
    policy names) or legacy Microsoft LAPS (ms-Mcs-AdmPwd: the password alone). The passwords are
    confidential attributes: only the accounts given the right read them, and a read goes to the
    audit log of HGPM.
#>

class GPOToolsLapsPassword {
    [string]$ComputerName
    [string]$DistinguishedName
    # WindowsLaps (clear), WindowsLapsEncrypted, LegacyLaps
    [string]$Source
    # The local account it is the password of; $null for legacy LAPS (the policy names it)
    [string]$Account
    # $null when an encrypted password is not decrypted (DecryptionError says why)
    [securestring]$Password
    # When the computer set it (Windows LAPS)
    [Nullable[datetime]]$PasswordUpdateTime
    # When it expires: the computer sets a new one at its next processing cycle once it is past
    [Nullable[datetime]]$ExpirationTime
    [bool]$IsEncrypted
    # The password of the Directory Services Restore Mode of a domain controller
    # (msLAPS-EncryptedDSRMPassword)
    [bool]$IsDsrm
    # A password kept before the current one (ReadLapsPasswordHistory)
    [bool]$IsHistory
    # The encrypted passwords kept before it (msLAPS-EncryptedPasswordHistory)
    [int]$HistoryCount
    # Why an encrypted password is not decrypted
    [string]$DecryptionError
    # The value of msLAPS-EncryptedPassword, and those of its history, for their decryption
    hidden [byte[]]$EncryptedData
    hidden [object[]]$EncryptedHistory = @()

    [string] ToString() { return "$($this.ComputerName) ($($this.Source))" }
}

# A password kept before the current one, as the LAPS page of the properties lists it (a class: the
# list of a window binds to its properties).
class GPOToolsLapsHistoryRow {
    [string]$Updated
    [string]$Account
    [string]$Password
}
