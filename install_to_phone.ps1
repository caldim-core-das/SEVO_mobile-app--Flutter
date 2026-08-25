param(
    [string]$DeviceId
)

$env:TEMP = "D:\temp"
$env:TMP = "D:\temp"
$env:ANDROID_HOME = "D:\Android\Sdk"
$env:PATH = "D:\Android\Sdk\platform-tools;D:\flutter\bin;" + $env:PATH

$adb = "D:\Android\Sdk\platform-tools\adb.exe"
$apk = "d:\Caldim\Caldim\calservices_mobile\calservices_customer\build\app\outputs\flutter-apk\app-debug.apk"

Write-Host "=======================================================" -ForegroundColor Cyan
Write-Host "    CalServices Mobile APK Direct Device Installer" -ForegroundColor Cyan
Write-Host "=======================================================" -ForegroundColor Cyan
Write-Host "Target APK: $apk"

Write-Host "`nScanning for connected Android devices via ADB..."
$devices = & $adb devices -l

Write-Host $devices

Write-Host "`nWaiting for device authorization / connection..."
& $adb wait-for-device

Write-Host "Device detected!" -ForegroundColor Green
Write-Host "Installing APK (com.caldim.calservices.calservices_customer)..." -ForegroundColor Yellow

if ($DeviceId) {
    & $adb -s $DeviceId install -r -d $apk
} else {
    & $adb install -r -d $apk
}

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n[SUCCESS] APK installed successfully on device!" -ForegroundColor Green
    Write-Host "Launching CalServices..." -ForegroundColor Cyan
    & $adb shell am start -n com.caldim.calservices.calservices_customer/.MainActivity
} else {
    Write-Host "`n[ERROR] Installation failed. Exit code: $LASTEXITCODE" -ForegroundColor Red
}
