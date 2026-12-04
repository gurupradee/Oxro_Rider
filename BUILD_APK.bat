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

rem Connect to the Express backend. Override these environment variables as needed.
if "%OXRO_API_BASE_URL%"=="" set OXRO_API_BASE_URL=http://10.0.2.2:3000/api
set OXRO_DEFINES=--dart-define=OXRO_API_BASE_URL=%OXRO_API_BASE_URL% --dart-define=OXRO_STRICT_ARRIVAL=true
if not "%OXRO_SUPABASE_URL%"=="" set OXRO_DEFINES=%OXRO_DEFINES% --dart-define=OXRO_SUPABASE_URL=%OXRO_SUPABASE_URL%
if not "%OXRO_SUPABASE_ANON_KEY%"=="" set OXRO_DEFINES=%OXRO_DEFINES% --dart-define=OXRO_SUPABASE_ANON_KEY=%OXRO_SUPABASE_ANON_KEY%
if not "%OXRO_ROUTING_URL%"=="" set OXRO_DEFINES=%OXRO_DEFINES% --dart-define=OXRO_ROUTING_URL=%OXRO_ROUTING_URL%

call flutter build apk %OXRO_DEFINES%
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
