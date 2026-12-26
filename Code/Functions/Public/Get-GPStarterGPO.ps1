Function Get-GPStarterGPO {
    <#
    .SYNOPSIS
        Gets a Starter GPO of the domain by its name or its GUID, or every Starter GPO.
    .DESCRIPTION
        Same name, parameters and output as Get-GPStarterGPO of the GroupPolicy module of Microsoft:
        DisplayName, Id, Owner, CreationTime, ModificationTime, UserVersion, ComputerVersion,
        StarterGpoVersion, StarterGpoType, Author, Description. Give one to New-GPO through the pipeline
        to start a GPO from it.

        A Starter GPO is a folder of SYSVOL with no object in the directory: its owner and its dates are
        those of this folder. A domain without Starter GPOs returns nothing with -All.

        What differs: the object has no method.
    .PARAMETER Guid
        GUID of the Starter GPO, with or without braces.
    .PARAMETER Name
        Exact name of the Starter GPO, whatever its case.
    .PARAMETER All
        Every Starter GPO of the domain.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Get-GPStarterGPO -All
    .EXAMPLE
        Get-GPStarterGPO -Name 'Base' | New-GPO -Name 'Servers - Base'
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-gpstartergpo/
    .LINK
        Get-PSGPOStarterGpo
    #>
    [CmdletBinding(DefaultParameterSetName = 'ByGUID')]
    [OutputType('PSGPOStarterGpo')]
    param(
        [Parameter(ParameterSetName = 'ByGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'ByName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ParameterSetName = 'GetAll')]
        [switch]$All,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        try {
            if ($All) {
                foreach ($starter in @(Get-PSGPOStarterGpoData -Directory $directory)) { ConvertTo-PSGPOStarterGpo -Directory $directory -StarterGpo $starter }
                return
            }
            # A name after a Starter GPO in the same pipeline: $PSBoundParameters still has its GUID.
            $found = Find-PSGPOStarterGpo -Directory $directory -Guid $(if (-not $Name) { $PSBoundParameters['Guid'] }) -Name $Name
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'StarterGpoNotRead'))
            return
        }
        if ($found.Error) { $PSCmdlet.WriteError($found.Error) } else { ConvertTo-PSGPOStarterGpo -Directory $directory -StarterGpo $found.StarterGpo }
    }
}
