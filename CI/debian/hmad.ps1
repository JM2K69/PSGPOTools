# Run by /usr/bin/hmad. The module of the package, by its path: whatever other copy of HMAD the
# user has in PSModulePath.
$ErrorActionPreference = 'Stop'
Import-Module -Name /usr/lib/hmad/Modules/HMAD/HMAD.psd1
Start-HMAD @args
