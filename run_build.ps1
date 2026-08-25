param(
    [string]$Command = "test"
)

$env:TEMP = "D:\temp"
$env:TMP = "D:\temp"
$env:GRADLE_USER_HOME = "D:\.gradle"
$env:ANDROID_HOME = "D:\Android\Sdk"
$env:ANDROID_SDK_ROOT = "D:\Android\Sdk"
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
$env:PATH = "D:\flutter\bin;D:\Android\Sdk\platform-tools;C:\Program Files\Android\Android Studio\jbr\bin;" + $env:PATH

Set-Location -Path "d:\Caldim\Caldim\calservices_mobile\calservices_customer"

if ($Command -eq "test") {
    Write-Host "Running Flutter Tests..."
    & "D:\flutter\bin\flutter.bat" test
} elseif ($Command -eq "build") {
    Write-Host "Building APK (debug)..."
    & "D:\flutter\bin\flutter.bat" build apk --debug
} elseif ($Command -eq "build-release") {
    Write-Host "Building APK (release)..."
    & "D:\flutter\bin\flutter.bat" build apk --release
} elseif ($Command -eq "install") {
    Write-Host "Installing to connected device..."
    & "D:\flutter\bin\flutter.bat" install
} elseif ($Command -eq "devices") {
    Write-Host "Connected Devices:"
    & "D:\Android\Sdk\platform-tools\adb.exe" devices -l
    & "D:\flutter\bin\flutter.bat" devices
}
