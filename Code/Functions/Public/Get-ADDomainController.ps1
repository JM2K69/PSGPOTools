function Get-ADDomainController {
    <#
    .SYNOPSIS
        Gets the domain controllers, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Gets the domain controllers of the domain as the configuration of the forest names them: all
        those -Filter describes, the one -Identity names, one that has what -Discover asks for, or
        without any of them the one HGPM works with. HGPM reads the directory over LDAP: Active
        Directory Web Services are not used, and a Samba domain answers as a Windows one.

        -Discover chooses among the domain controllers of the directory, the one HGPM works with
        first; it does not ask them whether they answer. -Service ADWS is not checked: HGPM does not
        use it, and a Samba domain controller does not have it. The addresses come from the DNS of
        this computer.

    .PARAMETER Filter
        Which ones, by their properties: 'Site -eq "Paris" -and IsReadOnly -eq $false'. * gives all
        of them.

    .PARAMETER Identity
        The domain controller: its name, its DNS name, its address, a GUID, or a distinguished name
        (of its server object, of its NTDS Settings or of its computer).

    .PARAMETER Discover
        Finds one domain controller that has what the other parameters ask for.

    .PARAMETER AvoidSelf
        Not this computer, when it is a domain controller.

    .PARAMETER DomainName
        DNS name of the domain to find a domain controller of.

    .PARAMETER ForceDiscover
        Reads the domain again instead of what this session knows of it.

    .PARAMETER MinimumDirectoryServiceVersion
        The oldest system of the domain controller: the functional level the domain controllers have
        is not read one by one, it is an error when the one HGPM works with is older.

    .PARAMETER NextClosestSite
        Another site when -SiteName has none.

    .PARAMETER Service
        What it must be: PrimaryDC, GlobalCatalog, KDC, TimeService, ReliableTimeService, ADWS (or 1
        to 6). PrimaryDC and GlobalCatalog choose; every domain controller is taken to have the
        others.

    .PARAMETER SiteName
        Site it must be in.

    .PARAMETER Writable
        Not a read-only one.

    .PARAMETER Server
        Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or
        the name of its domain. By default, the domain controller HGPM finds for this computer.

    .PARAMETER Credential
        Account to connect with. By default, the one of the session (Kerberos). Outside Windows its
        password goes over LDAPS, which this parameter turns on.

    .PARAMETER AuthType
        Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential,
        over LDAPS).

    .EXAMPLE
        Get-ADDomainController -Filter * | Select-Object HostName, Site, IsGlobalCatalog, OperationMasterRoles

        The domain controllers of the domain.

    .EXAMPLE
        Get-ADDomainController -Discover -Service PrimaryDC

        The PDC emulator.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-addomaincontroller/

    .LINK
        Get-PSGPOReplicationServer

    .LINK
        Get-ADDomain
    #>
    [CmdletBinding(DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADDomainController')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Filter')]
        [ValidateNotNullOrEmpty()]
        [string]$Filter,

        [Parameter(ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, ParameterSetName = 'DiscoverByService')]
        [switch]$Discover,

        [Parameter(ParameterSetName = 'DiscoverByService')]
        [switch]$AvoidSelf,

        [Parameter(ParameterSetName = 'DiscoverByService')]
        [string]$DomainName,

        [Parameter(ParameterSetName = 'DiscoverByService')]
        [switch]$ForceDiscover,

        [Parameter(ParameterSetName = 'DiscoverByService')]
        [ValidateSet('Windows2000', 'Windows2008', 'Windows2012', 'Windows2012R2', '1', '2', '3', '4')]
        [string]$MinimumDirectoryServiceVersion,

        [Parameter(ParameterSetName = 'DiscoverByService')]
        [switch]$NextClosestSite,

        [Parameter(ParameterSetName = 'DiscoverByService')]
        [ValidateSet('PrimaryDC', 'GlobalCatalog', 'KDC', 'TimeService', 'ReliableTimeService', 'ADWS', '1', '2', '3', '4', '5', '6')]
        [string[]]$Service,

        [Parameter(ParameterSetName = 'DiscoverByService')]
        [string]$SiteName,

        [Parameter(ParameterSetName = 'DiscoverByService')]
        [switch]$Writable,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        try {
            if ($ForceDiscover) { Clear-PSGPOActiveDirectoryCache }
            $given = Copy-PSGPOBoundParameter -BoundParameters $PSBoundParameters -Set $(if ($DomainName -and -not $Server) { @{ Server = $DomainName } } else { @{} })
            $directory = Get-PSGPOActiveDirectory -BoundParameters $given
            # The one HGPM works with first.
            $reached = if ($directory -is [GPOToolsLdapDirectory]) { $directory.Server } else { '' }
            $all = @(Get-PSGPOActiveDirectoryController -Directory $directory | Sort-Object { $_.HostName -ne $reached }, Name)
            $results = switch ($PSCmdlet.ParameterSetName) {
                'Filter' {
                    $tree = ConvertFrom-PSGPOActiveDirectoryFilter -Filter $Filter -SessionState $PSCmdlet.SessionState
                    $all | Where-Object { Test-PSGPOActiveDirectoryFilter -Tree $tree -InputObject $_ -Filter $Filter }
                }
                'DiscoverByService' { Find-PSGPOActiveDirectoryController -Controller $all -BoundParameters $PSBoundParameters -Directory $directory }
                default {
                    if ($null -eq $Identity) { $all | Select-Object -First 1 }
                    else {
                        $text = ConvertTo-PSGPOFilterText -Value $(if ($Identity.PSObject.Properties['HostName']) { "$($Identity.HostName)" } else { $Identity })
                        $found = @($all | Where-Object { $text -in $_.Name, $_.HostName, $_.IPv4Address, $_.IPv6Address, $_.ServerObjectDN, $_.NTDSSettingsObjectDN, $_.ComputerObjectDN, "$($_.ServerObjectGuid)", "$($_.InvocationId)" })
                        if (-not $found.Count) { throw (New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message "Cannot find an object with identity: '$text' under: 'CN=Sites,$($directory.GetNamingContexts().Configuration)'.") }
                        $found[0]
                    }
                }
            }
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $Identity
            return
        }
        $results
    }
}
