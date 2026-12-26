<#
    Writes the XML report of GPOs in the schema of GPMC (Get-GPOReport -ReportType Xml): the GPO in one
    namespace, each client-side extension in its own (q1, q2...), as the scripts that read the reports
    of Microsoft expect.
#>
class PSGPOGpoReportWriter {
    static [string] $Settings = 'http://www.microsoft.com/GroupPolicy/Settings'
    static [string] $Types = 'http://www.microsoft.com/GroupPolicy/Types'
    static [string] $Security = 'http://www.microsoft.com/GroupPolicy/Types/Security'
    static [string] $Instance = 'http://www.w3.org/2001/XMLSchema-instance'

    hidden [System.IO.StringWriter]$Text
    hidden [System.Xml.XmlWriter]$Writer
    # The namespace the elements are written in, and its prefix
    hidden [System.Collections.Generic.Stack[string[]]]$Names = [System.Collections.Generic.Stack[string[]]]::new()
    hidden [int]$ExtensionCount

    PSGPOGpoReportWriter() {
        # UTF-16, as .NET keeps text: what the declaration says.
        $this.Text = [System.IO.StringWriter]::new([cultureinfo]::InvariantCulture)
        $Options = [System.Xml.XmlWriterSettings]::new()
        $Options.Indent = $true
        $Options.NewLineChars = "`r`n"
        # A line break inside a value stays as it is.
        $Options.NewLineHandling = [System.Xml.NewLineHandling]::None
        $this.Writer = [System.Xml.XmlWriter]::Create($this.Text, $Options)
        $this.Names.Push([string[]]@('', [PSGPOGpoReportWriter]::Settings))
        $this.Writer.WriteStartDocument()
    }

    # The characters XML does not allow, which a registry value or a comment may hold, left out.
    static [string] Clean([object]$Value) {
        if ($null -eq $Value) { return '' }
        return [regex]::Replace([string]$Value, '[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]|[\uD800-\uDBFF](?![\uDC00-\uDFFF])|(?<![\uD800-\uDBFF])[\uDC00-\uDFFF]', '')
    }

    [void] StartRoot([string]$Name) {
        $this.Writer.WriteStartElement('', $Name, [PSGPOGpoReportWriter]::Settings)
        $this.Writer.WriteAttributeString('xmlns', 'xsd', $null, 'http://www.w3.org/2001/XMLSchema')
        $this.Writer.WriteAttributeString('xmlns', 'xsi', $null, [PSGPOGpoReportWriter]::Instance)
    }

    # Elements in another namespace until Leave.
    [void] Enter([string]$Namespace) { $this.Names.Push([string[]]@('', $Namespace)) }
    [void] Leave() { [void]$this.Names.Pop() }

    [void] OpenElement([string]$Name) {
        $Current = $this.Names.Peek()
        $this.Writer.WriteStartElement($Current[0], $Name, $Current[1])
    }

    [void] CloseElement() { $this.Writer.WriteEndElement() }

    [void] Attribute([string]$Name, [object]$Value) { $this.Writer.WriteAttributeString($Name, [PSGPOGpoReportWriter]::Clean($Value)) }

    [void] SetType([string]$Type) { $this.Writer.WriteAttributeString('xsi', 'type', [PSGPOGpoReportWriter]::Instance, $Type) }

    # An element with a value: true and false as XML writes them.
    [void] Value([string]$Name, [object]$Value) {
        $this.OpenElement($Name)
        $Content = if ($Value -is [bool]) { if ($Value) { 'true' } else { 'false' } } else { [PSGPOGpoReportWriter]::Clean($Value) }
        if ($Content) { $this.Writer.WriteString($Content) }
        $this.CloseElement()
    }

    # An account: its SID when it has one, its name.
    [void] Account([string]$Name, [string]$Sid, [string]$Account) {
        $this.OpenElement($Name)
        $this.Enter([PSGPOGpoReportWriter]::Types)
        if ($Sid) { $this.Value('SID', $Sid) }
        $this.Value('Name', $Account)
        $this.Leave()
        $this.CloseElement()
    }

    # The settings of a client-side extension: ExtensionData, in the namespace of its type.
    [void] StartExtension([string]$Type, [string]$Suffix) {
        $this.ExtensionCount++
        $Prefix = "q$($this.ExtensionCount)"
        $Namespace = "$([PSGPOGpoReportWriter]::Settings)/$Suffix"
        $this.OpenElement('ExtensionData')
        $this.OpenElement('Extension')
        $this.Writer.WriteAttributeString('xmlns', $Prefix, $null, $Namespace)
        $this.SetType("${Prefix}:$Type")
        $this.Names.Push([string[]]@($Prefix, $Namespace))
    }

    [void] EndExtension([string]$Name) {
        $this.Leave()
        $this.CloseElement()
        $this.Value('Name', $Name)
        $this.CloseElement()
    }

    [string] ToString() {
        $this.Writer.Flush()
        return $this.Text.ToString()
    }
}
