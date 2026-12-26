#define FileHandle FileOpen("tmp\gestinux\version.inc") 
#define MyAppVersion StringChange(FileRead (FileHandle),"'", "")
#if Pos("stable", MyAppVersion) > 0
  #define MyAppName "gestinux"
#else
  #define MyAppName "gestinux-test"
#endif
#define MyAppVersion StringChange(MyAppVersion,"-rc-", "-release-candidate-")
#define MyAppPublisher "tintinux"
#define MyAppURL "http://gestinux.net"
#define MyAppExeName MyAppName + ".exe"

[Setup]
AppId={{8AC6E5C8-B251-4FA5-ACFF-ACEB18B1F9D5}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}
DefaultDirName={pf}\{#MyAppName}
AppendDefaultDirName=no
DefaultGroupName={#MyAppName}
OutputBaseFilename=install_{#MyAppName}_{#MyAppVersion}_Windows_i386_32bits
OutputDir=.\
Compression=lzma
SolidCompression=yes

[Languages]
Name: "English"; MessagesFile: "compiler:Default.isl"
Name: "Francais"; MessagesFile: "compiler:Languages\French.isl"
Name: "Espanol"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "Italiano"; MessagesFile: "compiler:Languages\Italian.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "tmp\gestinux\gestinux.exe"; DestDir: "{app}"; DestName: "{#MyAppExeName}";  Flags: ignoreversion
Source: "tmp\gestinux\languages\*_*.ini"; DestDir: "{app}\languages"; Flags: ignoreversion
Source: "tmp\gestinux\util\languages\*_*.ini"; DestDir: "{app}\languages"; Flags: ignoreversion
Source: "tmp\gestinux\languages\*_*_countries.txt"; DestDir: "{app}\languages"; Flags: ignoreversion
Source: "tmp\gestinux\reports\Balance\*.ini"; DestDir: "{app}\reports\Balance"; Flags: ignoreversion
Source: "tmp\gestinux\reports\Balance\*.lrf"; DestDir: "{app}\reports\Balance"; Flags: ignoreversion
Source: "tmp\gestinux\reports\BalanceSheet\*.ini"; DestDir: "{app}\reports\BalanceSheet"; Flags: ignoreversion
Source: "tmp\gestinux\reports\BalanceSheet\*.lrf"; DestDir: "{app}\reports\BalanceSheet"; Flags: ignoreversion
Source: "tmp\gestinux\reports\GeneralLedger\*.ini"; DestDir: "{app}\reports\GeneralLedger"; Flags: ignoreversion
Source: "tmp\gestinux\reports\GeneralLedger\*.lrf"; DestDir: "{app}\reports\GeneralLedger"; Flags: ignoreversion
Source: "tmp\gestinux\reports\Journal\*.ini"; DestDir: "{app}\reports\Journal"; Flags: ignoreversion
Source: "tmp\gestinux\reports\Journal\*.lrf"; DestDir: "{app}\reports\Journal"; Flags: ignoreversion
Source: "tmp\gestinux\reports\SalesDoc\*.lrf"; DestDir: "{app}\reports\SalesDoc"; Flags: ignoreversion
Source: "tmp\gestinux\reports\AccountingExport\*.*"; DestDir: "{app}\reports\AccountingExport"; Flags: ignoreversion
Source: "tmp\gestinux\reports\RW_SqlQueries\*.*"; DestDir: "{app}\reports\RW_SqlQueries"; Flags: ignoreversion
Source: "tmp\gestinux\install\icons\{#MyAppName}.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "libmySQL_i386_win32.dll"; DestDir: "{sys}"; DestName: "libmySQL.dll"; Flags: sharedfile

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppName}.ico"
Name: "{commondesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppName}.ico"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[Registry]
; this is to register Gestinux installation path, to use the same for addons installations
Root: HKLM; Subkey: "Software\{#MyAppName}\Settings"; ValueType: string; ValueName: "InstallPath"; ValueData: "{app}"

