@echo off
setlocal
cd /d "%~dp0"
if not exist "android\gradle\wrapper\gradle-wrapper.jar" (
    call flutter create --platforms=android --project-name oxro_partner .
    if errorlevel 1 goto failed
)
call flutter pub get
if errorlevel 1 goto failed

rem Leave OXRO_API_BASE_URL empty to run the offline demo.
set OXRO_DEFINES=--dart-define=OXRO_STRICT_ARRIVAL=true
if not "%OXRO_API_BASE_URL%"=="" set OXRO_DEFINES=%OXRO_DEFINES% --dart-define=OXRO_API_BASE_URL=%OXRO_API_BASE_URL%
if not "%OXRO_SUPABASE_URL%"=="" set OXRO_DEFINES=%OXRO_DEFINES% --dart-define=OXRO_SUPABASE_URL=%OXRO_SUPABASE_URL%
if not "%OXRO_SUPABASE_ANON_KEY%"=="" set OXRO_DEFINES=%OXRO_DEFINES% --dart-define=OXRO_SUPABASE_ANON_KEY=%OXRO_SUPABASE_ANON_KEY%
if not "%OXRO_ROUTING_URL%"=="" set OXRO_DEFINES=%OXRO_DEFINES% --dart-define=OXRO_ROUTING_URL=%OXRO_ROUTING_URL%

call flutter devices
call flutter run %OXRO_DEFINES%
if errorlevel 1 goto failed
exit /b 0
:failed
pause
exit /b 1
