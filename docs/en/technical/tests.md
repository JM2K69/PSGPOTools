# Tests

The tests are [Pester](https://pester.dev) 5 tests, in `CI/tests`, run against the built module.

```powershell
pwsh -File CI/03_Build.ps1
pwsh -File CI/Get-AdmxSource.ps1      # once: the ADMX files of Windows the tests read
$Config = New-PesterConfiguration
$Config.Run.Path = 'CI/tests'
$Config.Output.Verbosity = 'Detailed'
Invoke-Pester -Configuration $Config
```

`CI/Invoke-Tests.ps1` builds the module and runs them with settings, logs and backups of their own, not
those of the user: `-Path` takes some files, `-Name` some tests (`-Name 'DHCP window*'`), `-Suite Windows`
the files that open the windows, `-Suite Commands` all the others.

| File | Covers |
|---|---|
| `PSGPOTools.Model.tests.ps1`, `GPOToolsUtility.tests.ps1` | ADMX, ADML, categories, policies |
| `PSGPOTools.RegistryPol.tests.ps1`, `PSGPOTools.Setting.tests.ps1` | Registry.pol, the state of every policy of the ADMX set, settings reports |
| `PSGPOTools.AccessControl.tests.ps1` | security descriptors, security filtering, SYSVOL ACL |
| `PSGPOTools.Backup.tests.ps1` | backups, comparison, restore, notes, drift, recycle bin, templates |
| `PSGPOTools.Configuration.tests.ps1` | the configuration of the domain |
| `PSGPOTools.Hardening.tests.ps1` | what a hostile file, attribute, tool or domain could do ([hardening](hardening.md)) |
| `PSGPOTools.Workflow.tests.ps1` | the approval workflow |
| `PSGPOTools.Delegation.tests.ps1` | the rights read from the directory |
| `PSGPOTools.Ldap.tests.ps1` | LDAP, gPLink, samba-tool, RSAT (mocked), and against a domain controller |
| `PSGPOTools.GpoAccountName.tests.ps1`, `GpoDeletedLink` | the accounts of the settings shown by name, those of a backup the domain does not have; a GPO deleted with its links, read again from the domain |
| `PSGPOTools.PasswordPolicy.tests.ps1` | the fine-grained password policies: the values of the directory, the checks, the PSO that applies and why, the commands |
| `PSGPOTools.Object.tests.ps1`, `ObjectChange`, `NewObject`, `Property`, `Account`, `Password`, `GroupMember` | the users, groups, computers and containers: read, created, changed, moved, deleted, their accounts, passwords and members |
| `PSGPOTools.Permission.tests.ps1`, `ObjectPermission`, `Laps` | the permissions of an object, the delegations and the roles, the LAPS passwords |
| `PSGPOTools.Dns.tests.ps1`, `Dhcp`, `ReplicationSite`, `DirectoryEditor` | the DNS zones and records, the DHCP servers, the sites of the forest, the entries of the naming contexts |
| `PSGPOTools.Gui.tests.ps1` | the window of HMAD on the Group Policy, the password policies and the audit log (`-OnShown`), an error no handler caught |
| `PSGPOTools.DnsServer.tests.ps1` | what HMAD asks a DNS server of Windows, on a real one only: the zones it keeps in files, a zone converted, the errors read when it has no directory, `ntdsapi.dll` |
| `PSGPOTools.Replication.tests.ps1` | the replication forced, one object replicated, a DNS zone moved to each partition, its names answered by both: between two domain controllers of a throwaway domain only (`CI/Start-SambaReplicationLab.sh`) |
| `PSGPOTools.GuiConsole.tests.ps1` | the real windows of the other consoles: users and computers, delegation, DNS, DHCP, sites, directory editor, configuration |
| `PSGPOTools.LdapObject.tests.ps1` | the objects, the DNS and the sites over LDAP, and against a domain controller |
| `PSGPOTools.GuiMain.tests.ps1` | the one window (`Start-HMAD`): each tool in it with its own variables, left as it was, a tool that cannot open, the theme and the language of every tool, the command of each tool, About |
| `PSGPOTools.CentralStore.tests.ps1` | the central store: when the console proposes it, its window, a product that fails, the menu of the domain |
| `PSGPOTools.GroupPolicy.tests.ps1`, `GroupPolicyLink`, `GroupPolicyRegistry`, `GroupPolicyResult`, `GroupPolicyModule` | the commands of the GroupPolicy module: their parameters, their objects, what they do on a directory in memory, their backups read by GPMC |
| `PSGPOTools.ActiveDirectory.tests.ps1`, `ActiveDirectoryFilter`, `ActiveDirectoryPolicy`, `ActiveDirectorySite` | the commands of the ActiveDirectory module: the language of `-Filter`, their parameters compared with those of Microsoft, their objects, the requests sent to a domain controller |
| `PSGPOTools.GroupPolicyLdap.tests.ps1` | the commands of both modules, called as the scripts written for them call them, against a domain controller only |
| `PSGPOTools.WindowCode.tests.ps1` | the code of the GPO console read as a syntax tree: each variable it reads is assigned or a control of its XAML |
| `PSGPOTools.Health.tests.ps1` | the health of the GPOs and their replication between domain controllers (three simulated) |
| `PSGPOTools.Posture.tests.ps1` | the security posture: the rights too wide in the directory and in SYSVOL, the Tier 0 and its groups, the findings to the log of the system |
| `PSGPOTools.Inheritance.tests.ps1` | the links of a domain or an OU by link order, and the GPOs that apply there by precedence (`Get-PSGPOInheritance`) |
| `PSGPOTools.AvaloniaInstall.tests.ps1` | the Avalonia runtime: its pinned packages and files, where they come from, the checks before it is loaded |
| `PSGPOTools.WellKnownSid.tests.ps1` | the well-known accounts: their table, the names typed in English or French, the suggestions while typing and the completion of the commands |
| `PSGPOTools.Release.tests.ps1` | the build reproducible, the package of a release (SHA256SUMS, signature, catalog), the rules of the workflows |
| `PSGPOTools.Public.tests.ps1` | the commands exported |
| `PSGPOTools.Update.tests.ps1` | the versions of HMAD and `Test-PSGPOUpdate` (the Gallery mocked) |

## Against a domain controller

The integration tests run when a domain controller is given, with a Kerberos ticket of an
administrator of the domain:

```bash
kinit administrator@HARDENBOX.LABO
export PSGPOTOOLS_TEST_LDAP_SERVER=dc.hardenbox.labo   # reads the domain
export PSGPOTOOLS_TEST_LDAP_WRITE=1                    # also creates, links, writes and deletes
pwsh -c 'Invoke-Pester CI/tests'
```

With `PSGPOTOOLS_TEST_LDAP_WRITE=1`, they create an OU and GPOs named `PSGPOTools test ...`, link
them, write their settings, delete and restore one, and delete everything they created at the end,
whatever failed. For the password policies (Linux, `samba-tool`), they create a user, a global and
a domain local security group, and PSOs named `PSO test ...`: protected from accidental deletion,
renamed, applied directly and through the groups, a change made meanwhile refused, the PSO the
console finds compared with `msDS-ResultantPSO`; then they delete them.

With `PSGPOTOOLS_TEST_LAB_SCRIPTS=1` too (Linux), they run the Linux scripts of the
[lab](../getting-started/lab.md), `New-PSGPOTierLab.ps1` and `Grant-PSGPOTierDelegation.ps1`, twice
each: the OUs, groups and accounts of the tiers, the password of the lab (a Kerberos ticket of
`tiers1`), the delegation of the links and of the creation of GPOs (the workflow enabled for the test). They change the domain for
good: the job `test-samba` of the CI sets it, on its throwaway domain only.

The writes of an approval (`PSGPOTools.Hardening.tests.ps1`) are tested with mocks: their order
(SYSVOL, the objects the GPO holds, then the GPO), the GPO left pending when SYSVOL fails, the
permissions removed and reported. The whole workflow, with its two accounts, runs against the domain
controller too (*Approval written to a domain controller*), after the scripts of the lab:

- `tiers1`, in a process of its own with its Kerberos ticket, creates a GPO: it waits, nobody
  applies it; `tiers1` adds a permission of its own (Domain Users, full control);
- the administrator approves it: Domain Admins owns the GPO and its SYSVOL folder, the permission
  `tiers1` added and its own rights are gone (and reported), Authenticated Users applies it;
- `tiers1` cannot write it anymore;
- a GPO `tiers1` changes after its review is not approved, and stays pending.

The configuration of the domain is kept and written back byte for byte. On a lab of your own,
`PSGPOTOOLS_TEST_TIER1_CCACHE` gives the ticket of a creator (`FILE:/tmp/krb5cc_tiers1`) instead of
the password of the lab.

The tests of the objects (`PSGPOTools.LdapObject.tests.ps1`) need the server only. They write in one
organizational unit, `OU=OADUC Tests` of the domain, which must exist,
in DNS zones and a site of their own named `oaduc-test-...`, and delete what they made. The tests of
the DHCP need a server each: `PSGPOTOOLS_TEST_DHCP_WINDOWS` (Windows), `PSGPOTOOLS_TEST_KEA_URI` and
`PSGPOTOOLS_TEST_KEA_PASSWORD_FILE` (Kea), `PSGPOTOOLS_TEST_ISC_HOST`,
`PSGPOTOOLS_TEST_ISC_KEY_FILE`, `PSGPOTOOLS_TEST_ISC_CONFIGURATION` and `PSGPOTOOLS_TEST_ISC_LEASES`
(ISC dhcpd); they write in the scope 192.168.250.0 of a lab only.

Two files are for servers of their own. `PSGPOTOOLS_TEST_REPLICATION_SERVERS` gives the two domain
controllers of a throwaway domain, separated by a comma, to `PSGPOTools.Replication.tests.ps1`:
`CI/Start-SambaReplicationLab.sh` makes one (as root). `PSGPOTOOLS_TEST_WINDOWS_DNS_SERVER` gives a DNS
server of Windows to `PSGPOTools.DnsServer.tests.ps1`, which makes and deletes zones named
`oaduc-*.test`; from Linux, `PSGPOTOOLS_TEST_WINDOWS_DNS_USER` and
`PSGPOTOOLS_TEST_WINDOWS_DNS_PASSWORD` name an administrator of this server.

### What a job must run

`CI/Invoke-Tests.ps1 -RequireRun` names the blocks (`Describe`, `Context`, wildcards) a run is
there for: a test of them skipped with its block (a runtime of Avalonia missing, a variable of the
domain misnamed) or not run, or no test of them at all, fails the run. A test that skips itself for
another platform (`-Skip:$IsWindows`) does not. Each run writes a table of its files (passed,
failed, skipped, not run) to the summary of its job on GitHub (`GITHUB_STEP_SUMMARY`).

## CI

`.github/workflows/ci.yml` runs seven jobs on each push to `master` and `main`, and on each pull request
(with the rights to read the repository only; the actions pinned to a commit, Pester, PSScriptAnalyzer
and the site generator to a version):

| Job | Runs |
|---|---|
| `build` | builds the module once (`CI/03_Build.ps1`), checks its manifest is the one of the repository, and gives it to the other jobs (the artifact `module`): they test this one, and the release publishes it |
| `test` | builds the module again on Windows and checks it is the same bytes (the build is reproducible), PSScriptAnalyzer on `Code/` (`PSScriptAnalyzerSettings.psd1`: no error, no warning), then every test on `windows-latest`, those of the windows and all the others at the same time; the windows must run (`-RequireRun`) |
| `test-linux` | every test on `ubuntu-latest` (Avalonia on Xvfb); the windows must run |
| `test-samba` | the tests that write to a domain, against a Samba AD DC provisioned on the runner (`CI.TEST`), with a Kerberos ticket of its administrator; the reading of the domain, the scripts of the lab, the approval, the changes, the password policies, the objects and the commands of GroupPolicy and ActiveDirectory must run |
| `test-replication` | `PSGPOTools.Replication.tests.ps1` between two Samba AD domain controllers on the runner (Ubuntu 26.04), each in network and mount namespaces of its own |
| `test-windows-dns` | `PSGPOTools.DnsServer.tests.ps1` on the DNS server of Windows installed on the runner, which is not a domain controller: a zone moved between the partitions, or put in Active Directory, is not tested there |
| `test-dhcp` | the tests against DHCP servers installed on the runner: Kea over the REST API of its control agent, ISC dhcpd over OMAPI and its files; both must run (the DHCP server of Windows is checked on the labs only) |
| `test-debian` | the Debian packages (`CI/06_Debian.ps1`) and their APT repository, signed with a key of the job (`CI/07_AptRepository.ps1`); then, in a new container of Debian 12 and 13 and of Ubuntu 24.04 and 26.04, `CI/Test-DebianPackage.sh`: `apt` refuses an index that was changed, installs HMAD, the command `hmad` opens the window, a purge leaves nothing |

The page of each public command (`docs/<language>/reference/commands/`, and its entry in the menu) is
written from its help by `CI/Update-CommandReference.ps1`, after `CI/03_Build.ps1`; the first `.LINK` of
the help of a command is its page, which `Get-Help <command> -Online` opens. A test checks that the pages
are those of the help.

The repository keeps no file of Microsoft. The tests read the ADMX files of Windows from
`sources/PolicyDefinitions`, which is not in Git: `CI/Get-AdmxSource.ps1` installs them there with
`Install-PSGPOAdmx -AllLanguages`, from the package of Microsoft the module pins, kept in
`sources/package` (the CI caches it). `Install-PSGPOAdmx` installs only the package that
`HMAD/Resources/PolicyDefinitions.json` pins (its address, size and SHA-256), and from it only the
files pinned (each set, the `.admx` files and each language: its number of files and a SHA-256, the
case of the names aside). For a new package of Microsoft, `CI/Update-AdmxCatalog.ps1 -MsiPath`
writes the catalog again; a test checks it.

`.github/workflows/release.yml` publishes the module on the PowerShell Gallery for a tag of a version
(`v1.0.0`, `v1.1.0-preview1`) only, never for a commit. It runs the jobs of the CI on the tagged commit,
then, each job with the rights it needs and those only, on Windows:

1. `CI/04_Publish.ps1` checks the version (the tag is the version of the manifest, a prerelease is a
   label and one digit at most, `CHANGELOG.md` has its section, the gallery does not have it yet);
2. `CI/05_Package.ps1` makes the package from the module the tests ran (the artifact `module`, never a
   build of its own): signed with Authenticode, with its catalog `HMAD.cat`, when the secrets
   `CODE_SIGNING_PFX` (the PFX in Base64) and `CODE_SIGNING_PASSWORD` are given; its archive, the
   [offline archives](../getting-started/offline.md) with the Avalonia runtime of each platform, and
   `SHA256SUMS`;
3. `actions/attest` attests every file of `SHA256SUMS` (`gh attestation verify`);
4. `CI/04_Publish.ps1` publishes the package with the secret `PSGALLERY_API_KEY`, and the release of
   GitHub is created with the notes of the version, the archives and `SHA256SUMS`;

then on Linux:

5. `CI/06_Debian.ps1` makes the Debian packages from the archives `linux-x64` and `linux-arm64` of the
   release; `actions/attest` attests them, and they are added to the release with `SHA256SUMS`, which
   has their lines too;
6. the Documentation workflow is started: the site, and the APT repository with the new packages.

The secrets are those of the environment `psgallery`, whose protection rules apply before they are
given: `CI/Set-GalleryApiKey.ps1` reserves it for the tags `v*` and gives it a new API key of the
Gallery (a key expires after a year at most).

The **APT repository** (`<site>/apt`) is made again at each publication of the site, by the job `apt` of
`.github/workflows/docs.yml`, from the releases of GitHub: the last five versions and the last five
prereleases. A package is taken only with the attestation of the Release workflow for the tag of its
release. `CI/07_AptRepository.ps1` makes the suites `stable` (without the prereleases) and `preview`, and
signs them. The private key is the secret `APT_SIGNING_KEY` of the environment `apt`, which serves the
branch `master` only; the public one is `CI/debian/hmad-archive-keyring.asc`, and no other key can sign.
`CI/New-AptSigningKey.ps1` makes both, once, and writes the fingerprint in the pages Installation.
Without the public key in the repository, there is no APT repository; with it, a site that cannot be
signed is not published.

The documentation is built and published by `.github/workflows/docs.yml`: built for each pull request
that changes it (a page or a configuration broken fails it), published on GitHub Pages from the branch
only, and again by each release. It makes the Changelog page from `CHANGELOG.md`, and puts the version of the module (`ModuleVersion`
of its manifest) and the commit the site is built from in the footer of every page. It fetches the whole
history of git: each page says its authors (`git-authors`, Zensical 0.1.5) and the dates of its last
change and of its creation (`git-revision-date-localized`).
