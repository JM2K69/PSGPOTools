<#
    XAML of the console of the users and computers (Start-PSGPOUsersWindow), as Active Directory
    Users and Computers: its header (logo, title, the domain and the account, Advanced Features,
    Delegated OUs, Refresh, theme), the tree of the domain on the left, the list of the selected
    container on the right (its containers and objects: name, type, description), a shield on the
    icon of a container that delegates, the search of the objects of the selected container and below
    it (their folder in the list), the status bar at the bottom.
#>

function Get-PSGPOUsersWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Users and Computers'
        Width='1280' Height='800'
        MinWidth='900' MinHeight='560'
        WindowStartupLocation='CenterScreen'
        Background='{DynamicResource BackgroundBrush}'
        Name='UsersWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,*,Auto'>

        <!-- Header: logo, title, the domain and the account, Advanced Features, Delegated OUs, What I manage
             (an account that is not an administrator of the domain), Refresh, theme -->
        <Border Grid.Row='0' Background='{DynamicResource BackgroundBrush}' BorderThickness='0,0,0,1'
                BorderBrush='{DynamicResource BorderBrush}' Padding='20,16'>
            <Grid ColumnDefinitions='Auto,*,Auto,Auto,Auto,Auto,Auto'>
                <Image Grid.Column='0' Name='logoImage' Width='44' Height='44' VerticalAlignment='Center' Margin='0,0,12,0'
                       RenderOptions.BitmapInterpolationMode='HighQuality'/>
                <StackPanel Grid.Column='1' VerticalAlignment='Center' Margin='0,0,16,0'>
                    <TextBlock Text='Users and Computers' FontSize='22' FontWeight='Bold' TextTrimming='CharacterEllipsis' Foreground='{DynamicResource TextBrush}'/>
                    <TextBlock Name='subtitleTextBlock' FontSize='12' TextTrimming='CharacterEllipsis'
                               ToolTip.Tip='{Binding Text, RelativeSource={RelativeSource Self}}'
                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,2,0,0'/>
                </StackPanel>
                <ToggleButton Grid.Column='2' Name='advancedToggleButton' Height='36' VerticalAlignment='Center' Margin='0,0,8,0'
                              ToolTip.Tip='Show the containers and objects kept for the advanced view'>
                    <StackPanel Orientation='Horizontal' Spacing='8'>
                        <PathIcon Data='{StaticResource Icon.settings}'/>
                        <TextBlock Text='Advanced Features' VerticalAlignment='Center'/>
                    </StackPanel>
                </ToggleButton>
                <ToggleButton Grid.Column='3' Name='delegatedToggleButton' Height='36' VerticalAlignment='Center' Margin='0,0,8,0'
                              ToolTip.Tip='Show in the tree only the containers that delegate and the path to them'>
                    <StackPanel Orientation='Horizontal' Spacing='8'>
                        <PathIcon Data='{StaticResource Icon.shield}'/>
                        <TextBlock Text='Delegated OUs' VerticalAlignment='Center'/>
                    </StackPanel>
                </ToggleButton>
                <!-- Its tooltip is set by the code: why it is pressed -->
                <ToggleButton Grid.Column='4' Name='managedToggleButton' Height='36' VerticalAlignment='Center' Margin='0,0,8,0' IsVisible='False'>
                    <StackPanel Orientation='Horizontal' Spacing='8'>
                        <PathIcon Data='{StaticResource Icon.filter}'/>
                        <TextBlock Text='What I manage' VerticalAlignment='Center'/>
                    </StackPanel>
                </ToggleButton>
                <Button Grid.Column='5' Name='refreshButton' Height='36' VerticalAlignment='Center' Margin='0,0,8,0'
                        ToolTip.Tip='Read the domain again (F5)'>
                    <StackPanel Orientation='Horizontal' Spacing='8'>
                        <PathIcon Data='{StaticResource Icon.arrow-sync}'/>
                        <TextBlock Text='Refresh' VerticalAlignment='Center'/>
                    </StackPanel>
                </Button>
                <Button Grid.Column='6' Name='themeToggleButton' Height='36' Width='140' VerticalAlignment='Center'>
                    <StackPanel Orientation='Horizontal' Spacing='8'>
                        <PathIcon Name='themeToggleIcon' Data='{StaticResource Icon.weather-moon}'/>
                        <TextBlock Name='themeToggleText' Text='Dark mode' VerticalAlignment='Center'/>
                    </StackPanel>
                </Button>
            </Grid>
        </Border>

        <Grid Grid.Row='1' ColumnDefinitions='340,Auto,*'>
            <!-- The tree of the domain -->
            <Border Grid.Column='0' Name='domainTreeBorder' Background='{DynamicResource BackgroundBrush}'
                    Margin='16,16,8,16' CornerRadius='8' BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}'
                    BoxShadow='0 2 10 0 #1A000000'>
                <Grid RowDefinitions='Auto,*'>
                    <Border Grid.Row='0' Background='{DynamicResource HeaderBackgroundBrush}' Padding='16,12' CornerRadius='8,8,0,0'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.tree}' Foreground='{DynamicResource HeaderTextBrush}'/>
                            <TextBlock Name='treeTitleTextBlock' Text='Active Directory' FontSize='15' FontWeight='SemiBold'
                                       TextTrimming='CharacterEllipsis' Foreground='{DynamicResource HeaderTextBrush}'/>
                        </StackPanel>
                    </Border>
                    <TextBlock Grid.Row='1' Name='treeEmptyTextBlock' Margin='16' TextWrapping='Wrap' IsVisible='False'
                               Foreground='{DynamicResource SecondaryTextBrush}'/>
                    <TreeView Grid.Row='1' Name='domainTreeView' Margin='8' ScrollViewer.HorizontalScrollBarVisibility='Disabled'>
                        <TreeView.Styles>
                            <Style Selector='TreeViewItem'>
                                <Setter Property='IsExpanded' Value='{Binding IsExpanded, Mode=TwoWay}'/>
                            </Style>
                        </TreeView.Styles>
                        <!-- The container right-clicked (it is selected): New, Move, Delete, Rename, Properties -->
                        <TreeView.ContextMenu>
                            <ContextMenu Name='treeContextMenu'>
                                <!-- Delegate a role: the roles of the domain, set when the menu opens -->
                                <MenuItem Name='treeDelegateRoleMenuItem' Header='Delegate a role'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.people}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='treeDelegateMenuItem' Header='Delegate Control...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.shield}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='treeNewMenuItem' Header='New'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}'/></MenuItem.Icon>
                                    <MenuItem Name='treeNewUserMenuItem' Header='User'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.person}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='treeNewGroupMenuItem' Header='Group'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.people}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='treeNewComputerMenuItem' Header='Computer'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.desktop}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='treeNewContactMenuItem' Header='Contact'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.book}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='treeNewUnitMenuItem' Header='Organizational unit'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.organization}'/></MenuItem.Icon>
                                    </MenuItem>
                                </MenuItem>
                                <Separator Name='treeChangeSeparator'/>
                                <MenuItem Name='treeMoveMenuItem' Header='Move...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.folder}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='treeDeleteMenuItem' Header='Delete'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete}'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='treeRenameMenuItem' Header='Rename'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.rename}'/></MenuItem.Icon>
                                </MenuItem>
                                <Separator Name='treePropertiesSeparator'/>
                                <MenuItem Name='treePropertiesMenuItem' Header='Properties'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.info}'/></MenuItem.Icon>
                                </MenuItem>
                            </ContextMenu>
                        </TreeView.ContextMenu>
                        <TreeView.ItemTemplate>
                            <TreeDataTemplate ItemsSource='{Binding Children}'>
                                <Grid ColumnDefinitions='Auto,*' ToolTip.Tip='{Binding ToolTip}' Opacity='{Binding Opacity}'>
                                    <!-- A container that delegates: a shield on its icon, green (granted) or orange (partial) -->
                                    <Panel Grid.Column='0' VerticalAlignment='Center' Margin='0,0,6,0'>
                                        <PathIcon Data='{Binding IconData}' Foreground='{Binding IconBrush}'/>
                                        <Border IsVisible='{Binding HasDelegation}' Background='{Binding DelegationBrush}' Width='13' Height='13' CornerRadius='7'
                                                BorderThickness='1' BorderBrush='{DynamicResource BackgroundBrush}' HorizontalAlignment='Right' VerticalAlignment='Bottom' Margin='0,0,-5,-4'>
                                            <PathIcon Data='{StaticResource Icon.shield}' Width='8' Height='8' Foreground='White'/>
                                        </Border>
                                    </Panel>
                                    <TextBlock Grid.Column='1' Text='{Binding Header}' TextTrimming='CharacterEllipsis'/>
                                </Grid>
                            </TreeDataTemplate>
                        </TreeView.ItemTemplate>
                    </TreeView>
                </Grid>
            </Border>

            <GridSplitter Grid.Column='1' Width='4' Background='Transparent' ResizeDirection='Columns'/>

            <!-- The containers and objects of the selected container -->
            <Border Grid.Column='2' Name='objectListBorder' Background='{DynamicResource BackgroundBrush}'
                    Margin='8,16,16,16' CornerRadius='8' BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}'
                    BoxShadow='0 2 10 0 #1A000000'>
                <Grid RowDefinitions='Auto,Auto,*,Auto'>
                    <Border Grid.Row='0' Background='{DynamicResource HeaderBackgroundBrush}' Padding='16,12' CornerRadius='8,8,0,0'>
                        <StackPanel Spacing='10'>
                            <Grid ColumnDefinitions='*,Auto'>
                                <StackPanel Grid.Column='0'>
                                    <TextBlock Name='containerTitleTextBlock' FontSize='15' FontWeight='SemiBold' TextTrimming='CharacterEllipsis'
                                               Foreground='{DynamicResource HeaderTextBrush}'/>
                                    <TextBlock Name='containerPathTextBlock' FontSize='11' TextTrimming='CharacterEllipsis' Margin='0,2,0,0'
                                               ToolTip.Tip='{Binding Text, RelativeSource={RelativeSource Self}}'
                                               Foreground='{DynamicResource SecondaryTextBrush}'/>
                                </StackPanel>
                                <TextBlock Grid.Column='1' Name='objectCountTextBlock' FontSize='12' VerticalAlignment='Center'
                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                            </Grid>
                            <!-- Find: the objects of the selected container and below it, by ambiguous name resolution -->
                            <Grid ColumnDefinitions='*,Auto,Auto,Auto'>
                                <TextBox Grid.Column='0' Name='searchTextBox' Watermark='Find users, groups, computers and contacts in this container and below (Ctrl+F)'/>
                                <ComboBox Grid.Column='1' Name='searchTypeComboBox' MinWidth='150' Margin='8,0,0,0' SelectedIndex='0'>
                                    <ComboBoxItem Content='All types'/>
                                    <ComboBoxItem Content='Users'/>
                                    <ComboBoxItem Content='Groups'/>
                                    <ComboBoxItem Content='Computers'/>
                                    <ComboBoxItem Content='Contacts'/>
                                </ComboBox>
                                <Button Grid.Column='2' Name='searchButton' Margin='8,0,0,0' ToolTip.Tip='Find the objects whose name begins with the text (Enter)'>
                                    <StackPanel Orientation='Horizontal' Spacing='6'>
                                        <PathIcon Data='{StaticResource Icon.search}'/>
                                        <TextBlock Text='Find Now' VerticalAlignment='Center'/>
                                    </StackPanel>
                                </Button>
                                <Button Grid.Column='3' Name='searchClearButton' Content='Clear' Margin='8,0,0,0' IsVisible='False'
                                        ToolTip.Tip='Back to the objects of the container (Escape)'/>
                            </Grid>
                        </StackPanel>
                    </Border>
                    <!-- No domain read: the sample of HGPM is shown -->
                    <Border Grid.Row='1' Name='demoBanner' IsVisible='False' Background='#FFF4CE' Padding='12,8'>
                        <TextBlock Name='demoBannerTextBlock' TextWrapping='Wrap' Foreground='#1F1F1F' FontSize='12'
                                   Text='No domain was found: the directory shown is the sample of HGPM.'/>
                    </Border>
                    <Grid Grid.Row='2'>
                        <TextBlock Name='objectEmptyTextBlock' Margin='16' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                        <DataGrid Name='objectGrid' IsReadOnly='True' CanUserSortColumns='True' CanUserResizeColumns='True'
                                  GridLinesVisibility='Horizontal' HeadersVisibility='Column' SelectionMode='Extended' RowHeight='28' FontSize='12'>
                            <!-- What the account does not manage, greyed -->
                            <DataGrid.Styles>
                                <Style Selector='DataGridRow'>
                                    <Setter Property='Opacity' Value='{Binding Opacity}'/>
                                </Style>
                            </DataGrid.Styles>
                            <!-- New in the container listed or the one of the row; the properties of the object selected; the folder of an object found by a search; the actions on an account; Move, Delete, Rename -->
                            <DataGrid.ContextMenu>
                                <ContextMenu Name='objectContextMenu'>
                                    <MenuItem Name='objectDelegateRoleMenuItem' Header='Delegate a role'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.people}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='objectDelegateMenuItem' Header='Delegate Control...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.shield}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='objectNewMenuItem' Header='New'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}'/></MenuItem.Icon>
                                        <MenuItem Name='objectNewUserMenuItem' Header='User'>
                                            <MenuItem.Icon><PathIcon Data='{StaticResource Icon.person}'/></MenuItem.Icon>
                                        </MenuItem>
                                        <MenuItem Name='objectNewGroupMenuItem' Header='Group'>
                                            <MenuItem.Icon><PathIcon Data='{StaticResource Icon.people}'/></MenuItem.Icon>
                                        </MenuItem>
                                        <MenuItem Name='objectNewComputerMenuItem' Header='Computer'>
                                            <MenuItem.Icon><PathIcon Data='{StaticResource Icon.desktop}'/></MenuItem.Icon>
                                        </MenuItem>
                                        <MenuItem Name='objectNewContactMenuItem' Header='Contact'>
                                            <MenuItem.Icon><PathIcon Data='{StaticResource Icon.book}'/></MenuItem.Icon>
                                        </MenuItem>
                                        <MenuItem Name='objectNewUnitMenuItem' Header='Organizational unit'>
                                            <MenuItem.Icon><PathIcon Data='{StaticResource Icon.organization}'/></MenuItem.Icon>
                                        </MenuItem>
                                    </MenuItem>
                                    <Separator Name='objectNewSeparator'/>
                                    <MenuItem Name='objectPropertiesMenuItem' Header='Properties'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.info}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='objectOpenFolderMenuItem' Header='Open the folder'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.folder}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='objectLapsMenuItem' Header='LAPS Password...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.key}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='objectResultantPasswordMenuItem' Header='Resultant Password Settings...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.shield}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <Separator Name='objectAccountSeparator'/>
                                    <MenuItem Name='objectEnableMenuItem' Header='Enable Account'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.person}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='objectDisableMenuItem' Header='Disable Account'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.lock-closed}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='objectResetPasswordMenuItem' Header='Reset Password...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.key}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='objectAddToGroupMenuItem' Header='Add to a group...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.people}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <Separator Name='objectChangeSeparator'/>
                                    <MenuItem Name='objectMoveMenuItem' Header='Move...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.folder}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='objectDeleteMenuItem' Header='Delete'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete}'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='objectRenameMenuItem' Header='Rename'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.rename}'/></MenuItem.Icon>
                                    </MenuItem>
                                </ContextMenu>
                            </DataGrid.ContextMenu>
                            <DataGrid.Columns>
                                <DataGridTemplateColumn Header='Name' Width='2*' SortMemberPath='Name'>
                                    <DataGridTemplateColumn.CellTemplate>
                                        <DataTemplate>
                                            <StackPanel Orientation='Horizontal' Spacing='8' Margin='8,0' VerticalAlignment='Center' ToolTip.Tip='{Binding ToolTip}'>
                                                <Panel VerticalAlignment='Center'>
                                                    <PathIcon Data='{Binding IconData}' Foreground='{Binding IconBrush}'/>
                                                    <Border IsVisible='{Binding HasDelegation}' Background='{Binding DelegationBrush}' Width='13' Height='13' CornerRadius='7'
                                                            BorderThickness='1' BorderBrush='{DynamicResource BackgroundBrush}' HorizontalAlignment='Right' VerticalAlignment='Bottom' Margin='0,0,-5,-4'>
                                                        <PathIcon Data='{StaticResource Icon.shield}' Width='8' Height='8' Foreground='White'/>
                                                    </Border>
                                                </Panel>
                                                <TextBlock Text='{Binding Name}' VerticalAlignment='Center'/>
                                            </StackPanel>
                                        </DataTemplate>
                                    </DataGridTemplateColumn.CellTemplate>
                                </DataGridTemplateColumn>
                                <DataGridTextColumn Header='Type' Binding='{Binding Type}' Width='1.7*'/>
                                <DataGridTextColumn Header='Description' Binding='{Binding Description}' Width='2*'/>
                                <!-- Where each object found is: shown with the results of a search only -->
                                <DataGridTextColumn Header='Folder' Binding='{Binding Folder}' Width='2*' IsVisible='False'/>
                            </DataGrid.Columns>
                        </DataGrid>
                    </Grid>
                    <!-- Why the objects of the container cannot be read -->
                    <TextBlock Grid.Row='3' Name='objectStatusTextBlock' Margin='16,0,16,10' FontSize='12' TextWrapping='Wrap' Foreground='#D13438'
                               IsVisible='{Binding `$self.Text, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                </Grid>
            </Border>
        </Grid>

        <!-- Status bar: this computer, its addresses, the domain, the domain controller read, the account, the version -->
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
