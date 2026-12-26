function Get-ADDomain {
    <#
    .SYNOPSIS
        Gets the domain, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Gets the domain: its names, its SID, its functional level, its containers, its operations
        masters and its domain controllers. HGPM reads the directory over LDAP: Active Directory Web
        Services are not used, and a Samba domain answers as a Windows one.

        DomainMode is a text with the name Microsoft gives it (Windows2016Domain).

    .PARAMETER Current
        LocalComputer or LoggedOnUser: the domain of the computer or of the user. HGPM reads the one
        it finds for this computer, or the one of -Server, for both.

    .PARAMETER Identity
        The domain: its DNS name, its NetBIOS name, its distinguished name, its SID or its GUID.
        Another domain is reached by its DNS name.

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
        (Get-ADDomain).DomainSID.Value

        The SID of the domain.

    .EXAMPLE
        Get-ADDomain -Server dc1.example.com | Select-Object NetBIOSName, PDCEmulator, DomainMode

        Reads the domain from a domain controller.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-addomain/

    .LINK
        Get-PSGPODirectory

    .LINK
        Get-ADForest
    #>
    [CmdletBinding(DefaultParameterSetName = 'Current')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADDomain')]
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
            $directory = Resolve-PSGPOActiveDirectoryDomain -BoundParameters $PSBoundParameters -Identity $Identity
            $result = Get-PSGPOActiveDirectoryDomain -Directory $directory
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_ -TargetObject $Identity
            return
        }
        $result
    }
}
