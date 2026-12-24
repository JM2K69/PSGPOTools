<#
    The schedule of a site link or of a connection, as the Schedule window of Active Directory Sites
    and Services: a grid of the 7 days and the 24 hours (UTC, as the directory keeps them), each
    hour painted with the value chosen: available or not for a site link; none, once, twice or four
    times per hour for a connection. A click on a day paints its hours, on an hour its days, on the
    corner all of them. OK gives the schedule to the window that opened it.
#>

function Get-PSGPOScheduleWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Schedule' Width='860' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='ScheduleWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='10'>
        <TextBlock Name='scheduleTitleTextBlock' FontSize='16' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}'/>
        <TextBlock Name='scheduleZoneTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <Grid Name='scheduleGrid' HorizontalAlignment='Left'/>
        <StackPanel Name='scheduleValuePanel' Orientation='Horizontal' Spacing='16'/>
        <TextBlock Name='scheduleSummaryTextBlock' Foreground='{DynamicResource TextBrush}'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='scheduleOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='scheduleCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The values a schedule paints, by kind: their text and the quarters of each hour they replicate.
function Get-PSGPOScheduleValue {
    [CmdletBinding()]
    [OutputType([hashtable[]])]
    param([Parameter(Mandatory)] [ValidateSet('SiteLink', 'Connection')] [string]$Kind)

    if ($Kind -eq 'SiteLink') {
        return , [hashtable[]]@(@{ Text = Get-PSGPOText 'Replication Available'; Value = [byte]15 }, @{ Text = Get-PSGPOText 'Replication Not Available'; Value = [byte]0 })
    }
    , [hashtable[]]@(
        @{ Text = Get-PSGPOText 'None'; Value = [byte]0 }, @{ Text = Get-PSGPOText 'Once per Hour'; Value = [byte]1 }
        @{ Text = Get-PSGPOText 'Twice per Hour'; Value = [byte]5 }, @{ Text = Get-PSGPOText 'Four Times per Hour'; Value = [byte]15 })
}

# The color of an hour: none, some of its quarters, all of them.
function Get-PSGPOScheduleCellBrush {
    [CmdletBinding()]
    [OutputType([Avalonia.Media.IBrush])]
    param([byte]$Value)

    $bits = 0
    for ($bit = 0; $bit -lt 4; $bit++) { if ($Value -band (1 -shl $bit)) { $bits++ } }
    [Avalonia.Media.Brush]::Parse($(switch ($bits) { 0 { '#20808080' } 1 { '#7FB2E1' } 2 { '#4A90D0' } default { '#0F6CBD' } }))
}

# The window, not shown: shown owned by the window that opens it. $OnAccept runs with the
# schedule and $Context once OK is clicked.
function New-PSGPOScheduleWindow {
    [CmdletBinding()]
    param(
        [AllowNull()] [GPOToolsReplicationSchedule]$Schedule,
        [Parameter(Mandatory)] [ValidateSet('SiteLink', 'Connection')] [string]$Kind,
        [Parameter(Mandatory)] [scriptblock]$OnAccept,
        [object]$Context
    )

    $xaml = Get-PSGPOScheduleWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    # A copy: Cancel changes nothing. A site link without a schedule replicates at any time.
    $working = if ($Schedule) { [GPOToolsReplicationSchedule]::FromBytes($Schedule.ToBytes()) } else { [GPOToolsReplicationSchedule]::new() }
    $values = Get-PSGPOScheduleValue -Kind $Kind
    $state = @{ Window = $window; Ui = $ui; Schedule = $working; Values = $values; Paint = $values[0].Value; Cells = @{}; OnAccept = $OnAccept; Context = $Context; Kind = $Kind }
    $window.Tag = $state
    $window.Title = Get-PSGPOText $(if ($Kind -eq 'SiteLink') { 'Schedule for the Site Link' } else { 'Schedule for the Connection' })
    $ui.scheduleTitleTextBlock.Text = $window.Title
    $offset = [System.TimeZoneInfo]::Local.GetUtcOffset([datetime]::UtcNow)
    $ui.scheduleZoneTextBlock.Text = Get-PSGPOText 'The hours are in UTC, as the directory keeps them: the local time of this computer is UTC{0}.' $(if ($offset -lt [timespan]::Zero) { '-' + $offset.ToString('hh\:mm') } else { '+' + $offset.ToString('hh\:mm') })

    $grid = $ui.scheduleGrid
    $grid.ColumnDefinitions.Add([Avalonia.Controls.ColumnDefinition]::new([Avalonia.Controls.GridLength]::Auto))
    for ($hour = 0; $hour -lt 24; $hour++) { $grid.ColumnDefinitions.Add([Avalonia.Controls.ColumnDefinition]::new([Avalonia.Controls.GridLength]::new(28))) }
    for ($row = 0; $row -lt 8; $row++) { $grid.RowDefinitions.Add([Avalonia.Controls.RowDefinition]::new([Avalonia.Controls.GridLength]::new(26))) }
    $text = [Avalonia.Controls.ResourceNodeExtensions]::GetResourceObservable($window, 'TextBrush', $null)
    $header = {
        param([string]$Content, [int]$Row, [int]$Column, [hashtable]$Tag, [string]$Tip)
        $button = [Avalonia.Controls.Button]::new()
        $button.Content = $Content
        $button.Padding = [Avalonia.Thickness]::new(2, 0)
        $button.Margin = [Avalonia.Thickness]::new(1)
        $button.FontSize = 11
        $button.HorizontalAlignment = [Avalonia.Layout.HorizontalAlignment]::Stretch
        $button.HorizontalContentAlignment = [Avalonia.Layout.HorizontalAlignment]::Center
        $button.Tag = $Tag
        if ($Tip) { [Avalonia.Controls.ToolTip]::SetTip($button, $Tip) }
        $button.Add_Click({ param($control) Invoke-PSGPOScheduleHeader -Tag $control.Tag })
        [Avalonia.Controls.Grid]::SetRow($button, $Row)
        [Avalonia.Controls.Grid]::SetColumn($button, $Column)
        $grid.Children.Add($button)
    }
    & $header (Get-PSGPOText 'All') 0 0 @{ State = $state; Days = 0..6; Hours = 0..23 } ''
    for ($hour = 0; $hour -lt 24; $hour++) { & $header "$hour" 0 ($hour + 1) @{ State = $state; Days = 0..6; Hours = @($hour) } (Get-PSGPOText '{0}:00 to {1}:00 UTC' $hour ($hour + 1)) }
    # The days in the language of the interface (lundi, not Monday), capitalized as a header.
    $days = @(foreach ($name in [cultureinfo]::GetCultureInfo($script:PSGPOLanguage).DateTimeFormat.DayNames) { $name.Substring(0, 1).ToUpperInvariant() + $name.Substring(1) })
    for ($day = 0; $day -lt 7; $day++) {
        & $header $days[$day] ($day + 1) 0 @{ State = $state; Days = @($day); Hours = 0..23 } ''
        for ($hour = 0; $hour -lt 24; $hour++) {
            $cell = [Avalonia.Controls.Border]::new()
            $cell.Margin = [Avalonia.Thickness]::new(1)
            $cell.CornerRadius = [Avalonia.CornerRadius]::new(3)
            $cell.Tag = @{ State = $state; Day = $day; Hour = $hour }
            [Avalonia.Controls.ToolTip]::SetTip($cell, "$($days[$day]) $(Get-PSGPOText '{0}:00 to {1}:00 UTC' $hour ($hour + 1))")
            $cell.add_PointerPressed({ param($control, $e) Set-PSGPOScheduleCell -State $control.Tag.State -Day $control.Tag.Day -Hour $control.Tag.Hour; $e.Handled = $true })
            [Avalonia.Controls.Grid]::SetRow($cell, $day + 1)
            [Avalonia.Controls.Grid]::SetColumn($cell, $hour + 1)
            $grid.Children.Add($cell)
            $state.Cells["$day,$hour"] = $cell
        }
    }
    # The value painted, chosen as in Active Directory Sites and Services.
    foreach ($value in $values) {
        $radio = [Avalonia.Controls.RadioButton]::new()
        $radio.GroupName = 'scheduleValue'
        $radio.Tag = @{ State = $state; Value = $value.Value }
        $swatch = [Avalonia.Controls.Border]::new()
        $swatch.Width = 14
        $swatch.Height = 14
        $swatch.CornerRadius = [Avalonia.CornerRadius]::new(3)
        $swatch.Background = Get-PSGPOScheduleCellBrush -Value $value.Value
        $label = [Avalonia.Controls.TextBlock]::new()
        $label.Text = $value.Text
        $null = $label.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $text)
        $content = [Avalonia.Controls.StackPanel]::new()
        $content.Orientation = [Avalonia.Layout.Orientation]::Horizontal
        $content.Spacing = 6
        $content.Children.Add($swatch)
        $content.Children.Add($label)
        $radio.Content = $content
        $radio.IsChecked = $value.Value -eq $state.Paint
        $radio.add_IsCheckedChanged({ param($control) if ($control.IsChecked) { $control.Tag.State.Paint = $control.Tag.Value } })
        $ui.scheduleValuePanel.Children.Add($radio)
    }
    Update-PSGPOScheduleWindow -State $state
    $ui.scheduleOkButton.Add_Click({
            param($control)
            $current = [Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag
            & $current.OnAccept $current.Schedule $current.Context
            $current.Window.Close()
        })
    $ui.scheduleCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window
}

# An hour painted with the value chosen.
function Set-PSGPOScheduleCell {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A schedule in a window, before OK.')]
    param([Parameter(Mandatory)] [hashtable]$State, [int]$Day, [int]$Hour)

    $State.Schedule.SetHour($Day, $Hour, [byte]$State.Paint)
    Update-PSGPOScheduleWindow -State $State
}

# A day, an hour or all of them painted with the value chosen.
function Invoke-PSGPOScheduleHeader {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$Tag)

    $state = $Tag.State
    foreach ($day in $Tag.Days) { foreach ($hour in $Tag.Hours) { $state.Schedule.SetHour($day, $hour, [byte]$state.Paint) } }
    Update-PSGPOScheduleWindow -State $state
}

# The colors of the hours and what the schedule says, in words.
function Update-PSGPOScheduleWindow {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    for ($day = 0; $day -lt 7; $day++) {
        for ($hour = 0; $hour -lt 24; $hour++) { $State.Cells["$day,$hour"].Background = Get-PSGPOScheduleCellBrush -Value $State.Schedule.GetHour($day, $hour) }
    }
    $State.Ui.scheduleSummaryTextBlock.Text = Get-PSGPOReplicationScheduleText -Schedule $State.Schedule
}
