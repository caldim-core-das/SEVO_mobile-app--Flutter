@echo off
setlocal enabledelayedexpansion

echo =======================================================
echo    CalServices Mobile APK Direct Device Installer
echo =======================================================
echo.

set "ADB=D:\Android\Sdk\platform-tools\adb.exe"
set "APK_DEBUG=d:\Caldim\Caldim\calservices_mobile\calservices_customer\build\app\outputs\flutter-apk\app-debug.apk"
set "APK_RELEASE=d:\Caldim\Caldim\calservices_mobile\calservices_customer\build\app\outputs\flutter-apk\app-release.apk"

set "TARGET_APK=%APK_DEBUG%"
if exist "%APK_RELEASE%" (
    set "TARGET_APK=%APK_RELEASE%"
)

echo Target APK: %TARGET_APK%
echo.

echo Checking ADB connection...
"%ADB%" devices -l

echo.
echo Waiting for device... (Please ensure USB Cable is connected and 'USB Debugging' is enabled)
"%ADB%" wait-for-device

echo Device detected!
echo.
echo Installing APK to device...
"%ADB%" install -r -d "%TARGET_APK%"

if %ERRORLEVEL% EQU 0 (
    echo.
    echo =======================================================
    echo [SUCCESS] CalServices APK installed successfully!
    echo =======================================================
    echo Launching app...
    "%ADB%" shell monkey -p com.caldimservices.calservices_customer 1
) else (
    echo.
    echo [ERROR] Installation failed. Error code: %ERRORLEVEL%
)

pause
