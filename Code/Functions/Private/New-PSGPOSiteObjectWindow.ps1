<#
    The windows of the console of the sites, as Active Directory Sites and Services opens them: New
    Object - Site, Subnet, Site Link, Site Link Bridge, Active Directory Domain Services Connection;
    the properties of a site, a subnet, a site link, a bridge, an inter-site transport, the NTDS
    Site Settings of a site, a server, its NTDS Settings, a connection (General, and Security as the
    properties of an object); Move of a server. One window, its fields by the kind of the object
    (Get-PSGPOSiteFormField). OK writes what changed through the plans of the changes
    (PSGPOReplicationSiteChange.ps1: the add-ons, the audit log); the window stays open with the reason when it
    is refused.
#>

function Get-PSGPOSiteObjectWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Properties' Width='640' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='SiteObjectWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,8'>
            <PathIcon Grid.Column='0' Name='siteObjectIcon' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='siteObjectTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='siteObjectSubtitleTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <TabControl Name='siteObjectTabs'>
            <TabItem Name='siteObjectGeneralTab' Header='General'>
                <Grid Name='siteObjectFieldGrid' ColumnDefinitions='Auto,*' Margin='0,8,0,0'/>
            </TabItem>
            <TabItem Name='siteObjectSecurityTab' Header='Security'>
                <StackPanel Name='siteObjectSecurityPanel' Spacing='8' Margin='0,8,0,0'/>
            </TabItem>
        </TabControl>
        <TextBlock Name='siteObjectNoteTextBlock' TextWrapping='Wrap' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <TextBlock Name='siteObjectErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='siteObjectOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='siteObjectCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# A choice of a field: what it shows and what it gives.
function New-PSGPOSiteChoice {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A description, made.')]
    [OutputType([hashtable])]
    param([string]$Text, [object]$Value)

    @{ Text = $Text; Value = $Value }
}

# The fields of the window of an object of the sites, by its kind ($Item: the object; $null for a
# new one; $Context: the transport of a new site link or bridge, the server of a new connection):
# Key (the setting it gives), Label, Type (Text, Number, Check, Choice, Choices, Schedule, Info),
# Value, Choices, Minimum, Maximum, Increment, Watermark, ScheduleKind (SiteLink, Connection).
function Get-PSGPOSiteFormField {
    [CmdletBinding()]
    [OutputType([hashtable[]])]
    param(
        [Parameter(Mandatory)] [ValidateSet('Site', 'Subnet', 'SiteLink', 'SiteLinkBridge', 'Transport', 'SiteSettings', 'Server', 'NtdsSettings', 'Connection', 'MoveServer')] [string]$Kind,
        [Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology,
        [AllowNull()] [object]$Item,
        [AllowNull()] [object]$Context
    )

    $new = $null -eq $Item
    $field = { param([string]$Key, [string]$Label, [string]$Type, $Value, [hashtable]$More = @{}) $made = @{ Key = $Key; Label = $Label; Type = $Type; Value = $Value }; foreach ($name in $More.Keys) { $made[$name] = $More[$name] }; $made }
    $text = { param([string]$Value) if ($Value) { $Value } else { '' } }
    $fields = switch ($Kind) {
        'Site' {
            if ($new) {
                & $field 'Name' (Get-PSGPOText 'Name') 'Text' '' @{ Watermark = 'Lyon' }
                $links = @($Topology.SiteLinks | ForEach-Object { New-PSGPOSiteChoice -Text "$($_.Name) ($($_.Transport))" -Value $_.DistinguishedName })
                & $field 'SiteLink' (Get-PSGPOText 'Site links') 'Choices' @(@($Topology.SiteLinks | Where-Object Name -EQ 'DEFAULTIPSITELINK').DistinguishedName) @{ Choices = $links }
            } else {
                & $field '' (Get-PSGPOText 'Subnets') 'Info' $(if ($Item.Subnets.Count) { $Item.Subnets -join ', ' } else { Get-PSGPOText '(none)' })
                & $field '' (Get-PSGPOText 'Servers') 'Info' $(if ($Item.Servers.Count) { $Item.Servers -join ', ' } else { Get-PSGPOText '(none)' })
            }
            & $field 'Description' (Get-PSGPOText 'Description') 'Text' (& $text $(if (-not $new) { $Item.Description }))
            & $field 'Location' (Get-PSGPOText 'Location') 'Text' (& $text $(if (-not $new) { $Item.Location }))
        }
        'SiteSettings' {
            & $field '' (Get-PSGPOText 'Inter-site topology generator') 'Info' $(if ($Item.InterSiteTopologyGenerator) { $Item.InterSiteTopologyGenerator } else { Get-PSGPOText '(none)' })
            & $field 'UniversalGroupCaching' (Get-PSGPOText 'Enable Universal Group Membership Caching') 'Check' $Item.UniversalGroupCaching
        }
        'Subnet' {
            if ($new) { & $field 'Name' (Get-PSGPOText 'Prefix') 'Text' '' @{ Watermark = '10.1.0.0/16' } }
            $choices = @(New-PSGPOSiteChoice -Text (Get-PSGPOText '(no site)') -Value '') + @($Topology.Sites | ForEach-Object { New-PSGPOSiteChoice -Text $_.Name -Value $_.Name })
            & $field 'Site' (Get-PSGPOText 'Site') 'Choice' $(if (-not $new -and $Item.Site) { $Item.Site } else { '' }) @{ Choices = $choices }
            & $field 'Description' (Get-PSGPOText 'Description') 'Text' (& $text $(if (-not $new) { $Item.Description }))
            & $field 'Location' (Get-PSGPOText 'Location') 'Text' (& $text $(if (-not $new) { $Item.Location }))
        }
        'SiteLink' {
            if ($new) { & $field 'Name' (Get-PSGPOText 'Name') 'Text' '' @{ Watermark = 'Paris-Lyon' } }
            else { & $field '' (Get-PSGPOText 'Transport') 'Info' $Item.Transport }
            $choices = @($Topology.Sites | ForEach-Object { New-PSGPOSiteChoice -Text $_.Name -Value $_.Name })
            & $field 'Site' (Get-PSGPOText 'Sites in this site link') 'Choices' $(if (-not $new) { @($Item.Sites) } else { @() }) @{ Choices = $choices }
            & $field 'Cost' (Get-PSGPOText 'Cost') 'Number' $(if (-not $new) { $Item.Cost } else { 100 }) @{ Minimum = 1; Maximum = 32767; Increment = 1 }
            & $field 'ReplicationInterval' (Get-PSGPOText 'Replicate every (minutes)') 'Number' $(if (-not $new) { $Item.ReplicationInterval } else { 180 }) @{ Minimum = 15; Maximum = 10080; Increment = 15 }
            & $field 'ChangeNotification' (Get-PSGPOText 'Notify the changes at once') 'Check' $(if (-not $new) { $Item.ChangeNotification } else { $false })
            & $field 'Schedule' (Get-PSGPOText 'Schedule') 'Schedule' $(if (-not $new) { $Item.Schedule }) @{ ScheduleKind = 'SiteLink' }
            & $field 'Description' (Get-PSGPOText 'Description') 'Text' (& $text $(if (-not $new) { $Item.Description }))
        }
        'SiteLinkBridge' {
            $transport = if ($new) { "$Context" } else { $Item.Transport }
            if ($new) { & $field 'Name' (Get-PSGPOText 'Name') 'Text' '' }
            else { & $field '' (Get-PSGPOText 'Transport') 'Info' $transport }
            $choices = @($Topology.SiteLinks | Where-Object Transport -EQ $transport | ForEach-Object { New-PSGPOSiteChoice -Text $_.Name -Value $_.Name })
            & $field 'SiteLink' (Get-PSGPOText 'Site links in this site link bridge') 'Choices' $(if (-not $new) { @($Item.SiteLinks) } else { @() }) @{ Choices = $choices }
            & $field 'Description' (Get-PSGPOText 'Description') 'Text' (& $text $(if (-not $new) { $Item.Description }))
        }
        'Transport' {
            & $field 'BridgeAllSiteLinks' (Get-PSGPOText 'Bridge all site links') 'Check' $Item.BridgeAllSiteLinks
            & $field 'IgnoreSchedules' (Get-PSGPOText 'Ignore schedules') 'Check' $Item.IgnoreSchedules
        }
        'Server' {
            & $field '' (Get-PSGPOText 'DNS name') 'Info' $(if ($Item.DnsHostName) { $Item.DnsHostName } else { '-' })
            & $field '' (Get-PSGPOText 'Computer') 'Info' $(if ($Item.Computer) { $Item.Computer } else { '-' })
            & $field 'Description' (Get-PSGPOText 'Description') 'Text' (& $text $Item.Description)
            $choices = @($Topology.Transports | ForEach-Object { New-PSGPOSiteChoice -Text $_.Name -Value $_.Name })
            & $field 'BridgeheadTransport' (Get-PSGPOText 'Preferred bridgehead server for') 'Choices' @($Item.BridgeheadTransports) @{ Choices = $choices; AllowNone = $true }
        }
        'NtdsSettings' {
            & $field '' (Get-PSGPOText 'Type') 'Info' (Get-PSGPOSiteServerTypeText -Server $Item)
            & $field 'GlobalCatalog' (Get-PSGPOText 'Global catalog') 'Check' $Item.IsGlobalCatalog
        }
        'Connection' {
            $server = if ($new) { $Context } else { @($Topology.Servers | Where-Object { $_.Name -eq $Item.Server -and $_.Site -eq $Item.Site })[0] }
            $choices = @($Topology.Servers | Where-Object { $_.IsDomainController -and $_.DistinguishedName -ne $server.DistinguishedName } | ForEach-Object { New-PSGPOSiteChoice -Text "$($_.Name) ($($_.Site))" -Value $_.DistinguishedName })
            $from = if (-not $new) { @($Topology.Servers | Where-Object NtdsSettingsDistinguishedName -EQ $Item.FromServerDistinguishedName | ForEach-Object { $_.DistinguishedName })[0] } else { '' }
            if ($new) { & $field 'Name' (Get-PSGPOText 'Name') 'Text' '' @{ Watermark = Get-PSGPOText 'The name of the server it replicates from' } }
            else { & $field '' (Get-PSGPOText 'Transport') 'Info' $(if ($Item.Transport) { $Item.Transport } else { Get-PSGPOText '(same site)' }) }
            & $field 'FromServer' (Get-PSGPOText 'Replicate from') 'Choice' $from @{ Choices = $choices }
            if (-not $new) {
                & $field 'Enabled' (Get-PSGPOText 'Enabled') 'Check' $Item.Enabled
                & $field 'Schedule' (Get-PSGPOText 'Schedule') 'Schedule' $Item.Schedule @{ ScheduleKind = 'Connection' }
                & $field 'Description' (Get-PSGPOText 'Description') 'Text' (& $text $Item.Description)
            }
        }
        'MoveServer' {
            $choices = @($Topology.Sites | Where-Object DistinguishedName -NE $Item.SiteDistinguishedName | ForEach-Object { New-PSGPOSiteChoice -Text $_.Name -Value $_.Name })
            & $field 'Site' (Get-PSGPOText 'Site') 'Choice' $(if ($choices.Count) { $choices[0].Value } else { '' }) @{ Choices = $choices }
        }
    }
    , [hashtable[]]@($fields)
}

# The window, not shown: the console shows it owned by its window. $OnSaved runs with the DN of
# the object made or changed once it is written.
function New-PSGPOSiteObjectWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [ValidateSet('Site', 'Subnet', 'SiteLink', 'SiteLinkBridge', 'Transport', 'SiteSettings', 'Server', 'NtdsSettings', 'Connection', 'MoveServer')] [string]$Kind,
        [AllowNull()] [object]$Item,
        [AllowNull()] [object]$Context,
        [scriptblock]$OnSaved
    )

    $topology = $Directory.GetReplicationTopology()
    $xaml = Get-PSGPOSiteObjectWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $new = $null -eq $Item
    $icon = switch ($Kind) {
        'Site' { 'location' } 'Subnet' { 'globe' } 'SiteLink' { 'link' } 'SiteLinkBridge' { 'organization' } 'Transport' { 'arrow-sync' }
        'SiteSettings' { 'document-settings' } 'NtdsSettings' { 'settings' } 'Connection' { 'arrow-import' } default { 'server' }
    }
    $ui.siteObjectIcon.Data = [Avalonia.Media.Geometry]::Parse((Get-PSGPOIconData -Name $icon))
    $ui.siteObjectIcon.Foreground = [Avalonia.Media.Brush]::Parse($script:PSGPOIconBrush[$icon])
    $what = Get-PSGPOText $(switch ($Kind) {
            'Site' { 'Site' } 'Subnet' { 'Subnet' } 'SiteLink' { 'Site Link' } 'SiteLinkBridge' { 'Site Link Bridge' } 'Transport' { 'Inter-Site Transport' }
            'SiteSettings' { 'NTDS Site Settings' } 'NtdsSettings' { 'NTDS Settings' } 'Connection' { 'Connection' } default { 'Server' }
        })
    $title = if ($Kind -eq 'MoveServer') { Get-PSGPOText 'Move Server' }
    elseif ($new) { Get-PSGPOText 'New Object - {0}' $what }
    elseif ($Kind -in 'SiteSettings', 'NtdsSettings') { Get-PSGPOText '{0} Properties' $what }
    else { Get-PSGPOText '{0} Properties' $(if ($Kind -eq 'Connection' -and $Item.IsGenerated) { Get-PSGPOText '<automatically generated>' } else { $Item.Name }) }
    $window.Title = $title
    $ui.siteObjectTitleTextBlock.Text = if ($new) { $title } elseif ($Kind -eq 'SiteSettings') { "NTDS Site Settings - $($Item.Name)" } elseif ($Kind -eq 'NtdsSettings') { "NTDS Settings - $($Item.Name)" } else { $Item.Name }
    $ui.siteObjectSubtitleTextBlock.Text = switch ($Kind) {
        { $new -and $_ -eq 'SiteLink' } { Get-PSGPOText 'In the transport {0}' $Context; break }
        { $new -and $_ -eq 'SiteLinkBridge' } { Get-PSGPOText 'In the transport {0}' $Context; break }
        { $new -and $_ -eq 'Connection' } { Get-PSGPOText 'In the NTDS Settings of {0}' $Context.Name; break }
        { $new } { Get-PSGPOText 'In {0}' $topology.SitesDistinguishedName; break }
        'MoveServer' { Get-PSGPOText 'Move {0}, with its NTDS Settings and connections, to the site:' $Item.Name; break }
        'SiteSettings' { $Item.SiteSettingsDistinguishedName; break }
        'NtdsSettings' { $Item.NtdsSettingsDistinguishedName; break }
        default { $Item.DistinguishedName }
    }
    $ui.siteObjectNoteTextBlock.Text = switch ($Kind) {
        'SiteLink' { Get-PSGPOText 'The schedules are in UTC, as the directory keeps them.' }
        'Connection' { if ($new) { Get-PSGPOText 'A connection made by hand: the KCC leaves it as it is. It replicates once per hour (UTC).' } elseif ($Item.IsGenerated) { Get-PSGPOText 'Made by the KCC: a change makes it a connection made by hand, which the KCC leaves as it is.' } else { Get-PSGPOText 'The schedules are in UTC, as the directory keeps them.' } }
        'MoveServer' { Get-PSGPOText 'Its addresses should be in a subnet of the site: else the domain controller says that it is in another site.' }
        'NtdsSettings' { Get-PSGPOText 'A global catalog holds a partial copy of every domain of the forest: the change replicates them, or gives them up.' }
        default { '' }
    }
    $ui.siteObjectNoteTextBlock.IsVisible = [bool]$ui.siteObjectNoteTextBlock.Text

    $state = @{ Window = $window; Ui = $ui; Directory = $Directory; Kind = $Kind; Item = $Item; Context = $Context; OnSaved = $OnSaved; Saved = $null; Fields = @(); Controls = @{} }
    $window.Tag = $state
    $fields = Get-PSGPOSiteFormField -Kind $Kind -Topology $topology -Item $Item -Context $Context
    $state.Fields = $fields
    Add-PSGPOSiteFormControl -State $state -Grid $ui.siteObjectFieldGrid

    # Its Security page: the permissions of the object, read when the page is first shown.
    $dn = if ($new -or $Kind -eq 'MoveServer') { '' } elseif ($Kind -eq 'SiteSettings') { $Item.SiteSettingsDistinguishedName } elseif ($Kind -eq 'NtdsSettings') { $Item.NtdsSettingsDistinguishedName } else { $Item.DistinguishedName }
    $ui.siteObjectSecurityTab.IsVisible = [bool]$dn
    if ($dn) { Add-PSGPODnsSecurityPage -State $state -Name $ui.siteObjectTitleTextBlock.Text -DistinguishedName $dn -Tabs $ui.siteObjectTabs -Tab $ui.siteObjectSecurityTab -Panel $ui.siteObjectSecurityPanel -ErrorText $ui.siteObjectErrorTextBlock }
    if ($Directory.IsReadOnly) {
        $ui.siteObjectOkButton.IsEnabled = $false
        $ui.siteObjectErrorTextBlock.Text = Get-PSGPOText 'The directory is read only: nothing is changed.'
    }
    $ui.siteObjectOkButton.Add_Click({ param($control) Invoke-PSGPOSiteObjectWindowOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.siteObjectCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    # The form as the domain wants it (Forms.json).
    $formName = @{ Site = 'Site'; Subnet = 'Subnet'; SiteLink = 'SiteLink'; SiteLinkBridge = 'SiteLinkBridge'; Transport = 'SiteTransport'; SiteSettings = 'SiteSettings'; Server = 'SiteServer'; NtdsSettings = 'SiteServerSettings'; Connection = 'SiteConnection' }[$Kind]
    if ($formName) { $state.Form = Initialize-PSGPOForm -Name $formName -Directory $Directory -Ui $state.Controls -Action $(if ($new) { 'New' } else { 'Edit' }) -Window $window -DistinguishedName "$dn" -ErrorBlock $ui.siteObjectErrorTextBlock }
    # A schedule that is hidden has again the hours it started with.
    if ($state.Form) {
        $state.Form.OnRestore = {
            param($Field)
            $of = $Field.Form.Window.Tag
            foreach ($each in @($of.Fields | Where-Object { $_.Type -eq 'Schedule' -and $_.Key -eq $Field.Spec.Control })) { Set-PSGPOSiteFormSchedule -Field $each -Schedule $each.Value }
        }
    }
    $window
}

# The controls of the fields in the grid of the General page: a label and its editor by row.
function Add-PSGPOSiteFormControl {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [Parameter(Mandatory)] $Grid)

    $window = $State.Window
    $secondary = [Avalonia.Controls.ResourceNodeExtensions]::GetResourceObservable($window, 'SecondaryTextBrush', $null)
    $primary = [Avalonia.Controls.ResourceNodeExtensions]::GetResourceObservable($window, 'TextBrush', $null)
    $row = 0
    foreach ($field in $State.Fields) {
        $Grid.RowDefinitions.Add([Avalonia.Controls.RowDefinition]::new([Avalonia.Controls.GridLength]::Auto))
        $label = [Avalonia.Controls.TextBlock]::new()
        $label.Text = Get-PSGPOText '{0}:' $field.Label
        $label.Margin = [Avalonia.Thickness]::new(0, 6, 16, 6)
        $label.MaxWidth = 220
        $label.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
        $label.VerticalAlignment = if ($field.Type -eq 'Choices') { [Avalonia.Layout.VerticalAlignment]::Top } else { [Avalonia.Layout.VerticalAlignment]::Center }
        $null = $label.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $secondary)
        [Avalonia.Controls.Grid]::SetRow($label, $row)
        $Grid.Children.Add($label)
        $control = switch ($field.Type) {
            'Info' {
                $info = [Avalonia.Controls.TextBlock]::new()
                $info.Text = "$($field.Value)"
                $info.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
                $info.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
                $null = $info.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $primary)
                $info
            }
            'Text' {
                $box = [Avalonia.Controls.TextBox]::new()
                $box.Text = "$($field.Value)"
                if ($field.Watermark) { $box.Watermark = $field.Watermark }
                $box
            }
            'Number' {
                $number = [Avalonia.Controls.NumericUpDown]::new()
                $number.Minimum = [decimal]$field.Minimum
                $number.Maximum = [decimal]$field.Maximum
                $number.Increment = [decimal]$field.Increment
                $number.FormatString = '0'
                $number.Value = [decimal]$field.Value
                $number.Width = 160
                $number.HorizontalAlignment = [Avalonia.Layout.HorizontalAlignment]::Left
                $number
            }
            'Check' {
                $check = [Avalonia.Controls.CheckBox]::new()
                $check.IsChecked = [bool]$field.Value
                $check
            }
            'Choice' {
                $combo = [Avalonia.Controls.ComboBox]::new()
                $combo.HorizontalAlignment = [Avalonia.Layout.HorizontalAlignment]::Stretch
                $combo.ItemsSource = [string[]]@($field.Choices | ForEach-Object { $_.Text })
                # Their names for Forms.json, the same in every language.
                $combo.Tag = [string[]]@($field.Choices | ForEach-Object { if ($_.Value) { $_.Text } else { '(no site)' } })
                $index = 0
                for ($i = 0; $i -lt @($field.Choices).Count; $i++) { if ([string]::Equals("$($field.Choices[$i].Value)", "$($field.Value)", [System.StringComparison]::OrdinalIgnoreCase)) { $index = $i } }
                if (@($field.Choices).Count) { $combo.SelectedIndex = $index }
                $combo
            }
            'Choices' {
                # A box to check by choice, in a list that scrolls past a few.
                $panel = [Avalonia.Controls.StackPanel]::new()
                $panel.Spacing = 2
                foreach ($choice in $field.Choices) {
                    $check = [Avalonia.Controls.CheckBox]::new()
                    $check.Content = $choice.Text
                    $check.Tag = $choice.Value
                    $check.IsChecked = @($field.Value | Where-Object { [string]::Equals("$_", "$($choice.Value)", [System.StringComparison]::OrdinalIgnoreCase) }).Count -gt 0
                    $panel.Children.Add($check)
                }
                $scroll = [Avalonia.Controls.ScrollViewer]::new()
                $scroll.MaxHeight = 180
                $scroll.Content = $panel
                $scroll.Tag = $panel
                $scroll
            }
            'Schedule' {
                $line = [Avalonia.Controls.StackPanel]::new()
                $line.Orientation = [Avalonia.Layout.Orientation]::Horizontal
                $line.Spacing = 12
                $summary = [Avalonia.Controls.TextBlock]::new()
                $summary.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
                $null = $summary.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $primary)
                $button = [Avalonia.Controls.Button]::new()
                $button.Content = Get-PSGPOText 'Change Schedule...'
                $button.Tag = @{ State = $State; Field = $field }
                $button.Add_Click({ param($control) Open-PSGPOSiteScheduleEditor -Tag $control.Tag })
                $line.Children.Add($button)
                $line.Children.Add($summary)
                $field.Summary = $summary
                Set-PSGPOSiteFormSchedule -Field $field -Schedule $field.Value
                $line
            }
        }
        $control.Margin = [Avalonia.Thickness]::new(0, 4, 0, 4)
        [Avalonia.Controls.Grid]::SetRow($control, $row)
        [Avalonia.Controls.Grid]::SetColumn($control, 1)
        $Grid.Children.Add($control)
        if ($field.Key) { $State.Controls[$field.Key] = $control }
        $row++
    }
}

# The schedule a field shows: a copy, changed by the editor, written by OK.
function Set-PSGPOSiteFormSchedule {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A field of a window.')]
    param([Parameter(Mandatory)] [hashtable]$Field, [AllowNull()] [GPOToolsReplicationSchedule]$Schedule)

    $Field.Current = if ($Schedule) { [GPOToolsReplicationSchedule]::FromBytes($Schedule.ToBytes()) } else { $null }
    $Field.Summary.Text = Get-PSGPOReplicationScheduleText -Schedule $Field.Current
}

# The schedule editor of a field, owned by the window of the field: OK gives the schedule changed.
function Open-PSGPOSiteScheduleEditor {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$Tag)

    $field = $Tag.Field
    $editor = New-PSGPOScheduleWindow -Schedule $field.Current -Kind $field.ScheduleKind -Context $Tag -OnAccept {
        param($Schedule, $Context)
        Set-PSGPOSiteFormSchedule -Field $Context.Field -Schedule $Schedule
    }
    # Kept in the state of the window that opened it: the tests drive it there.
    $Tag.State.ScheduleWindow = $editor
    $editor.Show($Tag.State.Window)
}

# What the fields of the window give: the settings of the plan, those changed only for an object
# there.
function Get-PSGPOSiteObjectWindowSetting {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [hashtable]$State)

    $setting = @{}
    foreach ($field in $State.Fields) {
        if (-not $field.Key) { continue }
        $control = $State.Controls[$field.Key]
        $value = switch ($field.Type) {
            'Text' { "$($control.Text)".Trim() }
            'Number' { [int]$control.Value }
            'Check' { [bool]$control.IsChecked }
            'Choice' { if ($control.SelectedIndex -ge 0 -and @($field.Choices).Count) { $field.Choices[$control.SelectedIndex].Value } else { '' } }
            'Choices' { , [string[]]@(foreach ($check in $control.Tag.Children) { if ($check.IsChecked) { "$($check.Tag)" } }) }
            'Schedule' { $field.Current }
        }
        if ($null -eq $State.Item) { $setting[$field.Key] = $value; continue }
        # An object there: what changed only.
        $same = switch ($field.Type) {
            'Choices' { -not @(Compare-Object @($value | ForEach-Object { "$_".ToLowerInvariant() }) @(@($field.Value) | Where-Object { $_ } | ForEach-Object { "$_".ToLowerInvariant() })).Count }
            'Schedule' { if ($value -and $field.Value) { [System.Linq.Enumerable]::SequenceEqual($value.Hours, $field.Value.Hours) } else { -not $value -and -not $field.Value } }
            'Check' { $value -eq [bool]$field.Value }
            'Number' { $value -eq [int]$field.Value }
            default { "$value" -ceq "$($field.Value)" }
        }
        if (-not $same) { $setting[$field.Key] = $value }
    }
    $setting
}

# The plan of what the window gives, from the topology read again.
function Get-PSGPOSiteObjectWindowPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [hashtable]$State, [Parameter(Mandatory)] [hashtable]$Setting)

    $topology = $State.Directory.ReadReplicationTopology()
    $item = $State.Item
    $again = { param([string]$Kind) if ($item) { Resolve-PSGPOReplicationItem -Topology $topology -Kind $Kind -Identity $item.DistinguishedName } }
    switch ($State.Kind) {
        'Site' {
            if (-not $item) { return Get-PSGPONewReplicationSitePlan -Topology $topology -Name $Setting.Name -Description $Setting.Description -Location $Setting.Location -SiteLink $Setting.SiteLink }
            return Get-PSGPOSetReplicationSitePlan -Topology $topology -Site (& $again 'Site') -Setting $Setting
        }
        'SiteSettings' { return Get-PSGPOSetReplicationSitePlan -Topology $topology -Site (& $again 'Site') -Setting $Setting }
        'Subnet' {
            if (-not $item) { return Get-PSGPONewReplicationSubnetPlan -Topology $topology -Name $Setting.Name -Site $Setting.Site -Description $Setting.Description -Location $Setting.Location }
            return Get-PSGPOSetReplicationSubnetPlan -Topology $topology -Subnet (& $again 'Subnet') -Setting $Setting
        }
        'SiteLink' {
            if (-not $item) {
                $name = $Setting.Name
                $sites = $Setting.Site
                $null = $Setting.Remove('Name'); $null = $Setting.Remove('Site')
                return Get-PSGPONewReplicationSiteLinkPlan -Topology $topology -Name $name -Transport $State.Context -Site $sites -Setting $Setting
            }
            return Get-PSGPOSetReplicationSiteLinkPlan -Topology $topology -SiteLink (& $again 'SiteLink') -Setting $Setting
        }
        'SiteLinkBridge' {
            if (-not $item) { return Get-PSGPONewReplicationSiteLinkBridgePlan -Topology $topology -Name $Setting.Name -Transport $State.Context -SiteLink $Setting.SiteLink -Description $Setting.Description }
            return Get-PSGPOSetReplicationSiteLinkBridgePlan -Topology $topology -SiteLinkBridge (& $again 'SiteLinkBridge') -Setting $Setting
        }
        'Transport' { return Get-PSGPOSetReplicationTransportPlan -Transport (& $again 'Transport') -Setting $Setting }
        { $_ -in 'Server', 'NtdsSettings' } { return Get-PSGPOSetReplicationServerPlan -Topology $topology -Server (& $again 'Server') -Setting $Setting }
        'MoveServer' { return Get-PSGPOMoveReplicationServerPlan -Topology $topology -Server (& $again 'Server') -Site $Setting.Site }
        'Connection' {
            if (-not $item) {
                if (-not $Setting.FromServer) { throw (Get-PSGPOText 'Choose the domain controller it replicates from.') }
                return Get-PSGPONewReplicationConnectionPlan -Topology $topology -Server $State.Context.DistinguishedName -FromServer $Setting.FromServer -Name $Setting.Name
            }
            return Get-PSGPOSetReplicationConnectionPlan -Topology $topology -Connection (& $again 'Connection') -Setting $Setting
        }
    }
}

# OK: the object made, or what changed written; a refusal said in the window.
function Invoke-PSGPOSiteObjectWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.siteObjectErrorTextBlock.Text = ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.siteObjectErrorTextBlock.Text = $problem; return }
    try {
        $setting = Get-PSGPOSiteObjectWindowSetting -State $State
        if ($null -eq $State.Item -or $setting.Count) {
            $plan = Get-PSGPOSiteObjectWindowPlan -State $State -Setting $setting
            Invoke-PSGPOReplicationPlan -Directory $State.Directory -Plan $plan
            $State.Saved = Get-PSGPOReplicationPlanResult -Plan $plan
        }
    } catch {
        $ui.siteObjectErrorTextBlock.Text = Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'Sites' -Message "$($State.Window.Title): not saved." -ErrorRecord $_
        return
    }
    if ($State.Saved -and $State.OnSaved) { & $State.OnSaved $State.Saved }
    $State.Window.Close()
}
