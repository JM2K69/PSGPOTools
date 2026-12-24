<#
    DPAPI-NG, as Windows LAPS encrypts a password for the readers its policy names (a SID): the
    group keys of the Group Key Distribution Service ([MS-GKDI]), the key that protects the content
    of a blob, its CMS structure, and the content itself (AES-256-GCM). Written for HGPM from
    [MS-GKDI] and the formats Windows writes, checked against blobs Windows made; no network here:
    the group key comes from the domain controller (PSGPOGkdi.ps1).

    - The seed keys: SP800-108 in counter mode with HMAC (the hash of the root key, SHA512 by
      default), the label "KDS service" (UTF-16LE, its null included), the context the root key
      identifier (its GUID as Windows stores it) and the L0, L1, L2 indexes (32-bit little-endian);
      L1 from 31 down to its index, L2 likewise; the security descriptor of the readers in the
      context of L1 31 only.
    - The key encryption key (KEK) of a blob: from its L2 key and the key information of its key
      identifier: the same KDF with that information as context; or, when it holds the public key
      of the writer, the private key derived from the L2 key ("KDS service", the name of the
      secret agreement algorithm as context), the shared secret (DH or ECDH), the KDF of SP800-56A
      ("KDS public key", "KDS service"), then the KDF of SP800-108.
    - The blob: a CMS EnvelopedData whose recipient is a KEKRecipientInfo (the key identifier, the
      protection descriptor SID=...), the content key wrapped with AES-256 key wrap (RFC 3394), the
      content encrypted with AES-256-GCM, appended after the CMS with its 16-byte tag.
#>

$script:PSGPOGkdiLabel = [System.Text.Encoding]::Unicode.GetBytes("KDS service`0")
$script:PSGPOGkdiPublicKeyLabel = [System.Text.Encoding]::Unicode.GetBytes("KDS public key`0")
$script:PSGPODpapiNgOid = @{
    EnvelopedData = '1.2.840.113549.1.7.3'; Data = '1.2.840.113549.1.7.1'; Aes256Wrap = '2.16.840.1.101.3.4.1.45'; Aes256Gcm = '2.16.840.1.101.3.4.1.46'
    KeyAttribute = '1.3.6.1.4.1.311.74.1'; SidDescriptor = '1.3.6.1.4.1.311.74.1.1'
}

# A 32-bit integer in big-endian order.
function ConvertTo-PSGPOBigEndianInt32 {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [long]$Value)

    , [byte[]]@((($Value -shr 24) -band 0xFF), (($Value -shr 16) -band 0xFF), (($Value -shr 8) -band 0xFF), ($Value -band 0xFF))
}

# The KDF of SP800-108 in counter mode with HMAC: Length bytes from Key, the label, a zero byte,
# the context and the length in bits (32-bit big-endian), the counter (32-bit big-endian) first.
function Invoke-PSGPOGkdiKdf {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [ValidateSet('SHA1', 'SHA256', 'SHA384', 'SHA512')] [string]$Hash,
        [Parameter(Mandatory)] [byte[]]$Key,
        [Parameter(Mandatory)] [byte[]]$Label,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [byte[]]$Context,
        [Parameter(Mandatory)] [int]$Length
    )

    $fixed = [System.Collections.Generic.List[byte]]::new()
    $fixed.AddRange($Label)
    $fixed.Add(0)
    $fixed.AddRange($Context)
    $fixed.AddRange((ConvertTo-PSGPOBigEndianInt32 -Value ($Length * 8)))
    $output = [System.Collections.Generic.List[byte]]::new()
    for ($counter = 1; $output.Count -lt $Length; $counter++) {
        $data = [byte[]]((ConvertTo-PSGPOBigEndianInt32 -Value $counter) + $fixed.ToArray())
        $block = switch ($Hash) {
            'SHA1' { [System.Security.Cryptography.HMACSHA1]::HashData($Key, $data) }
            'SHA256' { [System.Security.Cryptography.HMACSHA256]::HashData($Key, $data) }
            'SHA384' { [System.Security.Cryptography.HMACSHA384]::HashData($Key, $data) }
            'SHA512' { [System.Security.Cryptography.HMACSHA512]::HashData($Key, $data) }
        }
        $output.AddRange([byte[]]$block)
    }
    , [byte[]]$output.GetRange(0, $Length).ToArray()
}

# The one-step KDF of SP800-56A: Length bytes of the hash of the counter (32-bit big-endian), the
# shared secret and the other information.
function Invoke-PSGPOConcatKdf {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [ValidateSet('SHA256', 'SHA384', 'SHA512')] [string]$Hash,
        [Parameter(Mandatory)] [byte[]]$Secret,
        [Parameter(Mandatory)] [byte[]]$OtherInfo,
        [Parameter(Mandatory)] [int]$Length
    )

    $output = [System.Collections.Generic.List[byte]]::new()
    for ($counter = 1; $output.Count -lt $Length; $counter++) {
        $data = [byte[]]((ConvertTo-PSGPOBigEndianInt32 -Value $counter) + $Secret + $OtherInfo)
        $block = switch ($Hash) {
            'SHA256' { [System.Security.Cryptography.SHA256]::HashData($data) }
            'SHA384' { [System.Security.Cryptography.SHA384]::HashData($data) }
            'SHA512' { [System.Security.Cryptography.SHA512]::HashData($data) }
        }
        $output.AddRange([byte[]]$block)
    }
    , [byte[]]$output.GetRange(0, $Length).ToArray()
}

# The context of a seed key: the root key identifier (as Windows stores a GUID) and the L0, L1, L2
# indexes (32-bit little-endian; -1 for none).
function Get-PSGPOGkdiContext {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [guid]$RootKeyId,
        [Parameter(Mandatory)] [int]$L0,
        [Parameter(Mandatory)] [int]$L1,
        [Parameter(Mandatory)] [int]$L2
    )

    , [byte[]]($RootKeyId.ToByteArray() + [BitConverter]::GetBytes($L0) + [BitConverter]::GetBytes($L1) + [BitConverter]::GetBytes($L2))
}

# The L2 seed key (L0, L1, L2) from a root key, as a domain controller derives it ([MS-GKDI]
# 3.1.4.1.2): for the tests and the blobs they make.
function Get-PSGPOGkdiSeedKey {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [byte[]]$RootKeyData,
        [Parameter(Mandatory)] [guid]$RootKeyId,
        [string]$Hash = 'SHA512',
        [Parameter(Mandatory)] [byte[]]$SecurityDescriptor,
        [Parameter(Mandatory)] [int]$L0,
        [Parameter(Mandatory)] [ValidateRange(0, 31)] [int]$L1,
        [Parameter(Mandatory)] [ValidateRange(0, 31)] [int]$L2
    )

    $kdf = { param($Key, $Context) Invoke-PSGPOGkdiKdf -Hash $Hash -Key $Key -Label $script:PSGPOGkdiLabel -Context $Context -Length 64 }
    $l0Key = & $kdf $RootKeyData (Get-PSGPOGkdiContext -RootKeyId $RootKeyId -L0 $L0 -L1 -1 -L2 -1)
    $l1Key = & $kdf $l0Key ([byte[]]((Get-PSGPOGkdiContext -RootKeyId $RootKeyId -L0 $L0 -L1 31 -L2 -1) + $SecurityDescriptor))
    for ($index = 30; $index -ge $L1; $index--) { $l1Key = & $kdf $l1Key (Get-PSGPOGkdiContext -RootKeyId $RootKeyId -L0 $L0 -L1 $index -L2 -1) }
    $l2Key = $l1Key
    for ($index = 31; $index -ge $L2; $index--) { $l2Key = & $kdf $l2Key (Get-PSGPOGkdiContext -RootKeyId $RootKeyId -L0 $L0 -L1 $L1 -L2 $index) }
    , [byte[]]$l2Key
}

# The KDF parameters of a root key (00000000 01000000, the length of the hash name, 00000000, the
# name in UTF-16LE): the name of the hash.
function ConvertFrom-PSGPOGkdiKdfParameter {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [AllowEmptyCollection()] [byte[]]$Bytes)

    if (-not $Bytes -or $Bytes.Length -lt 16) { return 'SHA256' }
    $length = [BitConverter]::ToInt32($Bytes, 8)
    [System.Text.Encoding]::Unicode.GetString($Bytes, 16, [Math]::Min($length, $Bytes.Length - 16)).TrimEnd([char]0)
}

# A GroupKeyEnvelope ([MS-GKDI] 2.2.4), as GetKey gives it: its indexes, the root key and its
# algorithms, the L1 and L2 keys (the L2 key a public key when bit 0 of the flags is set).
function ConvertFrom-PSGPOGroupKeyEnvelope {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [byte[]]$Bytes)

    if ($Bytes.Length -lt 80 -or [System.Text.Encoding]::ASCII.GetString($Bytes, 4, 4) -ne 'KDSK') { throw 'The group key of the domain controller is not a GroupKeyEnvelope.' }
    $int = { param($Offset) [BitConverter]::ToInt32($Bytes, $Offset) }
    $envelope = @{
        Version = & $int 0; Flags = & $int 8; L0 = & $int 12; L1 = & $int 16; L2 = & $int 20; RootKeyId = [guid]::new([byte[]]$Bytes[24..39])
        PrivateKeyLength = & $int 56; PublicKeyLength = & $int 60
    }
    # The lengths at 40..76, the fields after the header in this order.
    $fields = @(
        @('KdfAlgorithm', 40, 'Text'), @('KdfParameters', 44, 'Bytes'), @('SecretAgreementAlgorithm', 48, 'Text'), @('SecretAgreementParameters', 52, 'Bytes'),
        @('DomainName', 72, 'Text'), @('ForestName', 76, 'Text'), @('L1Key', 64, 'Bytes'), @('L2Key', 68, 'Bytes')
    )
    $position = 80
    foreach ($field in $fields) {
        $size = & $int $field[1]
        if ($size -lt 0 -or $position + $size -gt $Bytes.Length) { throw 'The GroupKeyEnvelope of the domain controller is cut short.' }
        $part = [byte[]]$(if ($size) { $Bytes[$position..($position + $size - 1)] } else { @() })
        $position += $size
        $envelope[$field[0]] = if ($field[2] -eq 'Text') { [System.Text.Encoding]::Unicode.GetString($part).TrimEnd([char]0) } else { , $part }
    }
    $envelope.Hash = ConvertFrom-PSGPOGkdiKdfParameter -Bytes $envelope.KdfParameters
    $envelope.IsPublicKey = ($envelope.Flags -band 1) -ne 0
    $envelope
}

# The L2 seed key of the indexes of a blob from the GroupKeyEnvelope of the domain controller: its
# L1 or L2 key derived down to them ([MS-GKDI] 3.2.4.3).
function Get-PSGPOGkdiL2Key {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [hashtable]$Envelope,
        [Parameter(Mandatory)] [int]$L1,
        [Parameter(Mandatory)] [int]$L2
    )

    if ($Envelope.IsPublicKey) { throw 'The domain controller gave the public key only: the account may not decrypt this password.' }
    $kdf = { param($Key, $Context) Invoke-PSGPOGkdiKdf -Hash $Envelope.Hash -Key $Key -Label $script:PSGPOGkdiLabel -Context $Context -Length 64 }
    $context = { param($One, $Two) Get-PSGPOGkdiContext -RootKeyId $Envelope.RootKeyId -L0 $Envelope.L0 -L1 $One -L2 $Two }
    $index1 = $Envelope.L1
    $l1Key = $Envelope.L1Key
    $index2 = $Envelope.L2
    $l2Key = $Envelope.L2Key
    $reseed = $index2 -eq 31 -or $index1 -ne $L1
    if ($index2 -ne 31 -and $index1 -ne $L1) { $index1-- }
    while ($index1 -ne $L1) {
        $reseed = $true
        $index1--
        $l1Key = & $kdf $l1Key (& $context $index1 -1)
    }
    if ($reseed) {
        $index2 = 31
        $l2Key = & $kdf $l1Key (& $context $index1 31)
    }
    while ($index2 -ne $L2) {
        $index2--
        $l2Key = & $kdf $l2Key (& $context $index1 $index2)
    }
    , [byte[]]$l2Key
}

# The key identifier of a blob (kekid.keyIdentifier): its indexes, root key, the key information
# (a public key when bit 0 of the flags is set), the domain and forest names.
function ConvertFrom-PSGPODpapiNgKeyIdentifier {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [byte[]]$Bytes)

    if ($Bytes.Length -lt 52 -or [System.Text.Encoding]::ASCII.GetString($Bytes, 4, 4) -ne 'KDSK') { throw 'The key identifier of the encrypted password is not one of the Group Key Distribution Service.' }
    $int = { param($Offset) [BitConverter]::ToInt32($Bytes, $Offset) }
    $infoLength = & $int 40
    $domainLength = & $int 44
    $forestLength = & $int 48
    if (52 + $infoLength + $domainLength + $forestLength -gt $Bytes.Length) { throw 'The key identifier of the encrypted password is cut short.' }
    @{
        Version = & $int 0; Flags = & $int 8; L0 = & $int 12; L1 = & $int 16; L2 = & $int 20; RootKeyId = [guid]::new([byte[]]$Bytes[24..39])
        IsPublicKey = ((& $int 8) -band 1) -ne 0
        KeyInfo = [byte[]]$(if ($infoLength) { $Bytes[52..(52 + $infoLength - 1)] } else { @() })
        DomainName = [System.Text.Encoding]::Unicode.GetString($Bytes, 52 + $infoLength, $domainLength).TrimEnd([char]0)
        ForestName = [System.Text.Encoding]::Unicode.GetString($Bytes, 52 + $infoLength + $domainLength, $forestLength).TrimEnd([char]0)
    }
}

# A DPAPI-NG blob: the CMS EnvelopedData (its key identifier, the SID it is protected for, the
# wrapped content key, the GCM nonce) and the encrypted content appended after it.
function ConvertFrom-PSGPODpapiNgBlob {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [byte[]]$Bytes)

    $rules = [System.Formats.Asn1.AsnEncodingRules]::DER
    try {
        $outer = [System.Formats.Asn1.AsnReader]::new([ReadOnlyMemory[byte]]::new($Bytes), $rules)
        $der = $outer.ReadEncodedValue()
        $info = [System.Formats.Asn1.AsnReader]::new($der, $rules).ReadSequence()
        if ($info.ReadObjectIdentifier() -ne $script:PSGPODpapiNgOid.EnvelopedData) { throw 'not an EnvelopedData' }
        $enveloped = $info.ReadSequence([System.Formats.Asn1.Asn1Tag]::new([System.Formats.Asn1.TagClass]::ContextSpecific, 0, $true)).ReadSequence()
        $null = $enveloped.ReadInteger()
        if ($enveloped.PeekTag().TagClass -eq [System.Formats.Asn1.TagClass]::ContextSpecific) { $null = $enveloped.ReadEncodedValue() }
        $recipients = $enveloped.ReadSetOf()
        $recipient = $recipients.ReadSequence([System.Formats.Asn1.Asn1Tag]::new([System.Formats.Asn1.TagClass]::ContextSpecific, 2, $true))
        $null = $recipient.ReadInteger()
        $kekid = $recipient.ReadSequence()
        $keyIdentifier = $kekid.ReadOctetString()
        $sid = $null
        while ($kekid.HasData) {
            if ($kekid.PeekTag().TagValue -ne [int][System.Formats.Asn1.UniversalTagNumber]::Sequence) { $null = $kekid.ReadEncodedValue(); continue }
            $other = $kekid.ReadSequence()
            if ($other.ReadObjectIdentifier() -ne $script:PSGPODpapiNgOid.KeyAttribute) { continue }
            $descriptor = $other.ReadSequence()
            if ($descriptor.ReadObjectIdentifier() -ne $script:PSGPODpapiNgOid.SidDescriptor) { throw 'a protection descriptor other than SID=' }
            $rules1 = $descriptor.ReadSequence().ReadSequence().ReadSequence()
            $kind = $rules1.ReadCharacterString([System.Formats.Asn1.UniversalTagNumber]::UTF8String)
            $value = $rules1.ReadCharacterString([System.Formats.Asn1.UniversalTagNumber]::UTF8String)
            if ($kind -ne 'SID') { throw "a protection descriptor $kind=" }
            $sid = $value
        }
        $algorithm = $recipient.ReadSequence()
        if ($algorithm.ReadObjectIdentifier() -ne $script:PSGPODpapiNgOid.Aes256Wrap) { throw 'a key encryption other than AES-256 key wrap' }
        $encryptedKey = $recipient.ReadOctetString()
        $content = $enveloped.ReadSequence()
        $null = $content.ReadObjectIdentifier()
        $contentAlgorithm = $content.ReadSequence()
        if ($contentAlgorithm.ReadObjectIdentifier() -ne $script:PSGPODpapiNgOid.Aes256Gcm) { throw 'a content encryption other than AES-256-GCM' }
        $parameters = $contentAlgorithm.ReadSequence()
        $nonce = $parameters.ReadOctetString()
        $encrypted = if ($content.HasData) { $content.ReadOctetString([System.Formats.Asn1.Asn1Tag]::new([System.Formats.Asn1.TagClass]::ContextSpecific, 0)) } else { [byte[]]@() }
    } catch {
        throw "The encrypted password is not a DPAPI-NG blob of Windows LAPS: $($_.Exception.GetBaseException().Message)."
    }
    $appended = [byte[]]$(if ($Bytes.Length -gt $der.Length) { $Bytes[$der.Length..($Bytes.Length - 1)] } else { @() })
    @{
        KeyIdentifier = ConvertFrom-PSGPODpapiNgKeyIdentifier -Bytes $keyIdentifier
        Sid = $sid
        EncryptedKey = [byte[]]$encryptedKey
        Nonce = [byte[]]$nonce
        # The ciphertext and its 16-byte GCM tag
        Encrypted = [byte[]]$(if ($encrypted.Length) { $encrypted } else { $appended })
    }
}

# The security descriptor of the readers of a SID protection descriptor, as GetKey wants it:
# self-relative, owner and group SYSTEM, the SID allowed 0x3, Everyone 0x2.
function New-PSGPOGkdiSecurityDescriptor {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [string]$Sid)

    $ace = {
        param($Mask, $Bytes)
        [byte[]](@(0, 0) + [BitConverter]::GetBytes([uint16](8 + $Bytes.Length)) + [BitConverter]::GetBytes([uint32]$Mask) + $Bytes)
    }
    $aces = [byte[]]((& $ace 3 ([GPOToolsSecurityDescriptor]::ConvertSidToBytes($Sid))) + (& $ace 2 ([GPOToolsSecurityDescriptor]::ConvertSidToBytes('S-1-1-0'))))
    $dacl = [byte[]](@(2, 0) + [BitConverter]::GetBytes([uint16](8 + $aces.Length)) + [BitConverter]::GetBytes([uint16]2) + @(0, 0) + $aces)
    $system = [GPOToolsSecurityDescriptor]::ConvertSidToBytes('S-1-5-18')
    $owner = 20 + $dacl.Length
    $group = $owner + $system.Length
    , [byte[]](@(1, 0) + [BitConverter]::GetBytes([uint16]0x8004) + [BitConverter]::GetBytes([uint32]$owner) + [BitConverter]::GetBytes([uint32]$group) +
        [BitConverter]::GetBytes([uint32]0) + [BitConverter]::GetBytes([uint32]20) + $dacl + $system + $system)
}

# A big integer from big-endian bytes, and back on a given length.
function ConvertFrom-PSGPOBigEndianInteger {
    [CmdletBinding()]
    [OutputType([System.Numerics.BigInteger])]
    param([Parameter(Mandatory)] [byte[]]$Bytes)

    $little = [byte[]]$Bytes.Clone()
    [Array]::Reverse($little)
    [System.Numerics.BigInteger]::new([byte[]]($little + [byte]0))
}
function ConvertTo-PSGPOUnsignedBigEndian {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [System.Numerics.BigInteger]$Value, [int]$Length)

    $bytes = $Value.ToByteArray($true, $true)
    if ($Length -and $bytes.Length -lt $Length) { $bytes = [byte[]]((, [byte]0 * ($Length - $bytes.Length)) + $bytes) }
    , [byte[]]$bytes
}

# The curve of an ECDH algorithm of the Group Key Distribution Service, its hash and key length.
function Get-PSGPOGkdiCurve {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [string]$Algorithm)

    switch ($Algorithm) {
        'ECDH_P256' { @{ Curve = [System.Security.Cryptography.ECCurve+NamedCurves]::nistP256; Hash = 'SHA256'; Length = 32 } }
        'ECDH_P384' { @{ Curve = [System.Security.Cryptography.ECCurve+NamedCurves]::nistP384; Hash = 'SHA384'; Length = 48 } }
        'ECDH_P521' { @{ Curve = [System.Security.Cryptography.ECCurve+NamedCurves]::nistP521; Hash = 'SHA512'; Length = 66 } }
        default { $null }
    }
}

# The key encryption key of a blob from its L2 seed key: the KDF of the key information, or, when it
# holds the public key of the writer, the secret agreed with the private key derived from the L2
# key (DH or ECDH), then the KDF of SP800-56A and of SP800-108.
function Get-PSGPODpapiNgKek {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [byte[]]$L2Key,
        [Parameter(Mandatory)] [hashtable]$KeyIdentifier,
        [Parameter(Mandatory)] [string]$Hash,
        # The secret agreement of the root key (DH, ECDH_P256...) and its private key length in bits
        [string]$SecretAgreementAlgorithm,
        [int]$PrivateKeyLength
    )

    if (-not $KeyIdentifier.IsPublicKey) {
        return , (Invoke-PSGPOGkdiKdf -Hash $Hash -Key $L2Key -Label $script:PSGPOGkdiLabel -Context $KeyIdentifier.KeyInfo -Length 32)
    }
    $algorithmName = [System.Text.Encoding]::Unicode.GetBytes("$SecretAgreementAlgorithm`0")
    $private = Invoke-PSGPOGkdiKdf -Hash $Hash -Key $L2Key -Label $script:PSGPOGkdiLabel -Context $algorithmName -Length ([int][Math]::Ceiling($PrivateKeyLength / 8))
    $info = $KeyIdentifier.KeyInfo
    $magic = [System.Text.Encoding]::ASCII.GetString($info, 0, 4)
    $keyLength = [BitConverter]::ToInt32($info, 4)
    if ($magic -eq 'DHPB') {
        $part = { param($Index) [byte[]]$info[(8 + $Index * $keyLength)..(8 + ($Index + 1) * $keyLength - 1)] }
        $p = ConvertFrom-PSGPOBigEndianInteger -Bytes (& $part 0)
        $y = ConvertFrom-PSGPOBigEndianInteger -Bytes (& $part 2)
        $x = ConvertFrom-PSGPOBigEndianInteger -Bytes $private
        $secret = ConvertTo-PSGPOUnsignedBigEndian -Value ([System.Numerics.BigInteger]::ModPow($y, $x, $p)) -Length $keyLength
        $concatHash = 'SHA256'
        $concatLength = 32
    } elseif ($magic -in 'ECK1', 'ECK3', 'ECK5') {
        $curve = Get-PSGPOGkdiCurve -Algorithm @{ ECK1 = 'ECDH_P256'; ECK3 = 'ECDH_P384'; ECK5 = 'ECDH_P521' }[$magic]
        $parameters = [System.Security.Cryptography.ECParameters]::new()
        $parameters.Curve = $curve.Curve
        $parameters.D = ConvertTo-PSGPOUnsignedBigEndian -Value (ConvertFrom-PSGPOBigEndianInteger -Bytes $private) -Length $curve.Length
        $own = [System.Security.Cryptography.ECDiffieHellman]::Create()
        $own.ImportParameters($parameters)
        $peerParameters = [System.Security.Cryptography.ECParameters]::new()
        $peerParameters.Curve = $curve.Curve
        $point = [System.Security.Cryptography.ECPoint]::new()
        $point.X = [byte[]]$info[8..(8 + $keyLength - 1)]
        $point.Y = [byte[]]$info[(8 + $keyLength)..(8 + 2 * $keyLength - 1)]
        $peerParameters.Q = $point
        $peer = [System.Security.Cryptography.ECDiffieHellman]::Create($peerParameters)
        try { $secret = $own.DeriveRawSecretAgreement($peer.PublicKey) } finally { $own.Dispose(); $peer.Dispose() }
        $concatHash = $curve.Hash
        $concatLength = switch ($curve.Hash) { 'SHA256' { 32 } 'SHA384' { 48 } default { 64 } }
    } else {
        throw "The public key of the encrypted password is of an unknown kind ($magic)."
    }
    $otherInfo = [byte[]]([System.Text.Encoding]::Unicode.GetBytes("SHA512`0") + $script:PSGPOGkdiPublicKeyLabel + $script:PSGPOGkdiLabel)
    $agreed = Invoke-PSGPOConcatKdf -Hash $concatHash -Secret $secret -OtherInfo $otherInfo -Length $concatLength
    , (Invoke-PSGPOGkdiKdf -Hash $Hash -Key $agreed -Label $script:PSGPOGkdiLabel -Context $script:PSGPOGkdiPublicKeyLabel -Length 32)
}

# AES key unwrap (RFC 3394) of a wrapped key with a 256-bit key encryption key.
function Invoke-PSGPOAesKeyUnwrap {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [byte[]]$Kek, [Parameter(Mandatory)] [byte[]]$Wrapped)

    $count = $Wrapped.Length / 8 - 1
    if ($Wrapped.Length % 8 -or $count -lt 2) { throw 'The wrapped content key has a wrong length.' }
    $a = [byte[]]$Wrapped[0..7]
    $r = @(for ($i = 1; $i -le $count; $i++) { , [byte[]]$Wrapped[($i * 8)..($i * 8 + 7)] })
    $aes = [System.Security.Cryptography.Aes]::Create()
    try {
        $aes.Key = $Kek
        for ($j = 5; $j -ge 0; $j--) {
            for ($i = $count; $i -ge 1; $i--) {
                $t = [BitConverter]::GetBytes([uint64]($count * $j + $i))
                [Array]::Reverse($t)
                for ($k = 0; $k -lt 8; $k++) { $a[$k] = $a[$k] -bxor $t[$k] }
                $block = $aes.DecryptEcb([byte[]]($a + $r[$i - 1]), [System.Security.Cryptography.PaddingMode]::None)
                $a = [byte[]]$block[0..7]
                $r[$i - 1] = [byte[]]$block[8..15]
            }
        }
    } finally {
        $aes.Dispose()
    }
    if (@($a | Where-Object { $_ -ne 0xA6 }).Count) { throw 'The content key is not unwrapped: the key encryption key is not the right one.' }
    , [byte[]]($r | ForEach-Object { $_ })
}

# The content of a blob, decrypted with the GroupKeyEnvelope the domain controller gave for its
# key identifier.
function Unprotect-PSGPODpapiNgBlob {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [hashtable]$Blob,
        [Parameter(Mandatory)] [hashtable]$Envelope
    )

    $identifier = $Blob.KeyIdentifier
    $l2Key = Get-PSGPOGkdiL2Key -Envelope $Envelope -L1 $identifier.L1 -L2 $identifier.L2
    $kek = Get-PSGPODpapiNgKek -L2Key $l2Key -KeyIdentifier $identifier -Hash $Envelope.Hash -SecretAgreementAlgorithm $Envelope.SecretAgreementAlgorithm -PrivateKeyLength $Envelope.PrivateKeyLength
    $key = Invoke-PSGPOAesKeyUnwrap -Kek $kek -Wrapped $Blob.EncryptedKey
    $encrypted = $Blob.Encrypted
    if ($encrypted.Length -lt 16) { throw 'The encrypted password is cut short.' }
    $tag = [byte[]]$encrypted[($encrypted.Length - 16)..($encrypted.Length - 1)]
    $cipher = [byte[]]$(if ($encrypted.Length -gt 16) { $encrypted[0..($encrypted.Length - 17)] } else { @() })
    $plain = [byte[]]::new($cipher.Length)
    $gcm = [System.Security.Cryptography.AesGcm]::new($key, 16)
    try { $gcm.Decrypt($Blob.Nonce, $cipher, $tag, $plain) } catch { throw 'The encrypted password is not decrypted: its content does not match its key.' } finally { $gcm.Dispose() }
    , $plain
}

# The encrypted Windows LAPS password (msLAPS-EncryptedPassword and its history): the time it was
# set (the 16-byte header: the upper then the lower 32 bits of a FILETIME, the length of the blob,
# flags; as Get-LapsADPassword of Windows reads it) and its DPAPI-NG blob.
function ConvertFrom-PSGPOLapsEncryptedBlob {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [byte[]]$Bytes)

    if ($Bytes.Length -lt 16) { throw 'The encrypted LAPS password is cut short.' }
    $time = ([long][BitConverter]::ToUInt32($Bytes, 0) -shl 32) -bor [long][BitConverter]::ToUInt32($Bytes, 4)
    $length = [BitConverter]::ToInt32($Bytes, 8)
    if ($length -le 0 -or 16 + $length -gt $Bytes.Length) { throw 'The encrypted LAPS password has a wrong length.' }
    @{ Updated = $(if ($time -gt 0) { [datetime]::FromFileTimeUtc($time) }); Blob = [byte[]]$Bytes[16..(16 + $length - 1)] }
}

# The decrypted content of a Windows LAPS password (UTF-16LE JSON, a null at its end): its account,
# time and password.
function ConvertFrom-PSGPOLapsDecryptedContent {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [byte[]]$Bytes)

    ConvertFrom-PSGPOLapsPasswordJson -Text ([System.Text.Encoding]::Unicode.GetString($Bytes).TrimEnd([char]0))
}

# A DER value: its tag, its length (short or long form), its content.
function New-PSGPODerValue {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [byte]$Tag, [Parameter(Mandatory)] [AllowEmptyCollection()] [byte[]]$Content)

    $length = $Content.Length
    $header = if ($length -lt 0x80) { [byte[]]@($Tag, $length) } else {
        $bytes = [System.Collections.Generic.List[byte]]::new()
        for ($rest = $length; $rest -gt 0; $rest = $rest -shr 8) { $bytes.Insert(0, [byte]($rest -band 0xFF)) }
        [byte[]](@($Tag, (0x80 -bor $bytes.Count)) + $bytes.ToArray())
    }
    , [byte[]]($header + $Content)
}

# A DER object identifier.
function New-PSGPODerOid {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [string]$Oid)

    $arcs = @($Oid.Split('.') | ForEach-Object { [long]$_ })
    $content = [System.Collections.Generic.List[byte]]::new()
    $content.Add([byte](40 * $arcs[0] + $arcs[1]))
    foreach ($arc in $arcs[2..($arcs.Count - 1)]) {
        $group = [System.Collections.Generic.List[byte]]::new()
        $group.Add([byte]($arc -band 0x7F))
        for ($rest = $arc -shr 7; $rest -gt 0; $rest = $rest -shr 7) { $group.Insert(0, [byte](0x80 -bor ($rest -band 0x7F))) }
        $content.AddRange($group)
    }
    New-PSGPODerValue -Tag 0x06 -Content $content.ToArray()
}

# AES key wrap (RFC 3394) of a key with a 256-bit key encryption key.
function Invoke-PSGPOAesKeyWrap {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [byte[]]$Kek, [Parameter(Mandatory)] [byte[]]$Key)

    $count = $Key.Length / 8
    $a = [byte[]](, 0xA6 * 8)
    $r = @(for ($i = 0; $i -lt $count; $i++) { , [byte[]]$Key[($i * 8)..($i * 8 + 7)] })
    $aes = [System.Security.Cryptography.Aes]::Create()
    try {
        $aes.Key = $Kek
        for ($j = 0; $j -le 5; $j++) {
            for ($i = 1; $i -le $count; $i++) {
                $block = $aes.EncryptEcb([byte[]]($a + $r[$i - 1]), [System.Security.Cryptography.PaddingMode]::None)
                $t = [BitConverter]::GetBytes([uint64]($count * $j + $i))
                [Array]::Reverse($t)
                $a = [byte[]]$block[0..7]
                for ($k = 0; $k -lt 8; $k++) { $a[$k] = $a[$k] -bxor $t[$k] }
                $r[$i - 1] = [byte[]]$block[8..15]
            }
        }
    } finally {
        $aes.Dispose()
    }
    , [byte[]]($a + ($r | ForEach-Object { $_ }))
}

# A DPAPI-NG blob of $Content protected for a SID, as Windows writes it, from the L2 seed key of a
# root key (Get-PSGPOGkdiSeedKey): with the public key of a secret agreement (DH, ECDH_P256,
# ECDH_P384, ECDH_P521) as Windows LAPS does, else with a random key information. For the tests
# and the samples: HGPM never writes a LAPS password.
function Protect-PSGPODpapiNgSecret {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [byte[]]$Content,
        [Parameter(Mandatory)] [string]$Sid,
        [Parameter(Mandatory)] [byte[]]$L2Key,
        [Parameter(Mandatory)] [guid]$RootKeyId,
        [Parameter(Mandatory)] [int]$L0,
        [Parameter(Mandatory)] [int]$L1,
        [Parameter(Mandatory)] [int]$L2,
        [string]$Hash = 'SHA512',
        # DH, ECDH_P256, ECDH_P384, ECDH_P521; none: the key information is random
        [string]$SecretAgreementAlgorithm,
        # DH: the FFC DH parameters of the root key (DHPM)
        [byte[]]$SecretAgreementParameters,
        [int]$PrivateKeyLength = 512,
        [string]$DomainName = 'corp.contoso.com'
    )

    $random = { param($Length) $bytes = [byte[]]::new($Length); [System.Security.Cryptography.RandomNumberGenerator]::Fill($bytes); , $bytes }
    $identifier = @{ IsPublicKey = [bool]$SecretAgreementAlgorithm }
    if (-not $SecretAgreementAlgorithm) {
        $identifier.KeyInfo = & $random 32
        $kek = Get-PSGPODpapiNgKek -L2Key $L2Key -KeyIdentifier $identifier -Hash $Hash
    } elseif ($SecretAgreementAlgorithm -eq 'DH') {
        # The public key of the L2 key; the key of the writer, which it gives in the blob; the
        # secret both agree on.
        $algorithmName = [System.Text.Encoding]::Unicode.GetBytes("DH`0")
        $private = Invoke-PSGPOGkdiKdf -Hash $Hash -Key $L2Key -Label $script:PSGPOGkdiLabel -Context $algorithmName -Length ([int][Math]::Ceiling($PrivateKeyLength / 8))
        $keyLength = [BitConverter]::ToInt32($SecretAgreementParameters, 8)
        $pBytes = [byte[]]$SecretAgreementParameters[12..(12 + $keyLength - 1)]
        $gBytes = [byte[]]$SecretAgreementParameters[(12 + $keyLength)..(12 + 2 * $keyLength - 1)]
        $p = ConvertFrom-PSGPOBigEndianInteger -Bytes $pBytes
        $g = ConvertFrom-PSGPOBigEndianInteger -Bytes $gBytes
        $public = [System.Numerics.BigInteger]::ModPow($g, (ConvertFrom-PSGPOBigEndianInteger -Bytes $private), $p)
        $own = ConvertFrom-PSGPOBigEndianInteger -Bytes (& $random ([int][Math]::Ceiling($PrivateKeyLength / 8)))
        $ownPublic = ConvertTo-PSGPOUnsignedBigEndian -Value ([System.Numerics.BigInteger]::ModPow($g, $own, $p)) -Length $keyLength
        $identifier.KeyInfo = [byte[]]([System.Text.Encoding]::ASCII.GetBytes('DHPB') + [BitConverter]::GetBytes([int]$keyLength) + $pBytes + $gBytes + $ownPublic)
        $secret = ConvertTo-PSGPOUnsignedBigEndian -Value ([System.Numerics.BigInteger]::ModPow($public, $own, $p)) -Length $keyLength
        $otherInfo = [byte[]]([System.Text.Encoding]::Unicode.GetBytes("SHA512`0") + $script:PSGPOGkdiPublicKeyLabel + $script:PSGPOGkdiLabel)
        $agreed = Invoke-PSGPOConcatKdf -Hash 'SHA256' -Secret $secret -OtherInfo $otherInfo -Length 32
        $kek = Invoke-PSGPOGkdiKdf -Hash $Hash -Key $agreed -Label $script:PSGPOGkdiLabel -Context $script:PSGPOGkdiPublicKeyLabel -Length 32
    } else {
        $curve = Get-PSGPOGkdiCurve -Algorithm $SecretAgreementAlgorithm
        if (-not $curve) { throw "Unknown secret agreement algorithm: $SecretAgreementAlgorithm." }
        # The public key of the L2 key; the key of the writer, which it gives in the blob; the
        # secret both agree on.
        $algorithmName = [System.Text.Encoding]::Unicode.GetBytes("$SecretAgreementAlgorithm`0")
        $private = Invoke-PSGPOGkdiKdf -Hash $Hash -Key $L2Key -Label $script:PSGPOGkdiLabel -Context $algorithmName -Length ([int][Math]::Ceiling($PrivateKeyLength / 8))
        $parameters = [System.Security.Cryptography.ECParameters]::new()
        $parameters.Curve = $curve.Curve
        $parameters.D = ConvertTo-PSGPOUnsignedBigEndian -Value (ConvertFrom-PSGPOBigEndianInteger -Bytes $private) -Length $curve.Length
        # Not $l2: the parameter $L2 would take it.
        $l2Ecdh = [System.Security.Cryptography.ECDiffieHellman]::Create()
        $own = [System.Security.Cryptography.ECDiffieHellman]::Create($curve.Curve)
        try {
            $l2Ecdh.ImportParameters($parameters)
            $point = $own.ExportParameters($false).Q
            $secret = $own.DeriveRawSecretAgreement($l2Ecdh.PublicKey)
        } finally {
            $own.Dispose()
            $l2Ecdh.Dispose()
        }
        $magic = @{ ECDH_P256 = 'ECK1'; ECDH_P384 = 'ECK3'; ECDH_P521 = 'ECK5' }[$SecretAgreementAlgorithm]
        $identifier.KeyInfo = [byte[]]([System.Text.Encoding]::ASCII.GetBytes($magic) + [BitConverter]::GetBytes([int]$curve.Length) + $point.X + $point.Y)
        $otherInfo = [byte[]]([System.Text.Encoding]::Unicode.GetBytes("SHA512`0") + $script:PSGPOGkdiPublicKeyLabel + $script:PSGPOGkdiLabel)
        $concatLength = @{ SHA256 = 32; SHA384 = 48; SHA512 = 64 }[$curve.Hash]
        $agreed = Invoke-PSGPOConcatKdf -Hash $curve.Hash -Secret $secret -OtherInfo $otherInfo -Length $concatLength
        $kek = Invoke-PSGPOGkdiKdf -Hash $Hash -Key $agreed -Label $script:PSGPOGkdiLabel -Context $script:PSGPOGkdiPublicKeyLabel -Length 32
    }
    $contentKey = & $random 32
    $nonce = & $random 12
    $cipher = [byte[]]::new($Content.Length)
    $tag = [byte[]]::new(16)
    $gcm = [System.Security.Cryptography.AesGcm]::new($contentKey, 16)
    try { $gcm.Encrypt($nonce, $Content, $cipher, $tag) } finally { $gcm.Dispose() }
    $domain = [System.Text.Encoding]::Unicode.GetBytes("$DomainName`0")
    $keyIdentifier = [byte[]]([BitConverter]::GetBytes([int]1) + [System.Text.Encoding]::ASCII.GetBytes('KDSK') + [BitConverter]::GetBytes([int]$(if ($identifier.IsPublicKey) { 3 } else { 2 })) +
        [BitConverter]::GetBytes($L0) + [BitConverter]::GetBytes($L1) + [BitConverter]::GetBytes($L2) + $RootKeyId.ToByteArray() +
        [BitConverter]::GetBytes([int]$identifier.KeyInfo.Length) + [BitConverter]::GetBytes([int]$domain.Length) + [BitConverter]::GetBytes([int]$domain.Length) +
        $identifier.KeyInfo + $domain + $domain)
    $der = { param($Tag, $Content) New-PSGPODerValue -Tag $Tag -Content ([byte[]]$Content) }
    $utf8 = { param($Text) New-PSGPODerValue -Tag 0x0C -Content ([System.Text.Encoding]::UTF8.GetBytes($Text)) }
    $descriptor = & $der 0x30 ((New-PSGPODerOid $script:PSGPODpapiNgOid.SidDescriptor) + (& $der 0x30 (& $der 0x30 (& $der 0x30 ((& $utf8 'SID') + (& $utf8 $Sid))))))
    $kekid = & $der 0x30 ((& $der 0x04 $keyIdentifier) + (& $der 0x30 ((New-PSGPODerOid $script:PSGPODpapiNgOid.KeyAttribute) + $descriptor)))
    $recipient = & $der 0xA2 ((& $der 0x02 @(4)) + $kekid + (& $der 0x30 (New-PSGPODerOid $script:PSGPODpapiNgOid.Aes256Wrap)) + (& $der 0x04 (Invoke-PSGPOAesKeyWrap -Kek $kek -Key $contentKey)))
    $contentInfo = & $der 0x30 ((New-PSGPODerOid $script:PSGPODpapiNgOid.Data) + (& $der 0x30 ((New-PSGPODerOid $script:PSGPODpapiNgOid.Aes256Gcm) + (& $der 0x30 ((& $der 0x04 $nonce) + (& $der 0x02 @(16)))))))
    $enveloped = & $der 0x30 ((& $der 0x02 @(2)) + (& $der 0x31 $recipient) + $contentInfo)
    , [byte[]]((& $der 0x30 ((New-PSGPODerOid $script:PSGPODpapiNgOid.EnvelopedData) + (& $der 0xA0 $enveloped))) + $cipher + $tag)
}

# An encrypted Windows LAPS password, as a LAPS client writes it in msLAPS-EncryptedPassword: the
# 16-byte header (the time it was set, the length of the blob, no flag) and the DPAPI-NG blob of
# its JSON in UTF-16LE with a null at its end. For the tests and the samples.
function New-PSGPOLapsEncryptedBlob {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [string]$Account,
        # The password, as the JSON holds it
        [Parameter(Mandatory)] [string]$Text,
        [Parameter(Mandatory)] [datetime]$Updated,
        # The parameters of Protect-PSGPODpapiNgSecret but the content
        [Parameter(Mandatory)] [hashtable]$Protection
    )

    $json = ConvertTo-Json -Compress -InputObject ([ordered]@{ n = $Account; t = $Updated.ToUniversalTime().ToFileTimeUtc().ToString('x'); p = $Text })
    $blob = Protect-PSGPODpapiNgSecret -Content ([System.Text.Encoding]::Unicode.GetBytes("$json`0")) @Protection
    $time = $Updated.ToUniversalTime().ToFileTimeUtc()
    # The FILETIME as two 32-bit little-endian halves, the upper one first.
    , [byte[]]([BitConverter]::GetBytes([uint32]($time -shr 32)) + [BitConverter]::GetBytes([uint32]($time -band 0xFFFFFFFFL)) + [BitConverter]::GetBytes([int]$blob.Length) + [BitConverter]::GetBytes([int]0) + $blob)
}
