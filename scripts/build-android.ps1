# Builds the Android app with its core into dist\BlueGate-VPN-<version>-android\:
# one APK per ABI (arm64-v8a, armeabi-v7a, x86_64). It first binds the Go
# core into app\android\app\libs\core.aar with gomobile, then builds the
# Flutter app. The version is "major.minor.patch" from app\pubspec.yaml, passed
# to the app (APP_VERSION) and to the core (version.Current).
#
# Needs Go, Flutter, the Android SDK with the NDK named in
# app\android\app\build.gradle.kts, a JDK (JAVA_HOME, else Android
# Studio's), and gomobile and gobind at the x/mobile commit given in
# core\doc\DEVELOPMENT.md.
#
# -Diagnostic makes a build to find out why the app closes on a phone: the
# core also keeps its log in files and, after a run that ended without
# stopping, shows that run's last lines (core/mobile/diagnostic.go). Its
# APKs go to dist\BlueGate-VPN-<version>-android-diagnostic\.
param([switch]$Diagnostic)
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
$out = "$root\dist\BlueGate-VPN-$version-android"
if ($Diagnostic) { $out += "-diagnostic" }

if (-not $env:ANDROID_HOME) { $env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk" }
$ndk = (Select-String -Path "$root\app\android\app\build.gradle.kts" -Pattern 'ndkVersion\s*=\s*"([^"]+)"').Matches[0].Groups[1].Value
if (-not $env:ANDROID_NDK_HOME) { $env:ANDROID_NDK_HOME = "$env:ANDROID_HOME\ndk\$ndk" }
if (-not $env:JAVA_HOME) { $env:JAVA_HOME = "$env:ProgramFiles\Android\Android Studio\jbr" }

# Gradle reads no HTTP_PROXY/HTTPS_PROXY: it only honours the JVM's own
# system properties. Hand it the proxy the rest of the machine already uses,
# so a build downloads the way every other tool here does. Without those
# variables nothing is added and Gradle connects directly, as before.
$proxy = if ($env:HTTPS_PROXY) { $env:HTTPS_PROXY } else { $env:HTTP_PROXY }
if ($proxy) {
    try {
        $u = [uri]$proxy
        $port = if ($u.Port -gt 0) { $u.Port } else { 8080 }
        $opts = "-Dhttp.proxyHost=$($u.Host) -Dhttp.proxyPort=$port" +
                " -Dhttps.proxyHost=$($u.Host) -Dhttps.proxyPort=$port"
        $env:GRADLE_OPTS = if ($env:GRADLE_OPTS) { "$env:GRADLE_OPTS $opts" } else { $opts }
        Write-Host "Gradle will use the proxy $($u.Host):$port"
    } catch {
        Write-Warning "HTTPS_PROXY/HTTP_PROXY is not an address Gradle can use: $proxy"
    }
}
$env:PATH = "$(go env GOPATH)\bin;$env:JAVA_HOME\bin;$env:PATH"
# gomobile tidies a module of its own, where a Go older than go.mod's would
# switch to the newest patch release and download it (proxy.golang.org
# refuses some countries): the installed Go when it is new enough, else
# go.mod's version.
if (-not $env:GOTOOLCHAIN) {
    $need = (Select-String -Path "$root\core\go.mod" -Pattern '^go\s+(\S+)').Matches[0].Groups[1].Value
    $env:GOTOOLCHAIN = 'local'
    $have = (go env GOVERSION) -replace '^go', ''
    if ([version]$have -lt [version]$need) { $env:GOTOOLCHAIN = "go$need+auto" }
}

$ldflags = "-s -w -X github.com/paliparsa/BlueGate-vpn-client/core/internal/version.Current=$version"

# Optional local build settings (scripts\build-local.ps1), for a machine
# that is set up to add its own. Without that file the ordinary library is
# built, which is what this repository's sources make on their own.
$local = @{ Tags = @(); Ldflags = ''; Module = ''; Dir = '' }
if (Test-Path "$PSScriptRoot\build-local.ps1") {
    $local = & "$PSScriptRoot\build-local.ps1"
}
$ldflags += $local.Ldflags
# Required by the Android core; a build profile must not drop it (audit 31).
if ($ldflags -notmatch '-checklinkname=0') { $ldflags += ' -checklinkname=0' }
if ($Diagnostic) { $ldflags += ' -X github.com/paliparsa/BlueGate-vpn-client/core/mobile.diagnostic=1' }

Push-Location "$root\core"
# gomobile builds from a temporary module of its own, so a workspace file
# cannot reach a local module the way a desktop build does: gomobile's
# generated package is not a workspace member. A replace, added for this
# build only and always taken out again, links it instead. go.mod and
# go.sum are restored in the finally below even if the build throws or is
# interrupted.
$goMod = "$root\core\go.mod"
$goSum = "$root\core\go.sum"
$keepMod = Get-Content $goMod -Raw
$keepSum = Get-Content $goSum -Raw
try {
    if ($local.Tags.Count -gt 0 -and $local.Dir) {
        # Both edits stay quoted: PowerShell otherwise splits the argument
        # at the @ and go mod edit reports "need path@version".
        go mod edit "-require=$($local.Module)@v0.0.0"
        go mod edit "-replace=$($local.Module)@v0.0.0=$($local.Dir)"
        $env:GOWORK = 'off'
        # gomobile runs go mod tidy, which must not look a replaced local
        # module up on the module proxy or the checksum database.
        $env:GOPRIVATE = $local.Module
        $env:GOFLAGS = '-mod=mod'
        gomobile bind -target=android -androidapi 24 -trimpath -tags ($local.Tags -join ',') `
            -ldflags $ldflags `
            -o ..\app\android\app\libs\core.aar ./mobile
    } else {
        gomobile bind -target=android -androidapi 24 -trimpath `
            -ldflags $ldflags `
            -o ..\app\android\app\libs\core.aar ./mobile
    }
    if ($LASTEXITCODE -ne 0) { throw 'gomobile bind failed' }
} finally {
    Set-Content -Path $goMod -Value $keepMod -NoNewline
    Set-Content -Path $goSum -Value $keepSum -NoNewline
    Remove-Item Env:\GOWORK -ErrorAction SilentlyContinue
    Remove-Item Env:\GOPRIVATE -ErrorAction SilentlyContinue
    Remove-Item Env:\GOFLAGS -ErrorAction SilentlyContinue
    Pop-Location
}

# The WARP engine (core/internal/warp) and its Psiphon helper for each ABI,
# when this checkout has them: third_party\aether\android-<abi>\aether and
# ...\pt\psiphon-tunnel-core, which CI extracts (allowlist, pinned
# checksums) and a local build may put there. They go into the APK as
# libaether.so and libpsiphon.so, which Android unpacks into the app's
# native library folder, where the core runs them (minSdk 24; static C++, so
# no libc++_shared.so is expected beside them). The archive's LICENSES and
# capability.json go in as assets/aether/. Without them the app has no WARP.
$assets = "$root\app\android\app\src\main\assets\aether"
Remove-Item -Recurse -Force $assets -ErrorAction SilentlyContinue
foreach ($abi in 'arm64-v8a', 'armeabi-v7a', 'x86_64') {
    $stage = "$root\third_party\aether\android-$abi"
    $engine = "$stage\aether"
    $helper = "$stage\pt\psiphon-tunnel-core"
    $libs = "$root\app\android\app\src\main\jniLibs\$abi"
    if ((Test-Path $engine) -and (Test-Path $helper) -and (Test-Path "$stage\capability.json") -and (Test-Path "$stage\LICENSES")) {
        New-Item -ItemType Directory -Force $libs | Out-Null
        Copy-Item $engine "$libs\libaether.so" -Force
        Copy-Item $helper "$libs\libpsiphon.so" -Force
        if ($abi -eq 'arm64-v8a') {
            New-Item -ItemType Directory -Force $assets | Out-Null
            Copy-Item "$stage\capability.json" "$assets\capability.json" -Force
            Copy-Item "$stage\LICENSES" "$assets\LICENSES" -Recurse -Force
        }
    } else {
        Remove-Item "$libs\libaether.so", "$libs\libpsiphon.so" -ErrorAction SilentlyContinue
        if ($env:BLUEGATE_ALLOW_NO_WARP -eq '1') { Write-Host "No complete WARP engine/helper for $abi; continuing only because BLUEGATE_ALLOW_NO_WARP=1" } else { throw "No complete WARP engine/helper for $abi under $stage (need aether, pt\psiphon-tunnel-core, capability.json, LICENSES); refusing a silently degraded build (set BLUEGATE_ALLOW_NO_WARP=1 to opt out)" }
    }
}

Push-Location "$root\app"
try {
    # The packages from the local cache when it has them; from pub.dev
    # otherwise (a new machine). pub.dev refuses some requests from some
    # countries (its security advisories), which an offline get avoids.
    flutter pub get --offline --enforce-lockfile
    if ($LASTEXITCODE -ne 0) { flutter pub get --enforce-lockfile }
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
    flutter build apk --release --no-pub --split-per-abi --dart-define=APP_VERSION=$version
    if ($LASTEXITCODE -ne 0) { throw 'flutter build failed' }
} finally { Pop-Location }

New-Item -ItemType Directory -Force $out | Out-Null
foreach ($abi in 'arm64-v8a', 'armeabi-v7a', 'x86_64') {
    $apk = "$root\app\build\app\outputs\flutter-apk\app-$abi-release.apk"
    if (-not (Test-Path $apk)) { throw "Flutter did not produce $apk" }
    Copy-Item $apk (Join-Path $out "BlueGate-VPN-$version-$abi.apk") -Force
}
Get-ChildItem $out | ForEach-Object { Write-Host ("Built {0} ({1:N1} MB)" -f $_.FullName, ($_.Length / 1MB)) }
