@echo off
REM Drag a .wld file onto this launcher, or just double-click and paste the path/URL.
powershell -ExecutionPolicy Bypass -File "%~dp0addworld.ps1" %*
