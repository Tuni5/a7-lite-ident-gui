@echo off
cd /d "%~dp0"
rem Port als Argument (COM7 oder SIM); ohne Argument wird der CH340 gesucht
python gui\ident_gui.py %*
if errorlevel 1 pause
