# New-PSGPOPassword

Generates a password or a passphrase.

_L'aide de la commande, telle que `Get-Help New-PSGPOPassword -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPOPassword [[-Kind] <string>] [[-Length] <int>] [[-WordCount] <int>] [[-AccountName] <string[]>] [[-Language] <string>] [[-Count] <int>] [[-Identity] <string>] [[-Directory] <GPOToolsDirectory>] [-NoSymbol] [-AsSecureString] [<CommonParameters>]
```

## Description

Gives a password of random characters, or a passphrase of words, as the reset of a password and a new account of the console do. Every character and every word is drawn by the cryptographic random generator of .NET.

- A password has at least one uppercase letter, one lowercase letter, one digit and one
symbol (!#%&*+-=?@_; none with -NoSymbol), 16 characters by default.
- A passphrase has words of the language of the interface (English or French), capitalized,
separated by dashes, and a digit at the end: Lampe-Orbite-Tissu-Nuage-Cheval-Pomme7. Six
words by default, each of a list of 2048 (11 bits a word).

Both meet the complexity of a domain, and leave out the characters that look alike (0 and O, 1, l and I). With -AccountName, the password holds no part of the names of the account, as the complexity of a domain asks. With -Directory, it has at least the minimum length of the password policy of the domain; with -Identity too, the minimum length of the fine-grained password policy (PSO) that applies to the account (Get-PSGPOResultantPasswordPolicy), and none of its names.

The defaults come from the configuration of the domain (Password.Kind, Password.Length, Password.Words, Password.Symbols, Password.ExcludeAmbiguous).

## Paramètres

### -Kind

Password (random characters) or Passphrase (words). By default, Password.Kind of the configuration: Password.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Non |

### -Length

Characters of a password. By default, Password.Length of the configuration (16), or the minimum length of the policy of the account or of the domain (-Directory) when it asks more.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | 2 | `0` | Non |

### -WordCount

Words of a passphrase. By default, Password.Words of the configuration (6).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | 3 | `0` | Non |

### -NoSymbol

A password of letters and digits only.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -AccountName

The names of the account the password is for (its account, its name, its display name): the password holds none of them, nor any part of three characters or more.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 4 | Aucune | Non |

### -Language

Language of the words of a passphrase: en-US or fr-FR. By default, the language of the interface.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 5 | Aucune | Non |

### -Count

Number of passwords to generate.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | 6 | `1` | Non |

### -AsSecureString

Gives the password as a SecureString, for a command that asks one.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Identity

The user the password is for: account name (DOMAIN\name too), name or distinguished name. The password has at least the minimum length of the policy that applies to it (its PSO, else the password policy of the domain), and none of its names. Needs -Directory.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 7 | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory): the password has at least the minimum length of its password policy.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Non | 8 | Aucune | Non |

## Exemples

### Exemple 1

```powershell
New-PSGPOPassword
```

### Exemple 2

```powershell
New-PSGPOPassword -Kind Passphrase -Language fr-FR
```

### Exemple 3

```powershell
# Ten passwords for new accounts, as the policy of the domain asks
New-PSGPOPassword -Directory (Get-PSGPODirectory) -Count 10
```

### Exemple 4

```powershell
# As long as the PSO of the account asks
New-PSGPOPassword -Directory $domain -Identity 'adm-t0-amartin'
```

### Exemple 5

```powershell
New-PSGPOPassword -AccountName 'amartin', 'Alice Martin' -AsSecureString
```

## Sorties

- `System.String
System.Security.SecureString`

## Voir aussi

- [Get-PSGPOResultantPasswordPolicy](get-psgporesultantpasswordpolicy.md)
- [Get-PSGPOConfiguration](get-psgpoconfiguration.md)
- [Toutes les commandes](../commands.md)
