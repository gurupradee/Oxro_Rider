@echo off
setlocal
cd /d "%~dp0"
where flutter >nul 2>nul
if errorlevel 1 (
    echo ERROR: Flutter not found in PATH.
    pause
    exit /b 1
)
if not exist "android\gradle\wrapper\gradle-wrapper.jar" (
    echo Generating official Android Gradle wrapper with your Flutter SDK...
    call flutter create --platforms=android --project-name oxro_partner .
    if errorlevel 1 goto failed
)
call flutter pub get
if errorlevel 1 goto failed
call flutter build apk
if errorlevel 1 goto failed
echo.
echo APK: build\app\outputs\flutter-apk\app-release.apk
pause
exit /b 0
:failed
echo.
echo BUILD FAILED - copy the error output to ChatGPT for correction.
pause
exit /b 1
