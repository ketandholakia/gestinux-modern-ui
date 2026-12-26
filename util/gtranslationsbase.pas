//**********************************************************//
//    Copyright (c) 2010-2024 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

// To be used by console or web applications,
// this unit must not contain any references to GUI objects or units

unit GTranslationsBase;

{$mode objfpc}{$H+}

interface

uses
    SysUtils,
    IniFiles,
    Classes
    ;

type

  { TLangIniFile }
  TLangIniFile = class(TIniFile)
  public
    constructor Merge ( const aFileName_app, aFileName_Util : TFileName );
  end;

type
  TLanguageOrientation = ( loLTR, loRTL );

var
  // The directory where application languages are stored
  DIR_LANGUAGES : string ;
  // The directory where gestinux_util languages are stored
  DIR_LANG_UTIL : string ;

procedure InitTranslations ;

procedure GetLanguageList ( const aItems : TStrings; const aLanguage : string; var aIndex : integer ); overload;
procedure GetLanguageList ( const aItems : TStrings); overload;
procedure GetLanguageCodesList ( const Items : TStrings );
function  GetLanguageSelected (const Items : TStrings; const Index : integer ): string ;
function  GetlanguageText(const Code  : string): String;
function  GetlanguageCode(const Text : string): String;
procedure ReadLanguage ( const aFileName : TFileName; out aLanguageCode, aLanguageName : string; out aOrientation : TLanguageOrientation);
procedure SetLanguageCode(const aCode: string);
procedure SetLanguageFile(const aLanguageFile_app, aLanguageFile_util : TFileName; const aLanguageCode{, aRefLanguage} : string; const aOrientation : TLanguageOrientation );
procedure NoLanguageFile ;
function GetCurrentLanguage: string;
function CurrentOrientation : TLanguageOrientation;
function GetReferenceLanguage: string;
procedure SetReferenceLanguage (const aCode: string);
function GetReferenceOrientation: TLanguageOrientation;
function GetTranslatedLanguage: string;
function GetTranslatedOrientation: TLanguageOrientation;
function GetRefLanguageFile : TFileName;
function GetRefLanguageFile_util : TFileName;
function GetLanguageFile : TFileName;
function GetLanguageFile_util : TFileName;
function GetCountryCode: string;
function DirLanguage : string ;
function TranslateMessage ( const aFormClassName : string; const aMessageId: string; const aParams: array of const ) : string ; overload;
function TranslateMessage ( const aFormClassName : string; const aMessageId: string ) : string ; overload;
function TranslateText(const Section, Key, Default: string): string;
function TranslateText(const Section, Key: string): string; overload;

implementation

uses
    gcommon,
    LazUTF8
    {$ifdef Windows}, windows {$endif}
     ;

var
  Initialized : boolean = false ;
  CurrentLanguage: string;
  FCurrentOrientation : TLanguageOrientation;
  ReferenceLanguage : string ;
  ReferenceOrientation: TLanguageOrientation;
  TranslatedLanguage :string ;
  FTranslatedOrientation: TLanguageOrientation;
  LanguageFile, LanguageFile_util : TFileName ;
  InifileLanguage: TLangIniFile;

  // List of all available languages
  LanguageList : TStringList ;

  // Index of current language in this list
  LanguageListIndex : Integer ;

  //----------------------------------------------------------------------------------------------
  //  Find all distributed language files
  //----------------------------------------------------------------------------------------------
  procedure LoadLanguageList;

  var
    S: TSearchRec;
    I, R: integer;
    LanguageName, Code: string;
    LanguageCode: TObjCode;
    LanguageOrientation : TLanguageOrientation;
  begin
    LanguageList := TStringList.Create ;
    LanguageListIndex := -1;
    R := sysutils.FindFirst(DIR_LANGUAGES + '*.ini', faAnyFile, S);
    while R = 0 do
      begin
      if (Length(S.Name)=9) and (S.Name[3]='_')  then
        begin
        // only xx_XX.ini files
        try
          ReadLanguage ( DIR_LANGUAGES + S.Name, Code, LanguageName, LanguageOrientation );
          LanguageCode := TObjCode.Create( ChangeFileExt(S.Name, '') );
          I := LanguageList.Add(LanguageName);
          LanguageList.Objects[I] := LanguageCode;
        except
          // Ignore invalid file
          end;
        end;
      R := sysutils.FindNext(S);
      end;
    sysutils.FindClose(S);
    end;

  //---------------------------------------------------------------------------------------------
  //  returns the language defined for the system
  //---------------------------------------------------------------------------------------------

  function SystemLanguage : string ;

  var
    P : integer ;
    {$ifdef windows}
    // copied from procedure GetLanguageIds of Lazarus 0.29 (04-07-2010)
    FallbackLang: string;
    Buffer: array[1..4] of {$ifdef Wince}WideChar{$else}char{$endif};
    Country: string;
    UserLCID: LCID;
    {$endif}

  begin
    result := EmptyString;
    {$ifdef unix}
    result := SysUtils.GetEnvironmentVariable('LANG');
    {$endif}

    {$ifdef windows}
    //defaults
    FallbackLang:='';
    UserLCID := GetUserDefaultLCID;
    if GetLocaleInfo(UserLCID, LOCALE_SABBREVLANGNAME, @Buffer[1], 4)<>0 then
      FallbackLang := lowercase(copy(Buffer,1,2));
    if GetLocaleInfo(UserLCID, LOCALE_SABBREVCTRYNAME, @Buffer[1], 4)<>0 then
      begin
      Country := copy(Buffer,1,2);

      // some 2 letter codes are not the first two letters of the 3 letter code
      // there are probably more
      if (Buffer='PRT') then
         Country:='PT';

      result := FallbackLang+'_'+Country;
      end;
    {$endif}

    // remove suffix .UTF8
    P := pos( '.', result );
    if P > 0 then
      result := copy( result, 1, p-1)
    else if Result = EmptyString then
      // fallback by default
      result := 'en_US';

    // check language file provided
    if LanguageList.IndexOf(result) < 0 then
    begin
      // language file not found : set first available with same language code
      for P := 0 to LanguageList.Count-1 do
        if copy(TObjCode(LanguageList.Objects[P]).Code,1,2)=copy(Result,1,2) then
        begin
          Result := TObjCode(LanguageList.Objects[P]).Code;
          exit;
        end;
    end;

    // fallback by default
    result := 'en_US';
  end;


//----------------------------------------------------------------------------------------------
//  Set BidiMode (4 values) from LanguageOrientation (2 values)
//  Not used currently
//----------------------------------------------------------------------------------------------
function OrientationToBidiMode ( const aOrientation : TLanguageOrientation ) : TBidiMode ;

begin
  if aOrientation = loRTL then
    result := bdRightToLeft
  else
    Result := bdLeftToRight;
end;

//----------------------------------------------------------------------------------------------
//  Read language code and name from application language inifile
//----------------------------------------------------------------------------------------------
procedure ReadLanguage ( const aFileName : TFileName; out aLanguageCode, aLanguageName : string; out aOrientation : TLanguageOrientation);

var
  Inifile: TInifile;
  Code : string ;

begin
  aLanguageCode := '?';
  aLanguageName := '?';
  Code := ChangeFileExt( ExtractFileName(aFileName), '');
  aLanguageCode := Copy(Code,1,5);
  try
    Inifile := TInifile.Create(UTF8ToSys(aFileName));
    aLanguageName := Inifile.Readstring('General', 'LanguageName', '');
    if Inifile.ReadString ( 'General', 'LanguageOrientation', 'LTR') = 'RTL' then
      aOrientation:= loRTL
    else
      aOrientation:= loLTR ;
  finally
     IniFile.Free ;
  end;
end;

procedure GetLanguageList ( const aItems : TStrings; const aLanguage : string; var aIndex : integer );

var
  I : integer;

begin
  aItems.Clear ;
  aIndex := 0;
  for I := 0 to LanguageList.Count-1 do
  begin
    aItems.AddObject ( LanguageList[I], LanguageList.Objects[I] );
    if TobjCode(LanguageList.Objects[I]).Code = aLanguage then
      aIndex := I;
  end;
end;

procedure GetLanguageList ( const aItems : TStrings );
var
  Index : integer;
begin
  GetLanguageList(aItems, '', Index );
end;

procedure GetLanguageCodesList(const Items: TStrings);

var
  I : integer ;

begin
 Items.Clear ;
 for i := 0 to LanguageList.Count-1 do
    Items.Add ( TObjCode(LanguageList.Objects[i]).Code );
End;

function GetLanguageSelected(const Items: TStrings; const Index: integer
  ): string;

begin
  if Items.Objects[Index] = nil then
    result := ''
  else
    begin
    result := TObjCode(Items.Objects[Index]).Code ;
    LanguageListIndex := Index;
    end;
End;

function GetlanguageText(const Code  : string): String;

var
  i : integer ;

begin
  for i := 0 to LanguageList.Count-1 do
    if  TObjCode(LanguageList.Objects[i]).Code = Code then
    begin
      result := LanguageList[i] ;
      exit ;
    end;
  result := '';
end;

function GetlanguageCode(const Text: string): String;

var
  i : integer ;

begin
  for i := 0 to LanguageList.Count-1 do
    if LanguageList[i] = Text then
    begin
      result := TObjCode(LanguageList.Objects[i]).Code;
      exit ;
    end;
  result := '';
End;

//---------------------------------------------------------------------------
// get last language choosen
//---------------------------------------------------------------------------
procedure ReadCurrentLanguage( var aRefLanguage, aCurrentLanguage: string; out aLanguageFile_app,aLanguageFile_util : TFileName; out aLanguageOrientation : TLanguageOrientation; out aTranslationMode : boolean );

var
  LanguageCode, LanguageName : string ;
  LanguageOrientation : TLanguageOrientation;

begin
  aRefLanguage := IniFileParam.ReadString('Language', 'Current', SystemLanguage);
  aTranslationMode := false ;
  aCurrentLanguage := aRefLanguage ;
  aLanguageFile_app := IniFileParam.ReadString('Language', 'File', '');
  aLanguageFile_util := IniFileParam.ReadString('Language', 'File_Util', aLanguageFile_app );
  if (aLanguageFile_app <> '') and (FileExists(aLanguageFile_app)) then
  begin
    ReadLanguage( aLanguageFile_app, LanguageCode, LanguageName, LanguageOrientation );
    aTranslationMode := IniFileParam.ReadBool('Language', 'Translation', false);
    if aTranslationMode then
      begin
      aCurrentLanguage := LanguageCode ;
      aLanguageOrientation := LanguageOrientation;
      end;
  end;
end;

//================================================================================
//   TRANSLATIONS
//================================================================================

function TranslateText(const Section, Key, Default: string ): string;

begin
  if IniFileLanguage = nil then
    Result := Default
  else
    Result := StringReplace(InifileLanguage.ReadString(Section, Key, Default), '<CRLF>', chr(13), [rfReplaceAll] );
end;

function TranslateText(const Section, Key: string): string;

begin
  result := TranslateText(Section, Key, Key);
End;

function TranslateMessage ( const aFormClassName : string; const aMessageId: string; const aParams: array of const ) : string ;

var
  Translated : string ;

begin
  Translated := TranslateText(aFormClassName, aMessageId);
  if Translated = aMessageId then
  begin
    result := aMessageId;
  end
  else
    result := Format(Translated, aParams);
end;

function TranslateMessage(const aFormClassName: string; const aMessageId: string ): string;
begin
  Result := TranslateMessage(aFormClassName, aMessageId, [] );
end;

function GetCurrentLanguage: string;

begin
  Result := CurrentLanguage;
end;

function CurrentOrientation: TLanguageOrientation;
begin
  result := FCurrentOrientation;
end;

function GetReferenceLanguage: string;

begin
  Result := ReferenceLanguage;
end;

procedure SetReferenceLanguage(const aCode: string);
begin
  ReferenceLanguage := aCode;
end;

function GetReferenceOrientation: TLanguageOrientation;

begin
  Result := ReferenceOrientation;
end;

function GetTranslatedLanguage: string;

begin
  Result := TranslatedLanguage;
end;

function GetTranslatedOrientation: TLanguageOrientation;
begin
  Result := FTranslatedOrientation;
end;

function GetLanguageFile_util: TFileName;
begin
  result := LanguageFile_util;
end;

function GetCountryCode: string;

var
  LanguageCode : string ;

begin
  LanguageCode := CurrentLanguage;
  if length(LanguageCode) = 5 then
    result := copy(LanguageCode,4,2)
  else
    result := '';
end;

function GetRefLanguageFile: TFileName;
begin
  result := DIR_LANGUAGES+ ReferenceLanguage + '.ini';
end;

function GetRefLanguageFile_util: TFileName;
begin
  result := DIR_LANG_UTIL+ ReferenceLanguage + '_util.ini';
end;

function GetLanguageFile : TFileName;

begin
  result := LanguageFile;
end;

//----------------------------------------------------------------------------
// To build an URL specific to current language
//----------------------------------------------------------------------------
function DirLanguage : string ;

var
  lang : string;

begin
  lang := copy(GetCurrentLanguage, 1, 2);
  if lang = 'en' then
    result := ''
  else
    result := '/'+lang ;
end;

//-----------------------------------------------------------------------------
//  Apply standard language selected in combobox
//-----------------------------------------------------------------------------
procedure SetLanguageCode(const aCode: string );

var
  FileName_app, FileName_Util : TFileName ;

begin
  FileName_app := DIR_LANGUAGES+ aCode + '.ini' ;
  FileName_Util := DIR_LANG_UTIL+ aCode + '_util.ini' ;
  if FileExists( FileName_app) and FileExists( FileName_Util)  then
  begin
    if InifileLanguage <> nil then
      InifileLanguage.Free;
    InifileLanguage := TLangInifile.Merge(FileName_app, FileName_Util);
    CurrentLanguage := aCode ;
    if InifileLanguage.ReadString ( 'General', 'LanguageOrientation', 'LTR') = 'RTL' then
      FCurrentOrientation:= loRTL
    else
      FCurrentOrientation:= loLTR;
    ReferenceLanguage := aCode ;
  end;
end;

//-----------------------------------------------------------------------------
//  Apply language to translate in a filename
//-----------------------------------------------------------------------------
procedure SetLanguageFile(const aLanguageFile_app, aLanguageFile_util : TFileName; const aLanguageCode : string; const aOrientation : TLanguageOrientation );
begin
  if Assigned(InifileLanguage) then
    InifileLanguage.Free;
  InifileLanguage := TLangInifile.Merge(aLanguageFile_app,aLanguageFile_util);
  TranslatedLanguage := aLanguageCode ;
  CurrentLanguage := aLanguageCode;
  FTranslatedOrientation := aOrientation;
  FCurrentOrientation:= aOrientation;
  LanguageFile := aLanguageFile_app ;
  LanguageFile_util := aLanguageFile_util;
end;

//-----------------------------------------------------------------------------
//  Set language files to empty
//-----------------------------------------------------------------------------
procedure NoLanguageFile ;

begin
  LanguageFile := '';
  LanguageFile_util := '';
end;

procedure InitTranslations ;
const
  WrongUsage=': you are not executing Gestinux the right way, or it is not installed properly.';
var
  CurrentLanguageFile, CurrentLanguageFile_util : TFileName ;
  CurrentOrientation : TLanguageOrientation;
  TranslationMode : Boolean ;

begin
  if not Initialized then
  begin
    if not FileExists (   DIR_LANGUAGES + 'en_US.ini') then
      raise Exception.Create(ExpandFileName(DIR_LANGUAGES + 'en_US.ini')+' doesn''t exist'+WrongUsage);
    LanguageFile := '';
    ReferenceLanguage := '';
    ReferenceOrientation := loLTR;
    TranslatedLanguage := '';
    FTranslatedOrientation:= loLTR;
    LoadLanguageList;
    // read code of active language
    ReadCurrentLanguage( ReferenceLanguage, CurrentLanguage, CurrentLanguageFile, CurrentLanguageFile_util, CurrentOrientation, TranslationMode );
    if Length(ReferenceLanguage) <> 5 then
      raise Exception.Create( 'ReferenceLanguage='+ReferenceLanguage+' has invalid length'+WrongUsage);
    LanguageListIndex := LanguageList.IndexOf (ReferenceLanguage);
    if TranslationMode then
      SetLanguageFile ( CurrentLanguageFile, CurrentLanguageFile_util, CurrentLanguage, CurrentOrientation )
    else
      SetLanguageCode ( CurrentLanguage );
    Initialized := true ;
  end;
end;
{ TLangIniFile }
//------------------------------------------------------------------------------
//  This constructor reads 2 files in one IniFile
//------------------------------------------------------------------------------
constructor TLangIniFile.Merge(const aFileName_app, aFileName_Util: TFileName);

var
  List1,List2 : TStringList;
  TempStream : TStringStream ;

begin
  List1 := TStringList.Create;
  try
    // read both file in a stringlist
    if FileExists(aFileName_util) then
      begin
      // read the util ini file values
      List1.LoadFromFile(aFileName_util);
      List2 := TStringList.Create;
      try
        if FileExists(aFileName_app) then
          List2.LoadFromFile(aFileName_app);
        List1.AddStrings(List2);
      finally
        List2.Free ;
        end;
      end;
    // Save the StringList to a Stream
    TempStream := TStringStream.Create(List1.Text) ;
    try
      // read the Stream into the Inifile
      inherited Create(TempStream);
    finally
      TempStream.Free ;
    end;
  finally
    List1.Free;
  end;
end;


initialization
  Initialized := false ;
end.
