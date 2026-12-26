function Get-ADTrust {
    <#
    .SYNOPSIS
        Gets the trusts of the domain, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Finds the trusts of the domain -Filter or -LDAPFilter describe, the one -Identity names, or
        the one with the domain or the forest given to -InputObject. Direction, TrustType and the
        options of trustAttributes are read as Microsoft's module names them; TGTDelegation is true
        when the trust lets the tickets be delegated (the bit that forbids it wins). HGPM only reads
        them. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a
        Samba domain answers as a Windows one. The objects returned have the properties and the type
        names of Microsoft's (default properties, those of -Properties, * for all of them), but they
        are not instances of its classes.

        An object that is not there is an error a script catches with try and catch
        (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's
        module; -ErrorAction SilentlyContinue gives nothing.

    .PARAMETER Identity
        The trust: the DNS name or the NetBIOS name of the other domain, a distinguished name or a
        GUID, or an object another command returned.

    .PARAMETER Filter
        What to find, in the filter language of the ActiveDirectory module: 'Direction -eq
        "Inbound"', 'Target -eq "partner.example"', 'ForestTransitive -eq $true'. * finds all of
        them.

    .PARAMETER InputObject
        The other domain or forest: what Get-ADDomain or Get-ADForest returned, its name, or an
        object of a trust.

    .PARAMETER LDAPFilter
        What to find, as an LDAP filter: (&(sn=Mar*)(l=Paris)).

    .PARAMETER Properties
        Properties to read besides the default ones: names of the ActiveDirectory module
        (LastLogonDate, Office), LDAP names of attributes (extensionAttribute1), or * for all of
        them.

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
        Get-ADTrust -Filter * | Select-Object Target, Direction, TrustType, SelectiveAuthentication

        The trusts of the domain.

    .EXAMPLE
        Get-ADTrust -Identity partner.example

        The trust with a domain.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adtrust/

    .LINK
        Get-PSGPOObject

    .LINK
        Get-ADDomain
    #>
    [CmdletBinding(DefaultParameterSetName = 'Filter')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADTrust')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, ParameterSetName = 'Filter')]
        [ValidateNotNullOrEmpty()]
        [string]$Filter,

        [Parameter(Mandatory, ParameterSetName = 'InputObject', ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$InputObject,

        [Parameter(Mandatory, ParameterSetName = 'LdapFilter')]
        [ValidateNotNullOrEmpty()]
        [string]$LDAPFilter,

        [Alias('Property')]
        [string[]]$Properties,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        if ($PSCmdlet.ParameterSetName -eq 'InputObject') {
            # What names the other domain, whatever the object; a trust is itself.
            $name = @(foreach ($each in 'DNSRoot', 'RootDomain', 'DistinguishedName') { if ($InputObject.PSObject.Properties[$each] -and $InputObject.$each) { "$($InputObject.$each)" } }) + @("$InputObject") | Select-Object -First 1
            if ($name -match '^DC=') { $name = (ConvertTo-PSGPOCanonicalName -DistinguishedName $name).TrimEnd('/') }
            $PSBoundParameters['Identity'] = $name
            $null = $PSBoundParameters.Remove('InputObject')
            Invoke-PSGPOActiveDirectoryGet -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type Trust -Identity $name
            return
        }
        Invoke-PSGPOActiveDirectoryGet -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type Trust -Identity $Identity
    }
}
