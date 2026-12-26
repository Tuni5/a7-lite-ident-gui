@echo off
cd /d "%~dp0"
rem Port as argument (COM7 or SIM); without one it looks for the CH340
python gui\ident_gui.py %*
if errorlevel 1 pause
