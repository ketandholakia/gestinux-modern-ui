#define MyAppName "Gestinux language fr_FR"
#define FileHandle FileOpen("../../version.inc")
#define MyAppVersion StringChange(FileRead (FileHandle),"'", "")
#define MyAppVersion StringChange(MyAppVersion,"-rc-", "-Release-candidate-")
#define MyAppPublisher "tintinux"
#define MyAppURL "http://gestinux.net"
#define AppIdGestinux="{0EC4487A-2C2A-4607-BCCE-E93444085C52}"

[Setup]
AppId={{C61399ED-B29F-45E3-AAA0-C6D432D735F7}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}
DefaultDirName={reg:HKLM\SOFTWARE\Gestinux\Settings,InstallPath|{pf}\Gestinux}
DirExistsWarning=no
DisableDirPage=yes
AppendDefaultDirName=no
AlwaysShowDirOnReadyPage=yes
DefaultGroupName=Gestinux
OutputBaseFilename=Install_{#MyAppName}_{#MyAppVersion}
OutputDir=.\
Compression=lzma
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Files]
Source: "..\..\languages\fr_FR.ini"; DestDir: "{app}\languages"; Flags: ignoreversion
Source: "..\..\languages\fr_FR_countries.txt"; DestDir: "{app}\languages"; Flags: ignoreversion


