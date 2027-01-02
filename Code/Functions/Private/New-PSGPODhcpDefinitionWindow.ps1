<#
    The window of the definition of an option of a DHCP server, as Set Predefined Options of the
    DHCP console of Windows (option-def of Kea): its vendor class (Windows), its code, its name, the
    type of its values, whether it takes a list of them, its description, its default value
    (Windows) and the fields of a record (Kea). The code, the type and the vendor class of a
    definition stay; a standard option keeps its definition. OK writes it
    (Add-PSGPODhcpOptionDefinition, Set-PSGPODhcpOptionDefinition: the add-ons, the audit log); the
    window stays open with the reason when it is refused.
#>

function Get-PSGPODhcpDefinitionWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='New Option Definition' Width='560' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DhcpDefinitionWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,8'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.document-settings}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#3A96DD'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='definitionTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='definitionServerTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <StackPanel Name='definitionVendorPanel' Spacing='4'>
            <TextBlock Text='Vendor class:'/>
            <ComboBox Name='definitionVendorComboBox' HorizontalAlignment='Stretch'/>
        </StackPanel>
        <Grid ColumnDefinitions='120,12,*'>
            <StackPanel Grid.Column='0' Spacing='4'>
                <TextBlock Text='Code:'/>
                <NumericUpDown Name='definitionCodeUpDown' Minimum='1' Maximum='254' Increment='1' FormatString='0'/>
            </StackPanel>
            <StackPanel Grid.Column='2' Spacing='4'>
                <TextBlock Text='Name:'/>
                <TextBox Name='definitionNameTextBox'/>
            </StackPanel>
        </Grid>
        <Grid ColumnDefinitions='*,12,Auto'>
            <StackPanel Grid.Column='0' Spacing='4'>
                <TextBlock Text='Data type:'/>
                <ComboBox Name='definitionTypeComboBox' HorizontalAlignment='Stretch' MaxDropDownHeight='360'/>
            </StackPanel>
            <CheckBox Grid.Column='2' Name='definitionMultipleCheckBox' Content='Array' VerticalAlignment='Bottom'/>
        </Grid>
        <StackPanel Name='definitionRecordPanel' Spacing='4'>
            <TextBlock Text='Fields of the record (uint8, ipv4-address, string...):'/>
            <TextBox Name='definitionRecordTextBox'/>
        </StackPanel>
        <TextBlock Text='Description:'/>
        <TextBox Name='definitionDescriptionTextBox'/>
        <StackPanel Name='definitionDefaultPanel' Spacing='4'>
            <TextBlock Text='Default value (one a line):'/>
            <TextBox Name='definitionDefaultTextBox' AcceptsReturn='True' TextWrapping='NoWrap' Height='56'/>
        </StackPanel>
        <TextBlock Name='definitionErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='definitionOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='definitionCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The types of the values of an option, as Add-PSGPODhcpOptionDefinition takes them.
$script:PSGPODhcpDefinitionType = @('IPv4Address', 'String', 'UInt8', 'UInt16', 'UInt32', 'UInt64', 'Int8', 'Int16', 'Int32', 'Boolean', 'Fqdn', 'Binary', 'Encapsulated', 'IPv6Address', 'Record')

# The window of a definition, not shown: the console shows it owned by its window. $Definition:
# its properties; else a new definition of $DhcpServer. $OnSaved runs with the definition written.
function New-PSGPODhcpDefinitionWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer,
        [AllowNull()] [GPOToolsDhcpOptionDefinition]$Definition,
        [scriptblock]$OnSaved
    )

    $xaml = Get-PSGPODhcpDefinitionWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $behavior = Get-PSGPODhcpServerBehavior -DhcpServer $DhcpServer

    # The vendor classes of a server of Windows, its options defined apart.
    $vendors = [System.Collections.Generic.List[string]]::new()
    $vendors.Add('')
    if ($behavior -eq 'Windows') { foreach ($each in @($DhcpServer.ReadClasses())) { if ($each.Type -eq 'Vendor') { $vendors.Add($each.Name) } } }
    if ($Definition -and $Definition.VendorClass -and -not $vendors.Contains($Definition.VendorClass)) { $vendors.Add($Definition.VendorClass) }
    $state = @{ Window = $window; Ui = $ui; DhcpServer = $DhcpServer; Definition = $Definition; Vendors = $vendors; Behavior = $behavior; OnSaved = $OnSaved; Saved = $null }
    $window.Tag = $state

    $window.Title = if ($Definition) { Get-PSGPOText '{0} Properties' ('{0:000} {1}' -f $Definition.OptionId, (Get-PSGPOText $Definition.Name)) } else { Get-PSGPOText 'New Option Definition' }
    $ui.definitionTitleTextBlock.Text = $window.Title
    $ui.definitionServerTextBlock.Text = "$(Get-PSGPODhcpServerKindText -DhcpServer $DhcpServer) $($DhcpServer.Name)"
    $ui.definitionVendorComboBox.ItemsSource = @(foreach ($each in $vendors) { if ($each) { $each } else { Get-PSGPOText 'DHCP Standard Options' } })
    # Their names for Forms.json, the same in every language.
    $ui.definitionVendorComboBox.Tag = [string[]]@(foreach ($each in $vendors) { if ($each) { $each } else { 'DHCP Standard Options' } })
    $ui.definitionVendorPanel.IsVisible = $vendors.Count -gt 1
    $ui.definitionTypeComboBox.ItemsSource = $script:PSGPODhcpDefinitionType
    $ui.definitionDefaultPanel.IsVisible = $behavior -eq 'Windows'
    $ui.definitionRecordTextBox.Watermark = 'uint8, ipv4-address'
    if ($Definition) {
        $ui.definitionVendorComboBox.SelectedIndex = [Math]::Max(0, $vendors.IndexOf("$($Definition.VendorClass)"))
        $ui.definitionCodeUpDown.Value = [decimal]$Definition.OptionId
        $ui.definitionNameTextBox.Text = $Definition.Name
        $ui.definitionTypeComboBox.SelectedIndex = [Math]::Max(0, [array]::IndexOf($script:PSGPODhcpDefinitionType, $Definition.Type))
        $ui.definitionMultipleCheckBox.IsChecked = $Definition.Multiple
        $ui.definitionRecordTextBox.Text = @($Definition.RecordTypes) -join ', '
        $ui.definitionDescriptionTextBox.Text = $Definition.Description
        $ui.definitionDefaultTextBox.Text = @($Definition.DefaultValue) -join [Environment]::NewLine
        $ui.definitionVendorComboBox.IsEnabled = $ui.definitionCodeUpDown.IsEnabled = $ui.definitionTypeComboBox.IsEnabled = $ui.definitionMultipleCheckBox.IsEnabled = $ui.definitionRecordTextBox.IsEnabled = $false
    } else {
        $ui.definitionVendorComboBox.SelectedIndex = 0
        # The first code the administrator defines options from (RFC 3942): 224 and above.
        $used = @($DhcpServer.ReadOptionDefinitions() | Where-Object { -not $_.VendorClass } | ForEach-Object { $_.OptionId })
        $free = @(224..254 | Where-Object { $_ -notin $used })
        $ui.definitionCodeUpDown.Value = [decimal]$(if ($free.Count) { $free[0] } else { 224 })
        $ui.definitionTypeComboBox.SelectedIndex = [array]::IndexOf($script:PSGPODhcpDefinitionType, 'String')
    }
    Update-PSGPODhcpDefinitionWindowType -State $state
    $ui.definitionTypeComboBox.add_SelectionChanged({ param($control) Update-PSGPODhcpDefinitionWindowType -State (Get-PSGPOWindowState -Control $control) })
    if ($DhcpServer.IsReadOnly -or $DhcpServer.ReadOnlyParts -contains 'OptionDefinitions') {
        $ui.definitionOkButton.IsEnabled = $false
        $ui.definitionErrorTextBlock.Text = Get-PSGPOText 'The option definitions of {0} are read here, not changed ({1}).' $DhcpServer.Name $DhcpServer.Source
    }
    $ui.definitionOkButton.Add_Click({ param($control) Invoke-PSGPODhcpDefinitionWindowOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.definitionCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Opened({ param($opened) $null = $opened.Tag.Ui.definitionNameTextBox.Focus() })
    # The form as the domain wants it (Forms.json).
    $state.Form = Initialize-PSGPOForm -Name 'DhcpDefinition' -Directory $DhcpServer.Directory -Ui $ui -Action $(if ($Definition) { 'Edit' } else { 'New' }) -Window $window -ErrorBlock $ui.definitionErrorTextBlock
    $window
}

# The type chosen: the fields of a record asked for one (Kea).
function Update-PSGPODhcpDefinitionWindowType {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The controls of a window.')]
    param([Parameter(Mandatory)] [hashtable]$State)

    $type = $State.Ui.definitionTypeComboBox.SelectedItem
    $State.Ui.definitionRecordPanel.IsVisible = $type -eq 'Record'
}

# OK: the definition made or changed on its server; a refusal said in the window.
function Invoke-PSGPODhcpDefinitionWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.definitionErrorTextBlock.Text = ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.definitionErrorTextBlock.Text = $problem; return }
    $name = "$($ui.definitionNameTextBox.Text)".Trim()
    $common = @{ Name = $name; Description = "$($ui.definitionDescriptionTextBox.Text)".Trim(); PassThru = $true; ErrorAction = 'Stop'; Confirm = $false }
    if ($State.Behavior -eq 'Windows') { $common.DefaultValue = [string[]]@("$($ui.definitionDefaultTextBox.Text)" -split '[\r\n]+' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
    try {
        if (-not $name) { throw (Get-PSGPOText 'The name of the option is required.') }
        if ($State.Definition) {
            $State.Saved = Set-PSGPODhcpOptionDefinition -Definition $State.Definition @common
        } else {
            $type = "$($ui.definitionTypeComboBox.SelectedItem)"
            $vendor = $State.Vendors[[Math]::Max(0, $ui.definitionVendorComboBox.SelectedIndex)]
            if ($vendor) { $common.VendorClass = $vendor }
            if ($type -eq 'Record') { $common.RecordType = [string[]]@("$($ui.definitionRecordTextBox.Text)" -split '[\s,;]+' | Where-Object { $_ }) }
            if (-not @($common.DefaultValue).Count) { $common.Remove('DefaultValue') }
            $code = if ($null -ne $ui.definitionCodeUpDown.Value) { [int]$ui.definitionCodeUpDown.Value } else { 0 }
            $State.Saved = Add-PSGPODhcpOptionDefinition -DhcpServer $State.DhcpServer -OptionId $code -Type $type -Multiple:([bool]$ui.definitionMultipleCheckBox.IsChecked) @common
        }
    } catch {
        $ui.definitionErrorTextBlock.Text = Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'DHCP' -Message "The definition of the option $name of $($State.DhcpServer.Name) is not saved." -ErrorRecord $_
        return
    }
    if ($State.OnSaved -and $State.Saved) { & $State.OnSaved $State.Saved }
    $State.Window.Close()
}
