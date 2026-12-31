# DNS Manager

`Show-DnsManagerAvalonia` (or **DNS** in the [window of HMAD](start-hmad.md), `Start-HMAD`) opens the console of the
**DNS** of the domain, as the *DNS Manager* of Windows (dnsmgmt.msc): the zones integrated in Active
Directory and their records, read and written over LDAP, for Windows and Samba AD domains alike, from
Windows or Linux.

```powershell
Show-DnsManagerAvalonia                                          # the domain of the computer
Show-DnsManagerAvalonia -Server dc.hardenbox.labo -Zone hardenbox.labo   # Linux: a Kerberos ticket first (kinit)
```

A zone integrated in Active Directory is a `dnsZone` object of the directory, in one of three
places: the application partition **DomainDnsZones** (replicated to every DNS server of the domain),
**ForestDnsZones** (of the forest: `_msdcs` is there), or `CN=MicrosoftDNS,CN=System` of the domain
(every domain controller of the domain, as Windows 2000 kept them). Each record is a value of the
attribute `dnsRecord` of a `dnsNode` object of the zone, its properties those of `dNSProperty`
([MS-DNSP]). The DNS server of the domain controllers serves them from there: the one of Samba AD
reads the directory at each query; the one of Windows reads it again regularly, every 3 minutes by
default.

HMAD writes the records and the properties of the zones in the directory only, never through the RPC
of the DNS server (two operations on a Windows domain are the exceptions:
[where a zone is stored](#where-a-zone-is-stored)): a change is served at once by Samba AD, and by
Windows once it reads the directory again. The console, its windows and the
commands say so on a Windows domain. On the Windows lab, a new zone was served after 81 seconds, a
change of its SOA after 3 minutes, a deleted zone no longer served after 6 minutes; the DNS server of
Windows increments the serial of a zone itself when it loads it.

## The tree and the list

The tree: the domain, its **Forward Lookup Zones** and **Reverse Lookup Zones**, and the folders of
a zone, read when the zone is selected. A record whose name has several labels
(`_ldap._tcp.Default-First-Site-Name._sites`) shows, as in the DNS Manager, in folders from the
right (`_sites`, `Default-First-Site-Name`, `_tcp`) under its first label (`_ldap`); a name that has
others below it is a folder, its own records in it as *(same as parent folder)*. A reverse zone has
its folders too: the records of `101.1` of `0.10.in-addr.arpa` are in the folder `1`.

![The DNS Manager](../assets/screenshots/121-dns-manager.png)

The list: the zones of the domain or of a group (their type, to which servers they are replicated),
or the folders and records of a zone or of a folder:

| Column | |
|---|---|
| Name | the first label of the record, or *(same as parent folder)* |
| Type | Start of Authority (SOA), Name Server (NS), Host (A), IPv6 Host (AAAA), Alias (CNAME), Mail Exchanger (MX), Service Location (SRV), Pointer (PTR), Text (TXT) |
| Data | as the DNS Manager shows it: `10.0.0.10`, `fs01.corp.contoso.com.`, `[10] mail.contoso.com.`, `[0][100][389] dc01.corp.contoso.com.`, `[214], dc01.corp.contoso.com., hostmaster.corp.contoso.com.` (the serial of the zone, its primary server, its mailbox) |
| Timestamp | when the computer that registered the record last refreshed it (the aging of the zone), or *static* |

The line under the name of a zone says its type, to which DNS servers it is replicated, its dynamic
updates (none, nonsecure and secure, secure only) and the aging of its records (the no-refresh and
refresh intervals). A double-click on a zone or a folder of the list opens it; **Refresh** (F5)
reads the domain again, the zone and the folder shown kept.

![A folder of the zone of the forest](../assets/screenshots/122-dns-manager-folder.png)

The same on a Samba AD domain, read from Linux with a Kerberos ticket:

![The DNS Manager on a Samba AD domain](../assets/screenshots/124-dns-manager-samba.png)

## Records

A right-click gives what can be done where it is clicked, as in the DNS Manager: on a zone or a
folder, in the tree or beside the records of the list, **New Host (A or AAAA)...** (**New Pointer
(PTR)...** in a reverse zone), **New Alias (CNAME)...**, **New Mail Exchanger (MX)...** and **Other New
Records...** (the type chosen: NS, PTR, SRV, TXT too); on the records clicked, **Delete** and
**Properties**.

![New Host](../assets/screenshots/125-dns-new-host.png)

The window of a record asks what its type needs: the name below the zone or the folder (the full
name shown as it is typed; blank, the zone or the folder itself), the address of a host, the host of
an alias, a mail server and its priority, a service (`_ldap._tcp`) with its priority, weight and port,
a text of several strings (one a line), its TTL, and **Delete this record when it becomes stale**
(the record gets a time stamp, the aging of the zone deletes it once stale; else it is static).
**Create associated pointer (PTR) record** adds the pointer of a host to the reverse zone of its
address in the domain (the most precise); in the properties, **Update associated pointer (PTR)
record** moves it with the address. The name of a record is not changed once it is made, as in the
DNS Manager.

A record is written as the DNS server of Windows writes it ([MS-DNSP] 2.3.2.2): a value of
`dnsRecord` added to the node of its name (the node made, or brought back when it was deleted),
replaced at once when it changes, removed when it is deleted, the node of its last record marked
deleted (`dNSTombstoned`, a record of type 0 with the time of the deletion) so that the deletion
replicates. Each change increments the serial of the zone first (its SOA), and the record carries it.
A record the node has already is refused, so is an alias (CNAME) that would share its name with
another record, or a record on an alias; a record changed by someone else meanwhile is refused too
(**Refresh**). Delete asks to confirm, for a host whether to delete its pointer too; the start of
authority (SOA) is not deleted: it is the zone itself, its **Properties** are those of the zone.

## Zones

**New Zone...** on the domain or on its forward or reverse lookup zones: a primary zone stored in
Active Directory, forward (its name) or reverse (its network ID, `10.0.2.0/24`, or an IPv6 prefix:
its name shown), where it is replicated (to the DNS servers of the forest, of the domain, or to all
the domain controllers of the domain as Windows 2000 kept them), its dynamic updates (secure only by
default). It is made with its start of authority (SOA: the domain controller as its primary server,
`hostmaster.<zone>` as its responsible person, the serial 1) and its name server (NS).

![The properties of a zone](../assets/screenshots/126-dns-zone-properties.png)

**Properties** of a zone: its type and where it is replicated, its dynamic updates, **Scavenge stale
resource records** and the no-refresh and refresh intervals of its aging, and its start of authority
(the primary server, the responsible person, the refresh, retry, expire and minimum TTL intervals:
only what changed is written, the serial incremented); its name servers are its NS records. The
other properties of the zone (`dNSProperty`) are kept as they are. **Delete** a zone deletes it with
its records, once confirmed; the zone of the domain and `_msdcs` of the forest are what the domain
needs to work: the console keeps them, `Remove-PSGPODnsZone -Force` only deletes them.

## Where a zone is stored

**Change Replication Scope...** in the menu of a zone (or **Change...** beside its replication, in its
properties) moves it between the three partitions: to all the DNS servers of the forest
(`ForestDnsZones`), of the domain (`DomainDnsZones`), or to all the domain controllers of the domain
(`CN=MicrosoftDNS,CN=System`, as Windows 2000). The records, the properties and the permissions of
the zone go with it. The console stays usable meanwhile.

![Change the replication scope of a zone](../assets/screenshots/167-dns-replication-scope.png)

**Change Zone Type...** (or **Change...** beside the type) takes a primary zone out of Active
Directory, to a file of one DNS server, or puts it back in the partition chosen. The zones a DNS
server of Windows keeps in files are shown in the tree beside the others; their records are not, and
the only action of a primary one is **Change Zone Type...**.

What does the work depends on the domain controller the console is connected to:

| | Domain controller of Windows | Domain controller of Samba |
|---|---|---|
| Move to another partition | its DNS server, asked with `Set-DnsServerPrimaryZone -ReplicationScope` from Windows, with the same operation of its RPC from Linux | HMAD, over LDAP |
| Convert to a file, or back | its DNS server, asked with `ConvertTo-DnsServerPrimaryZone` from Windows, with the same operation of its RPC from Linux | not possible: the DNS server of Samba keeps every primary zone in Active Directory. HMAD says so and changes nothing |
| Needs | the `DnsServer` module on Windows (with `-Credential`, WinRM too: TCP 5985), `python3-samba` on Linux; the TCP ports 135 and 49152-65535 of the domain controller open | `python3-samba` on Linux; the TCP ports 135, 49152-65535 and 389 (636 with `-UseSsl`) of every domain controller open |

On Samba, HMAD first takes the last changes of the other domain controllers, copies the zone to its
new partition, compares the copy with the zone, has the other domain controllers replicate it, and
only then puts it in the place of the old one, which it deletes; the domain controllers replicate
that too. When one of them does not send its changes or does not get the copy (it is off, its
replication fails), the zone is not moved and the copy is deleted. `Move-PSGPODnsZone
-IgnoreReplicationError` moves it all the same: that domain controller may not answer the names of
the zone until it replicates, and the old copy is kept under another name when it may have changes
the new one does not. On two domain controllers of Samba 4.25 a zone of 1500 names moved in 18
seconds, its names not answered for less than a tenth of a second.

On Windows, the zone is made again on the other DNS servers once they replicate: they
[lose the settings of its zone transfers](https://learn.microsoft.com/troubleshoot/windows-server/networking/dns-zone-transfer-options-reset)
(the servers allowed, the secondary servers). Note them first if a secondary server uses them.

A zone taken out of Active Directory is on one DNS server only: the other domain controllers no
longer answer it, and its secure dynamic updates and the permissions of its records are lost. The
DNS server of Windows makes the updates of such a zone *Nonsecure and secure*, which lets anybody
change its names: HMAD turns them off. Once the zone is back in Active Directory, choose *Secure
only* again in its properties. The zone of the domain and `_msdcs` of the forest are what the domain
needs to work: the windows ask to check a box first, the commands need `-Force`.

The DNS server of Windows finds a zone made over LDAP, as HMAD and the other domain controllers do,
when it reads the directory again (every 3 minutes by default): until then it cannot move it or
convert it, and HMAD says so.

!!! note
    Tested from Windows on a domain controller of Windows Server 2025, the only one of its domain: a
    zone of 155 records moved through the three partitions, to a file and back, its names answered
    all along. Tested on a domain controller of Windows Server 2022 in a domain made by Samba: from
    Linux, and from Windows on the domain controller itself. Not tested yet: from another computer of
    Windows, or with `-Credential`, and with several domain controllers of Windows.

```powershell
Move-PSGPODnsZone -Zone apps.corp.contoso.com -Partition Forest
Get-PSGPODnsZone | Where-Object Partition -EQ Legacy | Move-PSGPODnsZone -Partition Domain -WhatIf

# A domain controller of Windows only: to a file, the zones in files, back in Active Directory
Convert-PSGPODnsZone -Zone apps.corp.contoso.com -ZoneFile apps.corp.contoso.com.dns -Server dc01.corp.contoso.com
Get-PSGPODnsZone -FileBacked -Server dc01.corp.contoso.com
Convert-PSGPODnsZone -Zone apps.corp.contoso.com -Partition Domain -Server dc01.corp.contoso.com
```

### A domain made by Samba, with a domain controller of Windows { #reference-domain }

Samba does not write one setting of the partitions `DomainDnsZones` and `ForestDnsZones` when it
makes a domain: the domain their permissions refer to (`msDS-SDReferenceDomain`). It does without; a
domain controller of Windows added later does not. Its DNS server then refuses new names in the zones
of these partitions, and to move or convert a zone there, whatever tool asks for it.
`dcdiag /test:CheckSDRefDom` reports it.

[`Repair-PSGPODnsPartition`](../reference/commands/repair-psgpodnspartition.md) writes the setting
where it is missing, on the domain naming master of the forest: the other domain controllers of Windows
do not change it, and have it once they have replicated. It is needed once for the domain, with an
enterprise administrator; it changes neither the zones nor their records, and leaves a setting that is
there as it is:

```powershell
Repair-PSGPODnsPartition -WhatIf    # says what is missing, and writes nothing
Repair-PSGPODnsPartition
Sync-PSGPOReplication               # the other domain controllers have it at once
```

`Start-HMAD` recommends it in a banner when the setting is missing and the account may write it. It is
optional: a domain that has only domain controllers of Samba works without it, and the banner can be
closed for now, or for good.

Without the setting, HMAD creates the zones and the records all the same, over LDAP, with the default
permissions of their class. Connected to a domain controller of Windows, whose DNS server moves and
converts the zones, it checks the setting first: when it is missing, it changes nothing and names the
command. Connected to a domain controller of Samba, it moves a zone without the setting.

The command was run where a domain controller of Samba is the domain naming master, not one of Windows.

### What the DNS server of Windows may refuse

- **A zone made a moment ago**: it reads the directory every 3 minutes by default, and cannot move or
  convert a zone before. HMAD says so: try again a moment later.
- **A file that exists already**: a zone put back in Active Directory leaves its file on the DNS server
  (`%windir%\System32\dns`), and the next conversion to a file of this name is refused. Give another
  name, or delete the file if nothing uses it.
- **A zone deleted**: the DNS servers of Windows go on answering its names for a few minutes, until they
  have read the directory again.

## Security

The properties of a zone, and those of a record, have a **Security** page, as in the DNS Manager:
the page of the properties of an object of the console of the users and computers (its owner, its
inheritance, its entries in words, and the menu of a right-click on the list: Add..., Edit...,
Remove, Change owner..., the inheritance), for the zone, or for the node of the record (the
permissions of all the records of its name). The entries a zone inherits come from its partition
(`DomainDnsZones`, `ForestDnsZones`): a partition of the DNS inherits nothing from the domain. The
commands of the permissions take a zone or a node by its DN:

![The Security page of a zone](../assets/screenshots/127-dns-zone-security.png)

```powershell
$zone = 'DC=corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'
Get-PSGPOObjectPermission -Identity $zone | Format-Table Principal, Access, AppliesTo, InheritedFrom
Add-PSGPOObjectPermission -Identity $zone -Principal 'GG-DNS-Operators' -Rights GenericAll -AppliesTo Descendants -InheritedObjectType dnsNode
```

## Delegation

**Delegate Control...** in the menu of a zone, and of the domain (the zones replicated in the domain:
`CN=MicrosoftDNS` of `DomainDnsZones`), opens the window of the delegation of the console of the users
and computers with the tasks of the DNS only, without the roles of the domain (those of its
containers):

| Task | Where | Entries |
|---|---|---|
| Create, delete, and manage the records of the DNS zone (`ManageDnsRecords`) | a zone | Create and Delete `dnsNode` objects on the zone, Full control of its `dnsNode` objects |
| Manage the DNS zone: its properties and its records (`ManageDnsZone`) | a zone | Read, Write, Create and Delete child objects, Delete, on the zone and below it (not its permissions) |
| Create, delete, and manage DNS zones (`ManageDnsZones`) | `CN=MicrosoftDNS` of a partition | Create and Delete `dnsZone` objects, Full control of its zones and of their nodes |

![Delegate Control of a zone](../assets/screenshots/128-dns-delegation.png)

A task of the DNS is delegated where it acts: the commands refuse it on an organizational unit, and a
task of the domain on a zone. The console **Delegation and Roles** shows who holds what on the zones
too ([Who holds what](delegation-and-roles.md#who-holds-what)). Checked on the Samba lab with an account of
Tier 1: refused a record of the test zone before the delegation; with the records of the zone
delegated, it adds, changes and deletes one (the DNS server answers it), and is still refused the
properties of the zone. On the Windows lab, Windows reads on the zone the entries the task set.

```powershell
Get-PSGPODnsZone -Name corp.contoso.com | Grant-PSGPODelegation -Principal 'GG-DNS-Operators' -Task ManageDnsRecords
Grant-PSGPODelegation -Identity 'CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com' -Principal 'GG-DNS-Admins' -Task ManageDnsZones
Get-PSGPODelegationTask -Target DnsZone
```

Each change is asked first to the add-ons, then written to the audit log: `AddDnsRecord`,
`SetDnsRecord`, `RemoveDnsRecord`, `NewDnsZone`, `SetDnsZone`, `RemoveDnsZone`, `MoveDnsZone`,
`ConvertDnsZone`, `RepairDnsPartition` (event IDs 1161-1169).

## Commands

| What | Commands |
|---|---|
| The zones | [`Get-PSGPODnsZone`](../reference/commands/get-psgpodnszone.md), [`New-PSGPODnsZone`](../reference/commands/new-psgpodnszone.md), [`Set-PSGPODnsZone`](../reference/commands/set-psgpodnszone.md), [`Remove-PSGPODnsZone`](../reference/commands/remove-psgpodnszone.md), [`Move-PSGPODnsZone`](../reference/commands/move-psgpodnszone.md), [`Convert-PSGPODnsZone`](../reference/commands/convert-psgpodnszone.md) |
| The partitions of the DNS | [`Repair-PSGPODnsPartition`](../reference/commands/repair-psgpodnspartition.md) |
| The records of a zone | [`Get-PSGPODnsRecord`](../reference/commands/get-psgpodnsrecord.md), [`Add-PSGPODnsRecord`](../reference/commands/add-psgpodnsrecord.md), [`Set-PSGPODnsRecord`](../reference/commands/set-psgpodnsrecord.md), [`Remove-PSGPODnsRecord`](../reference/commands/remove-psgpodnsrecord.md) |

```powershell
Get-PSGPODnsZone | Format-Table Name, Kind, Partition, DynamicUpdate, AgingEnabled
Get-PSGPODnsZone -Name '_msdcs.*' | Get-PSGPODnsRecord -Type SRV | Format-Table HostName, Data

# A host and its pointer, then its address changed, then deleted with its pointer
Add-PSGPODnsRecord -Zone corp.contoso.com -Name www -Type A -Data 10.0.1.80 -TimeToLive 600 -CreatePtr
Get-PSGPODnsRecord -Zone corp.contoso.com -Name www | Set-PSGPODnsRecord -Data 10.0.1.81 -UpdatePtr
Get-PSGPODnsRecord -Zone corp.contoso.com -Name www | Remove-PSGPODnsRecord -RemovePtr -Confirm:$false

# An alias, a mail exchanger, a service location, a text
Add-PSGPODnsRecord -Zone corp.contoso.com -Name intranet -Type CNAME -Data fs01.corp.contoso.com
Add-PSGPODnsRecord -Zone corp.contoso.com -Name '@' -Type MX -Data mail.corp.contoso.com -Preference 10
Add-PSGPODnsRecord -Zone corp.contoso.com -Name _sip._tcp -Type SRV -Data sip.corp.contoso.com -Port 5060
Add-PSGPODnsRecord -Zone corp.contoso.com -Name '@' -Type TXT -Data 'v=spf1 mx -all'

# A reverse zone, its aging, then deleted
New-PSGPODnsZone -NetworkId 10.0.2.0/24
Set-PSGPODnsZone -Zone 2.0.10.in-addr.arpa -AgingEnabled $true -NoRefreshInterval 168 -RefreshInterval 168
Remove-PSGPODnsZone -Zone 2.0.10.in-addr.arpa -Confirm:$false
```
