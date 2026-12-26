//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit GCommonGUI;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

procedure InitCommon;

implementation

uses
  Forms,
  CustApp,
  Dialogs,
  System.UITypes,
  {$ifdef Windows}
  lazutf8,
  {$endif}
  GCommon;

//-------------------------------------------------------------------
//  Configuration initialization
//-------------------------------------------------------------------
procedure InitCommon;

var
  Pref_file: TFileName;

begin
  if not GCommon.Initialized then
  begin
    // preferences file
    if Application.HasOption('p', 'preferences') then
      Pref_file := Trim(Application.GetOptionValue('p', 'preferences'))
    else
      Pref_file := '';

    // Open inifile
    if Pref_file = '' then
      begin
      {$IFDEF DARWIN}
      Pref_file := GetAppConfigDirMac(False);
      {$ELSE}
      Pref_file := GetAppConfigDir(false);
        {$IFDEF WINDOWS}
        // On Windows with UTF8_RTL, FPC 3.0.0/Lazarus 1.6.0
        // GetAppConfigDir returns an ANSI string from Windows not an UTF8 one
        Pref_file := lazUTF8.WinCPToUTF8(Pref_file);
        {$ENDIF}
      {$ENDIF}
      Pref_file += Application.Title+'.cfg';
      end
    else
    begin
      if not FileExists(Pref_file) then
        // at this time language is not initialized : we can't translate
        if MessageDlg(Pref_file + ' is not a valid preferences file.' +
          chr(13) + 'Do you want to create it ?', mtConfirmation,
          [mbYes, mbNo], 0) = mrNo then
          halt;
    end;
    InitConfiguration(Pref_file);
  end;
end;

end.

