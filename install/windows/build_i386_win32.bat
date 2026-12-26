@echo off
REM ------------------------------------------------------
REM This command file build the 32 bits gestinux installer 
REM Requires Innosetup installed in %ProgramFiles(x86)% or %ProgramFiles%
REM
REM Installer is produced in tmp\gestinux\install\windows
REM ------------------------------------------------------
IF NOT EXIST tmp MD tmp
IF EXIST tmp\gestinux RD /s /q tmp\gestinux
ECHO Exporting sources from SVN repository...
svn export http://svn.code.sf.net/p/gestinux/code/trunk tmp\gestinux >tmp\export_svn.tmp
POWERSHELL .\export_svn.ps1
CD tmp\gestinux 
c:\lazarus\lazbuild gestinux.lpi -Br --build-mode=packaging
echo ==============================
if not Exist gestinux.exe GOTO fin
Echo Build complete, creating installer
pause
CD ..
CD ..
:innosetup
ECHO Compilation avec Inno Setup 32 bits
if not Exist "%ProgramFiles(x86)%\Inno Setup 5\iscc.exe" GOTO WinXp
"%ProgramFiles(x86)%\Inno Setup 5\iscc.exe" "gestinux_i386_32bits.iss"
GOTO fin
:WinXp
if not Exist "%ProgramFiles%\Inno Setup 5\iscc.exe" GOTO notfound
"%ProgramFiles%\Inno Setup 5\iscc.exe" "gestinux_i386_32bits.iss"
GOTO fin
:notfound
ECHO Inno Setup 5\iscc.exe not found  ?
:fin
echo Fin
pause



