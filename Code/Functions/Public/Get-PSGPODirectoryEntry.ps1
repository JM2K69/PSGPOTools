function Get-PSGPODirectoryEntry {
    <#
    .SYNOPSIS
        Searches the entries of any naming context of the forest, as ADSI Edit and ldapsearch do.
    .DESCRIPTION
        An LDAP search of the domain controller, for Windows and Samba AD forests alike, in any
        naming context: the domain, Configuration, Schema, an application partition (Default,
        Configuration and Schema name theirs). Each entry found gives its name, its distinguished
        name, its class and its attributes: those asked, or all of them; the values the directory
        keeps as bytes (objectGUID, objectSid, schedule...) as byte arrays.

        In a directory in memory (Import-PSGPODirectory), the entries of its configuration and of
        its schema, and its containers and objects as entries of its domain.
    .PARAMETER SearchBase
        Where the search starts: a distinguished name, or Default, Configuration, Schema for the
        naming context of that name.
    .PARAMETER Scope
        Base (the entry itself: by default), OneLevel (its children), Subtree (it and all below it).
    .PARAMETER Filter
        An LDAP filter (RFC 4515): (objectClass=*) by default.
    .PARAMETER Property
        The attributes to read; all of them by default.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the forest from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the forest with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Get-PSGPODirectoryEntry -SearchBase Configuration -Scope OneLevel | Format-Table Name, ObjectClass
    .EXAMPLE
        (Get-PSGPODirectoryEntry -SearchBase 'CN=Directory Service,CN=Windows NT,CN=Services,CN=Configuration,DC=corp,DC=contoso,DC=com').GetValue('tombstoneLifetime')
    .EXAMPLE
        Get-PSGPODirectoryEntry -SearchBase Schema -Scope OneLevel -Filter '(lDAPDisplayName=ms-Mcs-AdmPwd*)' -Property lDAPDisplayName, schemaIDGUID
    .OUTPUTS
        GPOToolsDirectoryEntry
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpodirectoryentry/
    .LINK
        Show-DirectoryEditorAvalonia
    .LINK
        Get-PSGPOObject
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDirectoryEntry])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$SearchBase,

        [ValidateSet('Base', 'OneLevel', 'Subtree')]
        [string]$Scope = 'Base',

        [string]$Filter = '(objectClass=*)',

        [string[]]$Property = @('*'),

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    $base = if ($SearchBase -in 'Default', 'Configuration', 'Schema') { $Directory.GetNamingContexts()[$SearchBase] } else { $SearchBase }
    try {
        $Directory.SearchEntries($base, $Scope, $Filter, [string[]]$Property, [string[]]$script:PSGPOBinaryAttribute)
    } catch {
        $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOGetDirectoryEntry', 'ReadError', $SearchBase))
    }
}
