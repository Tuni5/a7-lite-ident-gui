@echo off
cd /d "%~dp0"
if not exist out mkdir out
call _vivado.bat || (pause & exit /b 1)
call "%VIVADO_BAT%" -mode batch -nojournal -log out\jtag_ident.log -source jtag_ident.tcl
echo.
echo Ergebnis: out\jtag_ident.txt
pause
