<#
    Where a DNS zone is stored, changed: the windows Change Zone Replication Scope (Scope: the
    partition of a zone of Active Directory) and Change Zone Type (Type: taken out of Active
    Directory to a file of the DNS server, or put in it) of the DNS Manager. OK runs the change in
    the background (PSGPOWindowOperation.ps1), the window says it runs and does not close until it is
    done: a move stopped halfway would leave two copies of the zone. The window stays open with the
    reason when it is refused.
#>

function Get-PSGPODnsZoneStorageWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Change Zone Replication Scope' Width='620' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DnsZoneStorageWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='10'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,4'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.globe}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#0078D4'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='storageTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='storageCurrentTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>

        <!-- In Active Directory: where the zone is replicated -->
        <StackPanel Name='storagePartitionPanel' Spacing='4'>
            <TextBlock Name='storagePartitionLabel' Text='Choose how you want the zone data replicated:' TextWrapping='Wrap'/>
            <RadioButton Name='storageForestRadio' GroupName='storagePartition'><TextBlock Text='To all DNS servers running on domain controllers in this forest' TextWrapping='Wrap'/></RadioButton>
            <RadioButton Name='storageDomainRadio' GroupName='storagePartition'><TextBlock Text='To all DNS servers running on domain controllers in this domain' TextWrapping='Wrap'/></RadioButton>
            <RadioButton Name='storageLegacyRadio' GroupName='storagePartition'><TextBlock Text='To all domain controllers in this domain (for Windows 2000 compatibility)' TextWrapping='Wrap'/></RadioButton>
        </StackPanel>

        <!-- Out of Active Directory: the file of the DNS server -->
        <StackPanel Name='storageFilePanel' Spacing='4'>
            <TextBlock Text='Take the zone out of Active Directory, to this file of the DNS server:' TextWrapping='Wrap'/>
            <TextBox Name='storageFileTextBox'/>
        </StackPanel>

        <TextBlock Name='storageNoteTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <CheckBox Name='storageCriticalCheckBox'><TextBlock Text='The domain needs this zone to work: I have a backup, change it all the same' TextWrapping='Wrap'/></CheckBox>
        <StackPanel Name='storageProgressPanel' Spacing='4' IsVisible='False'>
            <ProgressBar IsIndeterminate='True' Height='6'/>
            <TextBlock Text='The change runs: a large zone takes a minute or more. This window closes when it is done.' FontSize='12' TextWrapping='Wrap'/>
        </StackPanel>
        <TextBlock Name='storageErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C' IsVisible='False'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='storageOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='storageCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window, not shown: the console shows it owned by its window. $OnSaved runs with the zone as it
# is after and what the user must know (an array of texts).
function New-PSGPODnsZoneStorageWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsDnsZone]$Zone,
        [Parameter(Mandatory)] [ValidateSet('Scope', 'Type')] [string]$Kind,
        [scriptblock]$OnSaved
    )

    $xaml = Get-PSGPODnsZoneStorageWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml

    $toFile = $Kind -eq 'Type' -and $Zone.IsDsIntegrated
    $byDnsServer = Test-PSGPOWindowsDnsServer -Directory $Directory
    $isCritical = Test-PSGPODnsCriticalZone -Directory $Directory -Zone $Zone
    # The change of a domain takes time, in a runspace of its own; one in memory does not.
    $worker = if ($Directory -is [GPOToolsLdapDirectory]) { New-PSGPOWindowWorker }
    $state = @{ Window = $window; Ui = $ui; Directory = $Directory; Zone = $Zone; Kind = $Kind; ToFile = $toFile; OnSaved = $OnSaved; Worker = $worker; Running = $false }
    $window.Tag = $state

    $window.Title = Get-PSGPOText $(if ($Kind -eq 'Scope') { 'Change Zone Replication Scope' } else { 'Change Zone Type' })
    $ui.storageTitleTextBlock.Text = $Zone.Name
    $ui.storageCurrentTextBlock.Text = "$(Get-PSGPODnsZoneTypeText -Zone $Zone) - $(Get-PSGPODnsPlaceText -Zone $Zone)"
    $ui.storagePartitionPanel.IsVisible = -not $toFile
    $ui.storageFilePanel.IsVisible = $toFile
    if ($Kind -eq 'Type') { $ui.storagePartitionLabel.Text = Get-PSGPOText 'Store the zone in Active Directory, replicated:' }
    if ($toFile) { $ui.storageFileTextBox.Text = "$($Zone.Name).dns" }
    else {
        $partition = if ($Zone.Partition -in $script:PSGPODnsPartitionChoice.Keys) { $Zone.Partition } else { 'Domain' }
        $ui["storage$($partition)Radio"].IsChecked = $true
    }
    # A directory in memory has no server: the one its zones name.
    $serverName = if ($Directory.Server) { $Directory.Server } else { Get-PSGPODnsPrimaryServer -Directory $Directory }
    $ui.storageNoteTextBlock.Text = if ($toFile) { Get-PSGPOText 'Only {0} keeps the zone then: the other domain controllers no longer answer it. Its secure dynamic updates and the permissions of its records are lost.' $serverName }
    elseif ($Kind -eq 'Type') { Get-PSGPOText 'The DNS server {0} puts the zone in Active Directory with its records: every DNS server it is replicated to has it then.' $serverName }
    elseif ($byDnsServer) { Get-PSGPOText 'The DNS server {0} moves the zone with its records. The others follow once they have replicated, and lose the settings of its zone transfers: note them first if a secondary server uses them.' $serverName }
    else { Get-PSGPOText 'HGPM copies the zone with its records and their permissions to its new partition, checks that the other domain controllers have the copy, then deletes the old one. When a domain controller does not get the copy, nothing is changed.' }
    $ui.storageCriticalCheckBox.IsVisible = $isCritical -and ($toFile -or $Kind -eq 'Scope')
    if ($Directory.IsReadOnly) {
        $ui.storageOkButton.IsEnabled = $false
        Show-PSGPODnsZoneStorageError -State $state -Text (Get-PSGPOText 'The directory is read only: nothing is changed.')
    }

    $ui.storageOkButton.Add_Click({ param($control) Invoke-PSGPODnsZoneStorageOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.storageCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Closing({ param($closing, $e) if ($closing.Tag.Running) { $e.Cancel = $true } })
    $window.add_Closed({ param($closed) Remove-PSGPOWindowWorker -Worker $closed.Tag.Worker })
    $window
}

# Why the change is refused, in the window; '' for nothing.
function Show-PSGPODnsZoneStorageError {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [AllowEmptyString()] [string]$Text)

    $State.Ui.storageErrorTextBlock.Text = $Text
    $State.Ui.storageErrorTextBlock.IsVisible = [bool]$Text
}

# The controls of the window while the change runs, and after.
function Set-PSGPODnsZoneStorageRunning {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The controls of a window.')]
    param([Parameter(Mandatory)] [hashtable]$State, [Parameter(Mandatory)] [bool]$Running)

    $ui = $State.Ui
    $State.Running = $Running
    $ui.storageProgressPanel.IsVisible = $Running
    foreach ($control in $ui.storageOkButton, $ui.storageCancelButton, $ui.storagePartitionPanel, $ui.storageFilePanel, $ui.storageCriticalCheckBox) { $control.IsEnabled = -not $Running }
}

# OK: the choice checked, then the change in the background.
function Invoke-PSGPODnsZoneStorageOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    if ($State.Running) { return }
    $ui = $State.Ui
    Show-PSGPODnsZoneStorageError -State $State -Text ''
    $partition = ''
    $file = ''
    if ($State.ToFile) { $file = "$($ui.storageFileTextBox.Text)".Trim() }
    else { $partition = @('Forest', 'Domain', 'Legacy' | Where-Object { $ui["storage$($_)Radio"].IsChecked })[0] }
    $why = if ($State.ToFile -and -not $file) { Get-PSGPOText 'Type the name of the file.' }
    else { Test-PSGPODnsZoneStorage -Directory $State.Directory -Zone $State.Zone -Partition $partition -ZoneFile $file -Convert:($State.Kind -eq 'Type') }
    $critical = [bool]$ui.storageCriticalCheckBox.IsVisible
    if (-not $why -and $critical -and -not $ui.storageCriticalCheckBox.IsChecked) { $why = Get-PSGPOText 'The zone {0} is what the domain needs to work: check the box to change it all the same.' $State.Zone.Name }
    if ($why) { Show-PSGPODnsZoneStorageError -State $State -Text $why; return }
    # The add-ons of the window may refuse the change (BeforeChange): asked here, before those of the worker.
    try { $State.Directory.AssertWritable() }
    catch { Show-PSGPODnsZoneStorageError -State $State -Text (Get-PSGPOText 'Not changed: {0}' $_.Exception.GetBaseException().Message); return }

    Set-PSGPODnsZoneStorageRunning -State $State -Running $true
    $change = {
        param($Directory, $Zone, $Kind, $Partition, $ZoneFile, $Critical)
        try {
            $after = if ($Kind -eq 'Scope') { $Directory.MoveDnsZone($Zone, $Partition, $Critical, $false) } else { $Directory.ConvertDnsZone($Zone, $Partition, $ZoneFile, $Critical) }
            @{ Zone = $after; Notes = [string[]]@($Directory.DnsNotes) }
        } catch {
            # Something was changed all the same (what was done could not be undone): said as it is.
            if ($null -eq $Directory.DnsZoneAudit) { throw }
            @{ Problem = $_.Exception.GetBaseException().Message }
        }
    }
    $done = {
        param($Result, $State)
        $answer = @($Result)[-1]
        Set-PSGPODnsZoneStorageRunning -State $State -Running $false
        if ($State.Directory -is [GPOToolsLdapDirectory]) { $State.Directory.DnsZones = $null }
        if ($answer.Problem) { Show-PSGPODnsZoneStorageError -State $State -Text $answer.Problem; return }
        $State.Window.Close()
        if ($State.OnSaved) { & $State.OnSaved $answer.Zone $answer.Notes }
    }
    $failed = {
        param($Failure, $State)
        Set-PSGPODnsZoneStorageRunning -State $State -Running $false
        Write-PSGPOLogEntry -Level Error -Source 'DNS' -Message "The storage of the zone $($State.Zone.Name) is not changed." -ErrorRecord $Failure
        Show-PSGPODnsZoneStorageError -State $State -Text (Get-PSGPOText 'Not changed: {0}' $Failure.Exception.GetBaseException().Message)
    }
    Start-PSGPOWindowOperation -Worker $State.Worker -ScriptBlock $change -ArgumentList $State.Directory, $State.Zone, $State.Kind, $partition, $file, $critical -Done $done -Failed $failed -Context $State -OwnDirectory -Language $script:PSGPOLanguage
}
