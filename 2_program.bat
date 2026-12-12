@echo off
cd /d "%~dp0"
if not exist out mkdir out
call _vivado.bat || (pause & exit /b 1)
call "%VIVADO_BAT%" -mode batch -nojournal -log out\program.log -source program.tcl
pause
