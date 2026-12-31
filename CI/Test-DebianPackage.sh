#!/bin/sh
# Installs HMAD from its APT repository, as the documentation says to, checks it, and removes it. The CI
# runs it as root in a new container of each release of Debian and Ubuntu:
#
#   docker run --rm -v "$PWD:/src:ro" debian:13 sh /src/CI/Test-DebianPackage.sh /src/apt preview
#
# <repository>: the folder CI/07_AptRepository.ps1 made. <suite>: stable or preview.
# The repository of Microsoft, for PowerShell, is added when PowerShell is not there; Xvfb and
# x11-utils are installed when they are not, to open the window.
set -eu
export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8 PSGPOTOOLS_SKIP_UPDATE_CHECK=1

REPOSITORY=$(cd "${1:?usage: Test-DebianPackage.sh <repository> <suite>}" && pwd)
SUITE=${2:?usage: Test-DebianPackage.sh <repository> <suite>}
KEYRING=/usr/share/keyrings/hmad-archive-keyring.gpg
SOURCE=/etc/apt/sources.list.d/hmad.list
LINK=/usr/local/share/powershell/Modules/HMAD
WORK=$(mktemp -d)
chmod 0755 "$WORK"

say() { echo "[DEBIAN] $*"; }
fail() { echo "[DEBIAN] FAILED: $*" >&2; exit 1; }
stop() {
    [ -z "${WINDOW:-}" ] || kill "$WINDOW" 2>/dev/null || true
    [ -z "${DISPLAY_SERVER:-}" ] || kill "$DISPLAY_SERVER" 2>/dev/null || true
    rm -rf "$WORK"
}
trap stop EXIT

# apt-get update fails for any source it cannot read or trust, instead of a warning.
update() { apt-get update -qq -o APT::Update::Error-Mode=any "$@"; }

if ! command -v pwsh >/dev/null 2>&1; then
    . /etc/os-release
    update
    apt-get install -y -qq --no-install-recommends ca-certificates curl >/dev/null
    curl -fsSLo "$WORK/microsoft.deb" "https://packages.microsoft.com/config/$ID/$VERSION_ID/packages-microsoft-prod.deb"
    dpkg -i "$WORK/microsoft.deb" >/dev/null
    update
fi

# 1. An index changed after its signature is refused.
install -m 0644 "$REPOSITORY/hmad-archive-keyring.gpg" "$KEYRING"
cp -r "$REPOSITORY" "$WORK/tampered"
sed -i 's/^Origin: JM2K69/Origin: Somebody/' "$WORK/tampered/dists/$SUITE/InRelease"
rm "$WORK/tampered/dists/$SUITE/Release.gpg"
echo "deb [signed-by=$KEYRING] file:$WORK/tampered $SUITE main" > "$SOURCE"
# This source only, the lists of the others kept.
only="-o Dir::Etc::sourcelist=$SOURCE -o Dir::Etc::sourceparts=- -o APT::Get::List-Cleanup=0"
# shellcheck disable=SC2086
if update $only >"$WORK/tampered.log" 2>&1; then fail 'apt accepts an index that was changed'; fi
say 'an index changed after its signature is refused'

# 2. The installation.
echo "deb [signed-by=$KEYRING] file:$REPOSITORY $SUITE main" > "$SOURCE"
# shellcheck disable=SC2086
update $only
apt-get install -y -qq hmad >"$WORK/install.log" 2>&1 || { cat "$WORK/install.log"; fail 'apt-get install hmad'; }
version=$(dpkg-query -W -f '${Version}' hmad)
[ "$(readlink "$LINK")" = /usr/lib/hmad/Modules/HMAD ] || fail "$LINK is not the link to the module"
[ -z "$(dpkg --verify hmad | grep -v '/usr/share/\(doc\|man\)/')" ] || fail "files of the package are missing or changed: $(dpkg --verify hmad | head -5)"
say "hmad $version installed"

# 3. The module, found by its name, with the runtime of the window HMAD pins.
cat > "$WORK/check.ps1" <<'PS'
$ErrorActionPreference = 'Stop'
$module = Import-Module HMAD -PassThru 6>$null
if ($module.ModuleBase -ne '/usr/local/share/powershell/Modules/HMAD') { throw "HMAD comes from $($module.ModuleBase)." }
if ($module.ExportedFunctions.Count -lt 300) { throw "HMAD has only $($module.ExportedFunctions.Count) commands." }
& $module {
    $runtime = Get-PSGPOAvaloniaPath
    if ($runtime -notlike '/usr/local/share/powershell/Modules/HMAD/*') { throw "The Avalonia runtime is not the one of the package: $runtime" }
    Assert-PSGPOAvaloniaRuntime -Path $runtime -Rid (Get-PSGPOAvaloniaRid)
}
$command = & $module { Get-PSGPOUpdateCommand -InstalledPath '/usr/local/share/powershell/Modules/HMAD' -Latest '99.0.0' }
if ($command -ne 'sudo apt update && sudo apt install hmad') { throw "The update of HMAD would be: $command" }
"$($module.ExportedFunctions.Count) commands, runtime $(& $module { Get-PSGPOAvaloniaRid })"
PS
checked=$(cd / && pwsh -NoLogo -NoProfile -File "$WORK/check.ps1") || fail 'the module'
say "module loaded by its name: $checked"

# 4. The window, opened by the command hmad on an empty display, for a user with nothing in its home.
if ! command -v Xvfb >/dev/null 2>&1 || ! command -v xwininfo >/dev/null 2>&1; then
    apt-get install -y -qq --no-install-recommends xvfb x11-utils >/dev/null
fi
export DISPLAY=:87 HOME="$WORK/home"
mkdir "$HOME"
Xvfb "$DISPLAY" -screen 0 1280x900x24 -nolisten tcp >/dev/null 2>&1 &
DISPLAY_SERVER=$!
hmad -View Users -Language en-US >"$WORK/window.log" 2>&1 &
WINDOW=$!
waited=0
until xwininfo -root -tree 2>/dev/null | grep -q '"HMAD'; do
    waited=$((waited + 1))
    if [ "$waited" -gt 90 ] || ! kill -0 "$WINDOW" 2>/dev/null; then cat "$WORK/window.log"; fail 'the window does not open'; fi
    sleep 1
done
say 'the command hmad opens the window'
kill "$WINDOW"; wait "$WINDOW" 2>/dev/null || true; WINDOW=
kill "$DISPLAY_SERVER"; wait "$DISPLAY_SERVER" 2>/dev/null || true; DISPLAY_SERVER=

# 5. A purge leaves nothing, what root downloaded beside the module included.
mkdir -p /usr/lib/hmad/Modules/HMAD/sources/PolicyDefinitions
apt-get purge -y -qq hmad >/dev/null 2>&1 || fail 'apt-get purge hmad'
for left in /usr/lib/hmad /usr/bin/hmad "$LINK" /usr/share/applications/hmad.desktop; do
    if [ -e "$left" ] || [ -L "$left" ]; then fail "the purge leaves $left"; fi
done

# 6. A copy an administrator extracted by hand is left as it is, at the installation and at the purge.
mkdir -p "$LINK"
touch "$LINK/HMAD.psd1"
apt-get install -y -qq hmad >"$WORK/again.log" 2>&1 || { cat "$WORK/again.log"; fail 'a second installation'; }
grep -q 'another copy of HMAD' "$WORK/again.log" || fail 'nothing is said of the copy extracted by hand'
apt-get purge -y -qq hmad >/dev/null 2>&1
[ -f "$LINK/HMAD.psd1" ] || fail 'the copy extracted by hand is gone'
rm -r "$LINK"
rm -f "$SOURCE" "$KEYRING"
say 'the purge leaves nothing, and a copy extracted by hand is kept'
