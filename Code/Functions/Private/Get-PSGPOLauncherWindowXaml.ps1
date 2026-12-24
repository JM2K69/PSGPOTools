<#
    XAML of the Start-HGPM window (Start-PSGPOLauncherWindow): the search, the consoles of HGPM by
    group, added to toolsPanel by the code, and About: the version of HGPM installed, the Hardenad
    community it comes from. Its texts are set by the code, in the language of the launcher.
#>

function Get-PSGPOLauncherWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='HGPM'
        Width='760' Height='500'
        MinWidth='420' MinHeight='300'
        WindowStartupLocation='CenterScreen'
        Background='{DynamicResource BackgroundBrush}'
        Name='LauncherWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,*,Auto'>

        <!-- Header: logo, search, language of the consoles, theme, About; the names of the buttons in their tooltips -->
        <Border Grid.Row='0' Background='{DynamicResource BackgroundBrush}' BorderThickness='0,0,0,1'
                BorderBrush='{DynamicResource BorderBrush}' Padding='20,16'>
            <Grid ColumnDefinitions='Auto,Auto,*,Auto,Auto,Auto'>
                <Image Grid.Column='0' Name='logoImage' Width='44' Height='44' VerticalAlignment='Center' Margin='0,0,12,0'
                       RenderOptions.BitmapInterpolationMode='HighQuality'/>
                <TextBlock Grid.Column='1' Text='HGPM' FontSize='22' FontWeight='Bold' VerticalAlignment='Center' Margin='0,0,20,0'
                           Foreground='{DynamicResource TextBrush}'/>
                <TextBox Grid.Column='2' Name='searchTextBox' Height='36' MinWidth='60' VerticalAlignment='Center' VerticalContentAlignment='Center'
                         Watermark='Search a console...'/>
                <!-- The language of the launcher and of the consoles it opens (EN, FR), kept for the next time: its
                     menu has an item for each language of Resources/Strings, added by the code -->
                <Button Grid.Column='3' Name='languageButton' Height='36' MinWidth='44' Margin='12,0,0,0' VerticalAlignment='Center'
                        HorizontalContentAlignment='Center' VerticalContentAlignment='Center' ToolTip.Tip='Language of the consoles'/>
                <Button Grid.Column='4' Name='themeToggleButton' Height='36' Width='44' Margin='8,0,0,0' VerticalAlignment='Center'
                        HorizontalContentAlignment='Center' AutomationProperties.Name='{Binding #themeToggleText.Text}'>
                    <ToolTip.Tip><TextBlock Name='themeToggleText' Text='Dark mode'/></ToolTip.Tip>
                    <PathIcon Name='themeToggleIcon' Data='{StaticResource Icon.weather-moon}'/>
                </Button>
                <Button Grid.Column='5' Name='aboutButton' Height='36' Width='44' Margin='8,0,0,0' VerticalAlignment='Center'
                        HorizontalContentAlignment='Center' AutomationProperties.Name='{Binding #aboutButtonText.Text}'>
                    <ToolTip.Tip><TextBlock Name='aboutButtonText' Text='About HGPM: its version, the Hardenad community'/></ToolTip.Tip>
                    <PathIcon Data='{StaticResource Icon.info}'/>
                </Button>
            </Grid>
        </Border>

        <!-- The consoles by group, on two columns (one when the window is narrow): a line for each one -->
        <ScrollViewer Grid.Row='1'>
            <ScrollViewer.Styles>
                <Style Selector='TextBlock.group'>
                    <Setter Property='FontSize' Value='12'/>
                    <Setter Property='Foreground' Value='{DynamicResource SecondaryTextBrush}'/>
                    <Setter Property='Margin' Value='12,0,12,4'/>
                </Style>
                <Style Selector='Button.tool'>
                    <Setter Property='Background' Value='Transparent'/>
                    <Setter Property='BorderThickness' Value='0'/>
                    <Setter Property='CornerRadius' Value='6'/>
                    <Setter Property='Padding' Value='12,9'/>
                    <Setter Property='HorizontalAlignment' Value='Stretch'/>
                    <Setter Property='HorizontalContentAlignment' Value='Stretch'/>
                </Style>
                <Style Selector='Button.tool PathIcon'>
                    <Setter Property='Width' Value='20'/>
                    <Setter Property='Height' Value='20'/>
                    <Setter Property='Foreground' Value='{DynamicResource PrimaryBrush}'/>
                </Style>
                <Style Selector='Button.tool TextBlock'>
                    <Setter Property='FontSize' Value='15'/>
                    <Setter Property='Foreground' Value='{DynamicResource TextBrush}'/>
                </Style>
                <!-- The console Enter opens, under the pointer or pressed -->
                <Style Selector='Button.tool.match /template/ ContentPresenter#PART_ContentPresenter'>
                    <Setter Property='Background' Value='#260078D4'/>
                </Style>
                <Style Selector='Button.tool:pointerover /template/ ContentPresenter#PART_ContentPresenter'>
                    <Setter Property='Background' Value='#260078D4'/>
                </Style>
                <Style Selector='Button.tool:pressed /template/ ContentPresenter#PART_ContentPresenter'>
                    <Setter Property='Background' Value='#400078D4'/>
                </Style>
                <!-- A console that is open -->
                <Style Selector='Button.tool:disabled'>
                    <Setter Property='Opacity' Value='0.45'/>
                </Style>
                <Style Selector='Button.tool:disabled /template/ ContentPresenter#PART_ContentPresenter'>
                    <Setter Property='Background' Value='Transparent'/>
                </Style>
            </ScrollViewer.Styles>
            <StackPanel MaxWidth='720' Margin='20,20,20,12'>
                <WrapPanel Name='toolsPanel'/>
                <TextBlock Name='noMatchTextBlock' IsVisible='False' Margin='12,0' TextWrapping='Wrap'
                           Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </ScrollViewer>

        <!-- Why a console did not open -->
        <TextBlock Grid.Row='2' Name='statusTextBlock' IsVisible='False' TextWrapping='Wrap' Margin='20,0,20,14'
                   Foreground='#D13438'/>

        <!-- About HGPM, over the consoles: its version and where it is installed, the Hardenad community -->
        <Border Grid.Row='0' Grid.RowSpan='3' Name='aboutPanel' IsVisible='False' Background='#99000000'>
            <Border Background='{DynamicResource BackgroundBrush}' BorderBrush='{DynamicResource BorderBrush}' BorderThickness='1'
                    CornerRadius='8' Padding='24,20' MaxWidth='560' Margin='16' HorizontalAlignment='Center' VerticalAlignment='Center'>
                <StackPanel Spacing='10'>
                    <StackPanel Orientation='Horizontal' Spacing='14'>
                        <Image Name='aboutLogoImage' Width='52' Height='52' VerticalAlignment='Center'
                               RenderOptions.BitmapInterpolationMode='HighQuality'/>
                        <StackPanel VerticalAlignment='Center'>
                            <TextBlock Text='HGPM' FontSize='22' FontWeight='Bold' Foreground='{DynamicResource TextBrush}'/>
                            <SelectableTextBlock Name='aboutVersionTextBlock' FontSize='13' Foreground='{DynamicResource SecondaryTextBrush}'/>
                        </StackPanel>
                    </StackPanel>
                    <TextBlock Name='aboutDescriptionTextBlock' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                    <StackPanel Orientation='Horizontal' Spacing='6'>
                        <TextBlock Name='aboutCommunityTextBlock' TextWrapping='Wrap' FontWeight='SemiBold' VerticalAlignment='Center'
                                   Foreground='{DynamicResource TextBrush}'/>
                        <HyperlinkButton Name='aboutHardenadLink' NavigateUri='https://hardenad.net/'
                                         Padding='0' VerticalAlignment='Center'/>
                    </StackPanel>
                    <SelectableTextBlock Name='aboutPathTextBlock' TextWrapping='Wrap' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
                    <!-- An add-on installed and not loaded, and why (Get-PSGPOAddOnState). -->
                    <SelectableTextBlock Name='aboutAddOnTextBlock' TextWrapping='Wrap' FontSize='12' Foreground='#CA5010' IsVisible='False'/>
                    <SelectableTextBlock Name='aboutRuntimeTextBlock' TextWrapping='Wrap' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
                    <StackPanel Orientation='Horizontal' Spacing='16'>
                        <HyperlinkButton Name='aboutDocsLink' Padding='0'/>
                        <HyperlinkButton Name='aboutSourceLink' NavigateUri='https://github.com/JM2K69/PSGPOTools' Padding='0'/>
                        <TextBlock Name='aboutLicenseTextBlock' VerticalAlignment='Center' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
                    </StackPanel>
                    <Button Name='aboutCloseButton' HorizontalAlignment='Right' Margin='0,6,0,0' MinWidth='96'
                            HorizontalContentAlignment='Center'/>
                </StackPanel>
            </Border>
        </Border>
    </Grid>
</Window>
"@
}
