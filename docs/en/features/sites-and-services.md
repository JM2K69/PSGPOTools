# Sites and Services

![The Sites and Services tile](../assets/screenshots/154-tile-sites-and-services.png){ align=right width="170" }

`Show-SitesAndServicesAvalonia` (or the **Sites and Services** tile of `Start-HGPM`) opens the console
of the **topology of the replication** of the forest, as *Active Directory Sites and Services* of
Windows (dssite.msc): the sites and their subnets, the inter-site transports, the site links and
their bridges, the servers of the sites with their NTDS Settings, and the connections of the domain
controllers. Read and written over LDAP in `CN=Sites` of the configuration partition, for Windows
and Samba AD forests alike, from Windows or Linux.

```powershell
Show-SitesAndServicesAvalonia                                         # the forest of the computer
Show-SitesAndServicesAvalonia -Server dc.hardenbox.labo -Site Lyon    # Linux: a Kerberos ticket first (kinit)
```

The configuration partition is replicated to every domain controller of the forest: a change made
here reaches the others by the replication, as one made by dssite.msc. The Knowledge Consistency
Checker (KCC) of each domain controller then makes again the connections it needs. The schedules
are in UTC, as the directory keeps them.

## The tree and the list

The tree: the forest, **Sites**, its **Inter-Site Transports** (IP, SMTP), its **Subnets**, and each
site with its **Servers** (each domain controller and its **NTDS Settings**) and its **NTDS Site
Settings**. The list shows what the node selected holds, its columns those of its kind:

| Node | Columns |
|---|---|
| Sites | Name, Type, Location, Description |
| Subnets | Name, Site, Location, Description (a subnet in no site greyed) |
| A transport | its site links and bridges: their sites, cost, replication interval |
| Servers | Name, Type (domain controller, global catalog, read-only), DNS name, preferred bridgehead |
| NTDS Settings | the connections: from which server, its site, its transport, made by the KCC or by hand (a disabled one greyed) |

The line under the name of a node says what it is: the description and location of a site, its
subnets and site links; whether a transport bridges all its site links and ignores the schedules;
the inter-site topology generator of a site and the caching of the universal groups. A double-click
opens a folder, the properties of the others; **Refresh** (F5) reads the forest again, the node shown
kept.

![Sites and Services](../assets/screenshots/144-sites-and-services.png)

## Changes

A right-click gives what can be done where it is clicked, as in dssite.msc: **New Site...**,
**New Subnet...**, **New Site Link...** and **New Site Link Bridge...** (on a transport), **New
Active Directory Domain Services Connection...** (on the NTDS Settings of a server), **Move...** (a
server to another site), **Rename**, **Delete** and **Properties**.

The window of an object has its **General** page (what its kind has: the site links of a new site,
the site of a subnet, the sites, cost, replication interval and schedule of a site link, the site
links of a bridge, the server a connection replicates from) and its **Security** page, as the
properties of an object. **Change Schedule...** opens the week of the site link or of the connection,
7 days and 24 hours in UTC: a cell, a day, an hour or the whole week painted with the value chosen
(a site link: available or not; a connection: none, once, twice or four times per hour).

![The properties of a site link](../assets/screenshots/145-sites-site-link.png)

![The schedule of a site link](../assets/screenshots/146-sites-schedule.png)

The directory refuses what dssite.msc refuses, and HGPM says it before:

- a site name is a DNS label (letters, digits, hyphens, 63 characters at most); a subnet is the
  address of its network (`10.0.4.0/24`, `fd00:10::/64`);
- a site link joins two sites at least, its cost from 1 to 32767, its interval from 15 to 10080
  minutes by 15; the site links and the bridges of a transport share their names;
- a site that has domain controllers, or the last site, is not deleted; a deleted site is taken out
  of its site links, its subnets left in no site;
- a deleted site link is taken out of its bridges; a connection the KCC made becomes one made by
  hand once changed, so that the KCC leaves it as it is.

Each change is one plan of changes of entries, written at once: over LDAP those done are undone when
one is refused, in memory all or none. It is asked first to the add-ons, then written to the audit log
(event IDs 1201-1218). **Replicate Now** is not offered: it is a call of the RPC of the domain
controller, not a change of the directory.

## Commands

The same from PowerShell: `Get-PSGPOReplicationSite`, `-Subnet`, `-Transport`, `-SiteLink`,
`-SiteLinkBridge`, `-Server`, `-Connection` read the topology; `New-`, `Set-` and `Remove-` change
the sites, subnets, site links, bridges and connections, `Set-PSGPOReplicationTransport`,
`Set-PSGPOReplicationServer` (global catalog, preferred bridgehead) and `Move-PSGPOReplicationServer`,
with `-WhatIf` (see [the commands](../reference/commands.md#sites-and-services)).

```powershell
New-PSGPOReplicationSite -Name Marseille -SiteLink DEFAULTIPSITELINK
New-PSGPOReplicationSubnet -Name 10.0.4.0/24 -Site Marseille
Set-PSGPOReplicationSiteLink -Identity DEFAULTIPSITELINK -Cost 50 -ReplicationInterval 60
```
