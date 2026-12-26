//**********************************************************//
//    Copyright (c) 2010-2022 Martin RODOT                  //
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

unit UnitImportCommon;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  GDbConnectionBase ;

const
  ChainedImport = true;
  InteractiveImport = false;

type
  TConversionFunction  = function ( const ImportedString : string ): variant ;

  TFieldInfo = class
    SourceField: TField; // Field to read (in DbGrid)
    DestFieldName: string; // Field to write
    DestFieldType: TFieldType ;
    DestFieldSize: integer;
    ConstantValue: string;  // overrides DefaultExpression
    ConversionFunction : TConversionFunction;
    Value : Variant ; // Value for a record
  end;

type
  TImportData = class ;
  TImportDefinitionProc = procedure(var aImportData: TImportData);
  TImportPostProc = procedure(const aImportdata: Timportdata);

type
  { TImportData }
  TImportData = class
    ItemName : string ;
    HelpPage : string ;
    // specific procs
    ImportPostProc : TImportPostProc;
    ImportEndProc : TImportPostProc;
    ParamFileName : TFileName ;
    // translated values
    ItemNameSingular: string;
    ItemNamePlural:   string;
    // result values
    LinesWritten: integer;
    LastExternalId: string;
    LastNumber: integer;
    LastLineNumber: integer;
    FieldInfos : Array of TFieldInfo ;
    function GetValue( const aFieldName : string): variant;
    function GetAsString( const aFieldName : string): string;
    function GetAsStringSql( const aFieldName : string): string;
    public
      destructor Destroy; override ;
      constructor Init(const aItemName, aHelpPage: string);
      procedure AddImportField(const aFieldName: string; const aFieldType: TFieldType = ftString;
        const aConversionFunction: TConversionFunction = nil);
  end;

procedure ClearImportData(var aImportData: TImportData; const aItemName, aHelpPage: string);

// Conversion function used for several items
function BooleanConversion(const Value: string): variant;
function PercentConversion(const Value: string): variant;
function AmountConversion(const Value: string): variant;
function CoeffConversion(const Value: string): variant;
function DateConversion(const Value: string): variant;

var
  TrueValueForImport: string;
  StopImportProcess: boolean = False;

implementation

uses
  GCommon
  , GTranslationsBase ;

{ TImportData }

function TImportData.GetValue(const aFieldName: string): variant;

var
  i : integer ;

begin
  for i := 0 to Length(FieldInfos)-1 do
    if FieldInfos[I].DestFieldName = aFieldName then
    begin
      result := FieldInfos[I].Value;
      exit ;
    end;
  raise Exception.Create ( TranslateMessage ( 'TFormImport', 'ImportFieldNotFound', [aFieldName]) );
end;

function TImportData.GetAsString( const aFieldName : string): string;

begin
  result := IntToStr(GetValue(aFieldName));
end;

function TImportData.GetAsStringSql( const aFieldName : string): string;

begin
  result := StringSql(GetValue(aFieldName));
end;

//-----------------------------------------------------------------------------
//  Initialize ImportData structure
//-----------------------------------------------------------------------------
procedure ClearImportData(var aImportData: TImportData; const aItemName, aHelpPage: string);

begin
  if aImportData <> nil then
    aImportData.Free;
  aImportData := TImportData.Init ( aItemName, aHelpPage );
end;

destructor TImportData.Destroy;

var
  F: integer;

begin
  for F := 0 to Length(FieldInfos) - 1 do
    if FieldInfos[F] <> nil then
      FieldInfos[F].Free;
  SetLength(FieldInfos, 0);
  inherited Destroy;
end;

constructor TImportData.Init(const aItemName, aHelpPage: string);
begin
  Create ;
  ItemName := aItemName ;
  HelpPage := aHelpPage ;
  LastExternalId := '';
  LinesWritten := 0;
  LastLineNumber := 0;
  LastNumber := 0;
  ImportPostProc:= nil;
  ImportEndProc:= nil;
end;

//-----------------------------------------------------------------------------
//  Add and define a field to import
//-----------------------------------------------------------------------------
procedure TImportData.AddImportField(const aFieldName: string; const aFieldType: TFieldType;
  const aConversionFunction: TConversionFunction);

var
  L: integer;
  FieldInfo: TFieldInfo;

begin
  FieldInfo := TFieldInfo.Create;
  FieldInfo.DestFieldName := aFieldName;
  FieldInfo.DestFieldType := aFieldType;
  FieldInfo.DestFieldSize := 0;
  FieldInfo.ConversionFunction := aConversionFunction;
  L := Length(FieldInfos);
  SetLength(FieldInfos, L + 1);
  FieldInfos[L] := FieldInfo;
end;

//------------------------------------------------------------------------------------
//  Converts a string to a numeric value with boolean value
//------------------------------------------------------------------------------------
function BooleanConversion(const Value: string): variant;
begin
  if (Uppercase(Value) = Uppercase(TrueValueForImport)) then
    Result := True
  else
    Result := False;
end;

//------------------------------------------------------------------------------------
//  Converts a string to a % value
//------------------------------------------------------------------------------------
function PercentConversion(const Value: string): variant;

begin
  Result := DecodePercent(Value);
end;

//------------------------------------------------------------------------------------
//  Converts a string to an amount value. Empty string converted to 0
//------------------------------------------------------------------------------------
function AmountConversion(const Value: string): variant;

begin
  if Value = '' then
    Result := 0
  else
    Result := DecodeAmount(Value);
end;

//------------------------------------------------------------------------------------
//  Converts a string to a coeff value divided by 1000. Empty string converted to 1
//------------------------------------------------------------------------------------
function CoeffConversion(const Value: string): variant;
begin
  if Value = '' then
    Result := 1
  else
    Result := DecodeDecimal(Value,3);
end;

//------------------------------------------------------------------------------------
//  Converts a string to a date. Empty string converted to null date
//------------------------------------------------------------------------------------
function DateConversion(const Value: string): variant;
begin
  if Value = '' then
    Result := 0
  else
    Result := GStrToDate(Value);
end;


end.

