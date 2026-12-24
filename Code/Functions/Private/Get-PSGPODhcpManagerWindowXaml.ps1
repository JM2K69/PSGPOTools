<#
    XAML of the console of the DHCP (Start-PSGPODhcpManagerWindow), as the DHCP console of Windows:
    the tree (the DHCP servers, their scopes and their folders, the reservations) and the list of the
    node selected, its columns those of its kind. A right-click gives what can be done where it is
    clicked: New Scope, New Exclusion Range, New Reservation, Add to Reservation, New Policy, New
    Option Definition, New Class, Configure Options, Activate, Deactivate, Enable, Disable, Move Up,
    Move Down, Credentials, Authorize, Unauthorize, Delete, Properties. The header has
    Refresh and the theme; the status bar the computer, the domain and the domain controller read.
#>

# The items of a menu of the console of the DHCP, their names with the prefix of the menu.
function Get-PSGPODhcpManagerMenuXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Prefix)

    @"
                                <ContextMenu Name='$($Prefix)ContextMenu'>
                                    <MenuItem Name='$($Prefix)NewScopeMenuItem' Header='New Scope...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='$($Prefix)NewExclusionMenuItem' Header='New Exclusion Range...'/>
                                    <MenuItem Name='$($Prefix)NewReservationMenuItem' Header='New Reservation...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.lock-closed}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='$($Prefix)AddReservationMenuItem' Header='Add to Reservation'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.lock-closed}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='$($Prefix)NewPolicyMenuItem' Header='New Policy...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.filter}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='$($Prefix)NewDefinitionMenuItem' Header='New Option Definition...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.document-settings}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='$($Prefix)NewClassMenuItem' Header='New Class...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.people}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='$($Prefix)OptionsMenuItem' Header='Configure Options...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.settings}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <Separator/>
                                    <MenuItem Name='$($Prefix)ActivateMenuItem' Header='Activate'/>
                                    <MenuItem Name='$($Prefix)DeactivateMenuItem' Header='Deactivate'/>
                                    <MenuItem Name='$($Prefix)EnablePolicyMenuItem' Header='Enable'/>
                                    <MenuItem Name='$($Prefix)DisablePolicyMenuItem' Header='Disable'/>
                                    <MenuItem Name='$($Prefix)MoveUpMenuItem' Header='Move Up'/>
                                    <MenuItem Name='$($Prefix)MoveDownMenuItem' Header='Move Down'/>
                                    <MenuItem Name='$($Prefix)CredentialMenuItem' Header='Credentials...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.key}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='$($Prefix)AuthorizeMenuItem' Header='Authorize a DHCP Server...'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.shield}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <MenuItem Name='$($Prefix)UnauthorizeMenuItem' Header='Unauthorize'/>
                                    <Separator/>
                                    <MenuItem Name='$($Prefix)DeleteMenuItem' Header='Delete'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                    <Separator/>
                                    <MenuItem Name='$($Prefix)PropertiesMenuItem' Header='Properties'>
                                        <MenuItem.Icon><PathIcon Data='{StaticResource Icon.edit}' Width='14' Height='14'/></MenuItem.Icon>
                                    </MenuItem>
                                </ContextMenu>
"@
}

function Get-PSGPODhcpManagerWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='DHCP'
        Width='1280' Height='800'
        MinWidth='860' MinHeight='520'
        WindowStartupLocation='CenterScreen'
        Background='{DynamicResource BackgroundBrush}'
        Name='DhcpManagerWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,*,Auto'>

        <!-- Header: logo, title, the domain, Refresh, theme -->
        <Border Grid.Row='0' Background='{DynamicResource BackgroundBrush}' BorderThickness='0,0,0,1'
                BorderBrush='{DynamicResource BorderBrush}' Padding='20,16'>
            <Grid ColumnDefinitions='Auto,*,Auto'>
                <Image Grid.Column='0' Name='logoImage' Width='44' Height='44' VerticalAlignment='Center' Margin='0,0,12,0'
                       RenderOptions.BitmapInterpolationMode='HighQuality'/>
                <StackPanel Grid.Column='1' VerticalAlignment='Center' Margin='0,0,16,0'>
                    <TextBlock Text='DHCP' FontSize='22' FontWeight='Bold' TextTrimming='CharacterEllipsis' Foreground='{DynamicResource TextBrush}'/>
                    <TextBlock Name='subtitleTextBlock' FontSize='12' TextTrimming='CharacterEllipsis'
                               ToolTip.Tip='{Binding Text, RelativeSource={RelativeSource Self}}'
                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,2,0,0'/>
                </StackPanel>
                <StackPanel Grid.Column='2' Orientation='Horizontal' VerticalAlignment='Center' Spacing='8'>
                    <Button Name='refreshButton' Height='36' ToolTip.Tip='Read the DHCP servers again (F5)'>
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

        <Grid Grid.Row='1' ColumnDefinitions='340,Auto,*'>
            <!-- The tree of the DHCP servers -->
            <Border Grid.Column='0' Background='{DynamicResource BackgroundBrush}' Margin='16,16,8,16' CornerRadius='8'
                    BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}' BoxShadow='0 2 10 0 #1A000000'>
                <Grid RowDefinitions='Auto,*'>
                    <Border Grid.Row='0' Background='{DynamicResource HeaderBackgroundBrush}' Padding='16,12' CornerRadius='8,8,0,0'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.server}' Foreground='{DynamicResource HeaderTextBrush}'/>
                            <TextBlock Text='DHCP servers' FontSize='15' FontWeight='SemiBold' Foreground='{DynamicResource HeaderTextBrush}'/>
                        </StackPanel>
                    </Border>
                    <TextBlock Grid.Row='1' Name='treeEmptyTextBlock' Margin='16' TextWrapping='Wrap' IsVisible='False'
                               Foreground='{DynamicResource SecondaryTextBrush}'/>
                    <TreeView Grid.Row='1' Name='dhcpTreeView' Margin='8' ScrollViewer.HorizontalScrollBarVisibility='Disabled'>
                        <TreeView.ContextMenu>
$(Get-PSGPODhcpManagerMenuXaml -Prefix 'tree')
                        </TreeView.ContextMenu>
                        <TreeView.Styles>
                            <Style Selector='TreeViewItem'>
                                <Setter Property='IsExpanded' Value='{Binding IsExpanded, Mode=TwoWay}'/>
                            </Style>
                        </TreeView.Styles>
                        <TreeView.ItemTemplate>
                            <TreeDataTemplate ItemsSource='{Binding Children}'>
                                <Grid ColumnDefinitions='Auto,*' ToolTip.Tip='{Binding ToolTip}' Opacity='{Binding Opacity}'>
                                    <PathIcon Grid.Column='0' Data='{Binding IconData}' Foreground='{Binding IconBrush}' VerticalAlignment='Center' Margin='0,0,6,0'/>
                                    <TextBlock Grid.Column='1' Text='{Binding Header}' TextTrimming='CharacterEllipsis'/>
                                </Grid>
                            </TreeDataTemplate>
                        </TreeView.ItemTemplate>
                    </TreeView>
                </Grid>
            </Border>

            <GridSplitter Grid.Column='1' Width='4' Background='Transparent' ResizeDirection='Columns'/>

            <!-- What the node selected holds -->
            <Border Grid.Column='2' Background='{DynamicResource BackgroundBrush}' Margin='8,16,16,16' CornerRadius='8'
                    BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}' BoxShadow='0 2 10 0 #1A000000'>
                <Grid RowDefinitions='Auto,Auto,Auto,*'>
                    <Border Grid.Row='0' Background='{DynamicResource HeaderBackgroundBrush}' Padding='16,12' CornerRadius='8,8,0,0'>
                        <Grid ColumnDefinitions='*,Auto'>
                            <StackPanel Grid.Column='0'>
                                <TextBlock Name='nodeTitleTextBlock' FontSize='15' FontWeight='SemiBold' TextTrimming='CharacterEllipsis'
                                           Foreground='{DynamicResource HeaderTextBrush}'/>
                                <TextBlock Name='nodePathTextBlock' FontSize='11' TextTrimming='CharacterEllipsis' Margin='0,2,0,0'
                                           ToolTip.Tip='{Binding Text, RelativeSource={RelativeSource Self}}'
                                           Foreground='{DynamicResource SecondaryTextBrush}'/>
                            </StackPanel>
                            <TextBlock Grid.Column='1' Name='rowCountTextBlock' FontSize='12' VerticalAlignment='Center'
                                       Foreground='{DynamicResource SecondaryTextBrush}'/>
                        </Grid>
                    </Border>
                    <!-- No domain read: the sample of HGPM is shown -->
                    <Border Grid.Row='1' Name='demoBanner' IsVisible='False' Background='#FFF4CE' Padding='12,8'>
                        <TextBlock TextWrapping='Wrap' Foreground='#1F1F1F' FontSize='12'
                                   Text='No domain was found: the DHCP servers shown are those of the sample of HGPM, and their changes stay in memory.'/>
                    </Border>
                    <!-- Why a server could not be read; what a change did -->
                    <Border Grid.Row='2' Name='errorBanner' IsVisible='False' Padding='12,8' BorderThickness='0,0,0,1' BorderBrush='{DynamicResource BorderBrush}'>
                        <TextBlock Name='errorBannerTextBlock' TextWrapping='Wrap' FontSize='12'/>
                    </Border>
                    <Panel Grid.Row='3'>
                        <DataGrid Name='dhcpGrid' Margin='8' IsReadOnly='True' CanUserSortColumns='True' CanUserResizeColumns='True'
                                  GridLinesVisibility='Horizontal' HeadersVisibility='Column' SelectionMode='Extended' RowHeight='28' FontSize='12'>
                            <DataGrid.ContextMenu>
$(Get-PSGPODhcpManagerMenuXaml -Prefix 'row')
                            </DataGrid.ContextMenu>
                            <DataGrid.Columns>
                                <DataGridTemplateColumn Header='Name' Width='1.6*' SortMemberPath='Name'>
                                    <DataGridTemplateColumn.CellTemplate>
                                        <DataTemplate>
                                            <StackPanel Orientation='Horizontal' Spacing='8' Margin='8,0,0,0' VerticalAlignment='Center' Opacity='{Binding Opacity}'>
                                                <PathIcon Data='{Binding IconData}' Foreground='{Binding IconBrush}' Width='14' Height='14'/>
                                                <TextBlock Text='{Binding Name}' VerticalAlignment='Center' TextTrimming='CharacterEllipsis'/>
                                            </StackPanel>
                                        </DataTemplate>
                                    </DataGridTemplateColumn.CellTemplate>
                                </DataGridTemplateColumn>
                                <DataGridTextColumn Binding='{Binding Column1}' Width='1.4*'/>
                                <DataGridTextColumn Binding='{Binding Column2}' Width='1.4*'/>
                                <DataGridTextColumn Binding='{Binding Column3}' Width='1.6*'/>
                                <DataGridTextColumn Binding='{Binding Column4}' Width='1.6*'/>
                            </DataGrid.Columns>
                        </DataGrid>
                        <TextBlock Name='rowEmptyTextBlock' IsVisible='False' IsHitTestVisible='False' TextWrapping='Wrap' Margin='24,56,24,24' VerticalAlignment='Top'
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
