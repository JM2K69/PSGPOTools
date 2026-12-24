# Directory Editor

![The Directory Editor tile](../assets/screenshots/155-tile-directory-editor.png){ align=right width="170" }

`Show-DirectoryEditorAvalonia` (or the **Directory Editor** tile of `Start-HGPM`) opens the
equivalent of **ADSI Edit** (adsiedit.msc): every entry of the forest and its attributes, in every
naming context, read and written over LDAP, for Windows and Samba AD forests alike, from Windows or
Linux.

```powershell
Show-DirectoryEditorAvalonia                                          # the forest of the computer
Show-DirectoryEditorAvalonia -Server dc.hardenbox.labo -Path 'CN=Sites,CN=Configuration,DC=hardenbox,DC=labo'
```

## The tree and the list

The roots of the tree are the naming contexts the domain controller gives in its rootDSE: **Default
naming context** (the domain), **Configuration**, **Schema**, then the application partitions by
their name (`DC=DomainDnsZones`, `DC=ForestDnsZones`). The children of an entry are read when it is
opened, one level at a time, by their RDN as ADSI Edit names them (`CN=Users`, `OU=Paris`). The list
shows the children of the entry selected: **Name** (its RDN), **Class** (the last value of its
`objectClass`) and **Distinguished Name**. A double-click opens a container, the properties of the
others; **Refresh** (F5) reads the forest again, the entry shown kept.

![The Directory Editor](../assets/screenshots/147-directory-editor.png)

**Properties** gives the **Attributes** of the entry, as the Attribute Editor: every attribute that
has a value, the bytes as their text (a GUID, a SID, else hexadecimal), and its **Security**, as the
properties of an object.

![The attributes of an entry](../assets/screenshots/148-directory-editor-properties.png)

## Changes

The editor opens **read only**: **Allow changes** in its header unlocks it, for the session only.
Then the menus give, where they are clicked:

- **New Object...**: the class of the new entry, among those the account may create below the
  entry (`allowedChildClassesEffective`), the value of its RDN, and the attributes its class must
  have, read from the schema (`mustContain` and `systemMustContain` of the class and of those it
  derives from); the directory sets the others;
- **Rename**: the value of its RDN, the attribute kept;
- **Move...**: the distinguished name of the entry to move it below, in its naming context;
- **Delete**, confirmed: an entry that holds others is deleted with them (the tree delete control),
  the window says how many;
- the Attribute Editor of its properties changes its attributes.

![New Object](../assets/screenshots/149-directory-editor-new-object.png)

Guards, before the domain controller has its say:

- the **schema** is never written: its entries are read only, their properties too;
- the head of a naming context is neither deleted, renamed nor moved;
- an entry the system needs (`isCriticalSystemObject`) is neither deleted, renamed nor moved; one
  the system protects (`systemFlags`: *disallow delete*) is not deleted, and in the configuration
  renamed or moved only when its flags allow it; in the domain, the flags *disallow rename* and
  *disallow move* are followed.

Each change is asked first to the add-ons, then written to the audit log: an entry created
(`NewDirectoryObject`, event ID 1221), renamed, moved or deleted (`RenameObject`, `MoveObject`,
`RemoveObject`, 1121-1123), its attributes changed (`SetAttributes`, 1125).

## Commands

`Get-PSGPODirectoryEntry` searches any naming context, as ldapsearch does: `-SearchBase` a
distinguished name, or `Default`, `Configuration`, `Schema`; `-Scope` Base (by default), OneLevel or
Subtree; `-Filter` an LDAP filter; `-Property` the attributes to read (all by default). The values
the directory keeps as bytes are byte arrays.

```powershell
Get-PSGPODirectoryEntry -SearchBase Configuration -Scope OneLevel | Format-Table Name, ObjectClass
Get-PSGPODirectoryEntry -SearchBase Schema -Scope OneLevel -Filter '(lDAPDisplayName=ms-Mcs-AdmPwd*)' -Property lDAPDisplayName, schemaIDGUID
```

In a directory in memory (the sample), the entries of its configuration, of its schema (the classes
and attributes HGPM knows) and of its application partitions, and its containers and objects as
the entries of its domain; the objects of the domain are created from the console of the users and
computers.
