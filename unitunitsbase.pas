//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

// To be used by console or web applications,
// this unit must not contain any references to GUI objects or units

unit UnitUnitsBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  UnitImportCommon;

function GetId(const aValue: string): variant;
procedure ImportDefinition(var aImportData: TImportData);

implementation

uses
  UnitDatamodule,
  GDbConnectionBase,
  GTranslationsBase;

//------------------------------------------------------------------------
//  Convert Unit name to UnitId
//------------------------------------------------------------------------
function GetId(const aValue: string): variant;

begin
  if aValue = '' then
    Result := 0
  else
  begin
    Result := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM Units WHERE UPPER(Code) = UPPER(' + StringSql(aValue) + ')');
    if Result = 0 then
    Result := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM Units WHERE UPPER(Plural) = UPPER(' + StringSql(aValue) + ')');
    if Result = 0 then
      Result := Datamodule1.Db.SelectSqlInteger(
        'SELECT Id FROM Units WHERE UPPER(Singular) = UPPER(' + StringSql(aValue) + ')');
    if Result = 0 then
      raise Exception.Create(TranslateMessage('TFormUnits',
        'UnitNameNotFound', [aValue]));
  end;
end;

//------------------------------------------------------------------------
//  Call to import
//------------------------------------------------------------------------
procedure ImportDefinition(var aImportData: TImportData);

begin
  // Conversion functions
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'Units';
  aImportData.HelpPage := 'Import_Units';
  aImportData.AddImportField('Singular');
  aImportData.AddImportField('Plural');
  aImportData.AddImportField('Code');
end;

end.

