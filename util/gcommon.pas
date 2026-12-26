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

// As part of Gestinux_base package, this unit must not
// contain any references to GUI objects or units

unit GCommon;

{$mode objfpc}{$H+}

interface

uses
  Classes
  , SysUtils
  , IniFiles
  , DB
  , Graphics
  {$IFDEF Darwin}
  , MacOSAll
  {$ENDIF}
  ;

const
{$ifdef Windows}
  NewLine = #13#10;
{$else}
  NewLine = #13;
{$endif}
  CRLF = CHR(13) + CHR(10);  // for portable scripts

const
  HELP_MAIN_PAGE = 'Main_Page';
  Quote = '''';
  EmptyString = '';
  DoubleQuote = '"';

const
  ConnectPrefix = 'Connect ';

// To store some database values
// TODO : put type with size independant of processor
type
  TPercent = integer;
  TAmount = integer;
  TId = integer;
  TArgs = array of string;

// To define special directories depending on system or platform policy
var
  DIR_REPORTS: string;
  DIR_IMPORTS: string;
  Initialized: boolean = False;

function Encrypt(const aPassword: string; const Salt: integer): string;
function Decrypt(const aCryptedPassword: string; const Salt: integer): string;
function DecodeDecimal(const aString: string; aNbDecimals : Integer ): integer;
function FormatDecimal(const aAmount: integer; aNbDecimals : Integer): string;
function DecodePercent(const aString: string): TPercent;
function FormatAmount(const aAmount: TAmount): string;
function DecodeAmount(const aString: string): TAmount;
function FormatPercent(const aPercent: integer): string;
function AmountByRate(const aBase: TAmount; const aRate: TPercent): TAmount;
function PercentOf(const aBase: TAmount; const aAmount: TAmount): TPercent;
procedure FieldToStrings(const aField: TField; const aStrings: TStrings);
procedure PictureToParam(const aPicture: TPicture; const aParam: TParam);
procedure FieldToPicture(const aField: TField; const aPicture: TPicture);
function GStrToDate(const Text: string; const Default: TDateTime): TDateTime;
function GStrToDate(const Text: string): TDateTime; overload;
function DateSeparatorFromFormat: char;
function CalcDecimalMultiplicator: integer;
function GFormat(const aFmt: string; const aArgs: TArgs): string;
// get and set configuration local to user and computer
procedure InitConfiguration(const aConfigFile : TFileName );
procedure SetCurrentConfiguration(const aName: string);
function CurrentConfiguration: string;
function ConfigurationSection(const ConfigName: string): string;

var
  DateSeparators: set of char;
  DecimalMultiplicator: integer;
  IniFileParam: TIniFile;
  BrowserDefault: string = '';

type
  TObjId = class
    Id: integer;
    constructor Create(const aId: integer);
  end;

  { TObjCode }

  TObjCode = class
    Code: string;
    constructor Create(const aCode: string);
  end;

implementation

uses
{$ifdef Windows}
    Windows,
{$endif}
    Process
  , FileUtil
  , LCLType
  , lclintf
  , LazUtf8
  , GTranslationsBase
  ;

var
  FCurrentConfiguration: string;

// -------------------------------------------------------
// to store as integer monetary amounts
// -------------------------------------------------------
function CalcDecimalMultiplicator: integer;

var
  i: byte;

begin
  {$ifdef DARWIN}
  Result := 100;
  // does nothing and not used on MAC
  DefaultFormatSettings.CurrencyDecimals := 2;
  {$else}
  // On MAC this prevents gestinux_util to be installed ???
  Result := 1;
  for i := 1 to DefaultFormatSettings.CurrencyDecimals do
    Result := Result * 10;
  {$endif}
end;

//---------------------------------------------------------------------------------------------
//  code a password string
//---------------------------------------------------------------------------------------------
function Encrypt(const aPassword: string; const Salt: integer): string;

var
  I: integer;

begin
  Result := '';
  for I := 1 to Length(aPassword) do
    Result := Result + Chr(((Ord(aPassword[I]) - 32 + Salt) mod 223) + 32);
end;

//---------------------------------------------------------------------------------------------
//  decode a crypted string (for passwords)
//---------------------------------------------------------------------------------------------
function Decrypt(const aCryptedPassword: string; const Salt: integer): string;

var
  I: integer;

begin
  Result := '';
  for I := 1 to Length(aCryptedPassword) do
    Result := Result + Chr(((Ord(aCryptedPassword[I]) - 32 + 222 * Salt) mod
      223) + 32);
end;

//--------------------------------------------------------------------------------------------
//  Finds the separator in a date format
//--------------------------------------------------------------------------------------------
function DateSeparatorFromFormat: char;

var
  i: integer;

begin
  Result := '?';
  for i := 1 to length(DefaultFormatSettings.ShortDateFormat) do
  begin
    if not (DefaultFormatSettings.ShortDateFormat[i] in
      ['D', 'd', 'M', 'm', 'Y', 'y']) then
    begin
      Result := DefaultFormatSettings.ShortDateFormat[i];
      exit;
    end;
  end;
end;

//------------------------------------------------------------------------------------------------
//   Converts a date without separators in ShortDateFormat     (e.g YYMMDDD)
//------------------------------------------------------------------------------------------------
function GetDateItemFixed(const Text, DateFormat: string; const ItemSymbol: char): word;

var
  I, ItemStart, ItemLength: word;
  SubText: string;

begin
  Result := 0;
  ItemLength := 0;
  ItemStart := Pos(ItemSymbol, DateFormat);
  if ItemStart = 0 then
    exit;
  I := ItemStart;
  while (I <= length(DateFormat)) and (DateFormat[I] = ItemSymbol) do
    I += 1;
  ItemLength := I - ItemStart;
  SubText := Copy(Text, ItemStart, ItemLength);
  if SubText = EmptyString then
    exit;
  try
    Result := StrToInt(SubText);
    // Add 2000 to year < 100
    if (ItemSymbol = 'Y') and (Result < 100) and (ItemLength < 3) then
      Result += 2000;
  except
    raise EConvertError.Create('Invalid ' + ItemSymbol + ' numeric value in a date');
  end;
end;

function StrRight(const Text: string; const Start: integer): string;

begin
  Result := copy(Text, Start, Length(Text) - Start + 1);
end;

//------------------------------------------------------------------------------------------------
//   Converts a date with separators in ShortDateFormat     (e.g Y/M/D or YY/MM/DD)
//------------------------------------------------------------------------------------------------
function GetDateItemDelimited(const Text, DateFormat: string;
  const ItemSymbol: char): word;

var
  I, P, ItemStart, NbDelimitersBefore: word;
  SubText: string;

begin
  Result := 0;
  // symbol start position
  ItemStart := Pos(ItemSymbol, DateFormat);
  if ItemStart = 0 then
    exit;
  // how many delimiters in date format before ?
  NbDelimitersBefore := 0;
  for I := ItemStart - 1 downto 1 do
    if DateFormat[I] = DefaultFormatSettings.DateSeparator then
      Inc(NbDelimitersBefore);
  if NbDelimitersBefore > 2 then
    raise EConvertError.Create('Invalid date format : 2 delimiters required ' +
      DateFormat);

  // item start in text after NbDelimiters
  SubText := Text;
  for I := 1 to NbDelimitersBefore do
  begin
    P := Pos(DefaultFormatSettings.DateSeparator, SubText);
    if P > 0 then
      SubText := StrRight(SubText, P + 1)
    else
      SubText := EmptyString;
  end;

  if SubText = EmptyString then
    exit;

  // extract value up to separator or end of string
  I := 0;
  while (I < Length(SubText)) and (SubText[I + 1] <>
      DefaultFormatSettings.DateSeparator) do
    I += 1;
  SubText := Copy(SubText, 1, I);
  if SubText = EmptyString then
    exit;
  try
    Result := StrToInt(SubText);
    // Add 2000 to year < 100
    if (ItemSymbol = 'Y') and (Result < 100) and (I < 3) then
      Result += 2000;
  except
    raise EConvertError.Create('Invalid ' + ItemSymbol + ' numeric value in a date');
  end;
end;

function GStrToDate(const Text: string; const Default: TDateTime): TDateTime;

var
  Df: string;
  D, M, Y, F: word;

begin
  // Determine position of D,M,Y in the format
  Df := UpperCase(DefaultFormatSettings.ShortDateFormat);

  if pos(DefaultFormatSettings.DateSeparator, Text) = 0 then
  begin
    // fixed format without separators
    Y := GetDateItemFixed(Text, df, 'Y');
    M := GetDateItemFixed(Text, df, 'M');
    D := GetDateItemFixed(Text, df, 'D');
  end
  else
    // format delimited with separators
  begin
    Y := GetDateItemDelimited(Text, df, 'Y');
    M := GetDateItemDelimited(Text, df, 'M');
    D := GetDateItemDelimited(Text, df, 'D');
  end;

  if Y + M + D = 0 then
    // at least one item is required
    raise EConvertError.Create(TranslateMessage('General', 'InvalidDate', [Text, DefaultFormatSettings.ShortDateFormat]));

  // Fill in default values.
  if M = 0 then
    DecodeDate(Default, Y, M, F)
  else if Y = 0 then
    DecodeDate(Default, Y, F, F);

  Result := EncodeDate(Y, M, D);
end;

//------------------------------------------------------------------------------------------------
//   Same, defaulting today
//------------------------------------------------------------------------------------------------
function GStrToDate(const Text: string): TDateTime; overload;

begin
  Result := GStrToDate(Text, Now);
end;

//-------------------------------------------------------------------
// TObjCode
//-------------------------------------------------------------------
constructor TObjCode.Create(const aCode: string);

begin
  inherited Create;
  Code := aCode;
end;

//-------------------------------------------------------------------
//  TObjId
//-------------------------------------------------------------------
constructor TObjId.Create(const Aid: integer);

begin
  inherited Create;
  Id := aId;
end;


function DatabaseSection: string;

begin
  Result := FCurrentConfiguration;
end;


procedure SetCurrentConfiguration(const aName: string);

begin
  FCurrentConfiguration := aName;
  InifileParam.WriteString('LastConfiguration', 'Name', aName);
  InifileParam.UpdateFile;
end;

//------------------------------------------------------------------------------
//  Returns section where parameters are stored, depending on configuration
//------------------------------------------------------------------------------
function ConfigurationSection(const ConfigName: string): string;

begin
  Result := ConnectPrefix + ConfigName;
end;

//------------------------------------------------------------------------------
//  Returns section where parameters are stored, depending on configuration
//------------------------------------------------------------------------------
function CurrentConfiguration: string;

begin
  Result := ConfigurationSection(FCurrentConfiguration);
end;

const
  DefaultDirectory = '/usr/share/myapp/';

//------------------------------------------------------------------------------
//  GetAppConfigDir with Specific code for Mac OSX
//  See : http://forum.lazarus.freepascal.org/index.php/topic,32599.0.html
//------------------------------------------------------------------------------
function GetAppConfigDirMac(Global:boolean): String;
  { platform-independend method to search for the location of preferences folder}
const
  kMaxPath = 1024;
var
  {$IFDEF DARWIN}
  theError: OSErr;
  theRef: FSRef;
  {$ENDIF}
  pathBuffer: PChar;
begin
  {$IFDEF DARWIN}
    {
    User preferences live in the location returned by FSFindFolder(kUserDomain,kPreferencesFolderType).
    User application support items live in the location returned by FSFindFolder(kUserDomain, kApplicationSupportFolderType).
    Global preferences live in the location returned by FSFindFolder(kLocalDomain,kPreferencesFolderType).
    Global application support items live in the location returned by FSFindFolder(kLocalDomain, kApplicationSupportFolderType).
    }
    try
      pathBuffer := Allocmem(kMaxPath);
    except on exception do exit;
    end;
    try
      Fillchar(pathBuffer^, kMaxPath, #0);
      Fillchar(theRef, Sizeof(theRef), #0);
      if Global then   // kLocalDomain
        theError := FSFindFolder(kLocalDomain, kApplicationSupportFolderType, kDontCreateFolder, theRef)
      else
        theError := FSFindFolder(kUserDomain , kApplicationSupportFolderType, kDontCreateFolder, theRef);
      if (pathBuffer <> nil) and (theError = noErr) then
      begin
        theError := FSRefMakePath(theRef, pathBuffer, kMaxPath);
        if theError = noErr then
          Result := StrPas(pathBuffer) + DirectorySeparator;
      end;
    finally
      Freemem(pathBuffer);
    end
  {$ELSE}
    Result := GetAppConfigDir(false);
  {$ENDIF}
end;



function DecodeDecimal(const aString: string; aNbDecimals: Integer): integer;
// Interprets a decimal string and gives an integer result
var
  Curr: currency;
  Value: string;
  i:integer;

begin
  Result := 0;
  Value := Trim(aString);
  if Value <> EmptyString then
  begin
    // can't be done in one instruction
    // SIGSEGV in case aString is not valid
    Curr := StrToCurr(Value);
    for i := 1 to aNbDecimals do
      Curr := Curr * 10;
    Result := Round(Curr);
  end;
end;

function FormatDecimal(const aAmount: integer; aNbDecimals: Integer): string;
// Formats an integer to decimal string with number of decimals
var
  Curr: currency;
  i : integer;
begin
  Curr := aAmount;
  for i := 1 to aNbDecimals do
    Curr := Curr / 10;
  Result := CurrToStrF(Curr, ffFixed, aNbDecimals );
end;

//---------------------------------------------------------------------------
//  Convert a % string to an integer. % sign is not required.
//---------------------------------------------------------------------------
function DecodePercent(const aString: string): TPercent;

var
  NString: string;

begin
  NString := TrimRight(stringReplace(aString, '%', '', [rfReplaceAll]));
  try
    Result := DecodeDecimal(NString,2);
  except
    raise Exception.Create ( TranslateMessage('General', 'InvalidDuePercent', [aString]));
  end;
  if Result > 10000 then
    raise Exception.Create ( TranslateMessage('General', 'InvalidDuePercent', [aString]));
end;

function DecodeAmount(const aString: string): TAmount;

begin
  Result := DecodeDecimal( aString, DefaultFormatSettings.CurrencyDecimals );
end;

function FormatAmount(const aAmount: integer): string;

begin
  Result := FormatDecimal( aAmount, DefaultFormatSettings.CurrencyDecimals );
end;

//---------------------------------------------------------------------------
//  Format a percent with trailing %
//---------------------------------------------------------------------------
function FormatPercent(const aPercent: integer): string;

begin
  if aPercent = 0 then
    Result := EmptyString
  else
    Result := FormatDecimal(aPercent,2) + '%';
end;

//---------------------------------------------------------------------------
//  To avoid overflow with large integers
//---------------------------------------------------------------------------
function AmountByRate(const aBase: TAmount; const aRate: TPercent): TAmount;

var
  DoubleAmount, DoubleRate: double;

begin
  DoubleRate := aRate / 100;
  DoubleAmount := aBase * DoubleRate;
  Result := Round(DoubleAmount / 100);
end;

//---------------------------------------------------------------------------
//  Compute percent of aAmount over aBase
//---------------------------------------------------------------------------
function PercentOf(const aBase: TAmount; const aAmount: TAmount): TPercent;

var
  DoubleAmount, DoubleBase: double;

begin
  DoubleBase := aBase;
  DoubleAmount := aAmount;
  Result := Round((100 * DoubleAmount / DoubleBase) * 100);
end;

//---------------------------------------------------------------------------
//  Copy TMemoField To lines of a TMemo
//---------------------------------------------------------------------------
procedure FieldToStrings(const aField: TField; const aStrings: TStrings);

var
  Stream: TStream;

begin
  assert(assigned(aStrings));
  assert(aField is TMemoField);
  Stream := TMemoryStream.Create;
  try
    TMemoField(aField).SaveToStream(Stream);
    Stream.Position := 0;
    aStrings.LoadFromStream(Stream);
  finally
    Stream.Free;
  end;
end;

//---------------------------------------------------------------------------
//  Copy Memo Lines To a TParam
//---------------------------------------------------------------------------
procedure StringsToParam(const aStrings: TStrings; const aParam: TParam);

var
  Stream: TStream;

begin
  Stream := TMemoryStream.Create;
  try
    aStrings.SaveToStream(Stream);
    Stream.Position := 0;
    aParam.LoadFromStream(Stream, ftMemo);
  finally
    Stream.Free;
  end;
end;

//---------------------------------------------------------------------------
//  Copy Image to a TParam
//---------------------------------------------------------------------------
procedure PictureToParam(const aPicture: TPicture; const aParam: TParam);

var
  Stream: TStream;

begin
  Stream := TMemoryStream.Create;
  try
    aPicture.PixMap.SaveToStream(Stream);
    Stream.Position := 0;
    aParam.LoadFromStream(Stream, ftBlob);
  finally
    Stream.Free;
  end;
end;

procedure FieldToPicture(const aField: TField; const aPicture: TPicture);

var
  Stream: TStream;

begin
  assert(aField is TBlobField);
  Stream := TMemoryStream.Create;
  try
    TBlobField(aField).SaveToStream(Stream);
    if Stream.Size = 0 then
      aPicture.Clear
    else
    begin
      Stream.Position := 0;
      aPicture.LoadFromStream(Stream);
    end;
  finally
    Stream.Free;
  end;
end;

//------------------------------------------------------------------------------
//  Same as Format, but with an open array of strings as 2nd parameter
//  instead of an open array of const which can't be stored conveniently
//  This allow calls for dynamic translation with the same parameters
//------------------------------------------------------------------------------
function GFormat(const aFmt: string; const aArgs: TArgs): string;

var
  i, p: integer;
  sub: string;

begin
  Result := aFmt;
  for i := 0 to Length(aArgs) - 1 do
  begin
    sub := '%' + IntToStr(i) + ':';
    p := pos(sub, Result);
    if (p > 0) and (p + 3 <= length(Result)) and (Result[p + 3] in ['d', 's']) then
    begin
      Delete(Result, p + 3, 1);
      Result := StringReplace(Result, Sub, aArgs[i], []);
    end;
  end;
end;

procedure InitConfiguration(const aConfigFile : TFileName );

begin
  // the file is not created here
  IniFileParam := TIniFile.Create(aConfigFile);
  // this is in case the containing folder doesn't exist when the file will be created
  // better located just before the write...
  ForceDirectories(ExtractFileDir(ExpandFileName(IniFileParam.FileName)));
  FCurrentConfiguration := InifileParam.ReadString('LastConfiguration', 'Name', '');
  Initialized := True;
end;

initialization
  DecimalMultiplicator := CalcDecimalMultiplicator;
end.
