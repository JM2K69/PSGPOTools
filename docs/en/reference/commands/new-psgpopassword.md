# New-PSGPOPassword

Generates a password or a passphrase.

_The help of the command, as `Get-Help New-PSGPOPassword -Full` gives it._

## Syntax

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

## Parameters

### -Kind

Password (random characters) or Passphrase (words). By default, Password.Kind of the configuration: Password.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | No |

### -Length

Characters of a password. By default, Password.Length of the configuration (16), or the minimum length of the policy of the account or of the domain (-Directory) when it asks more.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | 2 | `0` | No |

### -WordCount

Words of a passphrase. By default, Password.Words of the configuration (6).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | 3 | `0` | No |

### -NoSymbol

A password of letters and digits only.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -AccountName

The names of the account the password is for (its account, its name, its display name): the password holds none of them, nor any part of three characters or more.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | 4 | None | No |

### -Language

Language of the words of a passphrase: en-US or fr-FR. By default, the language of the interface.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 5 | None | No |

### -Count

Number of passwords to generate.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | 6 | `1` | No |

### -AsSecureString

Gives the password as a SecureString, for a command that asks one.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Identity

The user the password is for: account name (DOMAIN\name too), name or distinguished name. The password has at least the minimum length of the policy that applies to it (its PSO, else the password policy of the domain), and none of its names. Needs -Directory.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 7 | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory): the password has at least the minimum length of its password policy.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | No | 8 | None | No |

## Examples

### Example 1

```powershell
New-PSGPOPassword
```

### Example 2

```powershell
New-PSGPOPassword -Kind Passphrase -Language fr-FR
```

### Example 3

```powershell
# Ten passwords for new accounts, as the policy of the domain asks
New-PSGPOPassword -Directory (Get-PSGPODirectory) -Count 10
```

### Example 4

```powershell
# As long as the PSO of the account asks
New-PSGPOPassword -Directory $domain -Identity 'adm-t0-amartin'
```

### Example 5

```powershell
New-PSGPOPassword -AccountName 'amartin', 'Alice Martin' -AsSecureString
```

## Outputs

- `System.String
System.Security.SecureString`

## Related

- [Get-PSGPOResultantPasswordPolicy](get-psgporesultantpasswordpolicy.md)
- [Get-PSGPOConfiguration](get-psgpoconfiguration.md)
- [All the commands](../commands.md)
