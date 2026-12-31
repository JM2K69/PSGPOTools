<#
    XAML of the console of the DNS (Start-PSGPODnsManagerWindow), as the DNS Manager of Windows:
    the tree (the domain, its forward and reverse lookup zones, the folders of a zone) and the list
    of the node selected (the zones of a group, the folders and records of a zone or of a folder:
    Name, Type, Data, Timestamp). A right-click gives what can be done where it is clicked: New Zone,
    the new records, Delegate Control, Change Replication Scope, Change Zone Type, Delete, Properties. The header has Refresh and the theme; the status bar the
    computer, the domain and the domain controller read.
#>

function Get-PSGPODnsManagerWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='DNS Manager'
        Width='1280' Height='800'
        MinWidth='860' MinHeight='520'
        WindowStartupLocation='CenterScreen'
        Background='{DynamicResource BackgroundBrush}'
        Name='DnsManagerWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,*,Auto'>

        <!-- Header: logo, title, the domain, Refresh, theme -->
        <Border Grid.Row='0' Background='{DynamicResource BackgroundBrush}' BorderThickness='0,0,0,1'
                BorderBrush='{DynamicResource BorderBrush}' Padding='20,16'>
            <Grid ColumnDefinitions='Auto,*,Auto'>
                <Image Grid.Column='0' Name='logoImage' Width='44' Height='44' VerticalAlignment='Center' Margin='0,0,12,0'
                       RenderOptions.BitmapInterpolationMode='HighQuality'/>
                <StackPanel Grid.Column='1' VerticalAlignment='Center' Margin='0,0,16,0'>
                    <TextBlock Text='DNS Manager' FontSize='22' FontWeight='Bold' TextTrimming='CharacterEllipsis' Foreground='{DynamicResource TextBrush}'/>
                    <TextBlock Name='subtitleTextBlock' FontSize='12' TextTrimming='CharacterEllipsis'
                               ToolTip.Tip='{Binding Text, RelativeSource={RelativeSource Self}}'
                               Foreground='{DynamicResource SecondaryTextBrush}' Margin='0,2,0,0'/>
                </StackPanel>
                <StackPanel Grid.Column='2' Orientation='Horizontal' VerticalAlignment='Center' Spacing='8'>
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

        <Grid Grid.Row='1' ColumnDefinitions='340,Auto,*'>
            <!-- The tree of the DNS of the domain -->
            <Border Grid.Column='0' Background='{DynamicResource BackgroundBrush}' Margin='16,16,8,16' CornerRadius='8'
                    BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}' BoxShadow='0 2 10 0 #1A000000'>
                <Grid RowDefinitions='Auto,*,Auto'>
                    <!-- Why the zones the DNS server keeps in files are not in the tree -->
                    <TextBlock Grid.Row='2' Name='fileZoneTextBlock' IsVisible='False' Margin='16,4,16,12' FontSize='12' TextWrapping='Wrap' MaxHeight='160'
                               ToolTip.Tip='{Binding Text, RelativeSource={RelativeSource Self}}' Foreground='{DynamicResource SecondaryTextBrush}'/>
                    <Border Grid.Row='0' Background='{DynamicResource HeaderBackgroundBrush}' Padding='16,12' CornerRadius='8,8,0,0'>
                        <StackPanel Orientation='Horizontal' Spacing='8'>
                            <PathIcon Data='{StaticResource Icon.globe}' Foreground='{DynamicResource HeaderTextBrush}'/>
                            <TextBlock Text='DNS' FontSize='15' FontWeight='SemiBold' Foreground='{DynamicResource HeaderTextBrush}'/>
                        </StackPanel>
                    </Border>
                    <TextBlock Grid.Row='1' Name='treeEmptyTextBlock' Margin='16' TextWrapping='Wrap' IsVisible='False'
                               Foreground='{DynamicResource SecondaryTextBrush}'/>
                    <TreeView Grid.Row='1' Name='dnsTreeView' Margin='8' ScrollViewer.HorizontalScrollBarVisibility='Disabled'>
                        <!-- The menu of a right-click on a node: New Zone on the domain and its groups; the new records,
                             Delete and Properties on a zone; the new records on a folder -->
                        <TreeView.ContextMenu>
                            <ContextMenu Name='treeContextMenu'>
                                <MenuItem Name='treeNewZoneMenuItem' Header='New Zone...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.globe}' Width='14' Height='14'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='treeNewHostMenuItem' Header='New Host (A or AAAA)...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}' Width='14' Height='14'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='treeNewAliasMenuItem' Header='New Alias (CNAME)...'/>
                                <MenuItem Name='treeNewMailMenuItem' Header='New Mail Exchanger (MX)...'/>
                                <MenuItem Name='treeNewOtherMenuItem' Header='Other New Records...'/>
                                <Separator/>
                                <MenuItem Name='treeDelegateMenuItem' Header='Delegate Control...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.shield}' Width='14' Height='14'/></MenuItem.Icon>
                                </MenuItem>
                                <Separator/>
                                <MenuItem Name='treeScopeMenuItem' Header='Change Replication Scope...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.arrow-export}' Width='14' Height='14'/></MenuItem.Icon>
                                </MenuItem>
                                <MenuItem Name='treeZoneTypeMenuItem' Header='Change Zone Type...'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.arrow-sync}' Width='14' Height='14'/></MenuItem.Icon>
                                </MenuItem>
                                <Separator/>
                                <MenuItem Name='treeDeleteMenuItem' Header='Delete'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete}' Width='14' Height='14'/></MenuItem.Icon>
                                </MenuItem>
                                <Separator/>
                                <MenuItem Name='treePropertiesMenuItem' Header='Properties'>
                                    <MenuItem.Icon><PathIcon Data='{StaticResource Icon.edit}' Width='14' Height='14'/></MenuItem.Icon>
                                </MenuItem>
                            </ContextMenu>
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

            <!-- The zones, folders and records of the node selected -->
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
                    <!-- No domain read: the sample of HMAD is shown -->
                    <Border Grid.Row='1' Name='demoBanner' IsVisible='False' Background='#FFF4CE' Padding='12,8'>
                        <TextBlock TextWrapping='Wrap' Foreground='#1F1F1F' FontSize='12'
                                   Text='No domain was found: the DNS shown is the one of the sample of HMAD, and its changes stay in memory.'/>
                    </Border>
                    <!-- Why the domain or its DNS could not be read; what a change did -->
                    <Border Grid.Row='2' Name='errorBanner' IsVisible='False' Padding='12,8' BorderThickness='0,0,0,1' BorderBrush='{DynamicResource BorderBrush}'>
                        <TextBlock Name='errorBannerTextBlock' TextWrapping='Wrap' FontSize='12'/>
                    </Border>
                    <Panel Grid.Row='3'>
                        <DataGrid Name='recordGrid' Margin='8' IsReadOnly='True' CanUserSortColumns='True' CanUserResizeColumns='True'
                                  GridLinesVisibility='Horizontal' HeadersVisibility='Column' SelectionMode='Extended' RowHeight='28' FontSize='12'>
                            <!-- The menu of a right-click in the list: New where it is; Delete and Properties of the rows clicked -->
                            <DataGrid.ContextMenu>
                        <ContextMenu Name='recordContextMenu'>
                            <MenuItem Name='recordNewZoneMenuItem' Header='New Zone...'>
                                <MenuItem.Icon><PathIcon Data='{StaticResource Icon.globe}' Width='14' Height='14'/></MenuItem.Icon>
                            </MenuItem>
                            <MenuItem Name='recordNewHostMenuItem' Header='New Host (A or AAAA)...'>
                                <MenuItem.Icon><PathIcon Data='{StaticResource Icon.add}' Width='14' Height='14'/></MenuItem.Icon>
                            </MenuItem>
                            <MenuItem Name='recordNewAliasMenuItem' Header='New Alias (CNAME)...'/>
                            <MenuItem Name='recordNewMailMenuItem' Header='New Mail Exchanger (MX)...'/>
                            <MenuItem Name='recordNewOtherMenuItem' Header='Other New Records...'/>
                            <Separator/>
                            <MenuItem Name='recordDelegateMenuItem' Header='Delegate Control...'>
                                <MenuItem.Icon><PathIcon Data='{StaticResource Icon.shield}' Width='14' Height='14'/></MenuItem.Icon>
                            </MenuItem>
                            <Separator/>
                            <MenuItem Name='recordScopeMenuItem' Header='Change Replication Scope...'>
                                <MenuItem.Icon><PathIcon Data='{StaticResource Icon.arrow-export}' Width='14' Height='14'/></MenuItem.Icon>
                            </MenuItem>
                            <MenuItem Name='recordZoneTypeMenuItem' Header='Change Zone Type...'>
                                <MenuItem.Icon><PathIcon Data='{StaticResource Icon.arrow-sync}' Width='14' Height='14'/></MenuItem.Icon>
                            </MenuItem>
                            <Separator/>
                            <MenuItem Name='recordDeleteMenuItem' Header='Delete'>
                                <MenuItem.Icon><PathIcon Data='{StaticResource Icon.delete}' Width='14' Height='14'/></MenuItem.Icon>
                            </MenuItem>
                            <Separator/>
                            <MenuItem Name='recordPropertiesMenuItem' Header='Properties'>
                                <MenuItem.Icon><PathIcon Data='{StaticResource Icon.edit}' Width='14' Height='14'/></MenuItem.Icon>
                            </MenuItem>
                        </ContextMenu>
                            </DataGrid.ContextMenu>
                            <DataGrid.Columns>
                                <DataGridTemplateColumn Header='Name' Width='1.7*' SortMemberPath='Name'>
                                    <DataGridTemplateColumn.CellTemplate>
                                        <DataTemplate>
                                            <StackPanel Orientation='Horizontal' Spacing='8' Margin='8,0,0,0' VerticalAlignment='Center'>
                                                <PathIcon Data='{Binding IconData}' Foreground='{Binding IconBrush}' Width='14' Height='14'/>
                                                <TextBlock Text='{Binding Name}' VerticalAlignment='Center' TextTrimming='CharacterEllipsis'/>
                                            </StackPanel>
                                        </DataTemplate>
                                    </DataGridTemplateColumn.CellTemplate>
                                </DataGridTemplateColumn>
                                <DataGridTextColumn Header='Type' Binding='{Binding Type}' Width='1.7*'/>
                                <DataGridTextColumn Header='Data' Binding='{Binding Data}' Width='2.1*'/>
                                <DataGridTextColumn Header='Timestamp' Binding='{Binding TimeStamp}' Width='1.0*'/>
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
