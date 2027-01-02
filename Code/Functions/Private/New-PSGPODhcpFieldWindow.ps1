<#
    A small window of the console of the DHCP that asks one or two values: the start and end of a
    new exclusion range, the DNS name and the address of a DHCP server to authorize, the user and
    the password of the API of Kea or the key of OMAPI (the secret is typed by the user, kept for
    the session only). OK runs what the console gave with the values; a refusal is said in the
    window, which stays open; else it closes.
#>

function Get-PSGPODhcpFieldWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='DHCP' Width='480' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DhcpFieldWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,4'>
            <PathIcon Grid.Column='0' Name='fieldIcon' Width='28' Height='28' Margin='0,0,14,0' VerticalAlignment='Top'/>
            <TextBlock Grid.Column='1' Name='fieldMessageTextBlock' TextWrapping='Wrap' VerticalAlignment='Center' Foreground='{DynamicResource TextBrush}'/>
        </Grid>
        <TextBlock Name='fieldFirstTextBlock'/>
        <TextBox Name='fieldFirstTextBox'/>
        <TextBlock Name='fieldSecondTextBlock'/>
        <TextBox Name='fieldSecondTextBox'/>
        <TextBlock Name='fieldErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='fieldOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='fieldCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window, not shown: the console shows it owned by its window. $Field: one or two hashtables
# (Label, Text, Watermark, Secret: typed hidden). $OnAccept runs with the values typed (strings; a
# Secret field as a SecureString) and $Context; what it throws is said.
function New-PSGPODhcpFieldWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Title,
        [Parameter(Mandatory)] [string]$Message,
        [string]$Icon = 'info',
        [Parameter(Mandatory)] [ValidateCount(1, 2)] [hashtable[]]$Field,
        [Parameter(Mandatory)] [scriptblock]$OnAccept,
        [object]$Context,
        # The form of Forms.json it is (DhcpExclusion...), and the directory that has it
        [string]$FormName,
        [AllowNull()] [GPOToolsDirectory]$Directory
    )

    $xaml = Get-PSGPODhcpFieldWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $window.Title = $Title
    $ui.fieldMessageTextBlock.Text = $Message
    $ui.fieldIcon.Data = [Avalonia.Media.Geometry]::Parse((Get-PSGPOIconData -Name $Icon))
    if ($script:PSGPOIconBrush.ContainsKey($Icon)) { $ui.fieldIcon.Foreground = [Avalonia.Media.Brush]::Parse($script:PSGPOIconBrush[$Icon]) }
    $boxes = @($ui.fieldFirstTextBox, $ui.fieldSecondTextBox)
    $labels = @($ui.fieldFirstTextBlock, $ui.fieldSecondTextBlock)
    for ($index = 0; $index -lt 2; $index++) {
        $each = if ($index -lt $Field.Count) { $Field[$index] }
        $boxes[$index].IsVisible = $labels[$index].IsVisible = [bool]$each
        if (-not $each) { continue }
        $labels[$index].Text = $each.Label
        $boxes[$index].Text = $each.Text
        if ($each.Watermark) { $boxes[$index].Watermark = $each.Watermark }
        if ($each.Secret) { $boxes[$index].PasswordChar = [char]0x25CF }
    }
    $state = @{ Window = $window; Ui = $ui; Field = $Field; OnAccept = $OnAccept; Context = $Context; Done = $false }
    $window.Tag = $state
    $ui.fieldOkButton.Add_Click({ param($control) Invoke-PSGPODhcpFieldWindowOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.fieldCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Opened({
            param($opened)
            $box = $opened.Tag.Ui.fieldFirstTextBox
            $null = $box.Focus()
            $box.SelectAll()
        })
    # The form as the domain wants it (Forms.json).
    if ($FormName) { $state.Form = Initialize-PSGPOForm -Name $FormName -Directory $Directory -Ui $ui -Window $window -ErrorBlock $ui.fieldErrorTextBlock }
    $window
}

# OK: the values given to what the console gave; closed once it is done, open with why not.
function Invoke-PSGPODhcpFieldWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.fieldErrorTextBlock.Text = ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.fieldErrorTextBlock.Text = $problem; return }
    $boxes = @($ui.fieldFirstTextBox, $ui.fieldSecondTextBox)
    $values = for ($index = 0; $index -lt $State.Field.Count; $index++) {
        $text = "$($boxes[$index].Text)"
        if ($State.Field[$index].Secret) {
            $secure = [System.Security.SecureString]::new()
            foreach ($character in $text.ToCharArray()) { $secure.AppendChar($character) }
            $secure.MakeReadOnly()
            , $secure
        } else { $text.Trim() }
    }
    try {
        $null = & $State.OnAccept @($values) $State.Context
    } catch {
        $ui.fieldErrorTextBlock.Text = $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'DHCP' -Message "$($State.Window.Title): not done." -ErrorRecord $_
        return
    }
    $State.Done = $true
    $State.Window.Close()
}
