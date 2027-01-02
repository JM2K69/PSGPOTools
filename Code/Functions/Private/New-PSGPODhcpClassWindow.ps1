<#
    The window of a class of clients of a DHCP server of Windows, as Define User Classes and Define
    Vendor Classes of the DHCP console of Windows: its name, whether it is a user class (what a
    client sends as option 77) or a vendor class (option 60), its description and what its clients
    send, as text or in hexadecimal. Its name and kind stay. OK writes it (Add-PSGPODhcpClass,
    Set-PSGPODhcpClass: the add-ons, the audit log); the window stays open with the reason when it
    is refused.
#>

function Get-PSGPODhcpClassWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='New Class' Width='520' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DhcpClassWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,8'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.people}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#107C10'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='classTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='classServerTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <Grid ColumnDefinitions='*,12,*'>
            <StackPanel Grid.Column='0' Spacing='4'>
                <TextBlock Text='Display name:'/>
                <TextBox Name='classNameTextBox'/>
            </StackPanel>
            <StackPanel Grid.Column='2' Spacing='4'>
                <TextBlock Text='Type:'/>
                <ComboBox Name='classTypeComboBox' HorizontalAlignment='Stretch'/>
            </StackPanel>
        </Grid>
        <TextBlock Text='Description:'/>
        <TextBox Name='classDescriptionTextBox'/>
        <Grid ColumnDefinitions='*,12,160'>
            <StackPanel Grid.Column='0' Spacing='4'>
                <TextBlock Text='ID (what its clients send):'/>
                <TextBox Name='classDataTextBox'/>
            </StackPanel>
            <StackPanel Grid.Column='2' Spacing='4'>
                <TextBlock Text='As:'/>
                <ComboBox Name='classFormatComboBox' HorizontalAlignment='Stretch'/>
            </StackPanel>
        </Grid>
        <TextBlock Name='classHexTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <TextBlock Name='classErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='classOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='classCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window of a class, not shown: the console shows it owned by its window. $Class: its
# properties; else a new class of $DhcpServer. $OnSaved runs with the class written.
function New-PSGPODhcpClassWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer,
        [AllowNull()] [GPOToolsDhcpClass]$Class,
        [scriptblock]$OnSaved
    )

    $xaml = Get-PSGPODhcpClassWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml

    $state = @{ Window = $window; Ui = $ui; DhcpServer = $DhcpServer; Class = $Class; OnSaved = $OnSaved; Saved = $null }
    $window.Tag = $state

    $window.Title = if ($Class) { Get-PSGPOText '{0} Properties' $Class.Name } else { Get-PSGPOText 'New Class' }
    $ui.classTitleTextBlock.Text = $window.Title
    $ui.classServerTextBlock.Text = "$(Get-PSGPODhcpServerKindText -DhcpServer $DhcpServer) $($DhcpServer.Name)"
    $ui.classTypeComboBox.ItemsSource = @((Get-PSGPOText 'User class'), (Get-PSGPOText 'Vendor class'))
    $ui.classFormatComboBox.ItemsSource = @((Get-PSGPOText 'Text (ASCII)'), (Get-PSGPOText 'Hexadecimal'))
    if ($Class) {
        $ui.classNameTextBox.Text = $Class.Name
        $ui.classTypeComboBox.SelectedIndex = if ($Class.Type -eq 'Vendor') { 1 } else { 0 }
        $ui.classDescriptionTextBox.Text = $Class.Description
        $ui.classFormatComboBox.SelectedIndex = if ($Class.Data) { 0 } else { 1 }
        $ui.classDataTextBox.Text = if ($Class.Data) { $Class.Data } else { $Class.DataHex }
        $ui.classHexTextBlock.Text = Get-PSGPOText 'In hexadecimal: {0}' $Class.DataHex
        $ui.classNameTextBox.IsEnabled = $ui.classTypeComboBox.IsEnabled = $false
    } else {
        $ui.classTypeComboBox.SelectedIndex = 0
        $ui.classFormatComboBox.SelectedIndex = 0
    }
    if ($DhcpServer.IsReadOnly -or $DhcpServer.ReadOnlyParts -contains 'Classes') {
        $ui.classOkButton.IsEnabled = $false
        $ui.classErrorTextBlock.Text = Get-PSGPOText 'The classes of {0} are read here, not changed ({1}).' $DhcpServer.Name $DhcpServer.Source
    }
    $ui.classOkButton.Add_Click({ param($control) Invoke-PSGPODhcpClassWindowOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.classCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Opened({ param($opened) $null = $opened.Tag.Ui.classNameTextBox.Focus() })
    # The form as the domain wants it (Forms.json).
    $state.Form = Initialize-PSGPOForm -Name 'DhcpClass' -Directory $DhcpServer.Directory -Ui $ui -Action $(if ($Class) { 'Edit' } else { 'New' }) -Window $window -ErrorBlock $ui.classErrorTextBlock
    $window
}

# OK: the class made or changed on its server; a refusal said in the window.
function Invoke-PSGPODhcpClassWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.classErrorTextBlock.Text = ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.classErrorTextBlock.Text = $problem; return }
    $name = "$($ui.classNameTextBox.Text)".Trim()
    $data = "$($ui.classDataTextBox.Text)".Trim()
    $common = @{ Description = "$($ui.classDescriptionTextBox.Text)".Trim(); PassThru = $true; ErrorAction = 'Stop'; Confirm = $false }
    if ($ui.classFormatComboBox.SelectedIndex -eq 1) { $common.DataHex = $data } else { $common.Data = $data }
    try {
        if (-not $data) { throw (Get-PSGPOText 'Give what the clients of the class send.') }
        if ($State.Class) {
            $State.Saved = Set-PSGPODhcpClass -Class $State.Class @common
        } else {
            if (-not $name) { throw (Get-PSGPOText 'The name of the class is required.') }
            $type = if ($ui.classTypeComboBox.SelectedIndex -eq 1) { 'Vendor' } else { 'User' }
            $State.Saved = Add-PSGPODhcpClass -DhcpServer $State.DhcpServer -Name $name -Type $type @common
        }
    } catch {
        $ui.classErrorTextBlock.Text = Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'DHCP' -Message "The class $name of $($State.DhcpServer.Name) is not saved." -ErrorRecord $_
        return
    }
    if ($State.OnSaved -and $State.Saved) { & $State.OnSaved $State.Saved }
    $State.Window.Close()
}
