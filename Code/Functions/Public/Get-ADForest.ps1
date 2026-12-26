function Get-ADForest {
    <#
    .SYNOPSIS
        Gets the forest, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Gets the forest: its domains, its sites, its global catalogs, its functional level, its
        schema and domain naming masters, its suffixes. HGPM reads the directory over LDAP: Active
        Directory Web Services are not used, and a Samba domain answers as a Windows one.

        ForestMode is a text with the name Microsoft gives it (Windows2016Forest).
        CrossForestReferences is always empty.

    .PARAMETER Current
        LocalComputer or LoggedOnUser: the forest of the computer or of the user. HGPM reads the one
        it finds for this computer, or the one of -Server, for both.

    .PARAMETER Identity
        The forest: the DNS name of its root domain.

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
        (Get-ADForest).UPNSuffixes

        The suffixes of the user logon names added to the forest.

    .EXAMPLE
        Get-ADForest -Server dc1.example.com | Select-Object Name, ForestMode, GlobalCatalogs

        Reads the forest from a domain controller.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adforest/

    .LINK
        Get-PSGPOReplicationSite

    .LINK
        Get-ADDomain
    #>
    [CmdletBinding(DefaultParameterSetName = 'Current')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADForest')]
    param(
        [Parameter(ParameterSetName = 'Current')]
        [ValidateSet('LocalComputer', 'LoggedOnUser', '0', '1')]
        [string]$Current,

        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        try {
            $directory = Resolve-PSGPOActiveDirectoryDomain -BoundParameters $PSBoundParameters -Identity $Identity -Forest
            $result = Get-PSGPOActiveDirectoryForest -Directory $directory
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $Identity
            return
        }
        $result
    }
}
