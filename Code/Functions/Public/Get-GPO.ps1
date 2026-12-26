Function Get-GPO {
    <#
    .SYNOPSIS
        Gets a GPO of the domain by its name or its GUID, or every GPO.
    .DESCRIPTION
        Same name, parameters and output as Get-GPO of the GroupPolicy module of Microsoft, so that a
        script written for it runs on HGPM, on Linux and against a Samba domain too.

        A name is the exact display name of one GPO, without its case: no wildcard, and never the
        start of a longer name. A GPO that does not exist is an error that does not stop the script:
        nothing is returned with -ErrorAction SilentlyContinue.

        The GPO returned has the properties of Microsoft's: Id, DisplayName, DomainName, Owner,
        GpoStatus, Description, CreationTime, ModificationTime, User and Computer (DSVersion,
        SysvolVersion, Enabled), WmiFilter, Path; DisplayName, GpoStatus, Description, User.Enabled,
        Computer.Enabled and WmiFilter can be set, which changes the GPO in the domain. Its methods:
        GenerateReport, GenerateReportToFile, Backup, Delete, Rename, GetSecurityInfo,
        IsAclConsistent and MakeAclConsistent.

        What differs: its .NET type is PSGPOGpo, so a parameter typed [Microsoft.GroupPolicy.Gpo]
        refuses it; a SysvolVersion of 65535 is a folder that cannot be read; the methods Import,
        CopyTo and SetSecurityInfo do not exist (Import-GPO, Copy-GPO, Set-GPPermission). Its property
        Source, hidden, is the GPO of the directory of HGPM (Get-PSGPODirectory).
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER All
        Every GPO of the domain.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Get-GPO -Name 'Workstations - Firewall'
    .EXAMPLE
        Get-GPO -All | Where-Object GpoStatus -NE AllSettingsEnabled

        The GPOs with a part of their settings disabled.
    .EXAMPLE
        (Get-GPO -Name 'Kiosks').GpoStatus = 'UserSettingsDisabled'

        Disables the user settings of a GPO.
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-gpo/
    .LINK
        Get-PSGPODirectory
    #>
    [CmdletBinding(DefaultParameterSetName = 'ByGUID')]
    [OutputType('PSGPOGpo')]
    param(
        [Parameter(ParameterSetName = 'ByGUID', Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'ByName', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Position = 1, ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Parameter(Position = 2)]
        [Alias('DC')]
        [string]$Server,

        [Parameter(ParameterSetName = 'GetAll')]
        [switch]$All
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        if ($All) { return ConvertTo-PSGPOGpo -Directory $directory -Gpo @($directory.Gpos) }
        $gpo = Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name
        if ($gpo) { ConvertTo-PSGPOGpo -Directory $directory -Gpo $gpo }
    }
}
