<#
    The window New Object of the Directory Editor, as the one of ADSI Edit: the class of the new
    entry (those the account may create below its parent, allowedChildClassesEffective), the value
    of its RDN, and the attributes its class must have (mustContain, systemMustContain of the class
    and of those it derives from). OK creates it (New-PSGPODirectoryEditorEntry), then runs what
    the console gave ($OnCreated, with the DN of the new entry); a refusal is said in the window,
    which stays open.
#>

function Get-PSGPODirectoryEntryWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='New Object'
        Width='540' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DirectoryEntryWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='10'>
        <Grid ColumnDefinitions='Auto,*'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.add}' Width='28' Height='28' Margin='0,0,14,0' VerticalAlignment='Top'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Text='Create in:' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}'/>
                <TextBlock Name='newEntryParentTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <TextBlock Text='Class:' Foreground='{DynamicResource TextBrush}'/>
        <ComboBox Name='newEntryClassComboBox' HorizontalAlignment='Stretch' MaxDropDownHeight='320'/>
        <TextBlock Name='newEntryNameLabel' Text='Value:' Foreground='{DynamicResource TextBrush}'/>
        <TextBox Name='newEntryNameTextBox'/>
        <!-- The attributes the class must have, one box each -->
        <StackPanel Name='newEntryAttributePanel' Spacing='6'/>
        <TextBlock Name='newEntryErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C' IsVisible='False'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='newEntryOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='newEntryCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window New Object below $Parent, not shown: the console shows it owned by its window.
function New-PSGPODirectoryEntryWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Parent,
        [Parameter(Mandatory)] [scriptblock]$OnCreated,
        # Given to $OnCreated after the DN: what it acts on (it is no closure)
        [object]$Context
    )

    $xaml = Get-PSGPODirectoryEntryWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $ui.newEntryParentTextBlock.Text = $Parent
    # The state in the Tag of the window and of its controls: their handlers find it there.
    $state = @{ Window = $window; Ui = $ui; Directory = $Directory; Parent = $Parent; OnCreated = $OnCreated; Context = $Context; Mandatory = $null; Boxes = [ordered]@{}; Done = $false }
    $window.Tag = $state
    foreach ($name in 'newEntryClassComboBox', 'newEntryOkButton', 'newEntryCancelButton') { $ui[$name].Tag = $state }
    $classes = @()
    try { $classes = @(Get-PSGPODirectoryEntryChildClass -Directory $Directory -Parent $Parent) }
    catch { Show-PSGPODirectoryEntryWindowError -State $state -Text (Get-PSGPOText 'The classes that can be created here cannot be read: {0}' $_.Exception.GetBaseException().Message) }
    $ui.newEntryClassComboBox.ItemsSource = [string[]]$classes
    if (-not $classes.Count) {
        $ui.newEntryOkButton.IsEnabled = $false
        if (-not $ui.newEntryErrorTextBlock.IsVisible) { Show-PSGPODirectoryEntryWindowError -State $state -Text (Get-PSGPOText 'The account may create no entry here.') }
    }
    $ui.newEntryClassComboBox.add_SelectionChanged({ param($control) Update-PSGPODirectoryEntryWindowClass -State $control.Tag })
    $ui.newEntryOkButton.Add_Click({ param($control) Invoke-PSGPODirectoryEntryWindowOk -State $control.Tag })
    $ui.newEntryCancelButton.Add_Click({ param($control) $control.Tag.Window.Close() })
    if ($classes.Count) { $ui.newEntryClassComboBox.SelectedItem = $(if ($classes -contains 'container') { 'container' } else { $classes[0] }) }
    # The form as the domain wants it (Forms.json).
    $state.Form = Initialize-PSGPOForm -Name 'NewDirectoryEntry' -Directory $Directory -Ui $ui -Window $window -Container $Parent -ErrorBlock $ui.newEntryErrorTextBlock
    $window
}

# Why not, under the boxes.
function Show-PSGPODirectoryEntryWindowError {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [AllowEmptyString()] [string]$Text)

    $State.Ui.newEntryErrorTextBlock.Text = $Text
    $State.Ui.newEntryErrorTextBlock.IsVisible = [bool]$Text
}

# The class chosen: the attribute of its RDN, a box for each attribute it must have.
function Update-PSGPODirectoryEntryWindowClass {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.newEntryAttributePanel.Children.Clear()
    $State.Boxes = [ordered]@{}
    $State.Mandatory = $null
    Show-PSGPODirectoryEntryWindowError -State $State -Text ''
    $class = "$($ui.newEntryClassComboBox.SelectedItem)"
    if (-not $class) { return }
    try {
        $State.Mandatory = Get-PSGPODirectoryEntryMandatory -Directory $State.Directory -ObjectClass $class
    } catch {
        Show-PSGPODirectoryEntryWindowError -State $State -Text (Get-PSGPOText 'The class {0} cannot be read: {1}' $class $_.Exception.GetBaseException().Message)
        return
    }
    $ui.newEntryNameLabel.Text = Get-PSGPOText 'Value of {0}:' $State.Mandatory.RdnAttribute
    foreach ($attribute in $State.Mandatory.Attributes) {
        $label = [Avalonia.Controls.TextBlock]::new()
        $label.Text = Get-PSGPOText 'Value of {0}:' $attribute
        $box = [Avalonia.Controls.TextBox]::new()
        $box.Tag = $attribute
        $ui.newEntryAttributePanel.Children.Add($label)
        $ui.newEntryAttributePanel.Children.Add($box)
        $State.Boxes[$attribute] = $box
    }
}

# OK: the entry created, then what the console gave; closed once it is done, open with why not.
function Invoke-PSGPODirectoryEntryWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    Show-PSGPODirectoryEntryWindowError -State $State -Text ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { Show-PSGPODirectoryEntryWindowError -State $State -Text $problem; return }
    $attributes = @{}
    foreach ($name in $State.Boxes.Keys) { $attributes[$name] = "$($State.Boxes[$name].Text)" }
    try {
        $dn = New-PSGPODirectoryEditorEntry -Directory $State.Directory -Parent $State.Parent -ObjectClass "$($State.Ui.newEntryClassComboBox.SelectedItem)" -Name "$($State.Ui.newEntryNameTextBox.Text)" -Attributes $attributes
        & $State.OnCreated $dn $State.Context
    } catch {
        Show-PSGPODirectoryEntryWindowError -State $State -Text (Get-PSGPOText 'Not created: {0}' $_.Exception.GetBaseException().Message)
        Write-PSGPOLogEntry -Level Error -Source 'DirectoryEditor' -Message "The new entry below $($State.Parent) is refused." -ErrorRecord $_
        return
    }
    $State.Done = $true
    $State.Window.Close()
}
