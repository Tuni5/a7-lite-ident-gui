@echo off
cd /d "%~dp0"
if not exist out mkdir out
call _vivado.bat || (pause & exit /b 1)
rem Speedgrade als Argument, Standard 1:  1_build.bat 2
if "%1"=="" (
  call "%VIVADO_BAT%" -mode batch -nojournal -log out\vivado.log -source build.tcl
) else (
  call "%VIVADO_BAT%" -mode batch -nojournal -log out\vivado.log -source build.tcl -tclargs %1
)
echo.
echo Berichte: out\timing.rpt  out\drc.rpt  out\ro_place.rpt
pause
