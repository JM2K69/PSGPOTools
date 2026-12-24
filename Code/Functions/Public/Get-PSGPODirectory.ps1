function Get-PSGPODirectory {
    <#
    .SYNOPSIS
        Reads the domain from Active Directory over LDAP: its OUs, GPOs and GPO links, and its objects.
    .DESCRIPTION
        Reads the domain as GPMC shows it: the domain and its organizational units with their GPO
        links (gPLink, by link order, enforced and disabled links) and blocked inheritance
        (gPOptions), and the group policy containers (GPOs); and the sites of the forest with their
        links, read only (CN=Sites of the configuration: their links are changed with GPMC). Works
        with Windows and Samba domain controllers, from Windows and Linux, through
        System.DirectoryServices.Protocols.

        The configuration of HGPM for the domain (Get-PSGPOConfiguration: SYSVOL\<domain>\
        PSGPOTools\Configuration.psd1) is read with it, and used from then on.

        As GPMC, the domain is read from its PDC emulator (the fSMORoleOwner of the domain), where
        the changes go, unless -Server gives another domain controller: a warning then says it,
        as the other domain controllers replicate the GPOs from the PDC emulator (and Samba does
        not replicate SYSVOL).

        The other objects of the domain (users, groups, computers, contacts and their containers, DNS
        zones, DHCP servers, sites, delegation) are read when a console or a command asks for them:
        the same directory serves Show-UsersAndComputersAvalonia, Show-DnsManagerAvalonia,
        Get-PSGPOObject... With -SkipGpo, the GPOs, their links and the WMI filters are not read, for
        the consoles and the commands that do not need them.

        Its changes are written to the domain: NewGpo creates a GPO with New-GPO of RSAT on
        Windows (the GroupPolicy module), with samba-tool on Linux (Kerberos), NewLink links a GPO
        to the domain or an OU over LDAP. Pass it to
        Show-GPOManagerAvalonia -Directory to manage it in the window.

        Authentication:
        - Windows: the identity of the session (Kerberos), or -Credential.
        - Linux: a Kerberos ticket (kinit user@REALM), which needs the SASL GSSAPI module
          (Debian/Ubuntu: libsasl2-modules-gssapi-mit); or -Credential with -UseSsl.
        A password is never sent over plain LDAP.
    .PARAMETER Server
        Domain controller to read from: its DNS name (Kerberos needs the name, not the IP address).
        By default, the PDC emulator of the domain, found by the computer itself when it is a
        domain controller, else by a domain controller of the domain of the computer (Windows
        locates one); the domain controller found when the PDC emulator cannot be reached.
    .PARAMETER Credential
        Account to read the directory with, instead of the current identity.
    .PARAMETER UseSsl
        LDAPS (port 636). The certificate of the server must be trusted by the system.
    .PARAMETER Port
        LDAP port, when not 389 (636 with -UseSsl).
    .PARAMETER SkipGpo
        Does not read the GPOs, their links, the WMI filters, the links of the sites and the
        approval workflow: the domain and its objects only, as the consoles of the users, the DNS,
        the DHCP, the sites and the delegation read it.
    .EXAMPLE
        Show-GPOManagerAvalonia -Directory (Get-PSGPODirectory)
    .EXAMPLE
        $Directory = Get-PSGPODirectory -SkipGpo
        Get-PSGPOObject -Directory $Directory -Identity 'Alice Martin'
    .EXAMPLE
        # Linux, Samba AD: Kerberos ticket first
        kinit administrator@HARDENBOX.LABO
        Get-PSGPODirectory -Server dc.hardenbox.labo
    .EXAMPLE
        Get-PSGPODirectory -Server dc.contoso.com -Credential (Get-Credential) -UseSsl
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpodirectory/
    #>
    [CmdletBinding()]
    [OutputType([GPOToolsDirectory])]
    Param(
        [string]$Server,

        [pscredential]$Credential,

        [switch]$UseSsl,

        [ValidateRange(1, 65535)]
        [int]$Port,

        [switch]$SkipGpo
    )

    # Without -Server, as GPMC: the PDC emulator of the domain, once a domain controller says which.
    $chosen = [bool]$Server
    $Server = Resolve-PSGPODomainServer -Server $Server

    $connection = New-PSGPOLdapConnection -Server $Server -Credential $Credential -UseSsl:$UseSsl -Port $Port
    $retarget = $null
    try {
        $rootDse = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase '' -Scope Base -Attribute 'defaultNamingContext', 'dnsHostName', 'vendorName', 'vendorVersion', 'configurationNamingContext'
        $domainDN = Get-PSGPOLdapValue $rootDse 'defaultNamingContext'
        $dnsHostName = Get-PSGPOLdapValue $rootDse 'dnsHostName'
        if (-not $domainDN) { throw "$Server did not give its default naming context: is it a domain controller?" }
        $reached = if ($dnsHostName) { $dnsHostName } else { $Server }

        # allowedAttributesEffective: the attributes the account may write, for its rights (RBAC).
        $domain = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $domainDN -Scope Base -Attribute 'gPLink', 'gPOptions', 'wellKnownObjects', 'allowedAttributesEffective', 'fSMORoleOwner'
        if (-not $domain) { throw "The domain object $domainDN cannot be read: the account has no access to the directory (anonymous bind?)." }
        $pdc = Get-PSGPOPdcEmulator -Connection $connection -DomainEntry $domain
        # Found by another domain controller: read from it (below).
        if (-not $chosen -and $pdc -and -not [string]::Equals($pdc, $reached, [System.StringComparison]::OrdinalIgnoreCase)) { $retarget = $pdc }
        if (-not $retarget) {
            $read = @{}
            if (-not $SkipGpo) {
                $read.OrganizationalUnitEntry = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $domainDN -Scope Subtree `
                        -Filter '(objectClass=organizationalUnit)' -Attribute 'name', 'ou', 'gPLink', 'gPOptions', 'allowedAttributesEffective')
                $read.GpoEntry = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase "CN=Policies,CN=System,$domainDN" -Scope OneLevel `
                        -Filter '(objectClass=groupPolicyContainer)' -Attribute 'cn', 'displayName', 'versionNumber', 'flags', 'gPCFileSysPath', 'whenChanged', 'gPCMachineExtensionNames', 'gPCUserExtensionNames', 'gPCWQLFilter', 'allowedAttributesEffective')
                $read.PoliciesEntry = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase "CN=Policies,CN=System,$domainDN" -Scope Base -Attribute 'allowedChildClassesEffective'
            }
            $account = Get-PSGPOLdapAccount -Connection $connection

            $directory = ConvertTo-PSGPOLdapDirectory -Server $(if ($dnsHostName) { $dnsHostName } else { $Server }) -VendorName (Get-PSGPOLdapValue $rootDse 'vendorName') -DomainEntry $domain @read -EffectiveRights
            $directory.IsGpoSkipped = [bool]$SkipGpo
            $directory.Account = $account
            # The version of Samba: the ACL of a SYSVOL folder it checks depends on it (Get-PSGPOSysvolAclRule).
            $directory.ServerVersion = "$(Get-PSGPOLdapValue $rootDse 'vendorVersion')"
            # The configuration of HGPM for the domain is changed by its administrators only.
            $directory.IsDomainAdministrator = Test-PSGPODomainAdministrator -Connection $connection -DomainDistinguishedName $domainDN -Account $account
            $configuration = Get-PSGPOLdapValue $rootDse 'configurationNamingContext'
            # The NetBIOS name of the domain (CORP): not a reason to fail the reading.
            if ($configuration) {
                try {
                    $crossRef = @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase "CN=Partitions,$configuration" -Scope OneLevel `
                            -Filter "(&(objectClass=crossRef)(nCName=$(ConvertTo-PSGPOLdapFilterValue $domainDN)))" -Attribute 'nETBIOSName') | Select-Object -First 1
                    if ($crossRef) { $directory.NetBiosName = Get-PSGPOLdapValue $crossRef 'nETBIOSName' }
                } catch {
                    Write-Verbose "The NetBIOS name of the domain is not read: $($_.Exception.GetBaseException().Message)"
                }
            }
            # The consoles of the objects show the containers at once; the others when they are asked for.
            if ($SkipGpo) { Read-PSGPODirectoryContainer -Directory $directory -Connection $connection }
            if (-not $SkipGpo) {
                # Security filtering of the GPOs, as GPMC shows it: not a reason to fail the reading.
                try {
                    Read-PSGPODomainSecurityFiltering -Connection $connection -Directory $directory
                } catch {
                    Write-Warning "The security filtering of the GPOs cannot be read: $($_.Exception.GetBaseException().Message)"
                    foreach ($gpo in $directory.Gpos) { $gpo.SecurityFiltering = $null; $gpo.DeniedTo = $null }
                }
                # The WMI filters: not a reason to fail the reading either.
                try {
                    Read-PSGPODomainWmiFilter -Connection $connection -Directory $directory
                } catch {
                    Write-Warning "The WMI filters of the domain cannot be read: $($_.Exception.GetBaseException().Message)"
                }
                # The sites of the forest and their links, read only: neither.
                if ($configuration) {
                    try {
                        Read-PSGPODomainSite -Connection $connection -Directory $directory -ConfigurationNamingContext $configuration
                    } catch {
                        Write-Warning "The sites of the forest cannot be read: $($_.Exception.GetBaseException().Message)"
                    }
                }
            }
        }
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The domain cannot be read from ${Server}." -ErrorRecord $_
        throw
    } finally {
        $connection.Dispose()
    }
    if ($retarget) {
        $again = @{}
        foreach ($name in 'Credential', 'UseSsl', 'Port', 'SkipGpo') { if ($PSBoundParameters.ContainsKey($name)) { $again[$name] = $PSBoundParameters[$name] } }
        try {
            return Get-PSGPODirectory -Server $retarget @again
        } catch {
            Write-Warning "The PDC emulator of the domain, $retarget, cannot be read ($($_.Exception.GetBaseException().Message)): the domain is read from $reached."
            return Get-PSGPODirectory -Server $reached @again
        }
    }
    # A domain controller given that is not the PDC emulator: GPMC changes the GPOs on the PDC
    # emulator, which the other domain controllers replicate from.
    $directory.PdcEmulator = $pdc
    if ($pdc -and -not $SkipGpo -and -not $directory.IsPdcEmulator()) {
        Write-Warning "$reached is not the PDC emulator of $($directory.DomainName) ($pdc): GPMC changes the GPOs on the PDC emulator, which the other domain controllers replicate from (Samba does not replicate SYSVOL). Give -Server $pdc, or no -Server."
    }
    # The changes connect again as the directory was read.
    $directory.Credential = $Credential
    $directory.UseSsl = [bool]$UseSsl
    $directory.Port = $Port
    # Container of the users and groups, where it may have been redirected (redirusr).
    foreach ($value in @($domain.Attributes['wellKnownObjects'])) {
        if ("$value" -match '^B:32:A9D1CA15768811D1ADED00C04FD8D5CD:(.+)$') { $directory.UsersContainer = $Matches[1] }
    }
    # The configuration of HGPM for this domain, from its SYSVOL, and its approval workflow.
    Use-PSGPODomainConfiguration -Directory $directory
    # And the tier of the account in the central audit log and backups.
    $workflow = -not $SkipGpo -and (Get-PSGPOWorkflowSetting).Enabled
    # Without a configuration of the domain it can use, the workflow may be unknown: checked for
    # the accounts that are not administrators (Get-PSGPOUnknownWorkflowProblem).
    $state = $script:PSGPOConfigurationState
    if (-not $SkipGpo -and -not $directory.IsDomainAdministrator -and ($state.Problem -or -not $state.Exists)) { $workflow = $true }
    $configuration = Get-PSGPOConfigurationData
    $central = [bool]("$($configuration.Audit.Path)".Trim() -or "$($configuration.Backup.Path)".Trim())
    if ($workflow -or $central) {
        $connection = New-PSGPODirectoryConnection -Directory $directory
        try {
            if ($workflow) { Update-PSGPODomainWorkflow -Connection $connection -Directory $directory }
            if ($central) { Update-PSGPOAuditTier -Connection $connection -Directory $directory }
        } finally {
            $connection.Dispose()
        }
    }
    $directory
}
