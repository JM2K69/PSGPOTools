function Find-PSGPOObject {
    <#
    .SYNOPSIS
        Finds the users, groups, computers and contacts of a container and of those below it, by
        their name.
    .DESCRIPTION
        As Find Users, Contacts, and Groups of Active Directory Users and Computers: the objects
        whose name is like the text, by ambiguous name resolution. The domain controller compares the
        text with the beginning of the name, the display name, the given name, the surname and the
        account (sAMAccountName); "Alice Martin" also finds the given name Alice with the surname
        Martin. Without -Name, every object of the types asked.

        The search reads the container given and every container below it (the domain by default),
        in one search of the domain controller, and gives the objects found by name: users
        (GPOToolsUser), groups (GPOToolsGroup), computers and managed service accounts (GPOToolsComputer),
        contacts (GPOToolsContact). -First stops after that many objects (1000 by default; 0: all): a
        search of a large domain says so rather than reading it all. Their DistinguishedName tells
        where each one is.

        With -Directory, the domain already read; else it is read first (-Server, else the domain
        of the computer). A directory imported from a file (Import-PSGPODirectory) is searched in
        memory, the same way.
    .PARAMETER Name
        The text to find: the beginning of a name, of a display name, of a given name or a surname,
        of an account. Every object of the types without it.
    .PARAMETER SearchBase
        Distinguished name of the container searched, with the containers below it. The domain by
        default.
    .PARAMETER Type
        Only the objects of these types: User, Group, Computer, Contact. All four by default.
    .PARAMETER Advanced
        Also the objects kept for the advanced view of Active Directory Users and Computers.
    .PARAMETER First
        The number of objects found at most; 0 for all of them.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Find-PSGPOObject -Name 'martin'
    .EXAMPLE
        # Linux, Samba AD: a Kerberos ticket first
        kinit administrator@HARDENBOX.LABO
        Find-PSGPOObject -Server dc.hardenbox.labo -Name 'adm' -Type Group | Format-Table Name, Scope, DistinguishedName
    .EXAMPLE
        # The disabled users of an organizational unit and of those below it
        $domain = Get-PSGPODirectory
        Find-PSGPOObject -Directory $domain -SearchBase "OU=Sites,$($domain.Domain.DistinguishedName)" -Type User -First 0 | Where-Object IsDisabled
    .OUTPUTS
        GPOToolsObject
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/find-psgpoobject/
    .LINK
        Get-PSGPOObject
    .LINK
        Show-UsersAndComputersAvalonia
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsObject])]
    param(
        [Parameter(Position = 0)]
        [AllowEmptyString()]
        [string]$Name,

        [string]$SearchBase,

        [ValidateSet('User', 'Group', 'Computer', 'Contact')]
        [string[]]$Type,

        [switch]$Advanced,

        [ValidateRange(0, [int]::MaxValue)]
        [int]$First = 1000,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    if (-not $Directory) {
        $read = @{}
        foreach ($parameter in 'Server', 'Credential', 'UseSsl') { if ($PSBoundParameters.ContainsKey($parameter)) { $read[$parameter] = $PSBoundParameters[$parameter] } }
        $Directory = Get-PSGPODirectory @read -SkipGpo -ErrorAction Stop
    }
    $base = if ($SearchBase) { $SearchBase } else { $Directory.Domain.DistinguishedName }
    $found = @($Directory.FindObjects($base, $Name, [string[]]@($Type | Where-Object { $_ }), [bool]$Advanced, $First))
    if ($First -gt 0 -and $found.Count -ge $First) {
        Write-Warning "The first $First objects found are given: refine the search, or give -First 0 for all of them."
    }
    $found
}
