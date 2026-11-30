param(
    [switch]$Install,
    [switch]$ForceInstall,
    [string]$SdkRoot = $env:ANDROID_SDK_ROOT
)
$ErrorActionPreference = 'Stop'
$repo = $PSScriptRoot
$candidates = @($SdkRoot, $env:ANDROID_HOME, 'D:\firasah-sdk\android', (Join-Path $env:LOCALAPPDATA 'Android\Sdk')) | Where-Object { $_ }
$sdk = $candidates | Where-Object { (Test-Path (Join-Path $_ 'emulator\emulator.exe')) -and (Test-Path (Join-Path $_ 'platform-tools\adb.exe')) } | Select-Object -First 1
if (-not $sdk) { throw 'Android SDK with emulator and platform-tools not found. Set ANDROID_SDK_ROOT or pass -SdkRoot.' }
$emulator = Join-Path $sdk 'emulator\emulator.exe'
$adb = Join-Path $sdk 'platform-tools\adb.exe'
$avd = 'Firasah_Tablet'
$names = @(& $emulator -list-avds)
if ($names -notcontains $avd) { throw "AVD $avd is not installed. Create it using Android SDK Manager / avdmanager first." }
Write-Host "SDK: $sdk; looking for $avd"
function Find-FirasahDevice {
    $lines = @(& $adb devices)
    foreach ($line in $lines) {
        if ($line -match '^(emulator-\d+)\s+device\s*$') {
            $serial = $Matches[1]
            $name = @(& $adb -s $serial emu avd name 2>$null)[0]
            if ($name -and $name.Trim() -eq $avd) { return $serial }
        }
    }
    return $null
}
$serial = Find-FirasahDevice
if (-not $serial) {
    $runningAvd = Get-CimInstance Win32_Process -Filter "name = 'qemu-system-x86_64.exe' OR name = 'emulator.exe'" | Where-Object { $_.CommandLine -match '(?i)(?:-avd\s+|@)Firasah_Tablet(?:\s|$)' } | Select-Object -First 1
}
if (-not $serial -and -not $runningAvd) {
    Write-Host "Starting visible $avd emulator..."
    Start-Process -FilePath $emulator -ArgumentList @('-avd', $avd, '-no-boot-anim') | Out-Null
} elseif (-not $serial) {
    Write-Host "$avd is already starting; waiting for adb."
}
$deadline = (Get-Date).AddMinutes(8)
while ((Get-Date) -lt $deadline) {
    if (-not $serial) { $serial = Find-FirasahDevice }
    if ($serial) {
        $boot = (& $adb -s $serial shell getprop sys.boot_completed 2>$null | Out-String).Trim()
        if ($boot -eq '1') { break }
    }
    Start-Sleep -Seconds 3
}
if (-not $serial -or $boot -ne '1') { throw 'Emulator did not finish booting within eight minutes. Check emulator acceleration and logs.' }
Write-Host "Android booted: $serial"
if ($Install -or $ForceInstall) {
    $aapt = Get-ChildItem (Join-Path $sdk 'build-tools') -Filter aapt.exe -Recurse | Sort-Object FullName -Descending | Select-Object -First 1
    if (-not $aapt) { throw 'aapt not found in Android build-tools; cannot compare installed versions safely.' }
    $apps = @(
        @{ Name = 'parent'; Package = 'com.firasah.firasah_parent'; Apk = (Join-Path $repo 'firasah_parent\build\app\outputs\flutter-apk\app-debug.apk') },
        @{ Name = 'child'; Package = 'com.firasah.firasah_child'; Apk = (Join-Path $repo 'firasah_child\build\app\outputs\flutter-apk\app-debug.apk') }
    )
    foreach ($app in $apps) {
        if (-not (Test-Path -LiteralPath $app.Apk)) { throw "APK missing: $($app.Apk)" }
        $badging = (& $aapt.FullName dump badging $app.Apk | Select-Object -First 1)
        if ($badging -notmatch "name='$($app.Package)'\s+versionCode='(\d+)'") { throw "Unexpected package in $($app.Apk)" }
        $apkVersion = [long]$Matches[1]
        $installed = (& $adb -s $serial shell dumpsys package $app.Package 2>$null | Out-String)
        $installedVersion = if ($installed -match 'versionCode=(\d+)') { [long]$Matches[1] } else { $null }
        if ($null -ne $installedVersion -and $installedVersion -gt $apkVersion) { Write-Warning "Skipping $($app.Name): installed version $installedVersion is newer than APK $apkVersion."; continue }
        if ($null -ne $installedVersion -and $installedVersion -eq $apkVersion -and -not $ForceInstall) { Write-Host "Skipping $($app.Name): version $apkVersion already installed. Use -ForceInstall to replace equal versions."; continue }
        Write-Host "Installing $($app.Name) from $($app.Apk)"
        & $adb -s $serial install -r $app.Apk
        if ($LASTEXITCODE -ne 0) { throw "Install failed for $($app.Name)." }
    }
}
$installedParent = (& $adb -s $serial shell pm path com.firasah.firasah_parent 2>$null | Out-String).Trim()
if (-not $installedParent.StartsWith('package:')) { throw 'Parent app is not installed. Rerun this script with -Install.' }
& $adb -s $serial shell monkey -p com.firasah.firasah_parent -c android.intent.category.LAUNCHER 1 | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Could not launch the parent app.' }
Write-Host 'Parent app launched. The emulator will remain open.'
