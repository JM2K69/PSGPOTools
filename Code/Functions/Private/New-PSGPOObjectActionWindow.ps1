<#
    The small windows of the actions of the console of the users and computers, as those of Active
    Directory Users and Computers: a question to confirm (Delete: Yes, No), a new name (Rename), a
    container to choose in the tree of the domain (Move). OK runs what the console gave (OnAccept,
    with the answer: $true, the name, the DN of the container); a refusal is said in the window,
    which stays open; else it closes.
#>

function Get-PSGPOObjectActionWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Active Directory Users and Computers'
        Width='480' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='ObjectActionWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='10'>
        <Grid ColumnDefinitions='Auto,*'>
            <PathIcon Grid.Column='0' Name='actionIcon' Width='28' Height='28' Margin='0,0,14,0' VerticalAlignment='Top'/>
            <TextBlock Grid.Column='1' Name='actionMessageTextBlock' TextWrapping='Wrap' VerticalAlignment='Center' Foreground='{DynamicResource TextBrush}'/>
        </Grid>
        <CheckBox Name='actionOptionCheckBox' IsVisible='False'><TextBlock Name='actionOptionTextBlock' TextWrapping='Wrap'/></CheckBox>
        <TextBox Name='actionNameTextBox' IsVisible='False'/>
        <Border Name='actionTreeBorder' IsVisible='False' Height='320' BorderBrush='{DynamicResource BorderBrush}' BorderThickness='1' CornerRadius='4'>
            <TreeView Name='actionTreeView' Margin='4' ScrollViewer.HorizontalScrollBarVisibility='Disabled'>
                <TreeView.Styles>
                    <Style Selector='TreeViewItem'>
                        <Setter Property='IsExpanded' Value='{Binding IsExpanded, Mode=TwoWay}'/>
                    </Style>
                </TreeView.Styles>
                <TreeView.ItemTemplate>
                    <TreeDataTemplate ItemsSource='{Binding Children}'>
                        <Grid ColumnDefinitions='Auto,*'>
                            <PathIcon Grid.Column='0' Data='{Binding IconData}' Foreground='{Binding IconBrush}' VerticalAlignment='Center' Margin='0,0,6,0'/>
                            <TextBlock Grid.Column='1' Text='{Binding Header}' TextTrimming='CharacterEllipsis'/>
                        </Grid>
                    </TreeDataTemplate>
                </TreeView.ItemTemplate>
            </TreeView>
        </Border>
        <TextBlock Name='actionErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C' IsVisible='False'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='actionOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='actionCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window of an action, not shown: the console shows it owned by its window. Confirm: the
# message, Yes and No, and a box to check ($Option: the answer then says Confirmed and Option); Rename: the name to change ($Name); Move: the tree of $Directory to choose a
# container in. $OnAccept runs with the answer once OK is clicked; what it throws is said.
function New-PSGPOObjectActionWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [ValidateSet('Confirm', 'Rename', 'Move')] [string]$Kind,
        [Parameter(Mandatory)] [string]$Message,
        [string]$Title,
        [string]$Icon = 'info',
        [string]$Name,
        [GPOToolsDirectory]$Directory,
        [switch]$Advanced,
        # Confirm: a box to check, said in the answer ($OptionChecked: checked at first)
        [string]$Option,
        [bool]$OptionChecked,
        [Parameter(Mandatory)] [scriptblock]$OnAccept,
        # Given to $OnAccept after the answer: what it acts on (it is no closure)
        [object]$Context,
        # A rename of Forms.json (RenameObject): the object renamed
        [string]$FormName,
        [string]$DistinguishedName
    )

    $xaml = Get-PSGPOObjectActionWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    if ($Title) { $window.Title = $Title }
    $ui.actionMessageTextBlock.Text = $Message
    $ui.actionIcon.Data = [Avalonia.Media.Geometry]::Parse((Get-PSGPOIconData -Name $Icon))
    if ($script:PSGPOIconBrush.ContainsKey($Icon)) { $ui.actionIcon.Foreground = [Avalonia.Media.Brush]::Parse($script:PSGPOIconBrush[$Icon]) }
    switch ($Kind) {
        'Confirm' {
            $ui.actionOkButton.Content = Get-PSGPOText 'Yes'
            $ui.actionCancelButton.Content = Get-PSGPOText 'No'
            if ($Option) {
                $ui.actionOptionCheckBox.IsVisible = $true
                $ui.actionOptionTextBlock.Text = $Option
                $ui.actionOptionCheckBox.IsChecked = $OptionChecked
            }
        }
        'Rename' {
            $ui.actionNameTextBox.IsVisible = $true
            $ui.actionNameTextBox.Text = $Name
        }
        'Move' {
            $ui.actionTreeBorder.IsVisible = $true
            $root = New-PSGPOContainerTree -Directory $Directory -Advanced:$Advanced
            $ui.actionTreeView.ItemsSource = @($root)
            $ui.actionTreeView.SelectedItem = $root
        }
    }
    # The state in the Tag of the window and of its buttons: their handlers find it there (no
    # closure: it would not see the functions of the module).
    $state = @{ Window = $window; Ui = $ui; Kind = $Kind; OnAccept = $OnAccept; Context = $Context; Done = $false }
    $window.Tag = $state
    $ui.actionOkButton.Tag = $state
    $ui.actionCancelButton.Tag = $state
    $ui.actionOkButton.Add_Click({ param($control) Invoke-PSGPOObjectActionOk -State $control.Tag })
    $ui.actionCancelButton.Add_Click({ param($control) $control.Tag.Window.Close() })
    if ($Kind -eq 'Rename') {
        $window.add_Opened({
                param($opened)
                $box = $opened.Tag.Ui.actionNameTextBox
                $null = $box.Focus()
                $box.SelectAll()
            })
    }
    # The form as the domain wants it (Forms.json).
    if ($FormName) { $state.Form = Initialize-PSGPOForm -Name $FormName -Directory $Directory -Ui $ui -Action Edit -Window $window -DistinguishedName $DistinguishedName -ErrorBlock $ui.actionErrorTextBlock }
    $window
}

# OK: the answer of the window to what the console gave; closed once it is done, open with why not.
function Invoke-PSGPOObjectActionOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.actionErrorTextBlock.IsVisible = $false
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.actionErrorTextBlock.Text = $problem; $ui.actionErrorTextBlock.IsVisible = $true; return }
    $answer = switch ($State.Kind) {
        'Confirm' { if ($ui.actionOptionCheckBox.IsVisible) { [pscustomobject]@{ Confirmed = $true; Option = [bool]$ui.actionOptionCheckBox.IsChecked } } else { $true } }
        'Rename' { "$($ui.actionNameTextBox.Text)".Trim() }
        'Move' { if ($ui.actionTreeView.SelectedItem) { $ui.actionTreeView.SelectedItem.Tag.DistinguishedName } }
    }
    if (-not $answer) {
        $ui.actionErrorTextBlock.Text = Get-PSGPOText $(if ($State.Kind -eq 'Move') { 'Select the container to move it to.' } else { 'Type the new name.' })
        $ui.actionErrorTextBlock.IsVisible = $true
        return
    }
    try {
        & $State.OnAccept $answer $State.Context
    } catch {
        $ui.actionErrorTextBlock.Text = $_.Exception.GetBaseException().Message
        $ui.actionErrorTextBlock.IsVisible = $true
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "$($State.Kind) refused." -ErrorRecord $_
        return
    }
    $State.Done = $true
    $State.Window.Close()
}
