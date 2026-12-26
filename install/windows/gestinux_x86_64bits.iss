#define MyAppName "gestinux-test"
#define FileHandle FileOpen("../../version.inc")
#define MyAppVersion StringChange(FileRead (FileHandle),"'", "")
#define MyAppVersion StringChange(MyAppVersion,"-rc-", "-release-candidate-")
#define MyAppPublisher "tintinux"
#define MyAppURL "http://gestinux.net"
#define MyAppExeName "gestinux-test.exe"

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
OutputBaseFilename={#MyAppName}_{#MyAppVersion}_Windows_x86_64bits
OutputDir=.\
Compression=lzma
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64

[Languages]
Name: "English"; MessagesFile: "compiler:Default.isl"
Name: "Francais"; MessagesFile: "compiler:Languages\French.isl"
Name: "Espanol"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "Italiano"; MessagesFile: "compiler:Languages\Italian.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\..\gestinux.exe"; DestDir: "{app}"; DestName: "{#MyAppExeName}";  Flags: ignoreversion
Source: "..\..\languages\*_*.ini"; DestDir: "{app}\languages"; Flags: ignoreversion
Source: "..\..\util\languages\*_*.ini"; DestDir: "{app}\languages"; Flags: ignoreversion
Source: "..\..\languages\*_*_countries.txt"; DestDir: "{app}\languages"; Flags: ignoreversion
Source: "..\..\reports\Balance\*.ini"; DestDir: "{app}\reports\Balance"; Flags: ignoreversion
Source: "..\..\reports\Balance\*.lrf"; DestDir: "{app}\reports\Balance"; Flags: ignoreversion
Source: "..\..\reports\BalanceSheet\*.ini"; DestDir: "{app}\reports\BalanceSheet"; Flags: ignoreversion
Source: "..\..\reports\BalanceSheet\*.lrf"; DestDir: "{app}\reports\BalanceSheet"; Flags: ignoreversion
Source: "..\..\reports\GeneralLedger\*.ini"; DestDir: "{app}\reports\GeneralLedger"; Flags: ignoreversion
Source: "..\..\reports\GeneralLedger\*.lrf"; DestDir: "{app}\reports\GeneralLedger"; Flags: ignoreversion
Source: "..\..\reports\Journal\*.ini"; DestDir: "{app}\reports\Journal"; Flags: ignoreversion
Source: "..\..\reports\Journal\*.lrf"; DestDir: "{app}\reports\Journal"; Flags: ignoreversion
Source: "..\..\reports\SalesDoc\*.lrf"; DestDir: "{app}\reports\SalesDoc"; Flags: ignoreversion
Source: "..\..\reports\AccountingExport\*.*"; DestDir: "{app}\reports\AccountingExport"; Flags: ignoreversion
Source: "..\..\reports\RW_SqlQueries\*.*"; DestDir: "{app}\reports\RW_SqlQueries"; Flags: ignoreversion
Source: "..\..\install\icons\{#MyAppName}.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "libmySQL_x86_win64.dll"; DestDir: "{sys}"; DestName: "libmySQL.dll"; Flags: sharedfile

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppName}.ico"
Name: "{commondesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppName}.ico"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[Registry]
; this is to register Gestinux installation path, to use the same for addons installations
Root: HKLM; Subkey: "Software\{#MyAppName}\Settings"; ValueType: string; ValueName: "InstallPath"; ValueData: "{app}"

