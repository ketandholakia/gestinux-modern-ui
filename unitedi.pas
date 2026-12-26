//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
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
// TODO : remove GForm and GMessage !

unit UnitEdi;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  GCommon,
  GDbConnection;

type

  { EdiException }

  EdiException = class(Exception)
    public
      constructor Create ( const aKey: string; const aFileName:TFileName; const aLineNumber: integer; const aParams : array of const ); overload;
  end;

type
  TEdiItems = array of string;

const
 FakeItmSep = Chr(1);
 FakeCmpSep = Chr(2);

type

  { TEdiSegment }

  TEdiSegment = class
    FLineNumber : integer;
    FFileName : string;
    Components : array of TEdiItems;
  private
    function RemoveFakeSep ( const aLine : string): string;
    public
      constructor Create( const aLine : string; const aFileName:TFileName; const aLineNumber : integer );
      function Value(const aCmpIdx, aItmIdx: integer): string;
      function ValueWord(const aCmpIdx, aItmIdx: integer): Word;
      function ValueInteger(const aCmpIdx, aItmIdx: integer): Integer;
      function ValueAmount(const aCmpIdx, aItmIdx: integer): TAmount;
      function ValueDate(const aCmpIdx:integer): TDateTime;
      procedure CheckValue (const aCmpIdx, aItmIdx: integer; const aValue : string);
    end ;

type
  // ancestor for any data

  { TEDIObject }

  TEDIObject = class
  public
     Id: TId;
     constructor Create; virtual;
  end;

  // ancestor for main data (order, invoice...)

  { TMainEDIObject }

  TMainEDIObject = class(TEDIObject)
  private
    FFileName : string;
    FCurrentLine : integer;
    FCurrentSegment : TEDISegment;
    FMessageChrono:integer;
    FUNHLine : integer;
  protected
    InterchangeChrono: integer;
    LastSegmentRead : string;
    EdiSenderCode : string;
    EdiRecipientCode:string;
    DefaultCurrency: string;
    Test:boolean;
    procedure ReadLine ( const aLine: string; const aLineNumber : integer );
    procedure DecodeSegment; virtual; abstract;
    procedure RaiseError ( aMessageKey :string; aParams : array of const ); overload;
    procedure RaiseError ( aMessageKey :string ); overload;
    property CurrentSegment : TEDISegment read FCurrentSegment;
    procedure DecodeUNA(const aLine: string; const aLineNumber: integer);
    procedure DecodeUNB;
    procedure DecodeUNH;
    procedure DecodeUNT;
    procedure DecodeUNZ;
    procedure Clear; virtual; abstract;
    procedure Save; virtual; abstract;
  public
    constructor Create( const aFileName: TFileName; Const aMessageChrono : integer); reintroduce; virtual;

    function FileNameOnly : TFileName;
  end;

var
  EDICmpSep : char;
  EDIItmSep : char;
  EDIEol : char;
  EDIReleaseCharacter: char;
  EDIDecimalSep : char;

procedure DefaultEDISeparators;
function edi_date( const aDate : TDateTime ): string;
function edi_time( const aDate : TDateTime ): string;
function edi_str ( const aString : string; const aMaxLen : integer = 0 ): string;
function edi_amount ( const aAmount : TAmount ): string;
function edi_int ( const aValue : integer ): string;
function edi_splitted_str ( const aString : string; const aMaxItemLength, aItemNumber : integer ): string;

procedure edi_addline ( const aStringList : TStringList; const aLine : string );
function edifactd96A_nad ( const aQualifier, aCode, aName, aAddress1, aAddress2, aCity, aPostCode, aCountryCode : string ): string;

function UnbEdiCodeValid ( const aCode : string ): boolean;
function AddressEdiCodeValid ( const aCode : string ): boolean;
function Split ( const aString : string; const aDelimiter: char): TStringList;

procedure GetEDIHeaderData
   (   out aExportDirectory : string;
       out aFullCompanyName, aAddress1, aAddress2, aCity, aPostCode, aCountryCode : string;
       out aChrono : integer;
       out aCompanyCode, aSellerCode, aDefaultCurrency: string );

implementation

uses
  GTranslationsBase,
  UnitDataModule,
  LazUtf8,
  LConvEncoding;

{ TMainEDIObject }

//----------------------------------------------------------------------------
//   Read and process one line
//----------------------------------------------------------------------------
procedure TMainEDIObject.ReadLine(const aLine: string; const aLineNumber: integer);
begin
  if aLineNumber=1 then
    DecodeUNA(aLine, aLineNumber )
  else
    begin
    FCurrentLine := aLineNumber;
    FCurrentSegment := TEdiSegment.Create ( aLine, FileNameOnly, aLineNumber );
    try
      DecodeSegment;
    finally
      FCurrentSegment.Free;
    end;
    end;
end;

procedure TMainEDIObject.RaiseError(aMessageKey: string; aParams: array of const);
begin
  raise EdiException.Create ( aMessageKey, ExtractFileName(FFileName), FCurrentLine, aParams );
end;

procedure TMainEDIObject.RaiseError(aMessageKey: string);
begin
  RaiseError ( aMessageKey, [] );
end;

//------------------------------------------------------------------------------
// Decode the first line containing the SERVICE STRING ADVICE (Segment UNA)
// This define separators to use
//------------------------------------------------------------------------------
procedure TMainEDIObject.DecodeUNA ( const aLine : string; const aLineNumber : integer);

begin
  if (Length(aLine) <> 9) or (Copy( aLine, 1, 3) <> 'UNA') then
    RaiseError('InvalidUNA');
  EDIItmSep := aLine[4];
  EDICmpSep := aLine[5];
  EDIDecimalSep :=aLine[6];
  EDIReleaseCharacter :=aLine[7];
  EDIEol := aLine[9];
end;

procedure TMainEDIObject.DecodeUNB;
var
  Query : TGQuery;
begin
  if CurrentSegment.FLineNumber <> 2 then
    RaiseError ( 'UNBInSecondLine', []  );
  CurrentSegment.CheckValue(1,0,'UNOC');
  CurrentSegment.CheckValue(1,1,'3');
  EdiSenderCode := CurrentSegment.Value(2,0)+EDIItmSep+CurrentSegment.Value(2,1);
  EdiRecipientCode := CurrentSegment.Value(3,0)+EDIItmSep+CurrentSegment.Value(3,1);
  // Check recipient
  Query := TGQuery.Create(DataModule1.db, //-
                      'SELECT DefaultCurrency, EdiCompanyCode As EdiRecipientCode ' + //-
                      'FROM Company                                               ' );
  try
    if Query.Eof then
      RaiseError ( 'EdiRecipientCodeUndefined');
    DefaultCurrency := Query.FieldByName('DefaultCurrency').AsString;
    if DefaultCurrency='' then
      RaiseError ( 'DefaultCurrencyUndefined');
    // check recipient code
    if Query.FieldByName('EdiRecipientCode').AsString = '' then
      RaiseError ( 'EdiRecipientCodeUndefined');
    if EdiRecipientCode <> Query.FieldByName('EdiRecipientCode').AsString then
      RaiseError ( 'WrongEdiRecipientCode', [3,EdiRecipientCode,Query.FieldByName('EdiRecipientCode').AsString]);
  finally
    Query.Free;
  end;
  InterchangeChrono := CurrentSegment.ValueInteger(5,0);
  if CurrentSegment.Value(11,0) = '0' then
    Test := false
  else
    CurrentSegment.CheckValue (11,0,'1');
  FMessageChrono := 0;
  LastSegmentRead := 'UNB';
end;

procedure TMainEDIObject.DecodeUNH;
begin
  if LastSegmentRead = 'UNT' then
    begin
    // save last message
    Save;
    Clear;
    end;
  CurrentSegment.CheckValue(1,0, IntToStr(FMessageChrono+1));
  CurrentSegment.CheckValue(2,0,'ORDERS');
  CurrentSegment.CheckValue(2,1,'D');
  CurrentSegment.CheckValue(2,2, '96A');
  CurrentSegment.CheckValue(2,3, 'UN');
  FMessageChrono := FMessageChrono+1;
  FUNHLine := CurrentSegment.FLineNumber;
  LastSegmentRead := 'UNH';
end;

constructor TMainEDIObject.Create(const aFileName: TFileName;
  const aMessageChrono: integer);
begin
  inherited Create;
  Clear;
  FFileName := aFileName;
  FMessageChrono:= aMessageChrono;
end;

procedure TMainEDIObject.DecodeUNT;
begin
  CurrentSegment.CheckValue (1, 0, inttostr(CurrentSegment.FLineNumber-FUNHLine+1) );
  CurrentSegment.CheckValue ( 2, 0, IntToStr(FMessageChrono));
  LastSegmentRead := 'UNT';
end;

procedure TMainEDIObject.DecodeUNZ;
var
  Chrono : integer;
begin
  if LastSegmentRead <> 'UNT' then
    RaiseError ( 'SegmentExpectedAfter', ['UNT','UNZ'] );
  Chrono := CurrentSegment.ValueInteger(2,0);
  if Chrono <> InterchangeChrono then
    RaiseError ( 'InvalidChrono',  [Chrono, InterchangeChrono] );
  LastSegmentRead := 'UNZ';
end;

function TMainEDIObject.FileNameOnly: TFileName;
begin
  Result := ExtractFileName(FFileName);
end;


{ EdiException }
constructor EdiException.Create(const aKey: string; const aFileName:TFileName; const aLineNumber: integer; const aParams : array of const);
begin
  inherited Create ( TranslateMessage('EDI', 'FileAndLineNumber', [aFileName,aLineNumber]) +' '+ TranslateMessage('EDI', aKey, aParams) );
end;

function Split ( const aString : string; const aDelimiter: char): TStringList;

begin
  Result := TStringList.Create;
  Result.Delimiter:= aDelimiter;
  Result.StrictDelimiter := True;
  Result.QuoteChar := Chr(0);
  Result.DelimitedText := aString;
end ;

function edi_date( const aDate : TDateTime ): string;
begin
  Result := FormatDateTime('ddmmyy', aDate );
end;

function edi_time( const aDate : TDateTime ): string;
begin
  Result := FormatDateTime('hhnn', aDate );
end;

function edi_str ( const aString : string; const aMaxLen : integer ): string;
begin
  // currently EDIFAct don't support UTF-8
  Result := Trim(UTF8ToISO_8859_1(aString));
  Result := StringReplace( Result, '''', '?''', [rfReplaceAll] );
  Result := StringReplace( Result, EDICmpSep, '?'+EDICmpSep, [rfReplaceAll] );
  Result := StringReplace( Result, EDIItmSep, '?'+EDIItmSep, [rfReplaceAll] );
  if aMaxLen > 0 then
    Result := UTF8copy(Result,1,aMaxLen);
end;

//-------------------------------------------------------------------------------------------------------------
// Split a text in aItemNumber items
//-------------------------------------------------------------------------------------------------------------
function edi_splitted_str ( const aString : string; const aMaxItemLength, aItemNumber : integer ): string;
var
  Text : string;
  i : integer;
begin
  Text := edi_str(aString);
  Result := '';
  for i := 0 to aItemNumber-1 do
     begin
     Result += Trim(UTF8Copy(Text, 1+(aMaxItemLength*i), aMaxItemLength ));
     if i < aItemNumber-1 then
       Result += EDIItmSep;
     end;
end;

function edi_amount ( const aAmount : TAmount ): string;
begin
  Result := FormatAmount(aAmount);
  Result := StringReplace( Result, DefaultFormatSettings.ThousandSeparator, '', [rfReplaceAll] );
  Result := StringReplace( Result, DefaultFormatSettings.DecimalSeparator, EDIDecimalSep, [rfReplaceAll] );
end;

function edi_int ( const aValue : integer ): string;
begin
  Result := IntToStr(aValue);
end;

function edifactd96A_nad ( const aQualifier, aCode, aName, aAddress1, aAddress2, aCity, aPostCode, aCountryCode : string ): string;

begin
  Result := 'NAD'+EDICmpSep+aQualifier+                                        // 3035
            EDICmpSep+aCode+EDICmpSep+                                       // C082
            ''+EDICmpSep+                                                      // C058
            edi_str(aName,35)+EDICmpSep+                                       // C080
            edi_str(aAddress1,35)+EDIItmSep+edi_str(aAddress2,35)+EDICmpSep+ // C059
            edi_str(aCity,35)+EDICmpSep+                                       // 3164
            ''+EDICmpSep+                                                      // 3229
            edi_str(aPostCode)+EDICmpSep+                                      // 3251
            edi_str(aCountryCode)                                                // 3207
end ;

// -------------------------------------------------------------------------------------------
// Code for UNB segments must contain 1 EDIFact separator and the data qualifier in the 2nd part
// eg : 1234567891237::14  (for a GLN)
// -------------------------------------------------------------------------------------------
function UnbEdiCodeValid(const aCode: string): boolean;
begin
  Result := (aCode = '') or (Pos(EDIItmSep,aCode) > 1);
end;

//------------------------------------------------------------------------------------------------------
// Code for NAD segments, EDI code must be entered with 2 EDIFact separators and the code of identification organism in the 3rd part
// eg : 1234567891237::9 (for a GLN)
//------------------------------------------------------------------------------------------------------
function AddressEdiCodeValid(const aCode: string): boolean;
var
  List : TStringList;
  Qualifier : string;
  N : Integer;
begin
  if aCode = '' then
    Result := true
  else
    begin
    List := split ( aCode,EDIItmSep );
    try
      if (List.Count < 3) then
        exit ;
      Qualifier := List[2];
    finally
      List.Free;
    end;
    if (Qualifier <> 'ZZZ') and not TryStrToInt(Qualifier,N) then
      exit;
    if N <> 9 then
      exit;
    Result := TRUE;
    end;
end;

procedure edi_addline ( const aStringList : TStringList; const aLine : string );
begin
  aStringList.Add ( aLine + EDIEol );
end ;

//------------------------------------------------------------------------------------------
//  Get data for EDI export
//------------------------------------------------------------------------------------------
procedure GetEDIHeaderData
   (  out aExportDirectory : string;
      out aFullCompanyName, aAddress1, aAddress2, aCity, aPostCode, aCountryCode : string;
      out aChrono : integer;
      out aCompanyCode, aSellerCode, aDefaultCurrency: string );
var
  Query : TGQuery;
begin
  aExportDirectory := IniFileParam.ReadString ( CurrentConfiguration, 'EDIExportFolder', '' );
  if aExportDirectory = '' then
    Raise Exception.Create (  TranslateMessage( 'EDI', 'EDIExportFolderNotDefined', [] ));
  Query := TGQuery.Create ( Datamodule1.Db,
                           'SELECT FullCompanyName,Address1,Address2,City,' + //-
                           '  PostCode, cc.code AS CountryCode,           ' + //-
                           '  EdiChrono, EdiCompanyCode, EdiSellerCode,   ' + //-
                           '  DefaultCurrency                             ' + //-
                           'FROM Company cy                               ' + //-
                           'JOIN CountryCodes cc ON cc.Id = cy.CountryId  ');
  try
    aFullCompanyName := Query.Fields[0].AsString;
    aAddress1 := Query.Fields[1].AsString;
    aAddress2 := Query.Fields[2].AsString;
    aCity := Query.Fields[3].AsString;
    aPostCode := Query.Fields[4].AsString;
    aCountryCode := Query.Fields[5].AsString;
    aChrono := Query.Fields[6].AsInteger;
    aCompanyCode := Query.Fields[7].AsString;
    aSellerCode := Query.Fields[8].AsString;
    if aCompanyCode = '' then
      Raise Exception.Create (  TranslateMessage( 'EDI', 'EDICompanyCodeNotProvided', []));
    aSellerCode := Query.Fields[8].AsString;
    if aSellerCode = '' then
      Raise Exception.Create (  TranslateMessage( 'EDI', 'EDISellerCodeNotProvided', []));
    aDefaultCurrency:= Query.Fields[9].AsString;
    if aDefaultCurrency = '' then
      Raise Exception.Create (  TranslateMessage( 'EDI',  'DefaultCurrencyNotProvided', []));
  finally
    Query.free;
  end;
end;


{ TEdiSegment }

function TEdiSegment.RemoveFakeSep ( const aLine : string): string;
var
  I : integer;
begin
  Result := aLine;
  // remove release chars
  I := 1;
  while I <= Length(Result) do
    if (Result[I] = EDIReleaseCharacter) and not ((I < 2) or (Result[I-1]= EDIReleaseCharacter)) then
      Delete ( Result, I, 1)
    else
      Inc(I);
  // restore original separators
  Result := StringReplace( Result, FakeItmSep, EDIItmSep, [rfReplaceAll] );
  Result := StringReplace( Result, FakeCmpSep, EDICmpSep, [rfReplaceAll] );
end;

constructor TEdiSegment.Create(const aLine : string; const aFileName:TFileName; const aLineNumber : integer );
var
  Line : string;
  I, J : integer;
  TempList,TempList2 : TStringList;
begin
  inherited Create;
  FLineNumber := aLineNumber;
  FFileName := aFileName;
  if Length(aLine) > 0 then
    begin
    if EDIEol = Chr(0) then
      // pas de délimiteur de fin
      Line := aLine
    else
      begin
      if aLine[Length(aLine)] <> EDIEol then
        raise Exception.Create ( TranslateMessage('UnitEdi', 'InvalidEDISegmentEol', [aLineNumber]) );
      Line := Copy( aLine, 1, Length(aLine)-1 );
      end;
    end;
  // when a separator is following a release character, it must not be temporarily replaced
  Line := StringReplace ( Line, EDIReleaseCharacter+EDIItmSep, FakeItmSep, [rfReplaceAll] );
  Line := StringReplace ( Line, EDIReleaseCharacter+EDICmpSep, FakeCmpSep, [rfReplaceAll] );

  // Split components in 2 dimensional array
  TempList := split( Line, EDICmpSep );
  try
    SetLength( Components, TempList.Count);
    for I := 0 to TempList.Count-1 do
      begin
      TempList2 := Split( TempList[I], EDIItmSep );
      try
        SetLength( Components[I], TempList2.Count );
        for J := 0 to TempList2.Count-1 do
           Components[I,J] := RemoveFakeSep(TempList2[J]);
      finally
        TempList2.Free;
        end;
      end;
  finally
    TempList.Free;
    end;
  end;

function TEdiSegment.Value(const aCmpIdx, aItmIdx : integer): string;
begin
  if (aCmpIdx >= Length(Components)) or (aItmIdx >= Length(Components[aCmpIdx])) then
    Result := ''
  else
    Result := Components[aCmpIdx,aItmIdx];
end;

function TEdiSegment.ValueWord(const aCmpIdx,aItmIdx:integer): Word;
var
  StrValue:string;
  NumValue:integer;
begin
  StrValue := Value(aCmpIdx,aItmIdx);
  if not TryStrToInt(StrValue,NumValue) then
    raise EdiException.Create ( 'ValueExpected', FFileName, FLineNumber, [aCmpIdx,aItmIdx,'Numeric']);
  if NumValue > 32767 then
    raise EdiException.Create ( 'ValueExpected', FFileName, FLineNumber, [aCmpIdx,aItmIdx,'Number < 32768']);
  Result := NumValue;
end;

function TEdiSegment.ValueInteger(const aCmpIdx, aItmIdx: integer): Integer;
var
  StrValue:string;
  NumValue:integer;
begin
  StrValue := Value(aCmpIdx,aItmIdx);
  if not TryStrToInt(StrValue,NumValue) then
    raise EdiException.Create ( 'ValueExpected', FFileName, FLineNumber, [aCmpIdx,aItmIdx,'Numeric']);
  Result := NumValue;
end;

function TEdiSegment.ValueDate(const aCmpIdx:integer): TDateTime;
var
  StrValue:string;
  Format:word;
  y,m,d:integer;
begin
  StrValue := Value(aCmpIdx,1);
  Format := ValueWord(aCmpIdx,2);
  Case Format of
    102 : begin
          if not tryStrToInt( copy(StrValue,1,4), y) then
            raise EdiException.Create ( 'InvalidDate', FFileName, FLineNumber, [aCmpIdx,1,' Format='+IntToStr(Format) ]);
          if not tryStrToInt( copy(StrValue,5,2), m) then
            raise EdiException.Create ( 'InvalidDate', FFileName, FLineNumber, [aCmpIdx,1,' Format='+IntToStr(Format) ]);
          if not tryStrToInt( copy(StrValue,7,2), d) then
            raise EdiException.Create ( 'InvalidDate', FFileName, FLineNumber, [aCmpIdx,1,' Format='+IntToStr(Format) ]);
          try
            Result := EncodeDate ( y, m, d);
          except
            raise EdiException.Create ( 'InvalidDate', FFileName, FLineNumber, [aCmpIdx,1,' Format='+IntToStr(Format) ]);
            end;
         end
    else raise EdiException.Create ( 'ValueExpected', FFileName, FLineNumber, [aCmpIdx,2,'102']);
  end;
end;

function TEdiSegment.ValueAmount(const aCmpIdx, aItmIdx: integer): TAmount;
var
  StrValue:string;
  Curr: currency;
  OldDecimalSep:char;
  i : integer;
begin
  //xxx:0.00'
  StrValue := Value(aCmpIdx,aItmIdx);
  OldDecimalSep := DefaultFormatSettings.DecimalSeparator;
  try
    DefaultFormatSettings.DecimalSeparator:= EDIDecimalSep;
    // See GCommon.DecodeDecimal
    if not TryStrToCurr(StrValue, Curr) then
      raise EdiException.Create ( 'InvalidAmount', FFileName, FLineNumber, [aItmIdx, aCmpIdx,StrValue]);
    for i := 1 to DefaultFormatSettings.CurrencyDecimals do
      Curr := Curr * 10;
    Result := Round(Curr);
  finally
    DefaultFormatSettings.DecimalSeparator:= OldDecimalSep;
  end;
end;

procedure TEdiSegment.CheckValue(const aCmpIdx, aItmIdx: integer; const aValue: string);
begin
  if Value(aCmpIdx,aItmIdx) <> aValue then
    raise EdiException.Create ( 'ValueExpected', FFileName, FLineNumber, [aCmpIdx,aItmIdx,aValue]);
end;

procedure DefaultEDISeparators;
begin
  EDIItmSep := ':';
  EDICmpSep := '+';
  EDIEol :='''';
  EDIReleaseCharacter:='?';
  EDIDecimalSep := '.';
end;

constructor TEDIObject.Create;
begin
  inherited Create;
  Id := 0;
end;
end.

