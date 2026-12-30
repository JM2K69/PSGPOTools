<#
    The window of a forced replication (Replicate Now of the console of the sites): one line by
    naming context a domain controller takes from another one, and what came of it. The domain
    controllers are asked one after the other in the background (PSGPOWindowOperation.ps1), the
    lines are filled as they answer; Stop leaves those not asked yet, the one asked finishes on its
    own. The window stays open with the results until it is closed.
#>

function Get-PSGPOReplicationWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Replicate Now' Width='1040' Height='520' MinWidth='640' MinHeight='320'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='ReplicationWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,Auto,*,Auto' Margin='20'>
        <Grid Grid.Row='0' ColumnDefinitions='Auto,*' Margin='0,0,0,12'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.arrow-sync}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#0078D4'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='replicationTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='replicationStatusTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <ProgressBar Grid.Row='1' Name='replicationProgressBar' Height='6' Margin='0,0,0,12'/>
        <DataGrid Grid.Row='2' Name='replicationGrid' IsReadOnly='True' CanUserSortColumns='True' CanUserResizeColumns='True'
                  GridLinesVisibility='Horizontal' HeadersVisibility='Column' SelectionMode='Extended' RowHeight='28' FontSize='12'>
            <DataGrid.Columns>
                <DataGridTextColumn Header='To' Binding='{Binding Destination}' Width='0.7*'/>
                <DataGridTextColumn Header='From' Binding='{Binding Source}' Width='0.7*'/>
                <DataGridTextColumn Header='Naming context' Binding='{Binding Partition}' Width='3.6*'/>
                <DataGridTemplateColumn Header='Result' Width='2.2*' SortMemberPath='Status'>
                    <DataGridTemplateColumn.CellTemplate>
                        <DataTemplate>
                            <TextBlock Text='{Binding Status}' Foreground='{Binding StatusBrush}' VerticalAlignment='Center' Margin='12,0' TextTrimming='CharacterEllipsis' ToolTip.Tip='{Binding Status}'/>
                        </DataTemplate>
                    </DataGridTemplateColumn.CellTemplate>
                </DataGridTemplateColumn>
            </DataGrid.Columns>
        </DataGrid>
        <StackPanel Grid.Row='3' Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,12,0,0'>
            <Button Name='replicationStopButton' Content='Stop' MinWidth='96' HorizontalContentAlignment='Center'/>
            <Button Name='replicationCloseButton' Content='Close' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </Grid>
</Window>
"@
}

# The window, not shown: the console shows it owned by its window; the replication starts when it
# opens. $OnDone runs once every domain controller has answered, or once it is stopped, with the
# results (GPOToolsReplicationResult).
function New-PSGPOReplicationWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsReplicationRequest[]]$Request,
        [Parameter(Mandatory)] [string]$Title,
        [scriptblock]$OnDone
    )

    $xaml = Get-PSGPOReplicationWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml

    # Queue: what is still to be asked, by destination. A domain is asked in a runspace of its own.
    $queue = [System.Collections.Generic.Queue[object]]::new()
    foreach ($group in @($Request | Group-Object DestinationHostName)) { $queue.Enqueue([GPOToolsReplicationRequest[]]@($group.Group)) }
    $worker = if ($Directory -is [GPOToolsLdapDirectory]) { New-PSGPOWindowWorker }
    $state = @{
        Window = $window; Ui = $ui; Directory = $Directory; OnDone = $OnDone; Worker = $worker; Queue = $queue; Asked = @(); Running = $false; Stopped = $false; Closed = $false
        Request = $Request; Results = [System.Collections.Generic.List[GPOToolsReplicationResult]]::new()
    }
    $window.Tag = $state
    $ui.replicationTitleTextBlock.Text = $Title
    $ui.replicationProgressBar.Maximum = $Request.Count
    Update-PSGPOReplicationWindow -State $state

    $ui.replicationStopButton.Add_Click({ param($control) $stopped = [Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag; $stopped.Stopped = $true; $stopped.Queue.Clear(); $control.IsEnabled = $false })
    $ui.replicationCloseButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Opened({ param($opened) if (-not $opened.Tag.Running) { Step-PSGPOReplicationWindow -State $opened.Tag } })
    $window.add_Closed({
            param($closed)
            $closed.Tag.Closed = $true
            $closed.Tag.Queue.Clear()
            Remove-PSGPOWindowWorker -Worker $closed.Tag.Worker
        })
    $window
}

# The next domain controller asked; once there is none, the results given to the console.
function Step-PSGPOReplicationWindow {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    if ($State.Closed) { return }
    if (-not $State.Queue.Count) {
        $State.Running = $false
        # The configuration may have been replicated: it is read again.
        $State.Directory.ReplicationTopology = $null
        Update-PSGPOReplicationWindow -State $State
        if ($State.OnDone) { & $State.OnDone $State.Results.ToArray() }
        return
    }
    $State.Running = $true
    $State.Asked = [GPOToolsReplicationRequest[]]$State.Queue.Dequeue()
    Update-PSGPOReplicationWindow -State $State
    Start-PSGPOWindowOperation -Worker $State.Worker -ScriptBlock { param($Directory, $Request) $Directory.SyncReplication($Request) } -ArgumentList $State.Directory, $State.Asked -Context $State -OwnDirectory -Language $script:PSGPOLanguage -Done {
        param($Result, $State)
        foreach ($each in @($Result | Where-Object { $_ -is [GPOToolsReplicationResult] })) { $State.Results.Add($each) }
        Step-PSGPOReplicationWindow -State $State
    } -Failed {
        param($Failure, $State)
        $why = $Failure.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'Sites' -Message "The replication to $($State.Asked[0].Destination) is refused." -ErrorRecord $Failure
        foreach ($each in $State.Asked) { $State.Results.Add([GPOToolsReplicationResult]@{ Destination = $each.Destination; Source = $each.Source; DestinationHostName = $each.DestinationHostName; SourceHostName = $each.SourceHostName; Partition = $each.Partition; Status = 'Failed'; Message = $why }) }
        Step-PSGPOReplicationWindow -State $State
    }
}

# How many results succeeded and failed, in words; those the two domain controllers do not replicate
# from each other apart: nothing was replicated.
function Get-PSGPOReplicationSummary {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowEmptyCollection()] [GPOToolsReplicationResult[]]$Result = @())

    $failed = @($Result | Where-Object Status -EQ 'Failed').Count
    $done = @($Result | Where-Object Status -EQ 'Success').Count
    $said = if ($failed) { Get-PSGPOText '{0} replication(s) done, {1} failed.' $done $failed } else { Get-PSGPOText '{0} replication(s) done.' $done }
    $apart = $Result.Count - $done - $failed
    if ($apart) { $said = "$said $(Get-PSGPOText '{0} not replicated: the two domain controllers do not replicate them from each other.' $apart)" }
    $said
}

# The lines and the texts of the window, from what is asked and what came of it.
function Update-PSGPOReplicationWindow {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The controls of a window.')]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $results = @{}
    foreach ($result in $State.Results) { $results["$($result.DestinationHostName)|$($result.SourceHostName)|$($result.Partition)"] = $result }
    $asked = @{}
    foreach ($each in $State.Asked) { $asked["$($each.DestinationHostName)|$($each.SourceHostName)|$($each.Partition)"] = $true }
    # Two domain controllers of the same short name are shown by their DNS names.
    $twice = @(@($State.Request | ForEach-Object { $_.DestinationHostName; $_.SourceHostName }) | Sort-Object -Unique | Group-Object { @("$_" -split '\.')[0] } | Where-Object Count -GT 1 | ForEach-Object { $_.Name })
    $ui.replicationGrid.ItemsSource = [AvaloniaReplicationRow[]]@(foreach ($each in $State.Request) {
            $key = "$($each.DestinationHostName)|$($each.SourceHostName)|$($each.Partition)"
            $row = [AvaloniaReplicationRow]@{ Destination = $(if ($each.Destination -in $twice) { $each.DestinationHostName } else { $each.Destination }); Source = $(if ($each.Source -in $twice) { $each.SourceHostName } else { $each.Source }); Partition = $each.Partition }
            $result = $results[$key]
            if ($result) {
                switch ($result.Status) {
                    'Success' { $row.Status = Get-PSGPOText 'Replicated'; $row.StatusBrush = '#107C10' }
                    'NotReplicated' { $row.Status = Get-PSGPOText 'Not replicated between these two domain controllers' }
                    default { $row.Status = $result.Message; $row.StatusBrush = '#D13438' }
                }
            } elseif ($State.Running -and $asked[$key]) { $row.Status = Get-PSGPOText 'Replicating...'; $row.StatusBrush = '#0078D4' }
            else { $row.Status = Get-PSGPOText $(if ($State.Stopped) { 'Not asked: stopped' } else { 'Waiting' }) }
            $row
        })
    $ui.replicationProgressBar.Value = $State.Results.Count
    $ui.replicationProgressBar.IsVisible = $State.Running
    $ui.replicationStopButton.IsVisible = $State.Running
    $ui.replicationStatusTextBlock.Text = if ($State.Running) { Get-PSGPOText '{0} takes the changes of its partners...' $State.Asked[0].Destination }
    elseif ($State.Results.Count) { Get-PSGPOReplicationSummary -Result $State.Results.ToArray() } else { '' }
}
