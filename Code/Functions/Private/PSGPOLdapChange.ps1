<#
    What HGPM writes over LDAP, in the GPOs as in the rest of the directory, goes through here. A
    domain controller that does not make a change itself (a read-only one, one that does not own the
    role it needs) answers with a referral to another one, which the connections do not follow
    (New-PSGPOLdapConnection). System.DirectoryServices.Protocols throws for the refusals, but returns
    this answer as it does a success: unread, it is a change reported, and written to the audit log,
    that was never made.
#>

# Sends a change (an AddRequest, a ModifyRequest, a ModifyDNRequest, a DeleteRequest) and throws when
# the domain controller made nothing of it but name another one. Its other refusals are the
# exceptions of .NET, left as they are to the caller.
function Send-PSGPOLdapChange {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $Connection,
        [Parameter(Mandatory)] [System.DirectoryServices.Protocols.DirectoryRequest]$Request,
        # For a change longer than the timeout of the connection
        [Nullable[timespan]]$Timeout
    )

    $response = if ($null -ne $Timeout) { $Connection.SendRequest($Request, $Timeout) } else { $Connection.SendRequest($Request) }
    if (-not $response -or "$($response.ResultCode)" -notin 'Referral', 'ReferralV2') { return }
    # The rootDSE has an empty name.
    $name = if ($Request.DistinguishedName) { $Request.DistinguishedName } else { 'rootDSE' }
    $other = @($response.Referral | ForEach-Object { $_.Host } | Where-Object { $_ } | Select-Object -Unique) -join ', '
    if ($other) { throw (Get-PSGPOText '{0} is not changed: this domain controller does not write it, and names another one ({1}).' $name $other) }
    throw (Get-PSGPOText '{0} is not changed: this domain controller does not write it, and refers to another one without naming it.' $name)
}
