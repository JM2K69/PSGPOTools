<#
    The window Reset Password of the console of the users and computers, as the one of Active
    Directory Users and Computers: the new password typed twice, or generated (New-PSGPOPassword:
    at least as long as the policy of the user asks, shown once, copied); User must change password
    at next logon; Unlock the user's account, with the lockout status. The policy of the user (its
    PSO, else the policy of the domain) is said above. OK resets the password
    (GPOToolsDirectory.ResetPassword): the domain controller checks it, and a refusal is said in the
    window, which stays open.
#>

function Get-PSGPOResetPasswordWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Reset Password'
        Width='520' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='ResetPasswordWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='10'>
        <!-- The user: its icon, its name and its type -->
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,4'>
            <PathIcon Grid.Column='0' Name='resetIcon' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center'/>
            <StackPanel Grid.Column='1' VerticalAlignment='Center'>
                <TextBlock Name='resetNameTextBlock' FontSize='16' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                <TextBlock Name='resetTypeTextBlock' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <TextBlock Name='resetPolicyTextBlock' TextWrapping='Wrap' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <TextBlock Text='New password:'/>
        <TextBox Name='resetPasswordTextBox' PasswordChar='&#x2022;'/>
        <TextBlock Text='Confirm password:'/>
        <TextBox Name='resetConfirmTextBox' PasswordChar='&#x2022;'/>
        <StackPanel Orientation='Horizontal' Spacing='12'>
            <Button Name='resetGenerateButton' Content='Generate'/>
            <Button Name='resetCopyButton' Content='Copy' IsEnabled='False'/>
            <CheckBox Name='resetShowCheckBox' Content='Show the password' VerticalAlignment='Center'/>
        </StackPanel>
        <CheckBox Name='resetMustChangeCheckBox' Content='User must change password at next logon' IsChecked='True'/>
        <CheckBox Name='resetUnlockCheckBox'/>
        <TextBlock Name='resetLockoutTextBlock' FontSize='12' Margin='28,0,0,0' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <TextBlock Name='resetErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C' IsVisible='False'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='resetOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='resetCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window Reset Password of $Account, not shown: the console shows it owned by its window.
# $OnReset runs once the password is reset, with the account; $Type, $IconData and $IconBrush: those
# of the row of the account in the list.
function New-PSGPOResetPasswordWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsUser]$Account,
        [string]$Type,
        [string]$IconData,
        [string]$IconBrush,
        [scriptblock]$OnReset
    )

    $xaml = Get-PSGPOResetPasswordWindowXaml
    $reset = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $reset
    Register-PSGPOThemeWindow -Window $reset
    $ui = Get-PSGPOAvaloniaNamedControl -Root $reset -Xaml $xaml
    $reset.Title = Get-PSGPOText 'Reset Password: {0}' $Account.Name
    $ui.resetNameTextBlock.Text = $Account.Name
    $ui.resetTypeTextBlock.Text = $Type
    if ($IconData) { $ui.resetIcon.Data = [Avalonia.Media.Geometry]::Parse($IconData) }
    if ($IconBrush) { $ui.resetIcon.Foreground = [Avalonia.Media.Brush]::Parse($IconBrush) }
    $ui.resetUnlockCheckBox.Content = Get-PSGPOText "Unlock the user's account"
    $ui.resetLockoutTextBlock.Text = Get-PSGPOText 'Account lockout status on this domain controller: {0}' (Get-PSGPOText $(if ($Account.LockoutTime) { 'Locked' } else { 'Unlocked' }))

    # The policy of the user: said, not enforced here (the domain controller does).
    try {
        $policy = Get-PSGPOAccountPasswordPolicy -Directory $Directory -Account $Account
        $name = if ($policy.IsDefault) { Get-PSGPOText 'the password policy of the domain' } else { $policy.Name }
        $text = Get-PSGPOText 'The policy of this account ({0}) asks {1} characters at least.' $name $policy.MinPasswordLength
        if ($policy.ComplexityEnabled) { $text += ' ' + (Get-PSGPOText 'Three of uppercase letters, lowercase letters, digits and symbols, without the name of the account.') }
        $ui.resetPolicyTextBlock.Text = $text
    } catch {
        $ui.resetPolicyTextBlock.IsVisible = $false
        Write-PSGPOLogEntry -Level Warning -Source 'Users and Computers' -Message "The password policy of $($Account.DistinguishedName) cannot be read." -ErrorRecord $_
    }

    # The state of the window in its Tag: the handlers run once this function has returned, and find
    # it from the control they are called by (no closure: it would not see the functions of the
    # module).
    $reset.Tag = @{ Window = $reset; Ui = $ui; Directory = $Directory; Account = $Account; OnReset = $OnReset; Done = $false }
    $ui.resetShowCheckBox.add_IsCheckedChanged({ param($control) Update-PSGPOResetPasswordReveal -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.resetGenerateButton.Add_Click({ param($control) Invoke-PSGPOResetPasswordGenerate -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.resetCopyButton.Add_Click({
            param($control)
            $state = [Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag
            $clipboard = [Avalonia.Controls.TopLevel]::GetTopLevel($control).Clipboard
            if ($clipboard) { $null = $clipboard.SetTextAsync($state.Ui.resetPasswordTextBox.Text) }
        })
    $ui.resetCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $ui.resetOkButton.Add_Click({ param($control) Invoke-PSGPOResetPasswordOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    # The form as the domain wants it (Forms.json).
    $reset.Tag.Form = Initialize-PSGPOForm -Name 'ResetPassword' -Directory $Directory -Ui $ui -Action Action -Window $reset -DistinguishedName $Account.DistinguishedName -ErrorBlock $ui.resetErrorTextBlock
    $reset
}

# Shows the password typed or generated, or hides it.
function Update-PSGPOResetPasswordReveal {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $show = [bool]$State.Ui.resetShowCheckBox.IsChecked
    $State.Ui.resetPasswordTextBox.RevealPassword = $show
    $State.Ui.resetConfirmTextBox.RevealPassword = $show
}

# A password generated for the user of the window, in both boxes, shown, and the copy enabled.
function Invoke-PSGPOResetPasswordGenerate {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.resetErrorTextBlock.IsVisible = $false
    try {
        # As long as the policy of the user asks; as the policy of the domain asks when it cannot
        # be read.
        $password = try { New-PSGPOPassword -Directory $State.Directory -Identity $State.Account.DistinguishedName }
        catch { New-PSGPOPassword -Directory $State.Directory -AccountName $State.Account.SamAccountName, $State.Account.Name }
    } catch {
        $ui.resetErrorTextBlock.Text = $_.Exception.GetBaseException().Message
        $ui.resetErrorTextBlock.IsVisible = $true
        return
    }
    $ui.resetPasswordTextBox.Text = $password
    $ui.resetConfirmTextBox.Text = $password
    $ui.resetShowCheckBox.IsChecked = $true
    Update-PSGPOResetPasswordReveal -State $State
    $ui.resetCopyButton.IsEnabled = $true
}

# OK: the password checked (typed twice the same), then reset; a refusal said in the window.
function Invoke-PSGPOResetPasswordOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.resetErrorTextBlock.IsVisible = $false
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.resetErrorTextBlock.Text = $problem; $ui.resetErrorTextBlock.IsVisible = $true; return }
    $text = "$($ui.resetPasswordTextBox.Text)"
    $problem = if (-not $text) { Get-PSGPOText 'Type the new password, or generate one.' }
    elseif ($text -cne "$($ui.resetConfirmTextBox.Text)") { Get-PSGPOText 'The passwords do not match.' }
    if ($problem) {
        $ui.resetErrorTextBlock.Text = $problem
        $ui.resetErrorTextBlock.IsVisible = $true
        return
    }
    $secure = [securestring]::new()
    foreach ($character in $text.ToCharArray()) { $secure.AppendChar($character) }
    $secure.MakeReadOnly()
    try {
        $State.Directory.ResetPassword($State.Account, $secure, [bool]$ui.resetMustChangeCheckBox.IsChecked, [bool]$ui.resetUnlockCheckBox.IsChecked)
    } catch {
        $ui.resetErrorTextBlock.Text = $_.Exception.GetBaseException().Message
        $ui.resetErrorTextBlock.IsVisible = $true
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The password of $($State.Account.DistinguishedName) cannot be reset." -ErrorRecord $_
        return
    }
    $State.Done = $true
    if ($State.OnReset) { & $State.OnReset $State.Account }
    $State.Window.Close()
}
