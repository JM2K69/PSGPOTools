function Get-PSGPOForm {
    <#
    .SYNOPSIS
        Gives the forms of HMAD that Forms.json can change, and their fields.
    .DESCRIPTION
        One object by form: its name in Forms.json, its title, what it does (New: it makes an object;
        Edit: it changes one; Both; Action), the class of its object, and its fields, with their name in
        Forms.json, their label, their kind and the values a choice has.

        -Directory or -Path says what the domain, or a file, changes: IsChanged, Problem (why the form
        of the file is not used) and, by field, Change.

        A form of New or of Edit with a class can have other attributes of this class: Forms.json adds them
        by their LDAP name.
    .PARAMETER Name
        The names of the forms; * and ? make a pattern. Every form by default.
    .PARAMETER Directory
        Directory of the domain (Get-PSGPODirectory), whose Forms.json is read in
        SYSVOL\<domain>\PSGPOTools.
    .PARAMETER Path
        A Forms.json of this computer.
    .EXAMPLE
        Get-PSGPOForm | Format-Table Name, Title, Action, Class

        The forms.
    .EXAMPLE
        (Get-PSGPOForm -Name NewUser).Fields

        The fields of the form New Object - User.
    .EXAMPLE
        Get-PSGPOForm -Directory (Get-PSGPODirectory) | Where-Object IsChanged

        The forms the domain changes.
    .LINK
        https://jm2k69.github.io/HMAD/en/reference/commands/get-psgpoform/
    .LINK
        Export-PSGPOForm
    .LINK
        Test-PSGPOForm
    #>
    [CmdletBinding(DefaultParameterSetName = 'Catalog')]
    [OutputType('PSGPOTools.Form')]
    param(
        [Parameter(Position = 0)] [SupportsWildcards()] [string[]]$Name = '*',

        [Parameter(Mandatory, ParameterSetName = 'Directory')] [GPOToolsDirectory]$Directory,

        [Parameter(Mandatory, ParameterSetName = 'Path')] [string]$Path
    )

    $state = switch ($PSCmdlet.ParameterSetName) {
        'Directory' { Read-PSGPOFormState -Directory $Directory }
        'Path' { Read-PSGPOFormState -Path (Get-PSGPOFormFile -Path $Path) }
    }
    if ($state -and $state.Problem) { Write-Error "$($state.Path) is not used: $($state.Problem)" }
    $catalog = Get-PSGPOFormCatalog
    foreach ($pattern in $Name) {
        if (-not [System.Management.Automation.WildcardPattern]::ContainsWildcardCharacters($pattern) -and -not $catalog.Contains($pattern)) { Write-Error "HMAD has no form '$pattern'." }
    }
    foreach ($form in $catalog.Values) {
        if (-not @($Name | Where-Object { $form.Name -like $_ }).Count) { continue }
        $changes = if ($state -and $state.Forms.Contains($form.Name)) { $state.Forms[$form.Name].Fields }
        $fields = @(foreach ($field in $form.Fields) { ConvertTo-PSGPOFormFieldObject -Field $field -Change $(if ($changes) { $changes[$field.Name] }) })
        if ($changes) { $fields += @(foreach ($change in $changes.Values) { if ($change.IsAdded) { ConvertTo-PSGPOFormFieldObject -Change $change } }) }
        $object = [ordered]@{ PSTypeName = 'PSGPOTools.Form'; Name = $form.Name; Title = $form.Title; Action = $form.Mode; Class = $form.Class; Fields = $fields }
        if ($state) {
            $object.IsChanged = [bool]$changes
            $object.Problem = if ($state.Problem) { $state.Problem } else { "$($state.Problems[$form.Name])" }
        }
        [pscustomobject]$object
    }
}
