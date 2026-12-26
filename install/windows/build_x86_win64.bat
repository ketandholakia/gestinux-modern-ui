REM @echo off
REM ------------------------------------------------------
REM This command file build the gestinux installer trunk
REM It requires a G: drive containing Gestinux sources
REM and Innosetup installed in the default location (Program files)
REM ------------------------------------------------------
G:
CD G:\gestinux\trunk\
if not Exist gestinux.exe del gestinux.exe
c:\lazarus\lazbuild gestinux.lpi -Br --build-mode=packaging
echo ==============================
if Exist gestinux.exe GOTO fin
Echo Build complete, creating installer
pause
if NOT EXIST "C:\Program Files\Inno Setup 5\Compil32.exe" GOTO iss32
:iss64
ECHO Compilation avec Inno Setup 64 bits
"C:\Program Files\Inno Setup 5\iscc.exe" "tools/windows/gestinux_x86_64bits.iss"
GOTO fin
:iss32
echo iss32
if NOT EXIST "C:\Program Files (x86)\Inno Setup 5\Compil32.exe" GOTO fin
ECHO Compilation avec Inno Setup 32 bits
"C:\Program Files (x86)\Inno Setup 5\iscc.exe" "tools/windows/gestinux_x86_64bits.iss"
:fin
echo Fin
pause

