<#
    The protection from accidental deletion of Active Directory Users and Computers: an explicit
    ACE that denies Everyone "Delete" and "Delete subtree" on the object, and "Delete all child
    objects" on its container. The descriptors are read and written by PSGPOWorkflow.ps1.
#>

# Everyone, and the rights an accidental deletion needs: Delete and Delete subtree on the object,
# Delete all child objects on its container.
$script:PSGPOEveryoneSid = 'S-1-1-0'
$script:PSGPODeleteMask = [uint32]0x00010040
$script:PSGPODeleteChildMask = [uint32]0x00000002

# The object is protected from accidental deletion: an explicit ACE denies Everyone to delete it.
function Test-PSGPODeletionProtection {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [GPOToolsSecurityDescriptor]$Descriptor)

    foreach ($ace in @($Descriptor.Dacl)) {
        if ($ace.IsKnown() -and $ace.Type -eq [GPOToolsAce]::AccessDenied -and -not ($ace.Flags -band [GPOToolsAce]::Inherited) -and
            $ace.Sid -eq $script:PSGPOEveryoneSid -and ($ace.Mask -band $script:PSGPODeleteMask) -eq $script:PSGPODeleteMask) { return $true }
    }
    $false
}

# Protects an object of the directory from accidental deletion, or no longer, as Active Directory
# Users and Computers does: Everyone is denied "Delete" and "Delete subtree" on the object, and
# "Delete all child objects" on its container (without it, who may delete the children of the
# container would still delete it).
function Set-PSGPODomainDeletionProtection {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] $Connection,
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [Parameter(Mandatory)] [bool]$Protected,
        [string]$Name = $DistinguishedName
    )

    $descriptor = Get-PSGPODomainSecurityDescriptor -Connection $Connection -DistinguishedName $DistinguishedName
    if ((Test-PSGPODeletionProtection -Descriptor $descriptor) -eq $Protected) { return }
    $explicit = Get-PSGPOExplicitDescriptor -Descriptor $descriptor
    for ($i = $explicit.Dacl.Count - 1; $i -ge 0; $i--) {
        $ace = $explicit.Dacl[$i]
        if ($ace.IsKnown() -and $ace.Type -eq [GPOToolsAce]::AccessDenied -and $ace.Sid -eq $script:PSGPOEveryoneSid -and ($ace.Mask -band $script:PSGPODeleteMask)) {
            $ace.Mask = $ace.Mask -band -bnot $script:PSGPODeleteMask
            if (-not $ace.Mask) { $explicit.Dacl.RemoveAt($i) }
        }
    }
    if ($Protected) { $explicit.AddAce([GPOToolsAce]::new([GPOToolsAce]::AccessDenied, 0, $script:PSGPODeleteMask, $script:PSGPOEveryoneSid, [guid]::Empty)) }
    Set-PSGPODomainDacl -Connection $Connection -DistinguishedName $DistinguishedName -Descriptor $explicit -Name $Name
    if (-not $Protected) { return }

    $container = [GPOToolsDirectory]::GetParentDistinguishedName($DistinguishedName)
    try {
        $parent = Get-PSGPODomainSecurityDescriptor -Connection $Connection -DistinguishedName $container
        $denied = @($parent.Dacl | Where-Object { $_.IsKnown() -and $_.Type -eq [GPOToolsAce]::AccessDenied -and -not ($_.Flags -band [GPOToolsAce]::Inherited) -and
                $_.Sid -eq $script:PSGPOEveryoneSid -and ($_.Mask -band $script:PSGPODeleteChildMask) }).Count
        if (-not $denied) {
            $parentExplicit = Get-PSGPOExplicitDescriptor -Descriptor $parent
            $parentExplicit.AddAce([GPOToolsAce]::new([GPOToolsAce]::AccessDenied, 0, $script:PSGPODeleteChildMask, $script:PSGPOEveryoneSid, [guid]::Empty))
            Set-PSGPODomainDacl -Connection $Connection -DistinguishedName $container -Descriptor $parentExplicit -Name $container
        }
    } catch {
        Write-Warning "$Name is protected, but its container is not ($($_.Exception.GetBaseException().Message)): who may delete the objects of $container may still delete it."
    }
}
