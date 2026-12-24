<#
    The window of an attribute of the page Attributes of the properties of an object, as the editors
    of the Attribute Editor of Active Directory Users and Computers: one value (String Attribute
    Editor: its value, Clear) or several (Multi-valued String Editor: Add, Remove). OK checks the
    values against the syntax of the attribute (Test-PSGPOAttributeValue), then gives them to what
    the window of the properties said (it writes them through the directory); a refusal is said in
    the window, which stays open.
#>

function Get-PSGPOAttributeEditorXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='String Attribute Editor' Width='520' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='AttributeEditorWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <TextBlock Name='editorAttributeTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
        <TextBlock Name='editorSyntaxTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <StackPanel Name='editorSinglePanel' Spacing='6'>
            <TextBlock Text='Value:'/>
            <Grid ColumnDefinitions='*,Auto'>
                <TextBox Grid.Column='0' Name='editorValueTextBox'/>
                <Button Grid.Column='1' Name='editorClearButton' Content='Clear' Margin='8,0,0,0' MinWidth='80' HorizontalContentAlignment='Center'/>
            </Grid>
        </StackPanel>
        <StackPanel Name='editorMultiPanel' Spacing='6'>
            <TextBlock Text='Value to add:'/>
            <Grid ColumnDefinitions='*,Auto'>
                <TextBox Grid.Column='0' Name='editorAddTextBox'/>
                <Button Grid.Column='1' Name='editorAddButton' Content='Add' Margin='8,0,0,0' MinWidth='80' HorizontalContentAlignment='Center'/>
            </Grid>
            <TextBlock Text='Values:'/>
            <Grid ColumnDefinitions='*,Auto'>
                <ListBox Grid.Column='0' Name='editorValuesList' Height='160' SelectionMode='Multiple'/>
                <Button Grid.Column='1' Name='editorRemoveButton' Content='Remove' Margin='8,0,0,0' MinWidth='80' VerticalAlignment='Top' HorizontalContentAlignment='Center'/>
            </Grid>
        </StackPanel>
        <TextBlock Name='editorErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='editorOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='editorCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window of $Schema (Get-PSGPOAttributeSchema) with its values, not shown: the window of the
# properties shows it owned by it. $OnAccept runs with the values (none: cleared) and $Context; what
# it throws is said in the window.
function New-PSGPOAttributeEditorWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [hashtable]$Schema,
        [AllowEmptyCollection()] [string[]]$Value = @(),
        [Parameter(Mandatory)] [scriptblock]$OnAccept,
        [object]$Context
    )

    $xaml = Get-PSGPOAttributeEditorXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $single = [bool]$Schema.IsSingleValued
    $state = @{ Window = $window; Ui = $ui; Schema = $Schema; Single = $single; Values = [System.Collections.Generic.List[string]]::new(); OnAccept = $OnAccept; Context = $Context; Done = $false }
    foreach ($each in $Value) { if ("$each" -ne '') { $state.Values.Add("$each") } }
    $window.Tag = $state
    $window.Title = Get-PSGPOText $(if ($single) { 'String Attribute Editor' } else { 'Multi-valued String Editor' })
    $ui.editorAttributeTextBlock.Text = Get-PSGPOText 'Attribute: {0}' $Schema.Name
    $ui.editorSyntaxTextBlock.Text = Get-PSGPOText $(switch ($Schema.Syntax) {
            '2.5.5.1' { 'A distinguished name: CN=...,OU=...,DC=...' }
            '2.5.5.8' { 'TRUE or FALSE' }
            '2.5.5.9' { 'A number' }
            '2.5.5.16' { 'A number (a time: its FILETIME, 0: never)' }
            '2.5.5.11' { 'A generalized time: 20261127103000.0Z' }
            default { 'A text' }
        })
    $ui.editorSinglePanel.IsVisible = $single
    $ui.editorMultiPanel.IsVisible = -not $single
    if ($single) { $ui.editorValueTextBox.Text = if ($state.Values.Count) { $state.Values[0] } else { '' } }
    else { $ui.editorValuesList.ItemsSource = [string[]]$state.Values.ToArray() }

    $ui.editorClearButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag.Ui.editorValueTextBox.Text = '' })
    $ui.editorAddButton.Add_Click({ param($control) Add-PSGPOAttributeEditorValue -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.editorAddTextBox.add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::Enter) { Add-PSGPOAttributeEditorValue -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag); $e.Handled = $true }
        })
    $ui.editorRemoveButton.Add_Click({
            param($control)
            $current = [Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag
            foreach ($each in @($current.Ui.editorValuesList.SelectedItems)) { [void]$current.Values.Remove("$each") }
            $current.Ui.editorValuesList.ItemsSource = [string[]]$current.Values.ToArray()
        })
    $ui.editorOkButton.Add_Click({ param($control) Invoke-PSGPOAttributeEditorOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.editorCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Opened({
            param($opened)
            $box = if ($opened.Tag.Single) { $opened.Tag.Ui.editorValueTextBox } else { $opened.Tag.Ui.editorAddTextBox }
            $null = $box.Focus()
        })
    $window
}

# Add of the editor of several values: the value typed, once.
function Add-PSGPOAttributeEditorValue {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $typed = "$($State.Ui.editorAddTextBox.Text)".Trim()
    if (-not $typed) { return }
    if (-not @($State.Values | Where-Object { [string]::Equals($_, $typed, [System.StringComparison]::OrdinalIgnoreCase) }).Count) { $State.Values.Add($typed) }
    $State.Ui.editorAddTextBox.Text = ''
    $State.Ui.editorValuesList.ItemsSource = [string[]]$State.Values.ToArray()
}

# OK: the values checked against the syntax of the attribute, then written; a refusal said.
function Invoke-PSGPOAttributeEditorOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.editorErrorTextBlock.Text = ''
    # A value typed in Value to add and not added yet counts, as in dsa.msc.
    if (-not $State.Single) { Add-PSGPOAttributeEditorValue -State $State }
    $values = if ($State.Single) { [string[]]@("$($ui.editorValueTextBox.Text)".Trim() | Where-Object { $_ }) } else { [string[]]$State.Values.ToArray() }
    $problem = Test-PSGPOAttributeValue -Schema $State.Schema -Value $values
    if ($problem) { $ui.editorErrorTextBlock.Text = $problem; return }
    try {
        & $State.OnAccept $values $State.Context
    } catch {
        $ui.editorErrorTextBlock.Text = $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The attribute $($State.Schema.Name) is not changed." -ErrorRecord $_
        return
    }
    $State.Done = $true
    $State.Window.Close()
}
