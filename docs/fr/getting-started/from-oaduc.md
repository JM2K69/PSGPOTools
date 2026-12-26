# Venir d'OADUC

OADUC (Open Active Directory Users and Computers) était un module à part, dérivé de HGPM pour les objets
d'un domaine. Il fait maintenant partie de HGPM : ses consoles sont dans
[la fenêtre HGPM](../features/start-hgpm.md), ses commandes à côté de celles des GPO. OADUC n'est plus développé
à part.

## Installer HGPM

```powershell
Install-PSResource -Name HGPM
Import-Module HGPM
Start-HGPM
```

Les deux modules peuvent être installés ensemble, leurs commandes n'ont pas les mêmes noms. Une fois que
vous avez dans HGPM ce qu'il vous faut : `Uninstall-PSResource -Name OADUC`.

## Les commandes

Une commande garde son verbe et ses paramètres : `OADUC` devient `PSGPO` dans son nom. `Get-OADUCObject`
est [`Get-PSGPOObject`](../reference/commands/get-psgpoobject.md), `New-OADUCUser` est
[`New-PSGPOUser`](../reference/commands/new-psgpouser.md). Les consoles ont leurs propres noms :

| OADUC | HGPM |
|---|---|
| `Start-OADUC` | [`Start-HGPM`](../reference/commands/start-hgpm.md) |
| `Show-OADUCUsersAndComputers` | [`Show-UsersAndComputersAvalonia`](../reference/commands/show-usersandcomputersavalonia.md) |
| `Show-OADUCPasswordSettings` | [`Show-PSOManagerAvalonia`](../reference/commands/show-psomanageravalonia.md) |
| `Show-OADUCDelegation` | [`Show-DelegationAvalonia`](../reference/commands/show-delegationavalonia.md) |
| `Show-OADUCDnsManager` | [`Show-DnsManagerAvalonia`](../reference/commands/show-dnsmanageravalonia.md) |
| `Show-OADUCDhcpManager` | [`Show-DhcpManagerAvalonia`](../reference/commands/show-dhcpmanageravalonia.md) |
| `Show-OADUCSitesAndServices` | [`Show-SitesAndServicesAvalonia`](../reference/commands/show-sitesandservicesavalonia.md) |
| `Show-OADUCDirectoryEditor` | [`Show-DirectoryEditorAvalonia`](../reference/commands/show-directoryeditoravalonia.md) |
| `Show-OADUCAuditLog` | [`Show-AuditLogAvalonia`](../reference/commands/show-auditlogavalonia.md) |
| `Show-OADUCConfiguration` | [`Show-ConfigurationAvalonia`](../reference/commands/show-configurationavalonia.md) |

## La configuration du domaine

HGPM ne lit pas la configuration d'OADUC (`SYSVOL\<domaine>\OADUC\Configuration.psd1`) : il a la sienne,
`SYSVOL\<domaine>\PSGPOTools\Configuration.psd1`. Un administrateur du domaine recopie une fois les rôles de
la délégation et les serveurs DHCP, avec le nom du domaine dans la première ligne :

```powershell
$old = Import-PowerShellDataFile '\\corp.contoso.com\SYSVOL\corp.contoso.com\OADUC\Configuration.psd1'

foreach ($role in $old.Delegation.Roles) {
    $tasks = @($role.Tasks | Where-Object { $_ })
    $permissions = @($role.Permissions | Where-Object { $_ })
    New-PSGPODelegationRole -Name $role.Name -Description "$($role.Description)" -Task $tasks -Permission $permissions
}

foreach ($server in $old.Dhcp.Servers) {
    $entry = @{ Name = $server.Name }
    $names = if ($server.Kind -eq 'Kea') { @{ Uri = 'KeaUri'; UserName = 'UserName' } }
        else { @{ Host = 'OmapiHost'; Port = 'OmapiPort'; KeyName = 'KeyName'; ConfigurationPath = 'ConfigurationPath'; LeasesPath = 'LeasesPath' } }
    foreach ($key in $names.Keys) { if ($server[$key]) { $entry[$names[$key]] = $server[$key] } }
    Register-PSGPODhcpServer @entry
}
```

Un rôle du même nom déjà dans HGPM est refusé, et reste tel qu'il est. Les rôles déjà accordés dans le
domaine ne demandent rien : ce sont des autorisations de l'annuaire, HGPM les retrouve dès qu'il connaît
leurs rôles. Les mots de passe de Kea et les clés d'ISC dhcpd ne sont dans aucune des deux
configurations : ils sont redemandés.

Sous Linux, SYSVOL n'est pas un chemin : copiez d'abord le fichier depuis le contrôleur de domaine, et
donnez son chemin local.

Les autres paramètres (le journal d'audit, les tiers, ce qu'une console masque) se règlent dans
[la fenêtre de la configuration](../features/configuration.md).

## Le journal d'audit et les add-ons

- Le journal d'audit d'OADUC (ses fichiers `-oaduc.jsonl`) n'est pas affiché par HGPM : gardez les fichiers,
  ou OADUC, tant que vous devez les lire. HGPM [les laisse où ils sont](../features/audit-log.md), même sur
  un partage commun.
- Un add-on d'OADUC n'est pas chargé par HGPM : il est fait pour l'un des deux.
