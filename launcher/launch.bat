@echo off
setlocal
cd /d "%~dp0.."
set "APPDATA=%CD%\data"
if not exist "java\bin\java.exe" (
 echo Local Java is missing. Run Setup.vbs or launcher\InstallJava.bat first.
 pause
 exit /b 1
)
"java\bin\java.exe" -Xms512m -Xmx1024m -cp "launcher\MinecraftSP.jar;data\.minecraft\bin\jutils.jar" net.minecraft.LauncherFrame
set "RC=%ERRORLEVEL%"
pause
exit /b %RC%
