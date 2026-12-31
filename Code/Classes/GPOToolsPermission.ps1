<#
    The permissions of an object of the directory, as the Security tab of Active Directory Users and
    Computers shows them (Advanced Security Settings): for each access control entry of its DACL,
    the account it is for, allowed or denied, the access in words (Full control, Read, Reset
    Password, Create User objects...), what it applies to, and where an inherited one comes from.
    Built from its security descriptor (GPOToolsSecurityDescriptor) by ConvertTo-PSGPOObjectSecurity;
    the words are those of the language of the interface.
#>

class GPOToolsPermission {
    # The object or container it is an entry of
    [string]$DistinguishedName
    # The account: DOMAIN\name, NT AUTHORITY\SYSTEM, Everyone...; its SID when it is not found
    [string]$Principal
    [string]$Sid
    # Allow, Deny
    [string]$Type
    # The access, in the words of Active Directory Users and Computers
    [string]$Access
    # What it applies to: This object only, This object and all descendant objects, Descendant
    # User objects...
    [string]$AppliesTo
    [bool]$IsInherited
    # The DN of the container it is inherited from; '' when it is not inherited, or not found
    [string]$InheritedFrom
    # The rights ([MS-ADTS] 5.1.3.2); for an object ACE, the name of the property, property set,
    # extended right, validated write or class it is for, and of the class of the objects it
    # applies to
    [uint32]$Mask
    [string]$ObjectType
    [string]$InheritedObjectType
    hidden [GPOToolsAce]$Ace

    [string] ToString() { return "$($this.Type) $($this.Principal): $($this.Access)" }
}

class GPOToolsObjectSecurity {
    [string]$Name
    [string]$DistinguishedName
    # Its owner: the account that may always change its permissions
    [string]$Owner
    [string]$OwnerSid
    # The permissions of its container apply to it (inheritance not disabled: SE_DACL_PROTECTED)
    [bool]$InheritanceEnabled
    [GPOToolsPermission[]]$Permissions = @()
    hidden [GPOToolsSecurityDescriptor]$Descriptor

    [string] ToString() { return $this.Name }
}

# A task of the delegation of control, as the Delegation of Control Wizard of Active Directory
# Users and Computers lists them (Get-PSGPODelegationTask).
class GPOToolsDelegationTask {
    # Its name for the commands: ResetUserPasswords, ReadLapsPasswords...
    [string]$Name
    # Its text, in the language of the interface
    [string]$Text
    # A task of LAPS: the schema of the forest needs LAPS
    [bool]$IsLaps
    # For the computers themselves (SELF), not for the accounts the control is delegated to
    [bool]$ForSelf
    # Where it is delegated: Directory (a container of the domain), DnsZone (a zone of the DNS),
    # DnsServer (CN=MicrosoftDNS, the zones of a partition)
    [string]$Target = 'Directory'

    [string] ToString() { return $this.Name }
}

# A task a container delegates to an account (Get-PSGPODelegation): Granted when all its entries
# are set on the container, Partial when some of them are.
class GPOToolsDelegation {
    [string]$DistinguishedName
    [string]$Principal
    [string]$Sid
    [string]$Task
    [string]$Text
    # Granted, Partial
    [string]$State
    # The number of its entries the container does not have
    [int]$Missing

    [string] ToString() { return "$($this.Principal): $($this.Task) ($($this.State))" }
}

# A role of the delegation of control, as the configuration of the domain defines it
# (Delegation.Roles): tasks of Get-PSGPODelegationTask and permissions of its own, under a name.
class GPOToolsDelegationRole {
    [string]$Name
    [string]$Description
    # The names of its tasks: ResetUserPasswords, ReadLapsPasswords...
    [string[]]$Tasks = @()
    # Its own entries, as Add-PSGPOObjectPermission takes them: @{ rights; objectType; appliesTo;
    # inheritedObjectType; type }, for the account it is given to
    [object[]]$Permissions = @()
    # HGPM (a role of HMAD, which was named HGPM: the name is kept in the data), or OADUC: read in the
    # configuration OADUC left in the domain
    [string]$Source = 'HGPM'

    [string] ToString() { return $this.Name }
}

# A role a container gives an account (Get-PSGPORoleAssignment): Granted when all its entries are
# set on the container, Partial when some of them are (the drift from the role).
class GPOToolsRoleAssignment {
    [string]$Role
    [string]$Principal
    [string]$Sid
    [string]$DistinguishedName
    # Granted, Partial
    [string]$State
    # The number of its entries the container does not have
    [int]$Missing
    # Its entries the container has
    hidden [GPOToolsAce[]]$Entries

    [string] ToString() { return "$($this.Principal): $($this.Role) ($($this.State))" }
}
