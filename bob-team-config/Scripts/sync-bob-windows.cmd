@echo off
rem Launcher: syncs the BOB config, then starts BOB.
rem The PowerShell window closes by itself at the end (it stays open on error).
start "BOB Sync" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0sync-bob-windows.ps1"