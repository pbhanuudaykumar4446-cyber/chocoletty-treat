@echo off
title Enable Chocoletty Auto-Start on Windows Login
set "STARTUP_DIR=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup"
set "TARGET=%~dp0start_chocoletty.bat"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ws=New-Object -ComObject WScript.Shell; $s=$ws.CreateShortcut('%STARTUP_DIR%\Chocoletty_Treat_Server.lnk'); $s.TargetPath='powershell.exe'; $s.Arguments='-WindowStyle Minimized -ExecutionPolicy Bypass -File \"%~dp0start_chocoletty.ps1\"'; $s.WorkingDirectory='%~dp0'; $s.Save()"
echo.
echo Auto-Start shortcut created in Windows Startup folder!
echo Chocoletty Treat server + tunnel will now start automatically whenever you sign in to Windows.
echo.
pause
