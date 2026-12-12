@echo off
rem Sucht vivado.bat. Wer es fest eintragen will: set VIVADO_BAT=C:\...\Vivado\bin\vivado.bat
if defined VIVADO_BAT if exist "%VIVADO_BAT%" exit /b 0
for /f "delims=" %%i in ('where vivado.bat 2^>nul') do (set "VIVADO_BAT=%%i" & exit /b 0)
for %%r in (C:\AMDDesignTools C:\Xilinx C:\AMD D:\AMDDesignTools D:\Xilinx D:\AMD) do (
  for /d %%v in ("%%r\*") do (
    if exist "%%v\Vivado\bin\vivado.bat" (set "VIVADO_BAT=%%v\Vivado\bin\vivado.bat" & exit /b 0)
    if exist "%%v\bin\vivado.bat" (set "VIVADO_BAT=%%v\bin\vivado.bat" & exit /b 0)
    for /d %%w in ("%%v\*") do if exist "%%w\bin\vivado.bat" (set "VIVADO_BAT=%%w\bin\vivado.bat" & exit /b 0)
  )
)
echo Vivado nicht gefunden. Pfad aus dem Arty-Projekt uebernehmen: set VIVADO_BAT=...
exit /b 1
