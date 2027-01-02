<#
    XAML of the Show-GPOManagerAvalonia window (Start-PSGPOManagerWindow).
#>

function Get-PSGPOManagerWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='GPO Policy Manager'
        Width='1200' Height='700'
        MinWidth='800' MinHeight='500'
        WindowStartupLocation='CenterScreen'
        Background='{DynamicResource BackgroundBrush}'
        Name='MainWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,*,Auto'>

        <!-- Header: title, view switch, theme toggle, search (policy editor only) -->
        <Border Grid.Row='0'
                Background='{DynamicResource BackgroundBrush}'
                BorderThickness='0,0,0,1'
                BorderBrush='{DynamicResource BorderBrush}'
                Padding='20,16'>
            <!-- The buttons keep their width; the title takes the rest, trimmed when the window is narrow. -->
            <Grid ColumnDefinitions='*,Auto'>
                <Grid Grid.Column='0' ColumnDefinitions='Auto,*' VerticalAlignment='Center' Margin='0,0,16,0'>
                    <!-- The logo of HMAD (Resources/hmad.png), or of the branding of an add-on, set when the window opens. -->
                    <Image Grid.Column='0' Name='logoImage' Width='44' Height='44' VerticalAlignment='Center' Margin='0,0,12,0'
                           RenderOptions.BitmapInterpolationMode='HighQuality'/>
                    <StackPanel Grid.Column='1' VerticalAlignment='Center'>
                        <TextBlock Text='GPO Policy Manager' FontSize='22' FontWeight='Bold' TextTrimming='CharacterEllipsis'
                                   Foreground='{DynamicResource TextBrush}'/>
                        <TextBlock Name='subtitleTextBlock' Text='Explore and manage Group Policy Objects' FontSize='12'
                                   TextTrimming='CharacterEllipsis' ToolTip.Tip='{Binding Text, RelativeSource={RelativeSource Self}}'
                                   Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,2,0,0'/>
                    </StackPanel>
                </Grid>

                <StackPanel Grid.Column='1' Orientation='Horizontal'
                            HorizontalAlignment='Right' VerticalAlignment='Center' Spacing='12'>
                    <Button Name='managementButton' Height='36'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.organization}'/>
                            <TextBlock Text='Group Policy Management' VerticalAlignment='Center'/>
                        </StackPanel>
                    </Button>
                    <Button Name='refreshButton' Height='36' ToolTip.Tip='Read the domain again (F5)'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.arrow-sync}'/>
                            <TextBlock Text='Refresh' VerticalAlignment='Center'/>
                        </StackPanel>
                    </Button>
                    <Button Name='browseAdmxButton' Height='36'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.book}'/>
                            <TextBlock Text='Browse the ADMX policies' VerticalAlignment='Center'/>
                        </StackPanel>
                    </Button>
                    <Button Name='configurationButton' Height='36' ToolTip.Tip='Configuration of HMAD (Configuration.psd1)'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.settings}'/>
                            <TextBlock Text='Settings' VerticalAlignment='Center'/>
                        </StackPanel>
                    </Button>
                    <Button Name='themeToggleButton' Height='36' Width='140'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Name='themeToggleIcon' Data='{StaticResource Icon.weather-moon}'/>
                            <TextBlock Name='themeToggleText' Text='Dark mode' VerticalAlignment='Center'/>
                        </StackPanel>
                    </Button>
                    <StackPanel Name='searchPanel' Orientation='Horizontal' Spacing='12'>
                        <TextBox Name='searchTextBox' Width='320' Height='36'
                                 Watermark='Search a policy...' VerticalContentAlignment='Center'/>
                        <Button Name='searchButton' Height='36' Width='130'>
                            <StackPanel Orientation='Horizontal' Spacing='8'>
                                <PathIcon Data='{StaticResource Icon.search}'/>
                                <TextBlock Text='Search' VerticalAlignment='Center'/>
                            </StackPanel>
                        </Button>
                    </StackPanel>
                </StackPanel>
            </Grid>
        </Border>

        <!-- Group Policy Management view: domain tree | Splitter | details of the selection -->
        <Grid Grid.Row='1' Name='managementView' ColumnDefinitions='2*,Auto,3*' RowDefinitions='Auto,*' IsVisible='False'>

            <StackPanel Grid.Row='0' Grid.ColumnSpan='3'>
            <!-- While the ADMX files load, the first time the console needs them -->
            <Border Name='admxLoadingBanner' IsVisible='False' Margin='16,16,16,0' Padding='12,8'
                    CornerRadius='6' Background='{DynamicResource SecondaryBackgroundBrush}' BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'>
                <StackPanel Orientation='Horizontal' Spacing='8'>
                    <PathIcon Data='{StaticResource Icon.book}' Foreground='{DynamicResource PrimaryBrush}'/>
                    <TextBlock Name='admxLoadingTextBlock' TextWrapping='Wrap' VerticalAlignment='Center' Foreground='{DynamicResource TextBrush}'/>
                </StackPanel>
            </Border>
            <!-- No ADMX file at all: what it changes, and the central store that gives them -->
            <Border Name='admxMissingBanner' IsVisible='False' Margin='16,16,16,0' Padding='12,8'
                    CornerRadius='6' Background='{DynamicResource SecondaryBackgroundBrush}' BorderThickness='1' BorderBrush='#CA5010'>
                <Grid ColumnDefinitions='Auto,*,Auto,Auto'>
                    <PathIcon Data='{StaticResource Icon.book}' Foreground='#CA5010' Margin='0,0,8,0'/>
                    <TextBlock Grid.Column='1' Text='No administrative template (ADMX) is loaded: the settings they describe show as registry values, and cannot be edited.' TextWrapping='Wrap' VerticalAlignment='Center' Foreground='{DynamicResource TextBrush}'/>
                    <Button Grid.Column='2' Name='admxMissingButton' Content='Central Store (ADMX)...' Margin='12,0,0,0' VerticalAlignment='Center'/>
                    <Button Grid.Column='3' Name='admxMissingFolderButton' Content='Use the ADMX files of a folder...' Margin='12,0,0,0' VerticalAlignment='Center'/>
                </Grid>
            </Border>
            <!-- While a long operation runs in the background (Refresh, Detect Now, a backup, a report) -->
            <Border Name='operationBanner' IsVisible='False' Margin='16,16,16,0' Padding='12,8'
                    CornerRadius='6' Background='{DynamicResource SecondaryBackgroundBrush}' BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'>
                <Grid ColumnDefinitions='Auto,*,Auto'>
                    <ProgressBar Grid.Column='0' IsIndeterminate='True' MinWidth='48' Width='48' VerticalAlignment='Center' Margin='0,0,12,0'/>
                    <TextBlock Grid.Column='1' Name='operationTextBlock' TextWrapping='Wrap' VerticalAlignment='Center' Foreground='{DynamicResource TextBrush}'/>
                    <Button Grid.Column='2' Name='operationCancelButton' Content='Cancel' Margin='12,0,0,0' VerticalAlignment='Center'/>
                </Grid>
            </Border>
            <!-- Shown when no domain was discovered and the sample directory is displayed -->
            <Border Name='demoBanner' IsVisible='False' Margin='16,16,16,0' Padding='12,8'
                    CornerRadius='6' Background='#FFF4CE' BorderThickness='1' BorderBrush='#F2C94C'>
                <StackPanel Orientation='Horizontal' Spacing='8'>
                    <PathIcon Data='{StaticResource Icon.info}' Foreground='#8A6100'/>
                    <StackPanel>
                        <TextBlock Name='demoBannerTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='#3D2C00'
                                   Text='Demonstration environment: no Active Directory or Samba AD domain discovered'/>
                        <TextBlock FontSize='11' TextWrapping='Wrap' Foreground='#3D2C00'
                                   Text='The domain shown is sample data and its changes stay in memory. Read a domain with Show-GPOManagerAvalonia -Server, or from a computer of the domain.'/>
                    </StackPanel>
                </StackPanel>
            </Border>
            </StackPanel>


            <Border Grid.Row='1' Grid.Column='0' Name='domainTreeBorder'
                    Background='{DynamicResource BackgroundBrush}'
                    Margin='16,16,8,16' CornerRadius='8' BorderThickness='1'
                    BorderBrush='{DynamicResource BorderBrush}'
                    BoxShadow='0 2 10 0 #1A000000'>
                <Grid RowDefinitions='Auto,*'>
                    <Border Grid.Row='0'
                            Background='{DynamicResource HeaderBackgroundBrush}'
                            Padding='16,12' CornerRadius='8,8,0,0'>
                        <StackPanel>
                            <StackPanel Orientation='Horizontal' Spacing='8'>
                                <PathIcon Data='{StaticResource Icon.organization}' Foreground='{DynamicResource HeaderTextBrush}'/>
                                <TextBlock Text='Group Policy Management' FontSize='15' FontWeight='SemiBold'
                                           Foreground='{DynamicResource HeaderTextBrush}'/>
                            </StackPanel>
                            <Grid ColumnDefinitions='Auto,*' Margin='0,4,0,0'>
                                <PathIcon Grid.Column='0' Data='{StaticResource Icon.location}' Width='12' Height='12'
                                          Margin='0,0,4,0' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <TextBlock Grid.Column='1' Name='directoryBreadcrumbTextBlock' Text='Right-click a domain or an OU to create a GPO'
                                           FontSize='11' Foreground='{DynamicResource SecondaryTextBrush}' TextTrimming='CharacterEllipsis'/>
                            </Grid>
                        </StackPanel>
                    </Border>

                    <TextBlock Grid.Row='1' Name='directoryEmptyTextBlock' Margin='16' TextWrapping='Wrap'
                               Foreground='{DynamicResource SecondaryTextBrush}'
                               Text='No directory loaded: read the domain with Get-PSGPODirectory (or a JSON description with Import-PSGPODirectory), then open the window with Show-GPOManagerAvalonia -Directory.'/>
                    <TreeView Grid.Row='1' Name='domainTreeView' Margin='8' ScrollViewer.HorizontalScrollBarVisibility='Disabled'>
                        <TreeView.Styles>
                            <Style Selector='TreeViewItem'>
                                <Setter Property='IsExpanded' Value='{Binding IsExpanded, Mode=TwoWay}'/>
                            </Style>
                        </TreeView.Styles>
                        <TreeView.ItemTemplate>
                            <TreeDataTemplate ItemsSource='{Binding Children}'>
                                <Grid ColumnDefinitions='Auto,*'>
                                    <PathIcon Grid.Column='0' Data='{Binding IconData}' Foreground='{Binding IconBrush}' VerticalAlignment='Center' Margin='0,0,6,0'/>
                                    <TextBlock Grid.Column='1' Text='{Binding Header}' TextTrimming='CharacterEllipsis' ToolTip.Tip='{Binding Header}'/>
                                </Grid>
                            </TreeDataTemplate>
                        </TreeView.ItemTemplate>
                        <TreeView.ContextMenu>
                            <ContextMenu Name='domainContextMenu'>
                                <MenuItem Name='createLinkedGpoMenuItem' Header='Create a GPO in this domain, and Link it here...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='linkGpoMenuItem' Header='Link an Existing GPO...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.link}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='newGpoMenuItem' Header='New GPO...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}'/></MenuItem.Icon>
                                </MenuItem>
                                <!-- Starter GPOs, as GPMC: a new one, a GPO from one, the deletion of a Custom one -->
                                <MenuItem Name='newStarterGpoMenuItem' Header='New Starter GPO...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='newGpoFromStarterMenuItem' Header='New GPO from Starter GPO...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='deleteStarterGpoMenuItem' Header='Delete Starter GPO...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='gpoSearchMenuItem' Header='Search...' InputGesture='Ctrl+F'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.search}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='editGpoMenuItem' Header='Edit...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.edit}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='renameMenuItem' Header='Rename...' InputGesture='F2'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.rename}'/></MenuItem.Icon>
                                </MenuItem>
                                <!-- As Copy and Paste of GPMC: a new GPO with the settings of this one -->
                                <MenuItem Name='gpoCopyMenuItem' Header='Copy...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.document-copy}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='enforcedLinkMenuItem' Header='Enforced' ToggleType='CheckBox'/>
                                <MenuItem Name='enabledLinkMenuItem' Header='Link Enabled' ToggleType='CheckBox'/>
                                <MenuItem Name='moveLinkUpMenuItem' Header='Move link up'/>
                                <MenuItem Name='moveLinkDownMenuItem' Header='Move link down'/>
                                <MenuItem Name='blockInheritanceMenuItem' Header='Block Inheritance' ToggleType='CheckBox'/>
                                <MenuItem Name='changeDcMenuItem' Header='Change Domain Controller...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.server}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='centralStoreMenuItem' Header='Central Store (ADMX)...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.book}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='gpoStatusMenuItem' Header='GPO Status'>
                                    <MenuItem Name='gpoStatusEnabledMenuItem' Header='Enabled' ToggleType='Radio' Tag='0'/>
                                    <MenuItem Name='gpoStatusUserDisabledMenuItem' Header='User Configuration Settings Disabled' ToggleType='Radio' Tag='1'/>
                                    <MenuItem Name='gpoStatusComputerDisabledMenuItem' Header='Computer Configuration Settings Disabled' ToggleType='Radio' Tag='2'/>
                                    <MenuItem Name='gpoStatusAllDisabledMenuItem' Header='All Settings Disabled' ToggleType='Radio' Tag='3'/>
                                </MenuItem>
                                <MenuItem Name='wmiFilterMenuItem' Header='WMI Filter'/>
                                <MenuItem Name='newWmiFilterMenuItem' Header='New WMI Filter...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='editWmiFilterMenuItem' Header='Edit WMI filter...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.edit}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='useWmiFilterMenuItem' Header='Use it in a GPO...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.link}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='exportWmiFilterMenuItem' Header='Export...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.arrow-export}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='importWmiFilterMenuItem' Header='Import...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.arrow-import}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='deleteWmiFilterMenuItem' Header='Delete WMI filter...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='deleteLinkMenuItem' Header='Delete link...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.link-dismiss}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='approveGpoMenuItem' Header='Approve...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.shield}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='importGpoMenuItem' Header='Import Settings...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.document-copy}'/></MenuItem.Icon>
                                </MenuItem>
                                <!-- As GPMC: the report of the GPO as an HTML page (Get-PSGPOReport) -->
                                <MenuItem Name='saveReportGpoMenuItem' Header='Save report...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.save}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='deleteGpoMenuItem' Header='Delete GPO...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='restoreDeletedGpoMenuItem' Header='Restore...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.arrow-undo}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='purgeDeletedGpoMenuItem' Header='Delete for good...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete-dismiss}'/></MenuItem.Icon>
                                </MenuItem>
                            </ContextMenu>
                        </TreeView.ContextMenu>
                    </TreeView>
                </Grid>
            </Border>

            <GridSplitter Grid.Row='1' Grid.Column='1' Width='6' HorizontalAlignment='Center'
                          VerticalAlignment='Stretch' Background='Transparent'/>

            <Border Grid.Row='1' Grid.Column='2' Name='directoryDetailsBorder'
                    Background='{DynamicResource BackgroundBrush}'
                    Margin='8,16,16,16' CornerRadius='8' BorderThickness='1'
                    BorderBrush='{DynamicResource BorderBrush}'
                    BoxShadow='0 2 10 0 #1A000000'>
                <Grid RowDefinitions='Auto,*'>
                    <Border Grid.Row='0'
                            Background='{DynamicResource HeaderBackgroundBrush}'
                            Padding='16,12' CornerRadius='8,8,0,0'>
                        <TextBlock Name='directoryTitleTextBlock' Text='Select an item in the tree' FontSize='15' FontWeight='SemiBold'
                                   TextWrapping='Wrap' Foreground='{DynamicResource HeaderTextBrush}'/>
                    </Border>

                    <!-- Details of the selection; Settings: the configured settings of a GPO, as GPMC -->
                    <TabControl Grid.Row='1' Name='directoryTabs' Margin='8,0,8,8'>
                        <TabItem Header='Details'>
                            <ScrollViewer Name='directoryDetailsScrollViewer'>
                                <StackPanel Margin='16,8'>
                                    <!-- New GPO form, opened from the context menu -->
                                    <Border Name='newGpoPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='newGpoTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap'
                                                       Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='newGpoNameTextBox' Watermark='Name of the new GPO'/>
                                            <!-- GPO status (flags of the GPO), as GPMC: the configuration it applies -->
                                            <Grid ColumnDefinitions='Auto,*'>
                                                <TextBlock Text='GPO status' VerticalAlignment='Center' Margin='0,0,12,0'
                                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                <ComboBox Grid.Column='1' Name='newGpoStatusComboBox' SelectedIndex='0' HorizontalAlignment='Stretch'>
                                                    <ComboBoxItem Content='Enabled: computer and user settings' Tag='0'/>
                                                    <ComboBoxItem Content='Computer settings only (user configuration disabled)' Tag='1'/>
                                                    <ComboBoxItem Content='User settings only (computer configuration disabled)' Tag='2'/>
                                                </ComboBox>
                                            </Grid>
                                            <!-- Template: a backup whose settings the GPO starts with -->
                                            <Grid ColumnDefinitions='Auto,*'>
                                                <TextBlock Text='Start from' VerticalAlignment='Center' Margin='0,0,12,0'
                                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                <ComboBox Grid.Column='1' Name='newGpoTemplateComboBox' HorizontalAlignment='Stretch'
                                                          ToolTip.Tip='A backup labelled as a template (History tab), or a Starter GPO: the new GPO starts with its settings'/>
                                            </Grid>
                                            <!-- Security filtering groups APPLY_<GPO> and DENY_<GPO> -->
                                            <CheckBox Name='newGpoGroupsCheckBox' Content='Create the security filtering groups'/>
                                            <StackPanel Name='newGpoGroupsPanel' Spacing='6' Margin='28,0,0,0' IsVisible='False'>
                                                <TextBlock Name='newGpoGroupsTextBlock' TextWrapping='Wrap' FontSize='12'
                                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                <Grid ColumnDefinitions='Auto,*'>
                                                    <TextBlock Text='Groups in' VerticalAlignment='Center' Margin='0,0,12,0'
                                                               Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                    <ComboBox Grid.Column='1' Name='newGpoGroupsContainerComboBox' HorizontalAlignment='Stretch'/>
                                                </Grid>
                                            </StackPanel>
                                            <TextBlock Name='newGpoErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='newGpoCreateButton' Content='Create' MinWidth='100'/>
                                                <Button Name='newGpoCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Confirmation of the deletion of a link, as GPMC asks for it -->
                                    <Border Name='deleteLinkPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='#D13438'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='deleteLinkTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='deleteLinkConfirmButton' Content='Delete link' MinWidth='120'/>
                                                <Button Name='deleteLinkCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Approval of a GPO waiting for it (approval workflow) -->
                                    <Border Name='approveGpoPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='#107C10'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='approveGpoTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <!-- What the add-ons tell the approver (their hook ApprovalNote) -->
                                            <Border Name='approveGpoAddOnBorder' BorderThickness='3,0,0,0' BorderBrush='#0078D4' Padding='8,2,0,2' IsVisible='False'>
                                                <TextBlock Name='approveGpoAddOnTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            </Border>
                                            <Grid ColumnDefinitions='Auto,*'>
                                                <TextBlock Text='The creators' VerticalAlignment='Center' Margin='0,0,12,0'
                                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                <ComboBox Grid.Column='1' Name='approveGpoRightsComboBox' HorizontalAlignment='Stretch'>
                                                    <ComboBoxItem Content='Read it only: they cannot change it anymore' Tag='ReadOnly'/>
                                                    <ComboBoxItem Content='Keep editing its settings: each change needs a new approval' Tag='EditSettings'/>
                                                </ComboBox>
                                            </Grid>
                                            <!-- Security filtering groups APPLY_<GPO> and DENY_<GPO>, created by the approver -->
                                            <CheckBox Name='approveGpoGroupsCheckBox' Content='Create the security filtering groups'/>
                                            <TextBlock Name='approveGpoGroupsTextBlock' TextWrapping='Wrap' FontSize='12' Margin='28,0,0,0'
                                                       Foreground='{DynamicResource SecondaryTextBrush}'/>
                                            <Grid ColumnDefinitions='Auto,*' RowDefinitions='Auto,Auto' Name='approveGpoFilteringGrid'>
                                                <TextBlock Text='Applies to' VerticalAlignment='Center' Margin='0,0,12,6'
                                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                <AutoCompleteBox Grid.Column='1' Name='approveGpoApplyToTextBox' Margin='0,0,0,6' Watermark='A group of the domain, or Authenticated Users'/>
                                                <TextBlock Grid.Row='1' Text='Denied to' VerticalAlignment='Center' Margin='0,0,12,0'
                                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                <AutoCompleteBox Grid.Row='1' Grid.Column='1' Name='approveGpoDenyToTextBox' Watermark='A group of the domain (optional)'/>
                                            </Grid>
                                            <!-- What the console does not interpret: reviewed elsewhere, and said so, before the approval -->
                                            <StackPanel Name='approveGpoUninterpretedPanel' Spacing='4' IsVisible='False'>
                                                <TextBlock Name='approveGpoUninterpretedTextBlock' TextWrapping='Wrap' Foreground='#CA5010'/>
                                                <CheckBox Name='approveGpoUninterpretedCheckBox' Content='I reviewed these settings with GPMC, or in the files of the GPO'/>
                                            </StackPanel>
                                            <TextBlock Name='approveGpoErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='approveGpoConfirmButton' Content='Approve' MinWidth='110'/>
                                                <Button Name='approveGpoCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Confirmation of the deletion of a GPO, backed up first -->
                                    <Border Name='deleteGpoPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='#D13438'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='deleteGpoTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='deleteGpoConfirmButton' Content='Delete GPO' MinWidth='120'/>
                                                <Button Name='deleteGpoCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Rename of a GPO or of a WMI filter, as GPMC: its name only -->
                                    <Border Name='renamePanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='renameTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='renameTextBox' Watermark='New name'/>
                                            <TextBlock Name='renameErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='renameConfirmButton' Content='Rename' MinWidth='110'/>
                                                <Button Name='renameCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- New Starter GPO, as GPMC: empty or with the Administrative Templates of a GPO -->
                                    <Border Name='starterGpoPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='starterGpoTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='starterGpoNameTextBox' Watermark='Name of the new Starter GPO'/>
                                            <TextBox Name='starterGpoDescriptionTextBox' Watermark='Its description (optional)' AcceptsReturn='True' TextWrapping='Wrap' MinHeight='60'/>
                                            <Grid ColumnDefinitions='Auto,*'>
                                                <TextBlock Text='Settings' VerticalAlignment='Center' Margin='0,0,12,0'
                                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                <ComboBox Grid.Column='1' Name='starterGpoSourceComboBox' HorizontalAlignment='Stretch'
                                                          ToolTip.Tip='A Starter GPO holds Administrative Templates only: those of a GPO, or none'/>
                                            </Grid>
                                            <TextBlock Name='starterGpoErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='starterGpoCreateButton' Content='Create' MinWidth='100'/>
                                                <Button Name='starterGpoCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Deletion of a Custom Starter GPO, once confirmed -->
                                    <Border Name='deleteStarterGpoPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='#D13438'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='deleteStarterGpoTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBlock Name='deleteStarterGpoErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='deleteStarterGpoConfirmButton' Content='Delete' MinWidth='100'/>
                                                <Button Name='deleteStarterGpoCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Copy of a GPO, as Copy and Paste of GPMC: a new GPO, not linked -->
                                    <Border Name='gpoCopyPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='gpoCopyTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='gpoCopyNameTextBox' Watermark='Name of the new GPO'/>
                                            <Grid ColumnDefinitions='Auto,*'>
                                                <TextBlock Text='Permissions' VerticalAlignment='Center' Margin='0,0,12,0'
                                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                <ComboBox Grid.Column='1' Name='gpoCopyPermissionComboBox' HorizontalAlignment='Stretch'>
                                                    <ComboBoxItem Content='Use the default permissions for new GPOs'/>
                                                    <ComboBoxItem Content='Preserve the existing permissions'/>
                                                </ComboBox>
                                            </Grid>
                                            <TextBlock Name='gpoCopyPermissionTextBlock' TextWrapping='Wrap' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'
                                                       IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <TextBlock Name='gpoCopyErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='gpoCopyConfirmButton' Content='Copy' MinWidth='110'/>
                                                <Button Name='gpoCopyCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- A deleted GPO deleted for good: all its backups -->
                                    <Border Name='purgeDeletedGpoPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='#D13438'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='purgeDeletedGpoTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='purgeDeletedGpoConfirmButton' Content='Delete for good' MinWidth='120'/>
                                                <Button Name='purgeDeletedGpoCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- A deleted GPO created again from its backup -->
                                    <Border Name='restoreGpoPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='restoreGpoTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <CheckBox Name='restoreGpoLinkCheckBox'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='restoreGpoConfirmButton' Content='Restore' MinWidth='110'/>
                                                <Button Name='restoreGpoCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Import Settings, as GPMC: the settings of a backup (GPMC or HMAD), with a migration table -->
                                    <Border Name='importGpoPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='importGpoTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBlock Text='Folder of the backups (GPMC or HMAD)' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                            <Grid ColumnDefinitions='*,Auto'>
                                                <TextBox Grid.Column='0' Name='importGpoPathTextBox' Watermark='C:\backupGPO'/>
                                                <Button Grid.Column='1' Name='importGpoReadButton' Content='Read the backups' Margin='8,0,0,0'/>
                                            </Grid>
                                            <ComboBox Name='importGpoSourceComboBox' HorizontalAlignment='Stretch' PlaceholderText='No backup read yet'/>
                                            <TextBlock Text='Migration table (.migtable), optional' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                            <TextBox Name='importGpoTableTextBox' Watermark='C:\backupGPO\production.migtable'/>
                                            <CheckBox Name='importGpoExclusiveCheckBox' Content='Use the migration table exclusively: every account and path of the settings must be in it'/>
                                            <TextBlock Name='importGpoTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBlock Name='importGpoErrorTextBlock' TextWrapping='Wrap' Foreground='#D13438'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='importGpoConfirmButton' Content='Import' MinWidth='110' Classes='accent' IsEnabled='False'/>
                                                <Button Name='importGpoCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- A new WMI filter of the domain, or one changed, as GPMC: its name, description and WQL queries -->
                                    <Border Name='newWmiFilterPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='newWmiFilterTitleTextBlock' Text='New WMI filter' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBlock Text='Name' FontSize='12' Opacity='0.8' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='newWmiFilterNameTextBox' Watermark='Name'/>
                                            <TextBlock Text='Description' FontSize='12' Opacity='0.8' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='newWmiFilterDescriptionTextBox' Watermark='Description (optional)'/>
                                            <TextBlock Text='Namespace' FontSize='12' Opacity='0.8' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='newWmiFilterNamespaceTextBox' Text='root\CIMv2' Watermark='Namespace'/>
                                            <TextBlock Text='WQL queries, one per line (namespace: query for another namespace)' FontSize='12' Opacity='0.8' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='newWmiFilterQueryTextBox' AcceptsReturn='True' TextWrapping='Wrap' MinHeight='70'
                                                     Watermark='WQL queries, one per line: SELECT * FROM Win32_OperatingSystem WHERE ProductType = 1'/>
                                            <TextBlock Name='newWmiFilterErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='newWmiFilterCreateButton' Content='Create' MinWidth='100'/>
                                                <Button Name='newWmiFilterCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Export of a WMI filter to a .mof file, as GPMC -->
                                    <Border Name='exportWmiFilterPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='exportWmiFilterTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBlock Text='File (.mof), in the format of GPMC' FontSize='12' Opacity='0.8' Foreground='{DynamicResource TextBrush}'/>
                                            <Grid ColumnDefinitions='*,Auto'>
                                                <TextBox Name='exportWmiFilterPathTextBox'/>
                                                <Button Grid.Column='1' Name='exportWmiFilterBrowseButton' Content='Browse...' Margin='8,0,0,0'/>
                                            </Grid>
                                            <TextBlock Name='exportWmiFilterErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='exportWmiFilterConfirmButton' Content='Export' MinWidth='100'/>
                                                <Button Name='exportWmiFilterCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Import of a WMI filter from a .mof file (GPMC or HMAD), as GPMC -->
                                    <Border Name='importWmiFilterPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='importWmiFilterTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBlock Text='File (.mof) exported by GPMC or HMAD' FontSize='12' Opacity='0.8' Foreground='{DynamicResource TextBrush}'/>
                                            <Grid ColumnDefinitions='*,Auto,Auto'>
                                                <TextBox Name='importWmiFilterPathTextBox' Watermark='C:\Exports\Workstations.mof'/>
                                                <Button Grid.Column='1' Name='importWmiFilterBrowseButton' Content='Browse...' Margin='8,0,0,0'/>
                                                <Button Grid.Column='2' Name='importWmiFilterReadButton' Content='Read the file' Margin='8,0,0,0'/>
                                            </Grid>
                                            <TextBlock Name='importWmiFilterInfoTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'
                                                       IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <TextBlock Text='Name' FontSize='12' Opacity='0.8' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='importWmiFilterNameTextBox' Watermark='Name of the filter in this domain'/>
                                            <TextBlock Name='importWmiFilterErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='importWmiFilterConfirmButton' Content='Import' MinWidth='100' IsEnabled='False'/>
                                                <Button Name='importWmiFilterCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- A WMI filter given to a GPO from the filter: the GPOs the account edits that do not use it -->
                                    <Border Name='useWmiFilterPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='useWmiFilterTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='useWmiFilterSearchTextBox' Watermark='Search a GPO'/>
                                            <ListBox Name='useWmiFilterList' MaxHeight='240' SelectionMode='Single'>
                                                <ListBox.ItemTemplate>
                                                    <DataTemplate>
                                                        <TextBlock Text='{Binding DisplayName}' TextTrimming='CharacterEllipsis'/>
                                                    </DataTemplate>
                                                </ListBox.ItemTemplate>
                                            </ListBox>
                                            <TextBlock Name='useWmiFilterErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='useWmiFilterConfirmButton' Content='Use the filter' MinWidth='110' IsEnabled='False'/>
                                                <Button Name='useWmiFilterCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Change Domain Controller..., as GPMC: the domain read again from another one -->
                                    <Border Name='changeDcPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='changeDcTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBlock TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'
                                                       Text='GPMC changes the GPOs on the PDC emulator, which the other domain controllers replicate from. Samba does not replicate SYSVOL: a change made on another domain controller stays there.'/>
                                            <ListBox Name='changeDcList' MaxHeight='200' SelectionMode='Single'/>
                                            <TextBlock Name='changeDcErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='changeDcConfirmButton' Content='Change' MinWidth='110' IsEnabled='False'/>
                                                <Button Name='changeDcCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Deletion of a WMI filter no GPO uses -->
                                    <Border Name='deleteWmiFilterPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='#D13438'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='deleteWmiFilterTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='deleteWmiFilterConfirmButton' Content='Delete' MinWidth='120'/>
                                                <Button Name='deleteWmiFilterCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- Search of the GPOs, as the Search of GPMC: every criterion given must match; the results
                                         stay while one of them is selected in the tree -->
                                    <Border Name='gpoSearchPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='gpoSearchTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap'
                                                       Foreground='{DynamicResource TextBrush}'/>
                                            <Grid ColumnDefinitions='170,*' RowDefinitions='Auto,Auto,Auto,Auto,Auto,Auto,Auto,Auto,Auto'>
                                                <TextBlock Grid.Row='0' Text='Name' VerticalAlignment='Center' TextWrapping='Wrap' Margin='0,0,8,6'/>
                                                <TextBox Grid.Row='0' Grid.Column='1' Name='gpoSearchNameTextBox' Watermark='A part of the name, or * and ?' Margin='0,0,0,6'/>
                                                <TextBlock Grid.Row='1' Text='Links' VerticalAlignment='Center' TextWrapping='Wrap' Margin='0,0,8,6'/>
                                                <ComboBox Grid.Row='1' Grid.Column='1' Name='gpoSearchLinksComboBox' SelectedIndex='0' HorizontalAlignment='Stretch' Margin='0,0,0,6'>
                                                    <ComboBoxItem Content='Any'/>
                                                    <ComboBoxItem Content='Linked somewhere'/>
                                                    <ComboBoxItem Content='Linked nowhere'/>
                                                </ComboBox>
                                                <TextBlock Grid.Row='2' Text='WMI filter' VerticalAlignment='Center' TextWrapping='Wrap' Margin='0,0,8,6'/>
                                                <ComboBox Grid.Row='2' Grid.Column='1' Name='gpoSearchWmiFilterComboBox' HorizontalAlignment='Stretch' Margin='0,0,0,6'/>
                                                <TextBlock Grid.Row='3' Text='Permission of' VerticalAlignment='Center' TextWrapping='Wrap' Margin='0,0,8,6'/>
                                                <Grid Grid.Row='3' Grid.Column='1' ColumnDefinitions='*,Auto' Margin='0,0,0,6'>
                                                    <TextBox Name='gpoSearchAccountTextBox' Watermark='An account or a group, its name or its SID'/>
                                                    <ComboBox Grid.Column='1' Name='gpoSearchPermissionComboBox' SelectedIndex='0' Margin='8,0,0,0' MinWidth='170'>
                                                        <ComboBoxItem Content='Any permission'/>
                                                        <ComboBoxItem Content='Read'/>
                                                        <ComboBoxItem Content='Read and apply'/>
                                                        <ComboBoxItem Content='Edit settings'/>
                                                        <ComboBoxItem Content='Edit settings, delete, modify security'/>
                                                        <ComboBoxItem Content='Custom'/>
                                                    </ComboBox>
                                                </Grid>
                                                <TextBlock Grid.Row='4' Text='Client-side extension' VerticalAlignment='Center' TextWrapping='Wrap' Margin='0,0,8,6'/>
                                                <TextBox Grid.Row='4' Grid.Column='1' Name='gpoSearchExtensionTextBox' Watermark='Registry, Security, Scripts, Drive Maps...' Margin='0,0,0,6'/>
                                                <TextBlock Grid.Row='5' Text='Setting' VerticalAlignment='Center' TextWrapping='Wrap' Margin='0,0,8,6'/>
                                                <TextBox Grid.Row='5' Grid.Column='1' Name='gpoSearchSettingTextBox' Watermark='A policy, a setting, a registry key or value' Margin='0,0,0,6'/>
                                                <TextBlock Grid.Row='6' Text='GPO status' VerticalAlignment='Center' TextWrapping='Wrap' Margin='0,0,8,6'/>
                                                <ComboBox Grid.Row='6' Grid.Column='1' Name='gpoSearchStatusComboBox' SelectedIndex='0' HorizontalAlignment='Stretch' Margin='0,0,0,6'>
                                                    <ComboBoxItem Content='Any'/>
                                                    <ComboBoxItem Content='Enabled'/>
                                                    <ComboBoxItem Content='User configuration settings disabled'/>
                                                    <ComboBoxItem Content='Computer configuration settings disabled'/>
                                                    <ComboBoxItem Content='All settings disabled'/>
                                                </ComboBox>
                                                <TextBlock Grid.Row='7' Text='Approval' VerticalAlignment='Center' TextWrapping='Wrap' Margin='0,0,8,6'/>
                                                <ComboBox Grid.Row='7' Grid.Column='1' Name='gpoSearchApprovalComboBox' SelectedIndex='0' HorizontalAlignment='Stretch' Margin='0,0,0,6'>
                                                    <ComboBoxItem Content='Any'/>
                                                    <ComboBoxItem Content='Waiting for approval'/>
                                                    <ComboBoxItem Content='Approved'/>
                                                </ComboBox>
                                                <TextBlock Grid.Row='8' Text='Comment' VerticalAlignment='Center' TextWrapping='Wrap' Margin='0,0,8,0'/>
                                                <TextBox Grid.Row='8' Grid.Column='1' Name='gpoSearchCommentTextBox' Watermark='A part of the comment'/>
                                            </Grid>
                                            <TextBlock Name='gpoSearchErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='gpoSearchConfirmButton' MinWidth='100' HorizontalContentAlignment='Center'>
                                                    <StackPanel Orientation='Horizontal' Spacing='6'>
                                                        <PathIcon Data='{StaticResource Icon.search}' Width='14' Height='14'/>
                                                        <TextBlock Text='Search' VerticalAlignment='Center'/>
                                                    </StackPanel>
                                                </Button>
                                                <Button Name='gpoSearchCancelButton' Content='Close' MinWidth='100' HorizontalContentAlignment='Center'/>
                                            </StackPanel>
                                            <TextBlock Name='gpoSearchResultTextBlock' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <ListBox Name='gpoSearchList' MaxHeight='260' SelectionMode='Single'
                                                     ToolTip.Tip='Double-click or Enter: the GPO in the tree'>
                                                <ListBox.ItemTemplate>
                                                    <DataTemplate>
                                                        <TextBlock Text='{Binding DisplayName}' TextTrimming='CharacterEllipsis'/>
                                                    </DataTemplate>
                                                </ListBox.ItemTemplate>
                                            </ListBox>
                                        </StackPanel>
                                    </Border>

                                    <!-- Link of an existing GPO of the domain to the selected domain or OU, as GPMC -->
                                    <Border Name='linkGpoPanel' IsVisible='False' Margin='0,8,0,8' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'
                                            Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='8'>
                                            <TextBlock Name='linkGpoTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap'
                                                       Foreground='{DynamicResource TextBrush}'/>
                                            <TextBox Name='linkGpoFilterTextBox' Watermark='Search a GPO'/>
                                            <ListBox Name='linkGpoList' MaxHeight='240' SelectionMode='Single'>
                                                <ListBox.ItemTemplate>
                                                    <DataTemplate>
                                                        <TextBlock Text='{Binding DisplayName}' TextTrimming='CharacterEllipsis'/>
                                                    </DataTemplate>
                                                </ListBox.ItemTemplate>
                                            </ListBox>
                                            <TextBlock Name='linkGpoErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                <Button Name='linkGpoConfirmButton' Content='Link' MinWidth='100' IsEnabled='False'/>
                                                <Button Name='linkGpoCancelButton' Content='Cancel' MinWidth='100'/>
                                            </StackPanel>
                                        </StackPanel>
                                    </Border>

                                    <!-- What the last change of the directory did, and what failed -->
                                    <TextBlock Name='directoryResultTextBlock' TextWrapping='Wrap' Margin='0,8,0,0'
                                               IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>

                                    <Button Name='editGpoButton' IsVisible='False' Margin='0,8,0,8'>
                                        <StackPanel Orientation='Horizontal' Spacing='8'>
                                            <PathIcon Data='{StaticResource Icon.edit}'/>
                                            <TextBlock Text='Edit this GPO' VerticalAlignment='Center'/>
                                        </StackPanel>
                                    </Button>
                                    <!-- The WMI filter of the GPO, as the WMI Filtering of the Scope tab of GPMC -->
                                    <Grid Name='gpoWmiFilterPanel' ColumnDefinitions='180,*' IsVisible='False' Margin='0,0,0,8'>
                                        <TextBlock Text='Change the WMI filter' VerticalAlignment='Center' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        <ComboBox Grid.Column='1' Name='gpoWmiFilterComboBox' HorizontalAlignment='Stretch'
                                                  ToolTip.Tip='The computers apply the GPO only when each query of its WMI filter returns something'/>
                                    </Grid>
                                    <Button Name='editWmiFilterButton' IsVisible='False' Margin='0,8,0,8'>
                                        <StackPanel Orientation='Horizontal' Spacing='8'>
                                            <PathIcon Data='{StaticResource Icon.edit}'/>
                                            <TextBlock Text='Edit this WMI filter' VerticalAlignment='Center'/>
                                        </StackPanel>
                                    </Button>
                                    <StackPanel Orientation='Horizontal' Spacing='8'>
                                        <Button Name='restoreDeletedGpoButton' IsVisible='False' Margin='0,8,0,8'>
                                            <StackPanel Orientation='Horizontal' Spacing='8'>
                                                <PathIcon Data='{StaticResource Icon.arrow-undo}'/>
                                                <TextBlock Text='Restore this GPO...' VerticalAlignment='Center'/>
                                            </StackPanel>
                                        </Button>
                                        <Button Name='purgeDeletedGpoButton' IsVisible='False' Margin='0,8,0,8'>
                                            <StackPanel Orientation='Horizontal' Spacing='8'>
                                                <PathIcon Data='{StaticResource Icon.delete-dismiss}'/>
                                                <TextBlock Text='Delete for good...' VerticalAlignment='Center'/>
                                            </StackPanel>
                                        </Button>
                                    </StackPanel>

                                    <ItemsControl Name='directoryPropertiesList'>
                                        <ItemsControl.ItemTemplate>
                                            <DataTemplate>
                                                <Grid ColumnDefinitions='180,*' Margin='0,3'>
                                                    <!-- A long name (in French) wraps instead of running over its value -->
                                                    <TextBlock Grid.Column='0' Text='{Binding Key}' Foreground='{DynamicResource SecondaryTextBrush}'
                                                               TextWrapping='Wrap' Margin='0,0,8,0'/>
                                                    <SelectableTextBlock Grid.Column='1' Text='{Binding Value}' TextWrapping='Wrap'/>
                                                </Grid>
                                            </DataTemplate>
                                        </ItemsControl.ItemTemplate>
                                    </ItemsControl>

                                    <!-- The comment of the GPO (GPO.cmt), as the Details tab of GPMC; saved by an account that edits it -->
                                    <StackPanel Name='gpoCommentPanel' IsVisible='False' Margin='0,12,0,0' Spacing='6'>
                                        <TextBlock Text='Comment' FontSize='12' FontWeight='SemiBold' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        <TextBox Name='gpoCommentTextBox' AcceptsReturn='True' TextWrapping='Wrap' MinHeight='56' MaxHeight='160'
                                                 Watermark='No comment'/>
                                        <!-- A grid, not a horizontal panel: a long message wraps in the width left. -->
                                        <Grid ColumnDefinitions='Auto,*'>
                                            <Button Name='gpoCommentSaveButton' IsEnabled='False' VerticalAlignment='Top'>
                                                <StackPanel Orientation='Horizontal' Spacing='8'>
                                                    <PathIcon Data='{StaticResource Icon.save}'/>
                                                    <TextBlock Text='Save the comment' VerticalAlignment='Center'/>
                                                </StackPanel>
                                            </Button>
                                            <TextBlock Name='gpoCommentStatusTextBlock' Grid.Column='1' Margin='8,0,0,0' VerticalAlignment='Center' TextWrapping='Wrap'/>
                                        </Grid>
                                    </StackPanel>

                                    <TextBlock Name='linksHeaderTextBlock' FontSize='12' FontWeight='SemiBold'
                                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,16,0,4'/>
                                    <ItemsControl Name='linksList'>
                                        <ItemsControl.ItemTemplate>
                                            <DataTemplate>
                                                <Border BorderThickness='0,0,0,1' BorderBrush='{DynamicResource BorderBrush}' Padding='0,6'>
                                                    <Grid ColumnDefinitions='Auto,*' RowDefinitions='Auto,Auto,Auto'>
                                                        <TextBlock Grid.Row='0' Grid.Column='0' Text='{Binding Order}' FontWeight='SemiBold' Margin='0,0,12,0'/>
                                                        <TextBlock Grid.Row='0' Grid.Column='1' Text='{Binding Name}' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                                        <TextBlock Grid.Row='1' Grid.Column='1' Text='{Binding Location}' TextWrapping='Wrap' IsVisible='{Binding Location, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'
                                                                   Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                        <StackPanel Grid.Row='2' Grid.Column='1' Orientation='Horizontal' Spacing='16'>
                                                            <TextBlock Text='{Binding Enforced}'/>
                                                            <TextBlock Text='{Binding LinkEnabled}'/>
                                                            <TextBlock Text='{Binding Status}' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                        </StackPanel>
                                                    </Grid>
                                                </Border>
                                            </DataTemplate>
                                        </ItemsControl.ItemTemplate>
                                    </ItemsControl>
                                </StackPanel>
                            </ScrollViewer>
                        </TabItem>
                        <!-- The links of a domain or OU, as GPMC: their link order, changed with the arrows -->
                        <TabItem Name='linkedGposTab' Header='Linked GPOs' IsVisible='False'>
                            <Grid Margin='16,8' RowDefinitions='Auto,Auto,Auto,*,Auto'>
                                <TextBlock Grid.Row='0' Name='linkedGposInfoTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <WrapPanel Grid.Row='1' Orientation='Horizontal' Margin='0,8,0,0'>
                                    <Button Name='linkedGposTopButton' Content='Move to top' Margin='0,0,8,4' IsEnabled='False'/>
                                    <Button Name='linkedGposUpButton' Content='Move up' Margin='0,0,8,4' IsEnabled='False'/>
                                    <Button Name='linkedGposDownButton' Content='Move down' Margin='0,0,8,4' IsEnabled='False'/>
                                    <Button Name='linkedGposBottomButton' Content='Move to bottom' Margin='0,0,8,4' IsEnabled='False'/>
                                </WrapPanel>
                                <!-- In a narrow pane the names keep their room: the list scrolls instead -->
                                <ScrollViewer Grid.Row='2' Grid.RowSpan='2' Name='linkedGposScroll' HorizontalScrollBarVisibility='Auto' VerticalScrollBarVisibility='Disabled'>
                                    <Grid RowDefinitions='Auto,*' MinWidth='560' MaxWidth='{Binding #linkedGposScroll.Bounds.Width}'>
                                        <Grid Grid.Row='0' ColumnDefinitions='56,3*,80,72,2*,84' Margin='12,8,12,2'>
                                            <TextBlock Grid.Column='0' Text='Order' FontWeight='SemiBold'/>
                                            <TextBlock Grid.Column='1' Text='GPO' FontWeight='SemiBold'/>
                                            <TextBlock Grid.Column='2' Text='Enforced' FontWeight='SemiBold'/>
                                            <TextBlock Grid.Column='3' Text='Enabled' FontWeight='SemiBold'/>
                                            <TextBlock Grid.Column='4' Text='Status' FontWeight='SemiBold'/>
                                            <TextBlock Grid.Column='5' Text='WMI Filter' FontWeight='SemiBold'/>
                                        </Grid>
                                        <Grid Grid.Row='1'>
                                            <ListBox Name='linkedGposList'>
                                                <ListBox.ItemTemplate>
                                                    <DataTemplate>
                                                        <Grid ColumnDefinitions='56,3*,80,72,2*,84'>
                                                            <TextBlock Grid.Column='0' Text='{Binding Order}' FontWeight='SemiBold'/>
                                                            <TextBlock Grid.Column='1' Text='{Binding Name}' TextWrapping='Wrap' ToolTip.Tip='{Binding Name}' Margin='0,0,8,0'/>
                                                            <TextBlock Grid.Column='2' Text='{Binding Enforced}'/>
                                                            <TextBlock Grid.Column='3' Text='{Binding LinkEnabled}'/>
                                                            <TextBlock Grid.Column='4' Text='{Binding Status}' TextTrimming='CharacterEllipsis' ToolTip.Tip='{Binding Status}' Margin='0,0,8,0'/>
                                                            <TextBlock Grid.Column='5' Text='{Binding WmiFilter}' TextTrimming='CharacterEllipsis' ToolTip.Tip='{Binding WmiFilter}'/>
                                                        </Grid>
                                                    </DataTemplate>
                                                </ListBox.ItemTemplate>
                                            </ListBox>
                                            <TextBlock Name='linkedGposEmptyTextBlock' TextWrapping='Wrap' Margin='12,8' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        </Grid>
                                    </Grid>
                                </ScrollViewer>
                                <TextBlock Grid.Row='4' Name='linkedGposStatusTextBlock' TextWrapping='Wrap' Margin='0,6,0,0'/>
                            </Grid>
                        </TabItem>
                        <!-- The GPOs that apply to a domain or OU, by precedence, as GPMC -->
                        <TabItem Name='inheritanceTab' Header='Inheritance' IsVisible='False'>
                            <Grid Margin='16,8' RowDefinitions='Auto,Auto,Auto,*'>
                                <TextBlock Grid.Row='0' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'
                                           Text='The GPOs that apply here, by precedence: 1 wins. The enforced links come first, from the domain down; then the others, from here up to the domain, or to an OU that blocks the inheritance. The security filtering and the WMI filters, which depend on each computer or user, are not taken into account.'/>
                                <Border Grid.Row='1' Name='inheritanceBlockedBorder' IsVisible='False' Margin='0,8,0,0' Padding='10,6' CornerRadius='4'
                                        BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                    <TextBlock Name='inheritanceBlockedTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                </Border>
                                <!-- In a narrow pane the names keep their room: the list scrolls instead -->
                                <ScrollViewer Grid.Row='2' Grid.RowSpan='2' Name='inheritanceScroll' HorizontalScrollBarVisibility='Auto' VerticalScrollBarVisibility='Disabled'>
                                    <Grid RowDefinitions='Auto,*' MinWidth='620' MaxWidth='{Binding #inheritanceScroll.Bounds.Width}'>
                                        <Grid Grid.Row='0' ColumnDefinitions='88,3*,2*,80,2*,84' Margin='12,8,12,2'>
                                            <TextBlock Grid.Column='0' Text='Precedence' FontWeight='SemiBold'/>
                                            <TextBlock Grid.Column='1' Text='GPO' FontWeight='SemiBold'/>
                                            <TextBlock Grid.Column='2' Text='Location' FontWeight='SemiBold' TextTrimming='CharacterEllipsis' Margin='0,0,8,0'/>
                                            <TextBlock Grid.Column='3' Text='Enforced' FontWeight='SemiBold'/>
                                            <TextBlock Grid.Column='4' Text='Status' FontWeight='SemiBold'/>
                                            <TextBlock Grid.Column='5' Text='WMI Filter' FontWeight='SemiBold'/>
                                        </Grid>
                                        <Grid Grid.Row='1'>
                                            <ListBox Name='inheritanceList'>
                                                <ListBox.ItemTemplate>
                                                    <DataTemplate>
                                                        <Grid ColumnDefinitions='88,3*,2*,80,2*,84'>
                                                            <TextBlock Grid.Column='0' Text='{Binding Precedence}' FontWeight='SemiBold'/>
                                                            <TextBlock Grid.Column='1' Text='{Binding Name}' TextWrapping='Wrap' ToolTip.Tip='{Binding Name}' Margin='0,0,8,0'/>
                                                            <TextBlock Grid.Column='2' Text='{Binding Location}' TextTrimming='CharacterEllipsis' ToolTip.Tip='{Binding Location}' Margin='0,0,8,0'/>
                                                            <TextBlock Grid.Column='3' Text='{Binding Enforced}'/>
                                                            <TextBlock Grid.Column='4' Text='{Binding Status}' TextTrimming='CharacterEllipsis' ToolTip.Tip='{Binding Status}' Margin='0,0,8,0'/>
                                                            <TextBlock Grid.Column='5' Text='{Binding WmiFilter}' TextTrimming='CharacterEllipsis' ToolTip.Tip='{Binding WmiFilter}'/>
                                                        </Grid>
                                                    </DataTemplate>
                                                </ListBox.ItemTemplate>
                                            </ListBox>
                                            <TextBlock Name='inheritanceEmptyTextBlock' TextWrapping='Wrap' Margin='12,8' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        </Grid>
                                    </Grid>
                                </ScrollViewer>
                            </Grid>
                        </TabItem>
                        <TabItem Name='settingsTab' Header='Settings' IsVisible='False'>
                            <ScrollViewer>
                                <StackPanel Margin='16,8' Spacing='4'>
                                    <Grid ColumnDefinitions='*,Auto'>
                                        <TextBlock Name='settingsStatusTextBlock' TextWrapping='Wrap' VerticalAlignment='Center' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        <!-- The report of the GPO, as GPMC saves it: an HTML page (Get-PSGPOReport) -->
                                        <Button Grid.Column='1' Name='settingsReportButton' Margin='12,0,0,0' ToolTip.Tip='An HTML page of the GPO: its details, links, delegation and settings (Get-PSGPOReport)'>
                                            <StackPanel Orientation='Horizontal' Spacing='6'>
                                                <PathIcon Data='{StaticResource Icon.save}' Width='14' Height='14'/>
                                                <TextBlock Text='Save report...' VerticalAlignment='Center'/>
                                            </StackPanel>
                                        </Button>
                                    </Grid>
                                    <TextBlock Name='settingsReportStatusTextBlock' TextWrapping='Wrap'
                                               IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                    <TextBlock Name='computerSettingsHeader' FontSize='14' FontWeight='SemiBold' Margin='0,8,0,0' Foreground='{DynamicResource TextBrush}'/>
                                    <ItemsControl Name='computerSettingsList'>
                                        <ItemsControl.ItemTemplate>
                                            <DataTemplate>
                                                <Border BorderThickness='0,0,0,1' BorderBrush='{DynamicResource BorderBrush}' Padding='0,6'>
                                                    <StackPanel Spacing='2'>
                                                        <TextBlock Text='{Binding Path}' FontSize='11' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                        <Grid ColumnDefinitions='*,Auto'>
                                                            <SelectableTextBlock Grid.Column='0' Text='{Binding Name}' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                                            <TextBlock Grid.Column='1' Text='{Binding ShortState}' Margin='12,0,0,0'/>
                                                        </Grid>
                                                        <SelectableTextBlock Text='{Binding LongState}' TextWrapping='Wrap' Margin='12,2,0,0'
                                                                             IsVisible='{Binding LongState, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                                        <SelectableTextBlock Text='{Binding Options}' TextWrapping='Wrap' Margin='12,2,0,0'
                                                                             IsVisible='{Binding Options, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                                    </StackPanel>
                                                </Border>
                                            </DataTemplate>
                                        </ItemsControl.ItemTemplate>
                                    </ItemsControl>
                                    <TextBlock Name='userSettingsHeader' FontSize='14' FontWeight='SemiBold' Margin='0,16,0,0' Foreground='{DynamicResource TextBrush}'/>
                                    <ItemsControl Name='userSettingsList'>
                                        <ItemsControl.ItemTemplate>
                                            <DataTemplate>
                                                <Border BorderThickness='0,0,0,1' BorderBrush='{DynamicResource BorderBrush}' Padding='0,6'>
                                                    <StackPanel Spacing='2'>
                                                        <TextBlock Text='{Binding Path}' FontSize='11' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                        <Grid ColumnDefinitions='*,Auto'>
                                                            <SelectableTextBlock Grid.Column='0' Text='{Binding Name}' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                                            <TextBlock Grid.Column='1' Text='{Binding ShortState}' Margin='12,0,0,0'/>
                                                        </Grid>
                                                        <SelectableTextBlock Text='{Binding LongState}' TextWrapping='Wrap' Margin='12,2,0,0'
                                                                             IsVisible='{Binding LongState, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                                        <SelectableTextBlock Text='{Binding Options}' TextWrapping='Wrap' Margin='12,2,0,0'
                                                                             IsVisible='{Binding Options, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                                    </StackPanel>
                                                </Border>
                                            </DataTemplate>
                                        </ItemsControl.ItemTemplate>
                                    </ItemsControl>
                                    <!-- What the computers apply but the console does not read: extensions, files -->
                                    <Border Name='uninterpretedSettingsBorder' IsVisible='False' Margin='0,16,0,0' Padding='12' CornerRadius='4'
                                            BorderThickness='1' BorderBrush='#CA5010' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                        <StackPanel Spacing='4'>
                                            <TextBlock Name='uninterpretedSettingsHeader' FontSize='14' FontWeight='SemiBold' Foreground='#CA5010' TextWrapping='Wrap'/>
                                            <TextBlock FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'
                                                       Text='The computers apply them, but the console does not show what they do: review them with GPMC, or in the files of the GPO, before approving it.'/>
                                            <ItemsControl Name='uninterpretedSettingsList'>
                                                <ItemsControl.ItemTemplate>
                                                    <DataTemplate>
                                                        <Border BorderThickness='0,0,0,1' BorderBrush='{DynamicResource BorderBrush}' Padding='0,6'>
                                                            <StackPanel Spacing='2'>
                                                                <TextBlock Text='{Binding Path}' FontSize='11' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                                <Grid ColumnDefinitions='*,Auto'>
                                                                    <SelectableTextBlock Grid.Column='0' Text='{Binding Name}' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                                                    <TextBlock Grid.Column='1' Text='{Binding ShortState}' Margin='12,0,0,0'/>
                                                                </Grid>
                                                                <SelectableTextBlock Text='{Binding LongState}' TextWrapping='Wrap' Margin='12,2,0,0'
                                                                                     IsVisible='{Binding LongState, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                                                <SelectableTextBlock Text='{Binding Options}' TextWrapping='Wrap' Margin='12,2,0,0'
                                                                                     IsVisible='{Binding Options, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                                            </StackPanel>
                                                        </Border>
                                                    </DataTemplate>
                                                </ItemsControl.ItemTemplate>
                                            </ItemsControl>
                                        </StackPanel>
                                    </Border>
                                </StackPanel>
                            </ScrollViewer>
                        </TabItem>
                        <!-- Permissions of the GPO, as the Scope (security filtering) and Delegation tabs of GPMC -->
                        <TabItem Name='delegationTab' Header='Delegation' IsVisible='False'>
                            <ScrollViewer>
                                <StackPanel Margin='16,8' Spacing='6'>
                                    <TextBlock Text='Security Filtering' FontSize='14' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}'/>
                                    <TextBlock Text='The settings in this GPO apply only to the following groups, users, and computers:' TextWrapping='Wrap'
                                               Foreground='{DynamicResource SecondaryTextBrush}'/>
                                    <ListBox Name='filteringList' MaxHeight='160'>
                                        <ListBox.ItemTemplate>
                                            <DataTemplate>
                                                <TextBlock Text='{Binding Name}'/>
                                            </DataTemplate>
                                        </ListBox.ItemTemplate>
                                    </ListBox>
                                    <Grid ColumnDefinitions='*,Auto,Auto'>
                                        <AutoCompleteBox Grid.Column='0' Name='filteringNameTextBox' Watermark='Group, user or computer (PC01`$)'/>
                                        <Button Grid.Column='1' Name='filteringAddButton' Content='Add' Margin='8,0,0,0'/>
                                        <Button Grid.Column='2' Name='filteringRemoveButton' Content='Remove' Margin='8,0,0,0' IsEnabled='False'/>
                                    </Grid>
                                    <TextBlock Text='Delegation' FontSize='14' FontWeight='SemiBold' Margin='0,12,0,0' Foreground='{DynamicResource TextBrush}'/>
                                    <TextBlock Text='These groups and users have the specified permission for this GPO:' TextWrapping='Wrap'
                                               Foreground='{DynamicResource SecondaryTextBrush}'/>
                                    <Grid ColumnDefinitions='*,280,90' Margin='12,0,12,0'>
                                        <TextBlock Grid.Column='0' Text='Name' FontWeight='SemiBold'/>
                                        <TextBlock Grid.Column='1' Text='Allowed Permissions' FontWeight='SemiBold'/>
                                        <TextBlock Grid.Column='2' Text='Inherited' FontWeight='SemiBold'/>
                                    </Grid>
                                    <ListBox Name='delegationList' MaxHeight='280'>
                                        <ListBox.ItemTemplate>
                                            <DataTemplate>
                                                <Grid ColumnDefinitions='*,280,90'>
                                                    <TextBlock Grid.Column='0' Text='{Binding Name}' TextTrimming='CharacterEllipsis'/>
                                                    <!-- An account of the security filtering: it applies the GPO, whatever its level -->
                                                    <DockPanel Grid.Column='1' Margin='0,0,8,0'>
                                                        <Border DockPanel.Dock='Right' IsVisible='{Binding Applies}' Background='{DynamicResource PrimaryBrush}'
                                                                CornerRadius='8' Padding='7,1' Margin='6,0,0,0' VerticalAlignment='Center'
                                                                ToolTip.Tip='Security filtering: this account reads and applies the GPO (Apply Group Policy).'>
                                                            <TextBlock Text='Applies' FontSize='11' Foreground='White'/>
                                                        </Border>
                                                        <TextBlock Text='{Binding PermissionText}' TextTrimming='CharacterEllipsis' VerticalAlignment='Center'
                                                                   ToolTip.Tip='{Binding PermissionText}'/>
                                                    </DockPanel>
                                                    <TextBlock Grid.Column='2' Text='{Binding InheritedText}'/>
                                                </Grid>
                                            </DataTemplate>
                                        </ListBox.ItemTemplate>
                                    </ListBox>
                                    <Grid ColumnDefinitions='*,Auto'>
                                        <AutoCompleteBox Grid.Column='0' Name='delegationNameTextBox' Watermark='Group, user or computer (PC01`$)'/>
                                        <ComboBox Grid.Column='1' Name='delegationPermissionComboBox' Margin='8,0,0,0' MinWidth='300' SelectedIndex='0'>
                                            <ComboBoxItem Content='Read' Tag='GpoRead'/>
                                            <ComboBoxItem Content='Read and apply' Tag='GpoApply'/>
                                            <ComboBoxItem Content='Edit settings' Tag='GpoEdit'/>
                                            <ComboBoxItem Content='Edit settings, delete, modify security' Tag='GpoEditDeleteModifySecurity'/>
                                        </ComboBox>
                                    </Grid>
                                    <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8'>
                                        <Button Name='delegationSetButton' Content='Set the permission'/>
                                        <Button Name='delegationRemoveButton' Content='Remove' IsEnabled='False'/>
                                    </StackPanel>
                                    <TextBlock Name='delegationStatusTextBlock' TextWrapping='Wrap' Margin='0,4,0,0'/>
                                </StackPanel>
                            </ScrollViewer>
                        </TabItem>
                        <!-- Delegation of the WMI filters, as GPMC: on WMI Filters, who creates filters; on a filter, who changes it -->
                        <TabItem Name='wmiDelegationTab' Header='Delegation' IsVisible='False'>
                            <ScrollViewer>
                                <StackPanel Margin='16,8' Spacing='6'>
                                    <TextBlock Name='wmiDelegationTitleTextBlock' FontSize='14' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                    <TextBlock Name='wmiDelegationInfoTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                    <Grid ColumnDefinitions='*,280,90' Margin='12,0,12,0'>
                                        <TextBlock Grid.Column='0' Text='Name' FontWeight='SemiBold'/>
                                        <TextBlock Grid.Column='1' Text='Allowed Permissions' FontWeight='SemiBold'/>
                                        <TextBlock Grid.Column='2' Text='Inherited' FontWeight='SemiBold'/>
                                    </Grid>
                                    <ListBox Name='wmiDelegationList' MaxHeight='280'>
                                        <ListBox.ItemTemplate>
                                            <DataTemplate>
                                                <Grid ColumnDefinitions='*,280,90'>
                                                    <TextBlock Grid.Column='0' Text='{Binding Name}' TextTrimming='CharacterEllipsis'/>
                                                    <TextBlock Grid.Column='1' Text='{Binding PermissionText}' TextTrimming='CharacterEllipsis' Margin='0,0,8,0'/>
                                                    <TextBlock Grid.Column='2' Text='{Binding InheritedText}'/>
                                                </Grid>
                                            </DataTemplate>
                                        </ListBox.ItemTemplate>
                                    </ListBox>
                                    <Grid ColumnDefinitions='*,Auto'>
                                        <AutoCompleteBox Grid.Column='0' Name='wmiDelegationNameTextBox' Watermark='Group or user'/>
                                        <ComboBox Grid.Column='1' Name='wmiDelegationPermissionComboBox' Margin='8,0,0,0' MinWidth='220'/>
                                    </Grid>
                                    <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8'>
                                        <Button Name='wmiDelegationSetButton' Content='Set the permission'/>
                                        <Button Name='wmiDelegationRemoveButton' Content='Remove' IsEnabled='False'/>
                                    </StackPanel>
                                    <TextBlock Name='wmiDelegationStatusTextBlock' TextWrapping='Wrap' Margin='0,4,0,0'/>
                                </StackPanel>
                            </ScrollViewer>
                        </TabItem>
                        <!-- History of the GPO: its backups as a timeline (oldest on the left), and what
                             changed at the selected one -->
                        <TabItem Name='historyTab' Header='History' IsVisible='False'>
                            <Grid RowDefinitions='Auto,Auto,Auto,Auto,Auto,*' Margin='16,8'>
                                <Grid Grid.Row='0' ColumnDefinitions='*,Auto,Auto' RowDefinitions='Auto,Auto'>
                                    <!-- Above its field: beside it, the French labels of the row left no room for the path -->
                                    <TextBlock Grid.ColumnSpan='3' Text='Backups in' FontSize='12' Margin='0,0,0,2'
                                               Foreground='{DynamicResource SecondaryTextBrush}'/>
                                    <TextBox Grid.Row='1' Grid.Column='0' Name='historyPathTextBox' Watermark='Folder of the backups'/>
                                    <Button Grid.Row='1' Grid.Column='1' Name='historyBackupButton' Margin='8,0,0,0'
                                            ToolTip.Tip='Back up this GPO, when it changed since its last backup'>
                                        <StackPanel Orientation='Horizontal' Spacing='6'>
                                            <PathIcon Data='{StaticResource Icon.save}' Width='14' Height='14'/>
                                            <TextBlock Text='Back up now' VerticalAlignment='Center'/>
                                        </StackPanel>
                                    </Button>
                                    <Button Grid.Row='1' Grid.Column='2' Name='historyBackupAllButton' Content='Back up all GPOs' Margin='8,0,0,0'
                                            ToolTip.Tip='Back up every GPO shown that changed since its last backup'/>
                                </Grid>
                                <TextBox Grid.Row='1' Name='historyCommentTextBox' Margin='0,8,0,0'
                                         Watermark='Comment of the next backup (optional): why the GPO changed, the ticket of the change'/>
                                <TextBlock Grid.Row='2' Name='historyStatusTextBlock' TextWrapping='Wrap' Margin='0,8,0,0'
                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <!-- The GPO compared to its approved version: what changed since, here or elsewhere -->
                                <Border Grid.Row='3' Name='historyDriftBorder' IsVisible='False' Margin='0,8,0,0' Padding='10,6'
                                        CornerRadius='4' BorderThickness='1' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                    <Grid ColumnDefinitions='*,Auto'>
                                        <TextBlock Name='historyDriftTextBlock' TextWrapping='Wrap' VerticalAlignment='Center'
                                                   Foreground='{DynamicResource TextBrush}'/>
                                        <Button Grid.Column='1' Name='historyDriftButton' Content='Show the changes' Margin='8,0,0,0' IsVisible='False'
                                                ToolTip.Tip='What changed from the approved version to the GPO now'/>
                                    </Grid>
                                </Border>
                                <ScrollViewer Grid.Row='4' Name='historyTimelineScrollViewer' Margin='0,8,0,0'
                                              HorizontalScrollBarVisibility='Auto' VerticalScrollBarVisibility='Disabled'>
                                    <ListBox Name='historyTimelineList' Background='Transparent' Margin='0,0,0,14'>
                                        <ListBox.ItemsPanel>
                                            <ItemsPanelTemplate><StackPanel Orientation='Horizontal'/></ItemsPanelTemplate>
                                        </ListBox.ItemsPanel>
                                        <ListBox.Styles>
                                            <!-- At the top: a node with labels is taller, and the others, centered,
                                                 would put their part of the line lower -->
                                            <Style Selector='ListBoxItem'>
                                                <Setter Property='Padding' Value='0'/>
                                                <Setter Property='Margin' Value='0'/>
                                                <Setter Property='VerticalContentAlignment' Value='Top'/>
                                            </Style>
                                        </ListBox.Styles>
                                        <ListBox.ItemTemplate>
                                            <DataTemplate>
                                                <Grid Width='150' RowDefinitions='24,Auto,Auto,Auto,Auto' Margin='0,6' Background='Transparent'
                                                      ToolTip.Tip='{Binding Comment}'>
                                                    <!-- The branch, through the node, as a git graph -->
                                                    <Rectangle Grid.Row='0' Height='3' VerticalAlignment='Center' Fill='{Binding LineBrush}'/>
                                                    <Ellipse Grid.Row='0' Width='18' Height='18' HorizontalAlignment='Center'
                                                             Fill='{Binding NodeFill}' Stroke='{Binding NodeStroke}' StrokeThickness='3'/>
                                                    <TextBlock Grid.Row='1' Text='{Binding Title}' FontSize='11' FontWeight='SemiBold' HorizontalAlignment='Center' Margin='0,4,0,0'/>
                                                    <TextBlock Grid.Row='2' Text='{Binding Subtitle}' FontSize='11' HorizontalAlignment='Center' TextAlignment='Center' TextWrapping='Wrap'
                                                               Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                    <TextBlock Grid.Row='3' Text='{Binding Summary}' FontSize='11' HorizontalAlignment='Center'/>
                                                    <TextBlock Grid.Row='4' Text='{Binding LabelsText}' FontSize='10' FontWeight='SemiBold' HorizontalAlignment='Center'
                                                               TextTrimming='CharacterEllipsis' Margin='4,2,4,0' Foreground='{Binding LabelBrush}' IsVisible='{Binding HasLabels}'/>
                                                </Grid>
                                            </DataTemplate>
                                        </ListBox.ItemTemplate>
                                    </ListBox>
                                </ScrollViewer>
                                <ScrollViewer Grid.Row='5' Margin='0,8,0,0'>
                                    <StackPanel Spacing='4' Margin='0,0,12,0'>
                                        <Grid ColumnDefinitions='*,Auto'>
                                            <TextBlock Name='historyCompareTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' VerticalAlignment='Center'/>
                                            <Button Grid.Column='1' Name='historyRestoreButton' Content='Restore this version...' Margin='8,0,0,0' IsVisible='False'
                                                    ToolTip.Tip='Put the GPO back as this backup has it'/>
                                        </Grid>
                                        <!-- Notes of the selected backup: its comment, its labels, the approved version -->
                                        <Border Name='historyNotesPanel' IsVisible='False' Margin='0,4,0,4' Padding='10' CornerRadius='4'
                                                BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                            <StackPanel Spacing='6'>
                                                <TextBlock Name='historyNotesInfoTextBlock' FontSize='11' TextWrapping='Wrap'
                                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                <TextBox Name='historyNotesCommentTextBox' AcceptsReturn='True' TextWrapping='Wrap' MinHeight='48'
                                                         Watermark='Comment of this backup'/>
                                                <Grid ColumnDefinitions='*,Auto,Auto,Auto'>
                                                    <TextBox Name='historyNotesLabelsTextBox' Watermark='Labels, separated by commas'/>
                                                    <CheckBox Grid.Column='1' Name='historyNotesApprovedCheckBox' Margin='12,0,0,0'
                                                              ToolTip.Tip='The approved version: the GPO is compared to it, to find what changed since'/>
                                                    <CheckBox Grid.Column='2' Name='historyNotesTemplateCheckBox' Margin='12,0,0,0'
                                                              ToolTip.Tip='A template: a new GPO can start with the settings of this backup'/>
                                                    <Button Grid.Column='3' Name='historyNotesSaveButton' Content='Save notes' Margin='8,0,0,0'/>
                                                </Grid>
                                            </StackPanel>
                                        </Border>
                                        <!-- Confirmation of a restore, as GPMC asks for it -->
                                        <Border Name='historyRestorePanel' IsVisible='False' Margin='0,4,0,4' Padding='12' CornerRadius='4'
                                                BorderThickness='1' BorderBrush='#D13438' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                            <StackPanel Spacing='8'>
                                                <TextBlock Name='historyRestoreTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                                <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                                    <Button Name='historyRestoreConfirmButton' Content='Restore' MinWidth='110'/>
                                                    <Button Name='historyRestoreCancelButton' Content='Cancel' MinWidth='100'/>
                                                </StackPanel>
                                            </StackPanel>
                                        </Border>
                                        <ItemsControl Name='historyChangesList'>
                                            <ItemsControl.ItemTemplate>
                                                <DataTemplate>
                                                    <Border BorderThickness='0,0,0,1' BorderBrush='{DynamicResource BorderBrush}' Padding='0,6'>
                                                        <Grid ColumnDefinitions='Auto,*'>
                                                            <Border Grid.Column='0' Background='{Binding ChangeBrush}' CornerRadius='3' Padding='6,1'
                                                                    VerticalAlignment='Top' Margin='0,2,10,0'>
                                                                <TextBlock Text='{Binding Change}' Foreground='White' FontSize='11' FontWeight='SemiBold'/>
                                                            </Border>
                                                            <StackPanel Grid.Column='1' Spacing='2'>
                                                                <TextBlock Text='{Binding Location}' FontSize='11' TextWrapping='Wrap'
                                                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                                <SelectableTextBlock Text='{Binding Name}' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                                                <SelectableTextBlock Text='{Binding Before}' TextWrapping='Wrap' Foreground='#D13438'
                                                                                     TextDecorations='Strikethrough' IsVisible='{Binding HasBefore}'/>
                                                                <SelectableTextBlock Text='{Binding After}' TextWrapping='Wrap' Foreground='#107C10'
                                                                                     IsVisible='{Binding HasAfter}'/>
                                                            </StackPanel>
                                                        </Grid>
                                                    </Border>
                                                </DataTemplate>
                                            </ItemsControl.ItemTemplate>
                                        </ItemsControl>
                                    </StackPanel>
                                </ScrollViewer>
                            </Grid>
                        </TabItem>
                        <!-- Status of the domain, as the Status tab of GPMC (Group Policy Infrastructure Status):
                             the GPOs of each domain controller compared to the baseline, and their problems -->
                        <TabItem Name='statusTab' Header='Status' IsVisible='False'>
                            <ScrollViewer>
                                <StackPanel Margin='16,8' Spacing='6'>
                                    <TextBlock Text='Group Policy infrastructure status' FontSize='14' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}'/>
                                    <TextBlock Text='This page shows the status of Active Directory and SYSVOL replication for this domain as it relates to Group Policy, and the problems of its GPOs.'
                                               TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                    <Grid ColumnDefinitions='*,Auto' Margin='0,4,0,0'>
                                        <StackPanel Grid.Column='0' Spacing='2'>
                                            <TextBlock Name='statusBaselineTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                            <TextBlock Name='statusCollectedTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        </StackPanel>
                                        <Button Grid.Column='1' Name='statusDetectButton' Content='Detect Now' VerticalAlignment='Top' Margin='8,0,0,0'/>
                                    </Grid>
                                    <TextBlock Name='statusResultTextBlock' TextWrapping='Wrap' IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                    <StackPanel Name='statusDataPanel' Spacing='6' IsVisible='False'>
                                        <TextBlock Text='Domain controllers' FontWeight='SemiBold' Margin='0,8,0,0' Foreground='{DynamicResource TextBrush}'/>
                                        <ListBox Name='statusControllerList' MaxHeight='180'>
                                            <ListBox.ItemTemplate>
                                                <DataTemplate>
                                                    <Grid ColumnDefinitions='Auto,*'>
                                                        <Ellipse Grid.Column='0' Width='10' Height='10' Fill='{Binding Brush}' Margin='0,0,10,0' VerticalAlignment='Center'/>
                                                        <StackPanel Grid.Column='1'>
                                                            <TextBlock Text='{Binding Name}' FontWeight='SemiBold'/>
                                                            <TextBlock Text='{Binding StateText}' TextWrapping='Wrap' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                        </StackPanel>
                                                    </Grid>
                                                </DataTemplate>
                                            </ListBox.ItemTemplate>
                                        </ListBox>
                                        <TextBlock Name='statusFindingsTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Margin='0,8,0,0' Foreground='{DynamicResource TextBrush}'/>
                                        <!-- The severities in a column as wide as the widest of them (Avertissement) -->
                                        <ListBox Name='statusFindingList' MaxHeight='380' Grid.IsSharedSizeScope='True'>
                                            <ListBox.ItemTemplate>
                                                <DataTemplate>
                                                    <Grid>
                                                        <Grid.ColumnDefinitions>
                                                            <ColumnDefinition Width='Auto' SharedSizeGroup='Severity'/>
                                                            <ColumnDefinition Width='*'/>
                                                        </Grid.ColumnDefinitions>
                                                        <Border Grid.Column='0' Background='{Binding Brush}' CornerRadius='8' Padding='7,1' Margin='0,2,10,0' MinWidth='76' VerticalAlignment='Top'>
                                                            <TextBlock Text='{Binding SeverityText}' FontSize='11' Foreground='White' HorizontalAlignment='Center'/>
                                                        </Border>
                                                        <StackPanel Grid.Column='1' Spacing='1'>
                                                            <TextBlock Text='{Binding Title}' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                                            <TextBlock Text='{Binding DomainController}' FontSize='11' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                            <SelectableTextBlock Text='{Binding Detail}' TextWrapping='Wrap'/>
                                                        </StackPanel>
                                                    </Grid>
                                                </DataTemplate>
                                            </ListBox.ItemTemplate>
                                        </ListBox>
                                    </StackPanel>
                                </StackPanel>
                            </ScrollViewer>
                        </TabItem>
                    </TabControl>
                </Grid>
            </Border>
        </Grid>

        <!-- Policy editor view: banner of the edited GPO, then TreeView | Splitter | Details -->
        <Grid Grid.Row='1' Name='editorView' RowDefinitions='Auto,*'>
        <Border Grid.Row='0' Name='editingBanner' IsVisible='False' Margin='16,16,16,0' Padding='12,8' CornerRadius='6'
                Background='{DynamicResource SecondaryBackgroundBrush}' BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}'>
            <StackPanel>
                <StackPanel Orientation='Horizontal' Spacing='8'>
                    <PathIcon Data='{StaticResource Icon.edit}' Foreground='{DynamicResource PrimaryBrush}'/>
                    <TextBlock Name='editingGpoTextBlock' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                </StackPanel>
                <TextBlock Text='The setting of each policy is read from the GPO (Registry.pol, GptTmpl.inf for the security settings); Apply saves it there.' FontSize='11'
                           Foreground='{DynamicResource SecondaryTextBrush}' TextWrapping='Wrap'/>
                <!-- The part of the GPO its status disables: saved, not applied -->
                <TextBlock Name='editingStatusTextBlock' FontSize='12' FontWeight='SemiBold' Foreground='#CA5010' TextWrapping='Wrap' Margin='0,4,0,0'
                           IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
            </StackPanel>
        </Border>
        <Grid Grid.Row='1' ColumnDefinitions='2*,Auto,3*' Margin='0'>

            <Border Grid.Column='0'
                    Background='{DynamicResource BackgroundBrush}'
                    Margin='16,16,8,16' CornerRadius='8' BorderThickness='1'
                    BorderBrush='{DynamicResource BorderBrush}'
                    BoxShadow='0 2 10 0 #1A000000'>
                <Grid RowDefinitions='Auto,*'>
                    <Border Grid.Row='0' Name='treeHeaderBorder'
                            Background='{DynamicResource HeaderBackgroundBrush}'
                            Padding='16,12' CornerRadius='8,8,0,0'>
                        <StackPanel>
                            <!-- The title gives way to the check box (longer in French) -->
                            <Grid ColumnDefinitions='Auto,*,Auto'>
                                <PathIcon Grid.Column='0' Data='{StaticResource Icon.tree}' Foreground='{DynamicResource HeaderTextBrush}' VerticalAlignment='Center'/>
                                <TextBlock Grid.Column='1' Text='Policy Structure' FontSize='15' FontWeight='SemiBold' Margin='8,0,8,0'
                                           TextTrimming='CharacterEllipsis' VerticalAlignment='Center'
                                           Foreground='{DynamicResource HeaderTextBrush}'/>
                                <!-- Editing a GPO: only the settings it configures -->
                                <CheckBox Grid.Column='2' Name='configuredOnlyCheckBox' Content='Configured settings only'
                                          IsVisible='False' Foreground='{DynamicResource HeaderTextBrush}'
                                          ToolTip.Tip='Shows only the policies and security settings this GPO configures'/>
                            </Grid>
                            <Grid ColumnDefinitions='Auto,*' Margin='0,4,0,0'>
                                <PathIcon Grid.Column='0' Data='{StaticResource Icon.location}' Width='12' Height='12'
                                          Margin='0,0,4,0' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <TextBlock Grid.Column='1' Name='breadcrumbTextBlock' Text='Select a policy to see its path'
                                           FontSize='11' Foreground='{DynamicResource SecondaryTextBrush}' TextTrimming='CharacterEllipsis'/>
                            </Grid>
                        </StackPanel>
                    </Border>

                    <TreeView Grid.Row='1' Name='treeView' Margin='8' ScrollViewer.HorizontalScrollBarVisibility='Disabled'>
                        <TreeView.Styles>
                            <Style Selector='TreeViewItem'>
                                <Setter Property='IsExpanded' Value='{Binding IsExpanded, Mode=TwoWay}'/>
                            </Style>
                        </TreeView.Styles>
                        <TreeView.ItemTemplate>
                            <TreeDataTemplate ItemsSource='{Binding Children}'>
                                <!-- The tooltip shows the node: its header, or its ToolTip (where the ADMX files come from) -->
                                <Grid ColumnDefinitions='Auto,*' Background='Transparent' ToolTip.Tip='{Binding}'>
                                    <PathIcon Grid.Column='0' Data='{Binding IconData}' Foreground='{Binding IconBrush}' VerticalAlignment='Center' Margin='0,0,6,0'/>
                                    <TextBlock Grid.Column='1' Text='{Binding Header}' TextTrimming='CharacterEllipsis'/>
                                </Grid>
                            </TreeDataTemplate>
                        </TreeView.ItemTemplate>
                        <TreeView.ContextMenu>
                            <ContextMenu>
                                <MenuItem Name='copyNameMenuItem' Header='Copy policy name'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.copy}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='copyRegistryMenuItem' Header='Copy registry path'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.copy}'/></MenuItem.Icon>
                                </MenuItem>
                                <Separator/>
                                <MenuItem Name='copyCommandMenuItem' Header='Copy PowerShell command'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.code}'/></MenuItem.Icon>
                                </MenuItem>
                            </ContextMenu>
                        </TreeView.ContextMenu>
                    </TreeView>
                </Grid>
            </Border>

            <GridSplitter Grid.Column='1' Width='6' HorizontalAlignment='Center'
                          VerticalAlignment='Stretch' Background='Transparent'/>

            <Border Grid.Column='2'
                    Background='{DynamicResource BackgroundBrush}'
                    Margin='8,16,16,16' CornerRadius='8' BorderThickness='1'
                    BorderBrush='{DynamicResource BorderBrush}'
                    BoxShadow='0 2 10 0 #1A000000'>
                <Grid RowDefinitions='Auto,*'>
                    <Border Grid.Row='0' Name='detailsHeaderBorder'
                            Background='{DynamicResource HeaderBackgroundBrush}'
                            Padding='16,12' CornerRadius='8,8,0,0'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.info}' Foreground='{DynamicResource HeaderTextBrush}'/>
                            <TextBlock Name='detailsTitleTextBlock' Text='Policy Details' FontSize='15' FontWeight='SemiBold'
                                       Foreground='{DynamicResource HeaderTextBrush}'/>
                        </StackPanel>
                    </Border>

                    <!-- Preferences ([MS-GPPREF]) of the selected type: its items, in their order, and the
                         form of the item created or edited. Shown instead of the tabs of a policy. -->
                    <Grid Grid.Row='1' Name='preferencesPanel' IsVisible='False' Margin='16,8' RowDefinitions='Auto,Auto,Auto,*'>
                        <StackPanel Grid.Row='0' Spacing='2'>
                            <TextBlock Name='preferencesTitleTextBlock' FontSize='16' FontWeight='SemiBold' TextWrapping='Wrap'/>
                            <TextBlock Name='preferencesInfoTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                        </StackPanel>
                        <WrapPanel Grid.Row='1' Name='preferencesToolbar' Orientation='Horizontal' Margin='0,8,0,0'>
                            <ComboBox Name='preferencesNewTypeComboBox' MinWidth='200' Margin='0,0,8,4'/>
                            <Button Name='preferencesNewButton' Margin='0,0,8,4'>
                                <StackPanel Orientation='Horizontal' Spacing='6'>
                                    <PathIcon Data='{StaticResource Icon.add}' Width='14' Height='14'/>
                                    <TextBlock Text='New item' VerticalAlignment='Center'/>
                                </StackPanel>
                            </Button>
                            <Button Name='preferencesEditButton' Content='Edit' Margin='0,0,8,4'/>
                            <Button Name='preferencesDeleteButton' Content='Delete' Margin='0,0,8,4'/>
                            <Button Name='preferencesUpButton' Content='Move up' Margin='0,0,8,4' ToolTip.Tip='The items apply in their order'/>
                            <Button Name='preferencesDownButton' Content='Move down' Margin='0,0,8,4'/>
                        </WrapPanel>
                        <TextBlock Grid.Row='2' Name='preferencesStatusTextBlock' TextWrapping='Wrap' Margin='0,4,0,0'
                                   IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                        <ScrollViewer Grid.Row='3' Margin='0,8,0,0'>
                            <StackPanel Spacing='8' Margin='0,0,12,0'>
                                <TextBlock Name='preferencesEmptyTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <ListBox Name='preferencesList' MaxHeight='320'>
                                    <ListBox.ItemTemplate>
                                        <DataTemplate>
                                            <StackPanel Spacing='2' Margin='0,2'>
                                                <TextBlock Text='{Binding Name}' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                                <TextBlock Text='{Binding Summary}' FontSize='12' TextWrapping='Wrap'/>
                                                <TextBlock Text='{Binding Flags}' FontSize='11' Foreground='#CA5010' TextWrapping='Wrap'
                                                           IsVisible='{Binding Flags, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            </StackPanel>
                                        </DataTemplate>
                                    </ListBox.ItemTemplate>
                                </ListBox>
                                <!-- Confirmation of a deletion -->
                                <Border Name='preferencesDeletePanel' IsVisible='False' Padding='12' CornerRadius='4'
                                        BorderThickness='1' BorderBrush='#D13438' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                    <StackPanel Spacing='8'>
                                        <TextBlock Name='preferencesDeleteTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                        <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                            <Button Name='preferencesDeleteConfirmButton' Content='Delete' MinWidth='100'/>
                                            <Button Name='preferencesDeleteCancelButton' Content='Cancel' MinWidth='100'/>
                                        </StackPanel>
                                    </StackPanel>
                                </Border>
                                <!-- The item created or edited -->
                                <Border Name='preferencesFormBorder' IsVisible='False' Padding='12' CornerRadius='4'
                                        BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                    <StackPanel Spacing='8'>
                                        <TextBlock Name='preferencesFormTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                        <ContentControl Name='preferencesFormHost'/>
                                        <TextBlock Name='preferencesFormErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap'
                                                   IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                        <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                            <Button Name='preferencesSaveButton' Width='100'>
                                                <StackPanel Orientation='Horizontal' Spacing='6'>
                                                    <PathIcon Data='{StaticResource Icon.save}' Width='14' Height='14'/>
                                                    <TextBlock Text='Save' VerticalAlignment='Center'/>
                                                </StackPanel>
                                            </Button>
                                            <Button Name='preferencesCancelButton' Content='Cancel' MinWidth='100'/>
                                        </StackPanel>
                                    </StackPanel>
                                </Border>
                            </StackPanel>
                        </ScrollViewer>
                    </Grid>

                    <!-- Restricted Groups: the groups of [Group Membership] in GptTmpl.inf -->
                    <Grid Grid.Row='1' Name='restrictedGroupsPanel' IsVisible='False' Margin='16,8' RowDefinitions='Auto,Auto,Auto,*'>
                        <StackPanel Grid.Row='0' Spacing='2'>
                            <TextBlock Text='Restricted Groups' FontSize='16' FontWeight='SemiBold' TextWrapping='Wrap'/>
                            <TextBlock Name='restrictedGroupsInfoTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'
                                       Text='The computers give each group the members defined, and remove the others; they add it to the groups it is a member of. In GptTmpl.inf, [Group Membership].'/>
                        </StackPanel>
                        <WrapPanel Grid.Row='1' Orientation='Horizontal' Margin='0,8,0,0'>
                            <Button Name='restrictedGroupsAddButton' Margin='0,0,8,4'>
                                <StackPanel Orientation='Horizontal' Spacing='6'>
                                    <PathIcon Data='{StaticResource Icon.add}' Width='14' Height='14'/>
                                    <TextBlock Text='Add group' VerticalAlignment='Center'/>
                                </StackPanel>
                            </Button>
                            <Button Name='restrictedGroupsEditButton' Content='Edit' Margin='0,0,8,4'/>
                            <Button Name='restrictedGroupsDeleteButton' Content='Delete' Margin='0,0,8,4'/>
                        </WrapPanel>
                        <TextBlock Grid.Row='2' Name='restrictedGroupsStatusTextBlock' TextWrapping='Wrap' Margin='0,4,0,0'
                                   IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                        <ScrollViewer Grid.Row='3' Margin='0,8,0,0'>
                            <StackPanel Spacing='8' Margin='0,0,12,0'>
                                <TextBlock Name='restrictedGroupsEmptyTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <ListBox Name='restrictedGroupsList' MaxHeight='320'>
                                    <ListBox.ItemTemplate>
                                        <DataTemplate>
                                            <StackPanel Spacing='2' Margin='0,2'>
                                                <TextBlock Text='{Binding Name}' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                                <TextBlock Text='{Binding Summary}' FontSize='12' TextWrapping='Wrap'/>
                                                <TextBlock Text='{Binding Flags}' FontSize='11' Foreground='#CA5010' TextWrapping='Wrap'
                                                           IsVisible='{Binding Flags, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            </StackPanel>
                                        </DataTemplate>
                                    </ListBox.ItemTemplate>
                                </ListBox>
                                <!-- Confirmation of a deletion -->
                                <Border Name='restrictedGroupsDeletePanel' IsVisible='False' Padding='12' CornerRadius='4'
                                        BorderThickness='1' BorderBrush='#D13438' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                    <StackPanel Spacing='8'>
                                        <TextBlock Name='restrictedGroupsDeleteTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                        <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                            <Button Name='restrictedGroupsDeleteConfirmButton' Content='Delete' MinWidth='100'/>
                                            <Button Name='restrictedGroupsDeleteCancelButton' Content='Cancel' MinWidth='100'/>
                                        </StackPanel>
                                    </StackPanel>
                                </Border>
                                <!-- The group added or edited -->
                                <Border Name='restrictedGroupsFormBorder' IsVisible='False' Padding='12' CornerRadius='4'
                                        BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                    <StackPanel Spacing='6'>
                                        <TextBlock Name='restrictedGroupsFormTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                        <TextBlock Text='Group' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        <AutoCompleteBox Name='restrictedGroupNameTextBox' Watermark='DOMAIN\group, or a SID: *S-1-5-32-544 (Administrators)'/>
                                        <!-- Each list as GPMC has it: its accounts (name and SID), one picked or typed below it, Add (or Enter) and Remove -->
                                        <CheckBox Name='restrictedGroupMembersCheckBox' Content='Members of this group: the computers keep these members only (empty: none)' IsChecked='True'/>
                                        <StackPanel Name='restrictedGroupMembersPanel' Spacing='6'>
                                            <ListBox Name='restrictedGroupMembersList' MinHeight='60' MaxHeight='180'/>
                                            <Grid ColumnDefinitions='*,Auto,Auto'>
                                                <AutoCompleteBox Grid.Column='0' Name='restrictedGroupMemberBox' Watermark='Administrators, Domain Admins, a name of the domain, or *S-1-...'/>
                                                <Button Grid.Column='1' Name='restrictedGroupAddMemberButton' Content='Add' Margin='8,0,0,0'/>
                                                <Button Grid.Column='2' Name='restrictedGroupRemoveMemberButton' Content='Remove' Margin='8,0,0,0'/>
                                            </Grid>
                                        </StackPanel>
                                        <TextBlock Text='This group is a member of' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        <ListBox Name='restrictedGroupMemberOfList' MinHeight='50' MaxHeight='140'/>
                                        <Grid ColumnDefinitions='*,Auto,Auto'>
                                            <AutoCompleteBox Grid.Column='0' Name='restrictedGroupMemberOfBox' Watermark='Administrators, Domain Admins, a name of the domain, or *S-1-...'/>
                                            <Button Grid.Column='1' Name='restrictedGroupAddMemberOfButton' Content='Add' Margin='8,0,0,0'/>
                                            <Button Grid.Column='2' Name='restrictedGroupRemoveMemberOfButton' Content='Remove' Margin='8,0,0,0'/>
                                        </Grid>
                                        <TextBlock Name='restrictedGroupsFormErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap'
                                                   IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                        <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                            <Button Name='restrictedGroupsSaveButton' Width='100'>
                                                <StackPanel Orientation='Horizontal' Spacing='6'>
                                                    <PathIcon Data='{StaticResource Icon.save}' Width='14' Height='14'/>
                                                    <TextBlock Text='Save' VerticalAlignment='Center'/>
                                                </StackPanel>
                                            </Button>
                                            <Button Name='restrictedGroupsCancelButton' Content='Cancel' MinWidth='100'/>
                                        </StackPanel>
                                    </StackPanel>
                                </Border>
                            </StackPanel>
                        </ScrollViewer>
                    </Grid>

                    <!-- Scripts of a kind (Startup, Shutdown, Logon, Logoff): scripts.ini and psscripts.ini -->
                    <Grid Grid.Row='1' Name='scriptsPanel' IsVisible='False' Margin='16,8' RowDefinitions='Auto,Auto,Auto,*'>
                        <StackPanel Grid.Row='0' Spacing='2'>
                            <TextBlock Name='scriptsTitleTextBlock' FontSize='16' FontWeight='SemiBold' TextWrapping='Wrap'/>
                            <TextBlock Name='scriptsInfoTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                        </StackPanel>
                        <WrapPanel Grid.Row='1' Orientation='Horizontal' Margin='0,8,0,0'>
                            <Button Name='scriptsAddButton' Margin='0,0,8,4'>
                                <StackPanel Orientation='Horizontal' Spacing='6'>
                                    <PathIcon Data='{StaticResource Icon.add}' Width='14' Height='14'/>
                                    <TextBlock Text='Add script' VerticalAlignment='Center'/>
                                </StackPanel>
                            </Button>
                            <Button Name='scriptsEditButton' Content='Edit' Margin='0,0,8,4'/>
                            <Button Name='scriptsDeleteButton' Content='Delete' Margin='0,0,8,4'/>
                            <Button Name='scriptsUpButton' Content='Move up' Margin='0,0,8,4' ToolTip.Tip='The scripts of a type run in their order'/>
                            <Button Name='scriptsDownButton' Content='Move down' Margin='0,0,8,4'/>
                            <ComboBox Name='scriptsOrderComboBox' MinWidth='260' Margin='0,0,8,4' ToolTip.Tip='psscripts.ini, [ScriptsConfig]'>
                                <ComboBoxItem Content='PowerShell scripts: as the computer decides' Tag=''/>
                                <ComboBoxItem Content='PowerShell scripts: run first' Tag='First'/>
                                <ComboBoxItem Content='PowerShell scripts: run last' Tag='Last'/>
                            </ComboBox>
                        </WrapPanel>
                        <TextBlock Grid.Row='2' Name='scriptsStatusTextBlock' TextWrapping='Wrap' Margin='0,4,0,0'
                                   IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                        <ScrollViewer Grid.Row='3' Margin='0,8,0,0'>
                            <StackPanel Spacing='8' Margin='0,0,12,0'>
                                <TextBlock Name='scriptsEmptyTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <ListBox Name='scriptsList' MaxHeight='280'>
                                    <ListBox.ItemTemplate>
                                        <DataTemplate>
                                            <StackPanel Spacing='2' Margin='0,2'>
                                                <TextBlock Text='{Binding Name}' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                                <TextBlock Text='{Binding Summary}' FontSize='12' TextWrapping='Wrap'/>
                                                <TextBlock Text='{Binding Flags}' FontSize='11' Foreground='#CA5010' TextWrapping='Wrap'
                                                           IsVisible='{Binding Flags, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            </StackPanel>
                                        </DataTemplate>
                                    </ListBox.ItemTemplate>
                                </ListBox>
                                <!-- The content of the selected script, when its file is in the GPO -->
                                <StackPanel Name='scriptsContentPanel' Spacing='4' IsVisible='False'>
                                    <TextBlock Name='scriptsContentTitleTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                    <TextBox Name='scriptsContentTextBox' IsReadOnly='True' AcceptsReturn='True' TextWrapping='NoWrap' MaxHeight='260'
                                             FontFamily='Cascadia Mono, Consolas, DejaVu Sans Mono, monospace' FontSize='12'/>
                                </StackPanel>
                                <!-- Confirmation of a deletion -->
                                <Border Name='scriptsDeletePanel' IsVisible='False' Padding='12' CornerRadius='4'
                                        BorderThickness='1' BorderBrush='#D13438' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                    <StackPanel Spacing='8'>
                                        <TextBlock Name='scriptsDeleteTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                        <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                            <Button Name='scriptsDeleteConfirmButton' Content='Delete' MinWidth='100'/>
                                            <Button Name='scriptsDeleteCancelButton' Content='Cancel' MinWidth='100'/>
                                        </StackPanel>
                                    </StackPanel>
                                </Border>
                                <!-- The script added or edited -->
                                <Border Name='scriptsFormBorder' IsVisible='False' Padding='12' CornerRadius='4'
                                        BorderThickness='1' BorderBrush='{DynamicResource PrimaryBrush}' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                    <StackPanel Spacing='6'>
                                        <TextBlock Name='scriptsFormTitleTextBlock' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                        <ComboBox Name='scriptsTypeComboBox' HorizontalAlignment='Stretch'>
                                            <ComboBoxItem Content='Script (scripts.ini)' Tag='Script'/>
                                            <ComboBoxItem Content='Windows PowerShell script (psscripts.ini)' Tag='PowerShell'/>
                                        </ComboBox>
                                        <TextBlock Text='Script name' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        <TextBox Name='scriptsNameTextBox' Watermark='A file of the folder of the scripts of the GPO (Set-Baseline.ps1), or a path: \\server\share\script.cmd'/>
                                        <TextBlock Text='Script parameters' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        <TextBox Name='scriptsParametersTextBox'/>
                                        <TextBlock Text='Copy a file of this computer into the GPO, under the script name (optional)' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                        <Grid ColumnDefinitions='*,Auto'>
                                            <TextBox Grid.Column='0' Name='scriptsCopyPathTextBox' Watermark='C:\Scripts\Set-Baseline.ps1'/>
                                            <Button Grid.Column='1' Name='scriptsCopyBrowseButton' Content='Browse...' Margin='8,0,0,0'/>
                                        </Grid>
                                        <TextBlock Name='scriptsFormErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap'
                                                   IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                        <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                            <Button Name='scriptsSaveButton' Width='100'>
                                                <StackPanel Orientation='Horizontal' Spacing='6'>
                                                    <PathIcon Data='{StaticResource Icon.save}' Width='14' Height='14'/>
                                                    <TextBlock Text='Save' VerticalAlignment='Center'/>
                                                </StackPanel>
                                            </Button>
                                            <Button Name='scriptsCancelButton' Content='Cancel' MinWidth='100'/>
                                        </StackPanel>
                                    </StackPanel>
                                </Border>
                            </StackPanel>
                        </ScrollViewer>
                    </Grid>

                    <!-- A certificate store of the public key policies: its certificates in Registry.pol -->
                    <Grid Grid.Row='1' Name='certificatesPanel' IsVisible='False' Margin='16,8' RowDefinitions='Auto,Auto,Auto,*'>
                        <StackPanel Grid.Row='0' Spacing='2'>
                            <TextBlock Name='certificatesTitleTextBlock' FontSize='16' FontWeight='SemiBold' TextWrapping='Wrap'/>
                            <TextBlock Name='certificatesInfoTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                        </StackPanel>
                        <Grid Grid.Row='1' ColumnDefinitions='*,Auto,Auto' Margin='0,8,0,0'>
                            <TextBox Grid.Column='0' Name='certificatesPathTextBox' Watermark='Certificate file to import: .cer, .crt or .pem (DER or Base-64)'/>
                            <Button Grid.Column='1' Name='certificatesImportButton' Margin='8,0,0,0'>
                                <StackPanel Orientation='Horizontal' Spacing='6'>
                                    <PathIcon Data='{StaticResource Icon.add}' Width='14' Height='14'/>
                                    <TextBlock Text='Import' VerticalAlignment='Center'/>
                                </StackPanel>
                            </Button>
                            <Button Grid.Column='2' Name='certificatesDeleteButton' Content='Delete' Margin='8,0,0,0'/>
                        </Grid>
                        <TextBlock Grid.Row='2' Name='certificatesStatusTextBlock' TextWrapping='Wrap' Margin='0,4,0,0'
                                   IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                        <ScrollViewer Grid.Row='3' Margin='0,8,0,0'>
                            <StackPanel Spacing='8' Margin='0,0,12,0'>
                                <TextBlock Name='certificatesEmptyTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <ListBox Name='certificatesList' MaxHeight='360'>
                                    <ListBox.ItemTemplate>
                                        <DataTemplate>
                                            <StackPanel Spacing='2' Margin='0,2'>
                                                <TextBlock Text='{Binding Name}' FontWeight='SemiBold' TextWrapping='Wrap'/>
                                                <TextBlock Text='{Binding Summary}' FontSize='12' TextWrapping='Wrap'/>
                                                <TextBlock Text='{Binding Flags}' FontSize='11' Foreground='#CA5010' TextWrapping='Wrap'
                                                           IsVisible='{Binding Flags, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                            </StackPanel>
                                        </DataTemplate>
                                    </ListBox.ItemTemplate>
                                </ListBox>
                                <!-- Confirmation of a deletion -->
                                <Border Name='certificatesDeletePanel' IsVisible='False' Padding='12' CornerRadius='4'
                                        BorderThickness='1' BorderBrush='#D13438' Background='{DynamicResource SecondaryBackgroundBrush}'>
                                    <StackPanel Spacing='8'>
                                        <TextBlock Name='certificatesDeleteTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                                        <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                                            <Button Name='certificatesDeleteConfirmButton' Content='Delete' MinWidth='100'/>
                                            <Button Name='certificatesDeleteCancelButton' Content='Cancel' MinWidth='100'/>
                                        </StackPanel>
                                    </StackPanel>
                                </Border>
                            </StackPanel>
                        </ScrollViewer>
                    </Grid>

                    <!-- Setting: what the administrator edits; Details: what the ADMX defines. -->
                    <TabControl Grid.Row='1' Name='detailsTabs' Margin='8,0,8,8'>
                        <TabItem Header='Setting'>
                            <ScrollViewer>
                                <StackPanel Margin='8'>
                                    <TextBlock Name='settingTitleTextBlock' FontSize='16' FontWeight='SemiBold'
                                               TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'
                                               Text='Select a policy in the tree'/>

                                    <StackPanel Orientation='Horizontal' Spacing='16' Margin='0,12,0,0'>
                                        <RadioButton Name='notConfiguredRadio' Content='Not Configured' IsChecked='True'/>
                                        <RadioButton Name='enabledRadio' Content='Enabled'/>
                                        <RadioButton Name='disabledRadio' Content='Disabled'/>
                                    </StackPanel>

                                    <!-- Editing a GPO: what its Registry.pol holds, and Apply to save the setting -->
                                    <!-- A grid, not a horizontal panel: a long message wraps in the width left. -->
                                    <Grid Name='applyPanel' ColumnDefinitions='Auto,*' Margin='0,12,0,0' IsVisible='False'>
                                        <Button Name='applySettingButton' IsEnabled='False' VerticalAlignment='Top'>
                                            <StackPanel Orientation='Horizontal' Spacing='8'>
                                                <PathIcon Data='{StaticResource Icon.save}'/>
                                                <TextBlock Text='Apply' VerticalAlignment='Center'/>
                                            </StackPanel>
                                        </Button>
                                        <TextBlock Name='applyStatusTextBlock' Grid.Column='1' Margin='12,0,0,0' VerticalAlignment='Center' TextWrapping='Wrap' FontSize='12'
                                                   Foreground='{DynamicResource SecondaryTextBrush}'/>
                                    </Grid>

                                    <TextBlock Text='Options' FontSize='12' FontWeight='SemiBold'
                                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,16,0,4'/>
                                    <Border BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}' CornerRadius='4' Padding='12'>
                                        <ContentControl Name='optionsHost'/>
                                    </Border>
                                    <TextBlock Name='settingErrorTextBlock' Foreground='#D13438' TextWrapping='Wrap' Margin='0,8,0,0'/>

                                    <TextBlock Name='previewHeaderTextBlock' Text='Registry Preview' FontSize='12' FontWeight='SemiBold'
                                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,16,0,4'/>
                                    <TextBlock Name='previewEmptyTextBlock' Foreground='{DynamicResource SecondaryTextBrush}'
                                               TextWrapping='Wrap' Text='Not configured: nothing is written to the registry.'/>
                                    <ItemsControl Name='registryPreviewList'>
                                        <ItemsControl.ItemTemplate>
                                            <DataTemplate>
                                                <Border BorderThickness='0,0,0,1' BorderBrush='{DynamicResource BorderBrush}' Padding='0,6'>
                                                    <Grid ColumnDefinitions='Auto,*' RowDefinitions='Auto,Auto,Auto,Auto'>
                                                        <TextBlock Grid.Row='0' Grid.ColumnSpan='2' FontWeight='SemiBold' Text='{Binding Title}'/>
                                                        <TextBlock Grid.Row='1' Grid.Column='0' Text='Key' Margin='0,2,12,0' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                        <SelectableTextBlock Grid.Row='1' Grid.Column='1' Text='{Binding Key}' TextWrapping='Wrap' Margin='0,2,0,0'/>
                                                        <TextBlock Grid.Row='2' Grid.Column='0' Text='Value' Margin='0,2,12,0' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                        <SelectableTextBlock Grid.Row='2' Grid.Column='1' Text='{Binding ValueName}' TextWrapping='Wrap' Margin='0,2,0,0'/>
                                                        <TextBlock Grid.Row='3' Grid.Column='0' Text='Data' Margin='0,2,12,0' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                        <SelectableTextBlock Grid.Row='3' Grid.Column='1' Text='{Binding Data}' TextWrapping='Wrap' Margin='0,2,0,0'/>
                                                    </Grid>
                                                </Border>
                                            </DataTemplate>
                                        </ItemsControl.ItemTemplate>
                                    </ItemsControl>
                                </StackPanel>
                            </ScrollViewer>
                        </TabItem>

                        <TabItem Header='Details'>
                            <ScrollViewer>
                                <StackPanel Name='detailsPanel' Margin='8'>
                                    <TextBlock Text='Display Name' FontSize='12' FontWeight='SemiBold'
                                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,8,0,4'/>
                                    <TextBox Name='displayNameTextBox' IsReadOnly='True' TextWrapping='Wrap'/>

                                    <TextBlock Text='Description' FontSize='12' FontWeight='SemiBold'
                                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,16,0,4'/>
                                    <TextBox Name='descriptionTextBox' IsReadOnly='True' TextWrapping='Wrap'
                                             AcceptsReturn='True' MinHeight='60' MaxHeight='240'/>

                                    <TextBlock Text='Scope' FontSize='12' FontWeight='SemiBold'
                                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,16,0,4'/>
                                    <TextBox Name='scopeTextBox' IsReadOnly='True'/>

                                    <TextBlock Text='Registry Key' FontSize='12' FontWeight='SemiBold'
                                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,16,0,4'/>
                                    <TextBox Name='registryPathTextBox' IsReadOnly='True'/>

                                    <TextBlock Text='Value Name' FontSize='12' FontWeight='SemiBold'
                                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,16,0,4'/>
                                    <TextBox Name='registryKeyTextBox' IsReadOnly='True'/>

                                    <TextBlock Text='Registry Values defined by the ADMX' FontSize='12' FontWeight='SemiBold'
                                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,16,0,4'/>
                                    <ItemsControl Name='registryValuesList'>
                                        <ItemsControl.ItemTemplate>
                                            <DataTemplate>
                                                <Border BorderThickness='0,0,0,1' BorderBrush='{DynamicResource BorderBrush}' Padding='0,6'>
                                                    <StackPanel Spacing='2'>
                                                        <TextBlock FontWeight='SemiBold' Text='{Binding Key}' TextWrapping='Wrap'/>
                                                        <SelectableTextBlock Text='{Binding Value}' TextWrapping='Wrap'/>
                                                    </StackPanel>
                                                </Border>
                                            </DataTemplate>
                                        </ItemsControl.ItemTemplate>
                                    </ItemsControl>
                                </StackPanel>
                            </ScrollViewer>
                        </TabItem>
                    </TabControl>
                </Grid>
            </Border>
        </Grid>
        </Grid>


        <!-- Status bar: this computer, its addresses, the domain and the domain controller read -->
        <Border Grid.Row='2' Name='statusBar' Background='{DynamicResource HeaderBackgroundBrush}'
                BorderThickness='0,1,0,0' BorderBrush='{DynamicResource BorderBrush}' Padding='16,6'>
            <ItemsControl Name='statusBarList'>
                <ItemsControl.ItemsPanel>
                    <ItemsPanelTemplate>
                        <WrapPanel Orientation='Horizontal'/>
                    </ItemsPanelTemplate>
                </ItemsControl.ItemsPanel>
                <ItemsControl.ItemTemplate>
                    <DataTemplate>
                        <StackPanel Orientation='Horizontal' Spacing='6' Margin='0,0,24,0' ToolTip.Tip='{Binding ToolTip}'>
                            <PathIcon Data='{Binding IconData}' Width='14' Height='14' Foreground='{DynamicResource SecondaryTextBrush}'/>
                            <TextBlock Text='{Binding Text}' FontSize='12' VerticalAlignment='Center' Foreground='{DynamicResource TextBrush}'/>
                            <Ellipse Width='9' Height='9' VerticalAlignment='Center' Fill='{Binding BadgeBrush}' IsVisible='{Binding HasBadge}'/>
                        </StackPanel>
                    </DataTemplate>
                </ItemsControl.ItemTemplate>
            </ItemsControl>
        </Border>
    </Grid>
</Window>
"@
}

# The styles and resources of the windows of the consoles: the icons of Resources/Icons as geometry
# resources ({StaticResource Icon.<name>}) and the brushes of the light and dark themes.
function Get-PSGPOWindowResourceXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $iconResources = (Get-PSGPOIconName | ForEach-Object {
        "            <StreamGeometry x:Key='Icon.$_'>$(Get-PSGPOIconData -Name $_)</StreamGeometry>"
    }) -join [Environment]::NewLine

    @"
    <Window.Styles>
        <Style Selector='PathIcon'>
            <Setter Property='Width' Value='16'/>
            <Setter Property='Height' Value='16'/>
        </Style>
        <!-- The button of the view shown -->
        <Style Selector='Button.active'>
            <Setter Property='Background' Value='{DynamicResource PrimaryBrush}'/>
            <Setter Property='Foreground' Value='White'/>
        </Style>
    </Window.Styles>

    <Window.Resources>
        <ResourceDictionary>
$iconResources
            <ResourceDictionary.ThemeDictionaries>
                <ResourceDictionary x:Key='Light'>
                    <SolidColorBrush x:Key='PrimaryBrush'>#0078D4</SolidColorBrush>
                    <SolidColorBrush x:Key='PrimaryHoverBrush'>#106EBE</SolidColorBrush>
                    <SolidColorBrush x:Key='PrimaryPressedBrush'>#005A9E</SolidColorBrush>
                    <SolidColorBrush x:Key='AccentBrush'>#00BCF2</SolidColorBrush>
                    <SolidColorBrush x:Key='BackgroundBrush'>#FFFFFF</SolidColorBrush>
                    <SolidColorBrush x:Key='SecondaryBackgroundBrush'>#F5F5F5</SolidColorBrush>
                    <SolidColorBrush x:Key='BorderBrush'>#E1E1E1</SolidColorBrush>
                    <SolidColorBrush x:Key='TextBrush'>#1F1F1F</SolidColorBrush>
                    <SolidColorBrush x:Key='SecondaryTextBrush'>#605E5C</SolidColorBrush>
                    <SolidColorBrush x:Key='ReadOnlyBrush'>#FFF4CE</SolidColorBrush>
                    <SolidColorBrush x:Key='ReadOnlyBorderBrush'>#E0B400</SolidColorBrush>
                    <SolidColorBrush x:Key='TreeViewHoverBrush'>#F3F2F1</SolidColorBrush>
                    <SolidColorBrush x:Key='IconFolderBrush'>#FDB900</SolidColorBrush>
                    <SolidColorBrush x:Key='IconFileBrush'>#0078D4</SolidColorBrush>
                    <SolidColorBrush x:Key='IconScopeBrush'>#107C10</SolidColorBrush>
                    <SolidColorBrush x:Key='HeaderBackgroundBrush'>#F3F2F1</SolidColorBrush>
                    <SolidColorBrush x:Key='HeaderTextBrush'>#1F1F1F</SolidColorBrush>
                </ResourceDictionary>
                <ResourceDictionary x:Key='Dark'>
                    <SolidColorBrush x:Key='PrimaryBrush'>#0086F0</SolidColorBrush>
                    <SolidColorBrush x:Key='PrimaryHoverBrush'>#3399FF</SolidColorBrush>
                    <SolidColorBrush x:Key='PrimaryPressedBrush'>#0066CC</SolidColorBrush>
                    <SolidColorBrush x:Key='AccentBrush'>#00D4FF</SolidColorBrush>
                    <SolidColorBrush x:Key='BackgroundBrush'>#1E1E1E</SolidColorBrush>
                    <SolidColorBrush x:Key='SecondaryBackgroundBrush'>#2D2D30</SolidColorBrush>
                    <SolidColorBrush x:Key='BorderBrush'>#3F3F46</SolidColorBrush>
                    <SolidColorBrush x:Key='TextBrush'>#FFFFFF</SolidColorBrush>
                    <SolidColorBrush x:Key='SecondaryTextBrush'>#CCCCCC</SolidColorBrush>
                    <SolidColorBrush x:Key='ReadOnlyBrush'>#433519</SolidColorBrush>
                    <SolidColorBrush x:Key='ReadOnlyBorderBrush'>#8A6D00</SolidColorBrush>
                    <SolidColorBrush x:Key='TreeViewHoverBrush'>#2D2D30</SolidColorBrush>
                    <SolidColorBrush x:Key='IconFolderBrush'>#FFD700</SolidColorBrush>
                    <SolidColorBrush x:Key='IconFileBrush'>#64B5F6</SolidColorBrush>
                    <SolidColorBrush x:Key='IconScopeBrush'>#81C784</SolidColorBrush>
                    <SolidColorBrush x:Key='HeaderBackgroundBrush'>#252526</SolidColorBrush>
                    <SolidColorBrush x:Key='HeaderTextBrush'>#FFFFFF</SolidColorBrush>
                </ResourceDictionary>
            </ResourceDictionary.ThemeDictionaries>
        </ResourceDictionary>
    </Window.Resources>
"@
}
