<#
    The window New Object of the console of the users and computers, as the wizards New of Active
    Directory Users and Computers, on one page: a user (its names, its logon names made from them,
    its password typed or generated, its options), a group (its scope and type), a computer, a
    contact, an organizational unit (protected from accidental deletion). The names follow one
    another as dsa.msc fills them (the full name from the first and last names, the pre-Windows 2000
    name from the logon name...) until they are typed. OK makes the object in the container of the
    console (GPOToolsDirectory.NewObject, NewOrganizationalUnit); a refusal is said in the window, which
    stays open.
#>

function Get-PSGPONewObjectWindowXaml {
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
        Name='NewObjectWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <!-- What is made, and where -->
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,8'>
            <PathIcon Grid.Column='0' Name='newIcon' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center'/>
            <StackPanel Grid.Column='1' VerticalAlignment='Center'>
                <TextBlock Name='newTitleTextBlock' FontSize='16' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}'/>
                <TextBlock Name='newCreateInTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>

        <!-- A user -->
        <StackPanel Name='newUserPanel' Spacing='6' IsVisible='False'>
            <Grid ColumnDefinitions='*,12,*'>
                <StackPanel Grid.Column='0' Spacing='4'>
                    <TextBlock Text='First name:'/>
                    <TextBox Name='newFirstNameTextBox'/>
                </StackPanel>
                <StackPanel Grid.Column='2' Spacing='4'>
                    <TextBlock Text='Last name:'/>
                    <TextBox Name='newLastNameTextBox'/>
                </StackPanel>
            </Grid>
            <TextBlock Text='Full name:'/>
            <TextBox Name='newFullNameTextBox'/>
            <TextBlock Text='User logon name:'/>
            <Grid ColumnDefinitions='*,Auto'>
                <TextBox Grid.Column='0' Name='newLogonTextBox'/>
                <TextBlock Grid.Column='1' Name='newSuffixTextBlock' VerticalAlignment='Center' Margin='8,0,0,0' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </Grid>
            <TextBlock Name='newSamLabel' Text='User logon name (pre-Windows 2000):'/>
            <Grid ColumnDefinitions='Auto,*'>
                <TextBlock Grid.Column='0' Name='newSamPrefixTextBlock' VerticalAlignment='Center' Margin='0,0,8,0' Foreground='{DynamicResource SecondaryTextBrush}'/>
                <TextBox Grid.Column='1' Name='newSamTextBox' MaxLength='20'/>
            </Grid>
            <Grid ColumnDefinitions='*,12,*' Margin='0,6,0,0'>
                <StackPanel Grid.Column='0' Spacing='4'>
                    <TextBlock Text='Password:'/>
                    <TextBox Name='newPasswordTextBox' PasswordChar='&#x2022;'/>
                </StackPanel>
                <StackPanel Grid.Column='2' Spacing='4'>
                    <TextBlock Text='Confirm password:'/>
                    <TextBox Name='newConfirmTextBox' PasswordChar='&#x2022;'/>
                </StackPanel>
            </Grid>
            <StackPanel Name='newPasswordButtonPanel' Orientation='Horizontal' Spacing='12'>
                <Button Name='newGenerateButton' Content='Generate'/>
                <Button Name='newCopyButton' Content='Copy' IsEnabled='False'/>
                <CheckBox Name='newShowCheckBox' Content='Show the password' VerticalAlignment='Center'/>
            </StackPanel>
            <CheckBox Name='newMustChangeCheckBox' Content='User must change password at next logon' IsChecked='True'/>
            <CheckBox Name='newNeverExpiresCheckBox' Content='Password never expires'/>
            <CheckBox Name='newDisabledCheckBox' Content='Account is disabled'/>
        </StackPanel>

        <!-- A group -->
        <StackPanel Name='newGroupPanel' Spacing='6' IsVisible='False'>
            <TextBlock Text='Group name:'/>
            <TextBox Name='newGroupNameTextBox'/>
            <TextBlock Text='Group name (pre-Windows 2000):'/>
            <TextBox Name='newGroupSamTextBox' MaxLength='256'/>
            <Grid ColumnDefinitions='*,12,*' Margin='0,6,0,0'>
                <StackPanel Grid.Column='0' Spacing='4'>
                    <TextBlock Text='Group scope' FontWeight='SemiBold'/>
                    <RadioButton Name='newScopeDomainLocalRadio' GroupName='scope' Content='Domain Local'/>
                    <RadioButton Name='newScopeGlobalRadio' GroupName='scope' Content='Global' IsChecked='True'/>
                    <RadioButton Name='newScopeUniversalRadio' GroupName='scope' Content='Universal'/>
                </StackPanel>
                <StackPanel Grid.Column='2' Spacing='4'>
                    <TextBlock Text='Group type' FontWeight='SemiBold'/>
                    <RadioButton Name='newTypeSecurityRadio' GroupName='type' Content='Security' IsChecked='True'/>
                    <RadioButton Name='newTypeDistributionRadio' GroupName='type' Content='Distribution'/>
                </StackPanel>
            </Grid>
        </StackPanel>

        <!-- A computer -->
        <StackPanel Name='newComputerPanel' Spacing='6' IsVisible='False'>
            <TextBlock Text='Computer name:'/>
            <TextBox Name='newComputerNameTextBox'/>
            <TextBlock Text='Computer name (pre-Windows 2000):'/>
            <TextBox Name='newComputerSamTextBox' MaxLength='15'/>
        </StackPanel>

        <!-- A contact -->
        <StackPanel Name='newContactPanel' Spacing='6' IsVisible='False'>
            <Grid ColumnDefinitions='*,12,*'>
                <StackPanel Grid.Column='0' Spacing='4'>
                    <TextBlock Text='First name:'/>
                    <TextBox Name='newContactFirstTextBox'/>
                </StackPanel>
                <StackPanel Grid.Column='2' Spacing='4'>
                    <TextBlock Text='Last name:'/>
                    <TextBox Name='newContactLastTextBox'/>
                </StackPanel>
            </Grid>
            <TextBlock Text='Full name:'/>
            <TextBox Name='newContactFullTextBox'/>
            <TextBlock Text='Display name:'/>
            <TextBox Name='newContactDisplayTextBox'/>
        </StackPanel>

        <!-- An organizational unit -->
        <StackPanel Name='newUnitPanel' Spacing='6' IsVisible='False'>
            <TextBlock Text='Name:'/>
            <TextBox Name='newUnitNameTextBox'/>
            <CheckBox Name='newUnitProtectCheckBox' Content='Protect container from accidental deletion' IsChecked='True'/>
        </StackPanel>

        <!-- The attributes the domain adds to the form (Forms.json) -->
        <ScrollViewer MaxHeight='320' IsVisible='False'>
            <StackPanel Name='newFormPanel' Spacing='6' IsVisible='False'/>
        </ScrollViewer>

        <TextBlock Name='newErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C' IsVisible='False'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='newOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='newCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window New Object of $Kind (User, Group, Computer, Contact, OrganizationalUnit) in $Container,
# not shown: the console shows it owned by its window. $OnCreated runs once the object is made,
# with it (an GPOToolsObject, or the GPOToolsContainer of an organizational unit).
function New-PSGPONewObjectWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [ValidateSet('User', 'Group', 'Computer', 'Contact', 'OrganizationalUnit')] [string]$Kind,
        [Parameter(Mandatory)] [string]$Container,
        [scriptblock]$OnCreated
    )

    $xaml = Get-PSGPONewObjectWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $what = @{ User = @('User', 'person', 'newUserPanel', 'newFullNameTextBox'); Group = @('Group', 'people', 'newGroupPanel', 'newGroupNameTextBox')
        Computer = @('Computer', 'desktop', 'newComputerPanel', 'newComputerNameTextBox'); Contact = @('Contact', 'person', 'newContactPanel', 'newContactFullTextBox')
        OrganizationalUnit = @('Organizational unit', 'organization', 'newUnitPanel', 'newUnitNameTextBox')
    }[$Kind]
    $window.Title = Get-PSGPOText 'New Object - {0}' (Get-PSGPOText $what[0])
    $ui.newTitleTextBlock.Text = $window.Title
    $ui.newCreateInTextBlock.Text = Get-PSGPOText 'Create in: {0}' (Get-PSGPOObjectFolder -DistinguishedName "CN=x,$Container" -DomainName $Directory.DomainName)
    $ui.newIcon.Data = [Avalonia.Media.Geometry]::Parse((Get-PSGPOIconData -Name $what[1]))
    $ui.newIcon.Foreground = [Avalonia.Media.Brush]::Parse($script:PSGPOIconBrush[$what[1]])
    $ui[$what[2]].IsVisible = $true
    $ui.newSuffixTextBlock.Text = "@$($Directory.DomainName)"
    $ui.newSamPrefixTextBlock.Text = "$(if ($Directory.NetBiosName) { $Directory.NetBiosName } else { $Directory.DomainName.Split('.')[0].ToUpperInvariant() })\"

    # The state of the window in the Tag of the window and of each control with a handler: the
    # handlers run once this function has returned, and find it from the control they are called
    # by (no closure: it would not see the functions of the module). Auto: the names as they were
    # last filled.
    $first = $ui[$what[3]]
    if ($Kind -eq 'User') { $first = $ui.newFirstNameTextBox }
    if ($Kind -eq 'Contact') { $first = $ui.newContactFirstTextBox }
    $state = @{ Window = $window; Ui = $ui; Directory = $Directory; Kind = $Kind; Container = $Container; OnCreated = $OnCreated; Done = $false; Auto = @{}; First = $first }
    $window.Tag = $state
    $names = 'newFirstNameTextBox', 'newLastNameTextBox', 'newLogonTextBox', 'newGroupNameTextBox', 'newComputerNameTextBox', 'newContactFirstTextBox', 'newContactLastTextBox', 'newContactFullTextBox'
    foreach ($name in @($names) + @('newShowCheckBox', 'newGenerateButton', 'newCopyButton', 'newCancelButton', 'newOkButton')) { $ui[$name].Tag = $state }
    # The property Text, not TextChanged: it changes at once, typed or set.
    foreach ($name in $names) {
        $ui[$name].add_PropertyChanged({
                param($control, $e)
                if ($e.Property -eq [Avalonia.Controls.TextBox]::TextProperty -and $control.Tag) { Update-PSGPONewObjectName -State $control.Tag }
            })
    }
    $ui.newShowCheckBox.add_IsCheckedChanged({ param($control) Update-PSGPONewObjectReveal -State $control.Tag })
    $ui.newGenerateButton.Add_Click({ param($control) Invoke-PSGPONewObjectGenerate -State $control.Tag })
    $ui.newCopyButton.Add_Click({
            param($control)
            $clipboard = [Avalonia.Controls.TopLevel]::GetTopLevel($control.Tag.Window).Clipboard
            if ($clipboard) { $null = $clipboard.SetTextAsync($control.Tag.Ui.newPasswordTextBox.Text) }
        })
    $ui.newCancelButton.Add_Click({ param($control) $control.Tag.Window.Close() })
    $ui.newOkButton.Add_Click({ param($control) Invoke-PSGPONewObjectOk -State $control.Tag })
    $window.add_Opened({ param($opened) $null = $opened.Tag.First.Focus() })
    # The form as the domain wants it (Forms.json): its fields, their labels, their lists.
    $state.Form = Initialize-PSGPOForm -Name "New$Kind" -Directory $Directory -Ui $ui -Window $window -Container $Container -Panel $ui.newFormPanel -ErrorBlock $ui.newErrorTextBlock
    # A name the form takes back from what was typed is filled from the others again.
    if ($state.Form) { $state.Form.OnFill = { param($Field) $of = $Field.Form.Window.Tag; $of.Auto[$Field.Spec.Control] = "$($Field.Control.Text)"; Update-PSGPONewObjectName -State $of } }
    $window
}

# A name of the window set from the others, as dsa.msc does, while it was not typed (it is still
# the value last filled): the full name from the first and last names, the logon names, the
# pre-Windows 2000 names, the display name of a contact.
function Update-PSGPONewObjectName {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $set = {
        param([string]$Box, [string]$Value)
        $current = "$($ui[$Box].Text)"
        $last = if ($State.Auto.ContainsKey($Box)) { $State.Auto[$Box] } else { '' }
        if ($current -ne $last) { return }
        $State.Auto[$Box] = $Value
        $ui[$Box].Text = $Value
    }
    & $set 'newFullNameTextBox' ("$($ui.newFirstNameTextBox.Text) $($ui.newLastNameTextBox.Text)".Trim())
    $logon = ("$($ui.newLogonTextBox.Text)".Trim() -split '@')[0]
    & $set 'newSamTextBox' $(if ($logon.Length -gt 20) { $logon.Substring(0, 20) } else { $logon })
    & $set 'newGroupSamTextBox' $(if ("$($ui.newGroupNameTextBox.Text)".Length -gt 20) { "$($ui.newGroupNameTextBox.Text)".Substring(0, 20) } else { "$($ui.newGroupNameTextBox.Text)" })
    $computer = ("$($ui.newComputerNameTextBox.Text)" -replace '\s', '').ToUpperInvariant()
    & $set 'newComputerSamTextBox' $(if ($computer.Length -gt 15) { $computer.Substring(0, 15) } else { $computer })
    & $set 'newContactFullTextBox' ("$($ui.newContactFirstTextBox.Text) $($ui.newContactLastTextBox.Text)".Trim())
    & $set 'newContactDisplayTextBox' "$($ui.newContactFullTextBox.Text)"
}

# Shows the password typed or generated, or hides it.
function Update-PSGPONewObjectReveal {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $show = [bool]$State.Ui.newShowCheckBox.IsChecked
    $State.Ui.newPasswordTextBox.RevealPassword = $show
    $State.Ui.newConfirmTextBox.RevealPassword = $show
}

# A password generated for the new user (as the policy of the domain asks, without its names), in
# both boxes, shown, and the copy enabled.
function Invoke-PSGPONewObjectGenerate {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.newErrorTextBlock.IsVisible = $false
    try {
        $password = New-PSGPOPassword -Directory $State.Directory -AccountName "$($ui.newSamTextBox.Text)", "$($ui.newFullNameTextBox.Text)", "$($ui.newLogonTextBox.Text)"
    } catch {
        $ui.newErrorTextBlock.Text = $_.Exception.GetBaseException().Message
        $ui.newErrorTextBlock.IsVisible = $true
        return
    }
    $ui.newPasswordTextBox.Text = $password
    $ui.newConfirmTextBox.Text = $password
    $ui.newShowCheckBox.IsChecked = $true
    Update-PSGPONewObjectReveal -State $State
    $ui.newCopyButton.IsEnabled = $true
}

# OK: the object of the window made in its container; a refusal said in the window.
function Invoke-PSGPONewObjectOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.newErrorTextBlock.IsVisible = $false
    $say = { param([string]$Text) $ui.newErrorTextBlock.Text = $Text; $ui.newErrorTextBlock.IsVisible = $true }
    $text = { param([string]$Box) "$($ui[$Box].Text)".Trim() }
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { & $say $problem; return }
    try {
        # The attributes the domain adds to the form: written with the object, in one change.
        $attributes = Get-PSGPOFormAttribute -Form $State.Form
        switch ($State.Kind) {
            'OrganizationalUnit' {
                $made = $State.Directory.NewOrganizationalUnit($State.Container, (& $text 'newUnitNameTextBox'), '', [bool]$ui.newUnitProtectCheckBox.IsChecked, $attributes)
            }
            'User' {
                $password = "$($ui.newPasswordTextBox.Text)"
                if ($password -cne "$($ui.newConfirmTextBox.Text)") { & $say (Get-PSGPOText 'The passwords do not match.'); return }
                $secure = $null
                if ($password) {
                    $secure = [securestring]::new()
                    foreach ($character in $password.ToCharArray()) { $secure.AppendChar($character) }
                    $secure.MakeReadOnly()
                }
                $sam = & $text 'newSamTextBox'
                # With an @, the whole name: another suffix than the domain (a list or a default of Forms.json).
                $logon = & $text 'newLogonTextBox'
                $suffix = if ($logon.Contains('@')) { '' } else { "@$($State.Directory.DomainName)" }
                $user = [GPOToolsUser]@{
                    Name = & $text 'newFullNameTextBox'; ObjectClass = 'user'; GivenName = & $text 'newFirstNameTextBox'; Surname = & $text 'newLastNameTextBox'
                    DisplayName = & $text 'newFullNameTextBox'; SamAccountName = $sam
                    UserPrincipalName = $(if ($logon) { "$logon$suffix" } elseif ($sam) { "$sam@$($State.Directory.DomainName)" })
                    PasswordNeverExpires = [bool]$ui.newNeverExpiresCheckBox.IsChecked; IsDisabled = [bool]$ui.newDisabledCheckBox.IsChecked
                }
                $made = $State.Directory.NewObject($State.Container, $user, $secure, [bool]$ui.newMustChangeCheckBox.IsChecked, $attributes)
            }
            'Group' {
                $group = [GPOToolsGroup]@{ Name = & $text 'newGroupNameTextBox'; ObjectClass = 'group'; SamAccountName = & $text 'newGroupSamTextBox' }
                $type = if ($ui.newScopeDomainLocalRadio.IsChecked) { 0x4 } elseif ($ui.newScopeUniversalRadio.IsChecked) { 0x8 } else { 0x2 }
                if ($ui.newTypeSecurityRadio.IsChecked) { $type = $type -bor 0x80000000 }
                $group.SetGroupType([int]$type)
                $made = $State.Directory.NewObject($State.Container, $group, $null, $false, $attributes)
            }
            'Computer' {
                $sam = (& $text 'newComputerSamTextBox').TrimEnd('$')
                $computer = [GPOToolsComputer]@{ Name = & $text 'newComputerNameTextBox'; ObjectClass = 'computer'; SamAccountName = $(if ($sam) { "$sam`$" }) }
                $made = $State.Directory.NewObject($State.Container, $computer, $null, $false, $attributes)
            }
            'Contact' {
                $contact = [GPOToolsContact]@{
                    Name = & $text 'newContactFullTextBox'; ObjectClass = 'contact'; GivenName = & $text 'newContactFirstTextBox'; Surname = & $text 'newContactLastTextBox'
                    DisplayName = & $text 'newContactDisplayTextBox'
                }
                $made = $State.Directory.NewObject($State.Container, $contact, $null, $false, $attributes)
            }
        }
    } catch {
        & $say $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "A new $($State.Kind) in $($State.Container) cannot be made." -ErrorRecord $_
        return
    }
    $State.Done = $true
    $State.Made = $made
    if ($State.OnCreated) { & $State.OnCreated $made }
    $State.Window.Close()
}
