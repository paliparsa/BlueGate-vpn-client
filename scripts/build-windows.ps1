# Builds the Windows app with its core into dist\:
# - BlueGate-VPN-<version>\: bluegate-vpn.exe (the Flutter app),
#   core\bluegate-vpn-core.exe (the Go core, which the app starts with -app),
#   and core\bluegate-vpn-tun.exe (the TUN service, which the app or Setup
#   installs; scripts\build-windows-tun.ps1 says how it is signed), to run
#   here;
# - BlueGate-VPN-<version>-Windows-x64.zip: the portable app, an "BlueGate VPN"
#   folder to unpack anywhere (or over an older one);
# - BlueGate-VPN-<version>-Windows-Setup-x64.exe: the installer
#   (app\windows\installer\bluegate-vpn.iss, Inno Setup 6).
# The app keeps its data (accounts, settings, logs) in user-data beside it.
# The zip and the installer are made from a clean copy, never with a
# user-data folder. The version is "major.minor.patch" from app\pubspec.yaml,
# or -AppVersion (to make a test release for the app's updates); a folder that
# already exists is refused, because a running build locks its files.
# The core and the TUN service get the public half of the update signing key
# (scripts\signing-key.ps1): the app installs only releases whose
# SHA256SUMS.txt its private half signed.
# PowerShell 7: Windows PowerShell 5.1 writes zip paths with backslashes.
#Requires -Version 7
param([string]$AppVersion)
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot

# The icons are base64 text in the repository (app\tool\icons); decode
# them to the binary files before packaging (stdlib Python only).
$python = Get-Command python3 -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command python -ErrorAction SilentlyContinue }
if (-not $python) { throw 'Python is required to decode the app icons' }
& $python.Source "$root\app\tool\decode_icons.py"
if ($LASTEXITCODE -ne 0) { throw 'decode_icons.py failed' }

$match = Select-String -Path "$root\app\pubspec.yaml" -Pattern '^version:\s*(\d+\.\d+\.\d+)'
if (-not $match) { throw 'No version in app\pubspec.yaml' }
$version = $match.Matches[0].Groups[1].Value
if ($AppVersion) { $version = $AppVersion }
$out = "$root\dist\BlueGate-VPN-$version"
if (Test-Path $out) { throw "$out already exists; bump the version in app\pubspec.yaml" }

# Inno Setup's compiler: ISCC on the PATH, else its usual places.
$iscc = (Get-Command ISCC.exe -ErrorAction SilentlyContinue).Source
if (-not $iscc) {
    $iscc = @("$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
        "$env:ProgramFiles\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $iscc) { throw 'Inno Setup 6 is needed for the installer (winget install JRSoftware.InnoSetup)' }

Push-Location "$root\app"
try {
    # Flutter copies the assets into the build folder but never removes the
    # ones taken out of the app; start from empty copies so old files (such
    # as earlier PNG flags) do not ship.
    foreach ($stale in "build\flutter_assets", "build\windows\x64\runner\Release\data\flutter_assets") {
        if (Test-Path $stale) { Remove-Item -LiteralPath $stale -Recurse -Force }
    }
    # The packages from the local cache when it has them; from pub.dev
    # otherwise (a new machine). pub.dev refuses some requests from some
    # countries (its security advisories), which an offline get avoids.
    flutter pub get --offline --enforce-lockfile
    if ($LASTEXITCODE -ne 0) { flutter pub get --enforce-lockfile }
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
    flutter build windows --release --no-pub --dart-define=APP_VERSION=$version
    if ($LASTEXITCODE -ne 0) { throw 'flutter build failed' }
} finally { Pop-Location }

New-Item -ItemType Directory -Force "$root\dist" | Out-Null
Copy-Item "$root\app\build\windows\x64\runner\Release" $out -Recurse
# Without it the window stays empty on copies of Windows that lack their own
# (app\windows\CMakeLists.txt copies it from the Windows SDK).
if (-not (Test-Path "$out\d3dcompiler_47.dll")) {
    throw 'd3dcompiler_47.dll is not in the build: install the Windows SDK (Visual Studio Installer, C++ desktop development)'
}

$public = & "$PSScriptRoot\signing-key.ps1"
Push-Location "$root\core"
try {
    # The executable's icon and version information (Windows resources).
    $env:APP_VERSION = $version
    go generate ./cmd/bluegate-vpn-core
    if ($LASTEXITCODE -ne 0) { throw 'go generate failed' }
    $ldflags = "-s -w -X github.com/paliparsa/BlueGate-vpn-client/core/internal/version.Current=$version"
    if ($public) { $ldflags += " -X github.com/paliparsa/BlueGate-vpn-client/core/internal/signing.Key=$public" }
    # Optional local build settings (scripts\build-local.ps1), for a machine
    # that is set up to add its own. Without that file the ordinary client is
    # built, which is what this repository's sources make on their own.
    $local = @{ Tags = @(); Ldflags = '' }
    if (Test-Path "$PSScriptRoot\build-local.ps1") {
        $local = & "$PSScriptRoot\build-local.ps1"
    }
    $ldflags += $local.Ldflags
    if ($local.Tags.Count -gt 0) {
        go build -trimpath -tags ($local.Tags -join ',') -ldflags $ldflags -o "$out\core\bluegate-vpn-core.exe" ./cmd/bluegate-vpn-core
    } else {
        go build -trimpath -ldflags $ldflags -o "$out\core\bluegate-vpn-core.exe" ./cmd/bluegate-vpn-core
    }
    if ($LASTEXITCODE -ne 0) { throw 'go build failed' }
    if ($public) {
        go run ./tools/sign "$out\core\bluegate-vpn-core.exe"
        if ($LASTEXITCODE -ne 0) { throw 'signing the core failed' }
    } else {
        Remove-Item "$out\core\bluegate-vpn-core.exe.sig" -ErrorAction SilentlyContinue
    }
    & "$PSScriptRoot\build-windows-tun.ps1" -Version $version -Out "$out\core" -PublicKey $public
} finally { Pop-Location }

# The WARP engine (core/internal/warp) and its Psiphon helper, when this
# checkout has them: third_party\aether\windows-x64\aether.exe and
# ...\pt\psiphon-tunnel-core.exe, which CI extracts (allowlist, pinned
# checksums) and a local build may put there. They ship as core\aether.exe
# and core\pt\psiphon-tunnel-core.exe, with the archive's LICENSES and
# capability.json beside the engine. Without them the build has no WARP.
$warpStage = "$root\third_party\aether\windows-x64"
$warpEngine = "$warpStage\aether.exe"
$warpHelper = "$warpStage\pt\psiphon-tunnel-core.exe"
if ((Test-Path $warpEngine) -and (Test-Path $warpHelper) -and (Test-Path "$warpStage\capability.json") -and (Test-Path "$warpStage\LICENSES")) {
    Copy-Item $warpEngine "$out\core\aether.exe" -Force
    New-Item -ItemType Directory -Force "$out\core\pt" | Out-Null
    Copy-Item $warpHelper "$out\core\pt\psiphon-tunnel-core.exe" -Force
    Copy-Item "$warpStage\capability.json" "$out\core\capability.json" -Force
    Remove-Item -Recurse -Force "$out\core\LICENSES" -ErrorAction SilentlyContinue
    Copy-Item "$warpStage\LICENSES" "$out\core\LICENSES" -Recurse -Force
} else {
    if ($env:BLUEGATE_ALLOW_NO_WARP -eq '1') { Write-Host "No complete WARP engine/helper; continuing only because BLUEGATE_ALLOW_NO_WARP=1" } else { throw "No complete WARP engine/helper under $warpStage (need aether.exe, pt\psiphon-tunnel-core.exe, capability.json, LICENSES); refusing a silently degraded build (set BLUEGATE_ALLOW_NO_WARP=1 to opt out)" }
}

# A clean copy named as the user sees it, for the zip and the installer.
$stage = "$root\dist\.stage-$version"
$app = "$stage\BlueGate VPN"
Remove-Item -Recurse -Force $stage -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $app | Out-Null
Get-ChildItem $out -Force | Where-Object { $_.Name -notin 'user-data', 'portable' } | Copy-Item -Destination $app -Recurse
try {
# The zip and the installer are only as good as this copy: refuse to package
# a stage that is missing a piece, or that somehow carries user data.
foreach ($needed in 'bluegate-vpn.exe', 'd3dcompiler_47.dll', 'core\bluegate-vpn-core.exe',
        'core\bluegate-vpn-tun.exe', 'data\flutter_assets') {
    if (-not (Test-Path "$app\$needed")) { throw "the staged app is missing $needed" }
}
if ($public) {
    foreach ($sig in 'core\bluegate-vpn-core.exe.sig', 'core\bluegate-vpn-tun.exe.sig') {
        if (-not (Test-Path "$app\$sig")) { throw "the staged app is missing $sig" }
    }
}
if ($env:BLUEGATE_ALLOW_NO_WARP -ne '1') {
    foreach ($needed in 'core\aether.exe', 'core\pt\psiphon-tunnel-core.exe', 'core\capability.json') {
        if (-not (Test-Path "$app\$needed")) { throw "the staged app is missing $needed (the WARP engine/helper)" }
    }
    if (-not (Get-ChildItem -Recurse -File "$app\core\LICENSES" -ErrorAction SilentlyContinue)) {
        throw 'the staged app is missing core\LICENSES files (the WARP engine licenses)'
    }
}
foreach ($forbidden in 'user-data', 'portable') {
    if (Test-Path "$app\$forbidden") { throw "the staged app must not carry $forbidden" }
}
    # The zip also carries the app and the core under their names before
    # 1.0.9, which the update of those versions checks for and starts: a
    # copy of the app, which starts the one under the new name, and an
    # empty file (core\internal\update\legacy.go). The installer does not.
    Copy-Item "$app\bluegate-vpn.exe" "$app\firefox-vpn.exe"
    New-Item -ItemType File "$app\core\firefox-vpn-core.exe" | Out-Null
    $zip = "$root\dist\BlueGate-VPN-$version-Windows-x64.zip"
    Compress-Archive -Path $app -DestinationPath $zip -CompressionLevel Optimal -Force
    Remove-Item "$app\firefox-vpn.exe", "$app\core\firefox-vpn-core.exe"

    $setupName = "BlueGate-VPN-$version-Windows-Setup-x64"
    & $iscc /Q "/DAppVersion=$version" "/DSourceDir=$app" "/DOutputDir=$root\dist" "/DOutputName=$setupName" "$root\app\windows\installer\bluegate-vpn.iss"
    if ($LASTEXITCODE -ne 0) { throw 'the installer did not build' }
} finally { Remove-Item -Recurse -Force $stage -ErrorAction SilentlyContinue }

Write-Host "Built $out"
foreach ($f in $zip, "$root\dist\$setupName.exe") {
    $item = Get-Item $f
    if ($item.Length -eq 0) { throw "$f is empty" }
    Write-Host ("Built {0} ({1:N1} MB)" -f $f, ($item.Length / 1MB))
}
