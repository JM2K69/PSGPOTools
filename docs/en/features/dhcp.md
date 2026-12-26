# DHCP

`Show-DhcpManagerAvalonia` (or **DHCP** in the [window of HGPM](start-hgpm.md), `Start-HGPM`) opens the console of the **DHCP
servers** of the domain, as the *DHCP* console of Windows (dhcpmgmt.msc): their scopes, the address
pool, the leases, the reservations and the options of each one, their policies, the definitions of
their options and their classes, for three kinds of servers, from Windows or Linux.

```powershell
Show-DhcpManagerAvalonia                                         # the domain of the computer
Show-DhcpManagerAvalonia -Server dc.hardenbox.labo               # Linux: a Kerberos ticket first (kinit)
Show-DhcpManagerAvalonia -DhcpServer (Get-PSGPODhcpServer -KeaUri http://kea1:8000/ -KeaCredential (Get-Credential kea-api))
```

## The servers

| Server | Which ones | How |
|---|---|---|
| DHCP server of Windows Server | those authorized in the domain (`CN=NetServices` of the configuration of the forest) | its own RPC ([MS-DHCPM]), with the identity of the user: `dhcpsapi.dll` on Windows; on Linux the RPC client of Samba (`python3-samba`) with the Kerberos ticket of the user, the port of the server asked to its endpoint mapper (TCP 135), the connection sealed. Its administrators (*DHCP Administrators*) change it, its users (*DHCP Users*) read it. |
| Kea | those of `Dhcp.Servers` of the [configuration of the domain](../reference/configuration.md#dhcp) | the REST API of its control agent: its configuration read (`config-get`), a change checked (`config-test`), applied (`config-set`) and written to its file (`config-write`); a change made meanwhile by someone else refused (the hash of its configuration). Its leases with the hook `lease_cmds`. |
| ISC dhcpd | those of `Dhcp.Servers` | its scopes and options read in `dhcpd.conf`, its leases in `dhcpd.leases` (on a share the consoles read); its reservations added and deleted and its leases freed over OMAPI (TCP 7911) with its key (HMAC-MD5). `dhcpd.conf` is never written: its scopes and options are changed in the file. |

The secrets are never written to the configuration: the password of the API of Kea and the secret
of the key of OMAPI are asked by the console (**Credentials...** in the menu of the server), kept for
the session only.

The Kea and ISC dhcpd servers [OADUC](../getting-started/from-oaduc.md) left in its configuration of the
domain are there too, until the first change of a server or of a role copies them to the one of HGPM.

## The tree and the list

The tree: the servers, their scopes, **Server Options**, **Policies**, **Option Definitions** and, on
a server of Windows, **User and Vendor Classes**; a scope its **Address Pool**, **Address Leases**,
**Reservations** (each with its options), **Scope Options** and **Policies** (each with its options).
A server is read when it is selected; what it cannot be read for is said above the list.

![The DHCP console](../assets/screenshots/135-dhcp-console.png)

The list: what the node selected holds, its columns those of its kind:

| Node | Columns |
|---|---|
| The domain | the servers: their name, kind, version, where they are read from |
| A server | its scopes: their name (`Scope [10.0.1.0] Paris - Workstations`), state (an inactive scope greyed), address range, description; and its folders |
| A scope | its folders, and on the line under its name its network, its lease duration and its state |
| Address Pool | the range of the scope and its exclusion ranges |
| Address Leases | the address, name, end of the lease and unique ID (the MAC address) of each client; a reservation no client holds (*Reservation (inactive)*); an expired lease and a declined address (*BAD_ADDRESS*) greyed |
| Reservations | the address, name, unique ID and description of each reservation |
| Options | the options of the server, of a scope, of a reservation or of a policy: `003 Router`, their vendor class (*Standard* for the standard options), their values, the user class and the policy they are given to |
| Policies | the policies of the server or of a scope by their processing order: their state (a disabled one greyed), their conditions (`User Class = IP Phones AND MAC Address <> 00-15-5d*`), their description |
| Option Definitions | the options the server knows: their type, their vendor class, standard or custom, their description |
| User and Vendor Classes | the classes of a server of Windows: user or vendor, what their clients send, their description |

A double-click on a server, a scope, a folder, a reservation or a policy of the list opens it, on a
definition or a class its properties; **Refresh** (F5) reads the servers again, the node shown kept.

![The leases of a scope](../assets/screenshots/136-dhcp-leases.png)

## Scopes

A right-click gives what can be done where it is clicked. On a server, **New Scope...**: its name and
description, its range (its network from the start address and the length of the mask), its
exclusion ranges (one a line), its lease duration, and whether it gives addresses at once. The range
must be within the network, the exclusions within the range; the network is the one of the scope
once made.

![New Scope](../assets/screenshots/138-dhcp-new-scope.png)

On a scope: **Properties** (the same window, its network kept), **Activate** and **Deactivate** (a
scope of Windows: an inactive scope gives no address), **New Reservation...** and **Delete** (the
scope with its reservations, leases and options, once confirmed). On the address pool, **New
Exclusion Range...**: its start and end address (the same address for one); an exclusion range
selected is deleted, its addresses given again.

## Reservations and leases

**New Reservation...** on a scope or its reservations: the name, the address (within the scope), the
MAC address of the client, a description, and on Windows the clients it answers (DHCP, BOOTP or
both). **Add to Reservation** on a lease makes it a reservation, its address, name and MAC address
filled in. On a reservation: **Configure Options...**, **Properties** and **Delete**. On a lease,
**Delete**: its address may go to another client.

![A lease made a reservation](../assets/screenshots/137-dhcp-reservation.png)

## Options

**Configure Options...** on the server options, the scope options, a reservation or a policy: the
option chosen in the list of the options the server defines (`003 Router`, `006 DNS Servers`, `015 DNS
Domain Name`, `042 NTP Servers`, `066 Boot Server Host Name`... and those of its administrator), the
type of its value said (an address, a number, a text, one or more), its values one a line, checked as
its definition wants them. On a server of Windows, the vendor class chooses among the options it
defines (*Microsoft Windows 2000 Options*...), the user class gives the option to its clients only:
in a scope, Windows keeps it as a policy named as the class, whose condition is that class (as
`Set-DhcpServerv4OptionValue -UserClass` does), listed with the other policies.
The option of a reservation takes the place of the one of its scope, the one of a scope the one of the
server. On an option, **Properties** and **Delete**: the clients get it from the level above.

![Configure Options](../assets/screenshots/139-dhcp-options.png)

## Policies

A policy gives its options, in a scope the addresses of its ranges too, to the clients its conditions
choose. **New Policy...** on the policies of the server or of a scope: its name, its description,
whether it is enabled, and its conditions: for each thing the client sends (its vendor class, its user
class, its MAC address, its client identifier, its fully qualified domain name, what its relay agent
adds: the information, the circuit ID, the remote ID, the subscriber ID), whether it equals one of the
values or none of them; all the conditions holding (AND) or one of them (OR). A value ending with `*`
holds for what starts so, a name starting with `*` for what ends so; the classes of Windows are given
by their names. A policy of a scope has its address ranges (within the range of the scope, overlapping
those of no other policy), and may give its clients a lease duration of its own.

![The policies of a scope](../assets/screenshots/140-dhcp-policies.png)

On a policy: **Configure Options...** (the options its clients get), **Enable** or **Disable**, **Move
Up** and **Move Down** (the first policy whose conditions hold gives its options first; those of the
server come after those of the scope), **Properties** and **Delete** (with its options, once
confirmed).

| Server | Its policies |
|---|---|
| Windows | those of the server and of each scope (Windows Server 2012 and later) |
| Kea | its client classes: a policy is written as a client class (its test, its options, its lease duration; its ranges as pools kept for it), which its subnet asks for; a client class HGPM did not write is shown, its test kept |
| ISC dhcpd | its classes, read in `dhcpd.conf` |

![A policy](../assets/screenshots/141-dhcp-policy.png)

## Option definitions and classes

The **Option Definitions** of a server: the standard options it knows, and those its administrator
defined (*Custom*), as **Set Predefined Options** of the DHCP console of Windows or `option-def` of
Kea. **New Option Definition...**: its vendor class (Windows), its code (224 to 254 for an option of
the site), its name, the type of its values, whether it takes a list of them (*Array*), its
description, its default value (Windows), the fields of a record (Kea). On a definition,
**Properties** (its name, description and default value; its code and type stay) and **Delete** (not a
standard one; its values with it). ISC dhcpd: the `option ... code ...` statements of `dhcpd.conf`,
read only.

![The option definitions of a server](../assets/screenshots/142-dhcp-definitions.png)

The **User and Vendor Classes** of a server of Windows: what a client sends as its user class (option
77) or its vendor class (option 60), named. **New Class...**: its name, its kind, its description, its
ID as text or in hexadecimal; on a class, **Properties** (its description and ID) and **Delete** (not
one a policy names). The policies name the classes in their conditions; **Configure Options...** gives
an option to the clients of a user class.

## Authorization

A DHCP server of Windows gives addresses in a domain once authorized in its Active Directory: an
entry of `dhcpServers` of `CN=DhcpRoot` and its `dHCPClass` object, in `CN=NetServices,CN=Services`
of the configuration of the forest, which only the administrators of the forest (*Enterprise
Admins*) write. **Authorize a DHCP Server...** on the domain asks its DNS name and its address;
**Unauthorize** on a server of Windows takes it out, once confirmed.

Each change is asked first to the add-ons of the domain, then written to its audit log:
`NewDhcpScope`, `SetDhcpScope`, `RemoveDhcpScope`, `AddDhcpReservation`, `SetDhcpReservation`,
`RemoveDhcpReservation`, `RemoveDhcpLease`, `SetDhcpOption`, `RemoveDhcpOption`,
`AuthorizeDhcpServer`, `UnauthorizeDhcpServer`, `AddDhcpOptionDefinition`, `SetDhcpOptionDefinition`,
`RemoveDhcpOptionDefinition`, `AddDhcpClass`, `SetDhcpClass`, `RemoveDhcpClass`, `NewDhcpPolicy`,
`SetDhcpPolicy`, `RemoveDhcpPolicy` (event IDs 1171-1190). A server outside a domain
(`-DhcpServer`) has no audit log: its changes are written to the log of HGPM only.

## Commands

| What | Commands |
|---|---|
| The servers | [`Get-PSGPODhcpServer`](../reference/commands/get-psgpodhcpserver.md), [`Register-PSGPODhcpServer`](../reference/commands/register-psgpodhcpserver.md), [`Unregister-PSGPODhcpServer`](../reference/commands/unregister-psgpodhcpserver.md) |
| The authorization | [`Get-PSGPODhcpAuthorizedServer`](../reference/commands/get-psgpodhcpauthorizedserver.md), [`Add-PSGPODhcpAuthorizedServer`](../reference/commands/add-psgpodhcpauthorizedserver.md), [`Remove-PSGPODhcpAuthorizedServer`](../reference/commands/remove-psgpodhcpauthorizedserver.md) |
| The scopes | [`Get-PSGPODhcpScope`](../reference/commands/get-psgpodhcpscope.md), [`New-PSGPODhcpScope`](../reference/commands/new-psgpodhcpscope.md), [`Set-PSGPODhcpScope`](../reference/commands/set-psgpodhcpscope.md), [`Remove-PSGPODhcpScope`](../reference/commands/remove-psgpodhcpscope.md) |
| The reservations and leases | [`Get-PSGPODhcpReservation`](../reference/commands/get-psgpodhcpreservation.md), [`Add-PSGPODhcpReservation`](../reference/commands/add-psgpodhcpreservation.md), [`Set-PSGPODhcpReservation`](../reference/commands/set-psgpodhcpreservation.md), [`Remove-PSGPODhcpReservation`](../reference/commands/remove-psgpodhcpreservation.md), [`Get-PSGPODhcpLease`](../reference/commands/get-psgpodhcplease.md), [`Remove-PSGPODhcpLease`](../reference/commands/remove-psgpodhcplease.md) |
| The options | [`Get-PSGPODhcpOption`](../reference/commands/get-psgpodhcpoption.md), [`Set-PSGPODhcpOption`](../reference/commands/set-psgpodhcpoption.md), [`Remove-PSGPODhcpOption`](../reference/commands/remove-psgpodhcpoption.md) |
| The option definitions | [`Get-PSGPODhcpOptionDefinition`](../reference/commands/get-psgpodhcpoptiondefinition.md), [`Add-PSGPODhcpOptionDefinition`](../reference/commands/add-psgpodhcpoptiondefinition.md), [`Set-PSGPODhcpOptionDefinition`](../reference/commands/set-psgpodhcpoptiondefinition.md), [`Remove-PSGPODhcpOptionDefinition`](../reference/commands/remove-psgpodhcpoptiondefinition.md) |
| The classes | [`Get-PSGPODhcpClass`](../reference/commands/get-psgpodhcpclass.md), [`Add-PSGPODhcpClass`](../reference/commands/add-psgpodhcpclass.md), [`Set-PSGPODhcpClass`](../reference/commands/set-psgpodhcpclass.md), [`Remove-PSGPODhcpClass`](../reference/commands/remove-psgpodhcpclass.md) |
| The policies | [`Get-PSGPODhcpPolicy`](../reference/commands/get-psgpodhcppolicy.md), [`New-PSGPODhcpPolicy`](../reference/commands/new-psgpodhcppolicy.md), [`Set-PSGPODhcpPolicy`](../reference/commands/set-psgpodhcppolicy.md), [`Remove-PSGPODhcpPolicy`](../reference/commands/remove-psgpodhcppolicy.md) |

```powershell
# The scopes of the DHCP servers of the domain
Get-PSGPODhcpServer | Get-PSGPODhcpScope | Format-Table ScopeId, Name, State, StartRange, EndRange

# A scope, its router, then the leases of its printers made reservations
$dhcp = Get-PSGPODhcpServer -ComputerName dhcp1.corp.contoso.com
$scope = $dhcp | New-PSGPODhcpScope -ScopeId 10.0.4.0 -PrefixLength 24 -StartRange 10.0.4.50 -EndRange 10.0.4.250 -Name 'Lyon - Workstations'
$scope | Set-PSGPODhcpOption -OptionId 3 -Value 10.0.4.1
$scope | Get-PSGPODhcpLease | Where-Object HostName -Like 'lyo-prn-*' | Add-PSGPODhcpReservation

# A class of phones, their policy in the scope: their own range and boot server
$dhcp | Add-PSGPODhcpClass -Name 'IP Phones' -Type User -Data PHONE
$phones = $scope | New-PSGPODhcpPolicy -Name Phones -UserClass EQ, 'IP Phones' -Range 10.0.4.220-10.0.4.239 -PassThru
$phones | Set-PSGPODhcpOption -OptionId 66 -Value tftp.corp.contoso.com

# Kea and ISC dhcpd in the configuration of the domain, without their secrets
Register-PSGPODhcpServer -Name 'Kea Lyon' -KeaUri http://kea1.corp.contoso.com:8000/ -UserName kea-api
Register-PSGPODhcpServer -Name 'ISC Lille' -OmapiHost isc1.corp.contoso.com -KeyName omapi_key -ConfigurationPath '\\isc1\dhcp\dhcpd.conf' -LeasesPath '\\isc1\dhcp\dhcpd.leases'
```
