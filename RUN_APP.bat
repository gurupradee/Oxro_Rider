@echo off
setlocal
cd /d "%~dp0"
if not exist "android\gradle\wrapper\gradle-wrapper.jar" (
    call flutter create --platforms=android --project-name oxro_partner .
    if errorlevel 1 goto failed
)
call flutter pub get
if errorlevel 1 goto failed
call flutter devices
call flutter run
if errorlevel 1 goto failed
exit /b 0
:failed
pause
exit /b 1
