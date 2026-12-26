<#
    The window Select of the console of the users and computers, as Select Groups and Select Users,
    Contacts, Computers, or Groups of Active Directory Users and Computers: the objects of the domain
    whose name begins with the text (FindObjects: ambiguous name resolution), of the types asked,
    the first 200, several chosen. OK gives them to what the console gave (OnAccept); a refusal is
    said in the window, which stays open; else it closes.
#>

function Get-PSGPOSelectObjectWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Select'
        Width='780' Height='540' MinWidth='520' MinHeight='360'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='SelectObjectWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,Auto,*,Auto,Auto' Margin='20'>
        <TextBlock Grid.Row='0' Name='selectMessageTextBlock' TextWrapping='Wrap' Margin='0,0,0,10' Foreground='{DynamicResource TextBrush}'/>
        <Grid Grid.Row='1' ColumnDefinitions='*,Auto' Margin='0,0,0,10'>
            <TextBox Grid.Column='0' Name='selectSearchTextBox' Watermark='Enter the beginning of a name'/>
            <Button Grid.Column='1' Name='selectFindButton' Margin='8,0,0,0'>
                <StackPanel Orientation='Horizontal' Spacing='8'>
                    <PathIcon Data='{StaticResource Icon.search}'/>
                    <TextBlock Text='Find Now' VerticalAlignment='Center'/>
                </StackPanel>
            </Button>
        </Grid>
        <DataGrid Grid.Row='2' Name='selectGrid' IsReadOnly='True' SelectionMode='Extended' GridLinesVisibility='Horizontal'
                  HeadersVisibility='Column' RowHeight='28' FontSize='12'>
            <DataGrid.Columns>
                <DataGridTemplateColumn Header='Name' Width='2*' SortMemberPath='Name'>
                    <DataGridTemplateColumn.CellTemplate>
                        <DataTemplate>
                            <StackPanel Orientation='Horizontal' Spacing='8' Margin='8,0' VerticalAlignment='Center'>
                                <PathIcon Data='{Binding IconData}' Foreground='{Binding IconBrush}'/>
                                <TextBlock Text='{Binding Name}' VerticalAlignment='Center'/>
                            </StackPanel>
                        </DataTemplate>
                    </DataGridTemplateColumn.CellTemplate>
                </DataGridTemplateColumn>
                <DataGridTextColumn Header='Type' Binding='{Binding Type}' Width='1.6*'/>
                <DataGridTextColumn Header='Folder' Binding='{Binding Folder}' Width='2*'/>
            </DataGrid.Columns>
        </DataGrid>
        <TextBlock Grid.Row='3' Name='selectStatusTextBlock' TextWrapping='Wrap' Margin='0,8,0,0' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <StackPanel Grid.Row='4' Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,12,0,0'>
            <Button Name='selectOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='selectCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </Grid>
</Window>
"@
}

# The window Select of the objects of $Type (User, Group, Computer, Contact) of $Directory, not
# shown: its owner shows it. $OnAccept runs with the objects chosen and $Context (what it acts on:
# it is no closure) once OK is clicked; what it throws is said. The objects of the domain are
# listed at once.
function New-PSGPOSelectObjectWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [ValidateSet('User', 'Group', 'Computer', 'Contact')] [string[]]$Type,
        [Parameter(Mandatory)] [string]$Title,
        [Parameter(Mandatory)] [string]$Message,
        [Parameter(Mandatory)] [scriptblock]$OnAccept,
        [object]$Context
    )

    $xaml = Get-PSGPOSelectObjectWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $window.Title = $Title
    $ui.selectMessageTextBlock.Text = $Message
    # The state in the Tag of the window and of its controls with a handler (no closure).
    $state = @{ Window = $window; Ui = $ui; Directory = $Directory; Type = [string[]]$Type; OnAccept = $OnAccept; Context = $Context; Done = $false }
    $window.Tag = $state
    foreach ($name in 'selectSearchTextBox', 'selectFindButton', 'selectOkButton', 'selectCancelButton', 'selectGrid') { $ui[$name].Tag = $state }
    $ui.selectFindButton.Add_Click({ param($control) Invoke-PSGPOSelectObjectFind -State $control.Tag })
    $ui.selectSearchTextBox.add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::Enter) { $e.Handled = $true; Invoke-PSGPOSelectObjectFind -State $control.Tag }
        })
    $ui.selectGrid.add_DoubleTapped({ param($control) Invoke-PSGPOSelectObjectOk -State $control.Tag })
    $ui.selectOkButton.Add_Click({ param($control) Invoke-PSGPOSelectObjectOk -State $control.Tag })
    $ui.selectCancelButton.Add_Click({ param($control) $control.Tag.Window.Close() })
    $window.add_Opened({ param($opened) $null = $opened.Tag.Ui.selectSearchTextBox.Focus() })
    Invoke-PSGPOSelectObjectFind -State $state
    $window
}

# The objects of the domain whose name begins with the text of the window, the first 200, listed.
function Invoke-PSGPOSelectObjectFind {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $text = "$($ui.selectSearchTextBox.Text)".Trim()
    try {
        $found = @($State.Directory.FindObjects($State.Directory.Domain.DistinguishedName, $text, $State.Type, $false, 200))
    } catch {
        $ui.selectGrid.ItemsSource = $null
        $ui.selectStatusTextBlock.Text = Get-PSGPOText 'The search cannot be made: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The search of '$text' cannot be made." -ErrorRecord $_
        return
    }
    $ui.selectGrid.ItemsSource = [object[]]@(New-PSGPOObjectRow -Object $found -DomainName $State.Directory.DomainName)
    $ui.selectStatusTextBlock.Text = if ($found.Count -ge 200) { Get-PSGPOText 'The first {0} objects found: type the beginning of a name.' 200 } else { Get-PSGPOText '{0} object(s) found' $found.Count }
}

# OK: the objects chosen given to what the console gave; closed once it is done, open with why not.
function Invoke-PSGPOSelectObjectOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $chosen = @($ui.selectGrid.SelectedItems | Where-Object { $_ -is [AvaloniaObjectRow] } | ForEach-Object { $_.Item })
    if (-not $chosen.Count) {
        $ui.selectStatusTextBlock.Text = Get-PSGPOText 'Select one or more objects in the list.'
        return
    }
    try {
        & $State.OnAccept $chosen $State.Context
    } catch {
        $ui.selectStatusTextBlock.Text = $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message 'The objects chosen are refused.' -ErrorRecord $_
        return
    }
    $State.Done = $true
    $State.Window.Close()
}
