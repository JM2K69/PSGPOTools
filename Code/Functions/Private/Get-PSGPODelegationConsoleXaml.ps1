<#
    XAML of the console of the delegation (Start-PSGPODelegationConsole): the roles of the domain
    (the Roles view: the list, its menu New role, Edit role, Delete role, Delegate this role; the
    details of the selected one: its tasks, its own permissions, who holds it and where), and what
    the containers delegate (the Who holds what view: each role and task given, to whom, where,
    whether all its entries are there; its menu Grant the missing entries again, Take back,
    Delegate Control). The header has the views, Refresh and the theme; the status bar the
    computer, the domain and the domain controller read.
#>

function Get-PSGPODelegationConsoleXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Delegation and Roles'
        Width='1320' Height='760'
        MinWidth='860' MinHeight='520'
        WindowStartupLocation='CenterScreen'
        Background='{DynamicResource BackgroundBrush}'
        Name='DelegationConsoleWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,*,Auto'>

        <!-- Header: logo, title, the domain, the views, Refresh, theme -->
        <Border Grid.Row='0' Background='{DynamicResource BackgroundBrush}' BorderThickness='0,0,0,1'
                BorderBrush='{DynamicResource BorderBrush}' Padding='20,16'>
            <Grid ColumnDefinitions='Auto,*,Auto'>
                <Image Grid.Column='0' Name='logoImage' Width='44' Height='44' VerticalAlignment='Center' Margin='0,0,12,0'
                       RenderOptions.BitmapInterpolationMode='HighQuality'/>
                <StackPanel Grid.Column='1' VerticalAlignment='Center' Margin='0,0,16,0'>
                    <TextBlock Text='Delegation and Roles' FontSize='22' FontWeight='Bold' TextTrimming='CharacterEllipsis' Foreground='{DynamicResource TextBrush}'/>
                    <TextBlock Name='subtitleTextBlock' FontSize='12' TextTrimming='CharacterEllipsis'
                               ToolTip.Tip='{Binding Text, RelativeSource={RelativeSource Self}}'
                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,2,0,0'/>
                </StackPanel>
                <StackPanel Grid.Column='2' Orientation='Horizontal' VerticalAlignment='Center' Spacing='8'>
                    <Button Name='rolesButton' Height='36'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.shield}'/>
                            <TextBlock Text='Roles' VerticalAlignment='Center'/>
                        </StackPanel>
                    </Button>
                    <Button Name='assignmentsButton' Height='36'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.people}'/>
                            <TextBlock Text='Who holds what' VerticalAlignment='Center'/>
                        </StackPanel>
                    </Button>
                    <Button Name='refreshButton' Height='36' ToolTip.Tip='Read the domain again (F5)'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.arrow-sync}'/>
                            <TextBlock Text='Refresh' VerticalAlignment='Center'/>
                        </StackPanel>
                    </Button>
                    <Button Name='themeToggleButton' Height='36' Width='140'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Name='themeToggleIcon' Data='{StaticResource Icon.weather-moon}'/>
                            <TextBlock Name='themeToggleText' Text='Dark mode' VerticalAlignment='Center'/>
                        </StackPanel>
                    </Button>
                </StackPanel>
            </Grid>
        </Border>

        <Grid Grid.Row='1' RowDefinitions='Auto,Auto,Auto,*'>
            <!-- No domain read: the sample of HGPM is shown -->
            <Border Grid.Row='0' Name='demoBanner' IsVisible='False' Margin='16,16,16,0' Padding='12,8' CornerRadius='6' Background='#FFF4CE'>
                <TextBlock TextWrapping='Wrap' Foreground='#1F1F1F' FontSize='12'
                           Text='No domain was found: the delegation shown is the one of the sample of HGPM, and its changes stay in memory.'/>
            </Border>
            <!-- Why the domain or its delegation could not be read -->
            <Border Grid.Row='1' Name='errorBanner' IsVisible='False' Margin='16,16,16,0' Padding='12,8'
                    CornerRadius='6' BorderThickness='1' BorderBrush='#D13438' Background='{DynamicResource SecondaryBackgroundBrush}'>
                <TextBlock Name='errorBannerTextBlock' TextWrapping='Wrap' Foreground='#D13438'/>
            </Border>
            <!-- What a change did, or why not -->
            <TextBlock Grid.Row='2' Name='statusTextBlock' Margin='20,10,20,0' FontSize='12' TextWrapping='Wrap' IsVisible='False'/>

            <!-- Roles view: the roles of the domain | the selected one -->
            <Grid Grid.Row='3' Name='rolesView' ColumnDefinitions='2*,Auto,3*'>
                <Border Grid.Column='0' Background='{DynamicResource BackgroundBrush}' Margin='16,16,8,16' CornerRadius='8'
                        BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}' BoxShadow='0 2 10 0 #1A000000'>
                    <Grid RowDefinitions='Auto,*'>
                        <Border Grid.Row='0' Background='{DynamicResource HeaderBackgroundBrush}' Padding='16,12' CornerRadius='8,8,0,0'>
                            <StackPanel>
                                <StackPanel Orientation='Horizontal' Spacing='8'>
                                    <PathIcon Data='{StaticResource Icon.shield}' Foreground='{DynamicResource HeaderTextBrush}'/>
                                    <TextBlock Text='Roles of the domain' FontSize='15' FontWeight='SemiBold' Foreground='{DynamicResource HeaderTextBrush}'/>
                                </StackPanel>
                                <TextBlock Name='rolesHeaderTextBlock' FontSize='12' Margin='24,2,0,0' TextWrapping='Wrap'
                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                            </StackPanel>
                        </Border>
                        <Panel Grid.Row='1'>
                            <!-- The menu of a right-click: New role anywhere, the others on the role clicked -->
                            <ListBox Name='rolesList' Margin='8' Background='Transparent'>
                                <ListBox.ContextMenu>
                                    <ContextMenu Name='roleContextMenu'>
                                        <MenuItem Name='roleNewMenuItem' Header='New role...'>
                                            <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}' Width='14' Height='14'/></MenuItem.Icon>
                                        </MenuItem>
                                        <MenuItem Name='rolePredefinedMenuItem' Header='Add the predefined roles'>
                                            <MenuItem.Icon><PathIcon Data='{StaticResource Icon.library}' Width='14' Height='14'/></MenuItem.Icon>
                                        </MenuItem>
                                        <Separator Name='roleNewSeparator'/>
                                        <MenuItem Name='roleDelegateMenuItem' Header='Delegate this role...'>
                                            <MenuItem.Icon><PathIcon Data='{StaticResource Icon.shield}' Width='14' Height='14'/></MenuItem.Icon>
                                        </MenuItem>
                                        <MenuItem Name='roleEditMenuItem' Header='Edit role...'>
                                            <MenuItem.Icon><PathIcon Data='{StaticResource Icon.edit}' Width='14' Height='14'/></MenuItem.Icon>
                                        </MenuItem>
                                        <MenuItem Name='roleDeleteMenuItem' Header='Delete role'>
                                            <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete}' Width='14' Height='14'/></MenuItem.Icon>
                                        </MenuItem>
                                    </ContextMenu>
                                </ListBox.ContextMenu>
                                <ListBox.ItemTemplate>
                                    <DataTemplate>
                                        <StackPanel Spacing='2' Margin='4,4'>
                                            <TextBlock Text='{Binding Name}' FontWeight='SemiBold' TextTrimming='CharacterEllipsis'/>
                                            <TextBlock Text='{Binding Summary}' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                            <TextBlock Text='{Binding Description}' FontSize='11' TextTrimming='CharacterEllipsis' Foreground='{DynamicResource SecondaryTextBrush}'
                                                       IsVisible='{Binding Description, Converter={x:Static StringConverters.IsNotNullOrEmpty}}'/>
                                        </StackPanel>
                                    </DataTemplate>
                                </ListBox.ItemTemplate>
                            </ListBox>
                            <TextBlock Name='rolesEmptyTextBlock' IsVisible='False' IsHitTestVisible='False' TextWrapping='Wrap' Margin='20' VerticalAlignment='Top'
                                       Foreground='{DynamicResource SecondaryTextBrush}'/>
                        </Panel>
                    </Grid>
                </Border>

                <GridSplitter Grid.Column='1' Width='4' Background='Transparent' ResizeDirection='Columns'/>

                <Border Grid.Column='2' Background='{DynamicResource BackgroundBrush}' Margin='8,16,16,16' CornerRadius='8'
                        BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}' BoxShadow='0 2 10 0 #1A000000'>
                    <ScrollViewer>
                        <StackPanel Margin='20,16' Spacing='4'>
                            <TextBlock Name='roleTitleTextBlock' FontSize='18' FontWeight='SemiBold' TextWrapping='Wrap'/>
                            <TextBlock Name='roleDescriptionTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                            <TextBlock Name='roleEmptyTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'
                                       Text='Select a role to see its tasks, its own permissions, and who holds it where.'/>
                            <StackPanel Name='roleDetailsPanel' Spacing='4'>
                                <TextBlock Text='Tasks' FontSize='12' FontWeight='SemiBold' Margin='0,12,0,2' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <ItemsControl Name='roleTasksList'>
                                    <ItemsControl.ItemTemplate>
                                        <DataTemplate>
                                            <TextBlock Text='{Binding}' TextWrapping='Wrap' Margin='0,2'/>
                                        </DataTemplate>
                                    </ItemsControl.ItemTemplate>
                                </ItemsControl>
                                <TextBlock Text='Permissions of its own' FontSize='12' FontWeight='SemiBold' Margin='0,12,0,2' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <ItemsControl Name='rolePermissionsList'>
                                    <ItemsControl.ItemTemplate>
                                        <DataTemplate>
                                            <Grid ColumnDefinitions='70,*,*' Margin='0,2'>
                                                <TextBlock Grid.Column='0' Text='{Binding Type}' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                <TextBlock Grid.Column='1' Text='{Binding Access}' TextWrapping='Wrap' Margin='0,0,12,0'/>
                                                <TextBlock Grid.Column='2' Text='{Binding AppliesTo}' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                            </Grid>
                                        </DataTemplate>
                                    </ItemsControl.ItemTemplate>
                                </ItemsControl>
                                <TextBlock Name='roleHoldersHeaderTextBlock' FontSize='12' FontWeight='SemiBold' Margin='0,12,0,2' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                <ItemsControl Name='roleHoldersList'>
                                    <ItemsControl.ItemTemplate>
                                        <DataTemplate>
                                            <Border BorderThickness='0,0,0,1' BorderBrush='{DynamicResource BorderBrush}' Padding='0,6' Opacity='{Binding Opacity}'>
                                                <Grid ColumnDefinitions='Auto,*,Auto'>
                                                    <PathIcon Grid.Column='0' Data='{StaticResource Icon.people}' Margin='0,0,10,0' VerticalAlignment='Top' Foreground='{DynamicResource PrimaryBrush}'/>
                                                    <StackPanel Grid.Column='1' Spacing='1'>
                                                        <TextBlock Text='{Binding Account}' FontWeight='SemiBold'/>
                                                        <TextBlock Text='{Binding Container}' FontSize='11' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                                    </StackPanel>
                                                    <TextBlock Grid.Column='2' Text='{Binding State}' FontSize='12' VerticalAlignment='Center' Margin='12,0,0,0'/>
                                                </Grid>
                                            </Border>
                                        </DataTemplate>
                                    </ItemsControl.ItemTemplate>
                                </ItemsControl>
                            </StackPanel>
                        </StackPanel>
                    </ScrollViewer>
                </Border>
            </Grid>

            <!-- Who holds what view: each role and task the containers give -->
            <Border Grid.Row='3' Name='assignmentsView' IsVisible='False' Background='{DynamicResource BackgroundBrush}' Margin='16' CornerRadius='8'
                    BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}' BoxShadow='0 2 10 0 #1A000000'>
                <Grid RowDefinitions='Auto,Auto,*'>
                    <Border Grid.Row='0' Background='{DynamicResource HeaderBackgroundBrush}' Padding='16,12' CornerRadius='8,8,0,0'>
                        <StackPanel>
                            <StackPanel Orientation='Horizontal' Spacing='8'>
                                <PathIcon Data='{StaticResource Icon.people}' Foreground='{DynamicResource HeaderTextBrush}'/>
                                <TextBlock Text='Who holds what' FontSize='15' FontWeight='SemiBold' Foreground='{DynamicResource HeaderTextBrush}'/>
                            </StackPanel>
                            <TextBlock Name='assignmentsHeaderTextBlock' FontSize='12' Margin='24,2,0,0' TextWrapping='Wrap'
                                       Foreground='{DynamicResource SecondaryTextBrush}'/>
                        </StackPanel>
                    </Border>
                    <TextBox Grid.Row='1' Name='assignmentFilterTextBox' Margin='12,12,12,4' Height='34' VerticalContentAlignment='Center'
                             Watermark='Filter by account, container, role or task...'/>
                    <Panel Grid.Row='2'>
                        <DataGrid Name='assignmentGrid' Margin='8' IsReadOnly='True' CanUserSortColumns='True' CanUserResizeColumns='True'
                                  GridLinesVisibility='Horizontal' HeadersVisibility='Column' SelectionMode='Single' RowHeight='28' FontSize='12'>
                            <!-- What the account does not manage, greyed -->
                            <DataGrid.Styles>
                                <Style Selector='DataGridRow'>
                                    <Setter Property='Opacity' Value='{Binding Opacity}'/>
                                </Style>
                            </DataGrid.Styles>
                            <!-- The menu of a right-click: on the row clicked, or Delegate Control anywhere -->
                            <DataGrid.ContextMenu>
                                <ContextMenu Name='assignmentContextMenu'>
                                    <MenuItem Name='assignmentRepairMenuItem' Header='Grant the missing entries again'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.wrench}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='assignmentRevokeMenuItem' Header='Take back...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <Separator Name='assignmentDelegateSeparator'/>
                                    <MenuItem Name='assignmentDelegateMenuItem' Header='Delegate Control...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.shield}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                </ContextMenu>
                            </DataGrid.ContextMenu>
                            <DataGrid.Columns>
                                <DataGridTextColumn Header='Container' Binding='{Binding Container}' Width='1.8*'/>
                                <DataGridTextColumn Header='Account' Binding='{Binding Account}' Width='1.4*'/>
                                <DataGridTextColumn Header='Role or task' Binding='{Binding Granted}' Width='2.6*'/>
                                <DataGridTextColumn Header='Kind' Binding='{Binding Kind}' Width='0.6*'/>
                                <DataGridTextColumn Header='State' Binding='{Binding State}' Width='1.4*'/>
                            </DataGrid.Columns>
                        </DataGrid>
                        <TextBlock Name='assignmentsEmptyTextBlock' IsVisible='False' IsHitTestVisible='False' TextWrapping='Wrap' Margin='24,48,24,24' VerticalAlignment='Top'
                                   Foreground='{DynamicResource SecondaryTextBrush}'/>
                    </Panel>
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
