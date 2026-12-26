<#
    XAML of the window that creates the central store of a domain (Initialize-PSGPOManagerCentralStoreView):
    the languages, the products whose ADMX files are downloaded, and what each step did. The boxes
    of the languages and of the products are added by the code.
#>

function Get-PSGPOCentralStoreWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @'
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='HGPM - Central Store' Width='760' SizeToContent='Height' MinHeight='320' MaxHeight='860'
        WindowStartupLocation='CenterOwner'>
    <Grid RowDefinitions='*,Auto'>
        <ScrollViewer Grid.Row='0'>
            <StackPanel Margin='24,24,24,8' Spacing='10'>
                <TextBlock Text='Central Store of the Administrative Templates (ADMX)' FontSize='20' FontWeight='SemiBold'/>
                <TextBlock Name='storeIntroTextBlock' TextWrapping='Wrap'/>
                <TextBlock Name='storePathTextBlock' TextWrapping='Wrap' FontSize='12' Opacity='0.75'/>

                <StackPanel Name='storeChoicePanel' Spacing='10'>
                    <TextBlock Text='ADMX files to download' FontWeight='SemiBold' Margin='0,8,0,0'/>
                    <StackPanel Name='storeProductPanel' Spacing='2'/>
                    <TextBlock Name='storeSizeTextBlock' TextWrapping='Wrap' FontSize='12' Opacity='0.75'/>

                    <TextBlock Text='Languages' FontWeight='SemiBold' Margin='0,8,0,0'/>
                    <WrapPanel Name='storeLanguagePanel' ItemWidth='100'/>
                </StackPanel>

                <!-- What each step did, once the creation started -->
                <StackPanel Name='storeStepPanel' Spacing='4' IsVisible='False'/>
                <ProgressBar Name='storeProgressBar' IsIndeterminate='True' IsVisible='False'/>
                <TextBlock Name='storeStatusTextBlock' TextWrapping='Wrap'/>

                <CheckBox Name='storeNeverCheckBox' Content='Do not propose it again for this domain'/>
            </StackPanel>
        </ScrollViewer>
        <Grid Grid.Row='1' ColumnDefinitions='Auto,*,Auto,Auto' Margin='24,8,24,24'>
            <Button Grid.Column='0' Name='storeFolderButton' Content='Use the ADMX files of a folder...'/>
            <Button Grid.Column='2' Name='storeLaterButton' Content='Later' MinWidth='110' HorizontalContentAlignment='Center' IsCancel='True'/>
            <Button Grid.Column='3' Name='storeCreateButton' Content='Create the Central Store' Margin='8,0,0,0' MinWidth='110' HorizontalContentAlignment='Center' Classes='accent'/>
        </Grid>
    </Grid>
</Window>
'@
}
