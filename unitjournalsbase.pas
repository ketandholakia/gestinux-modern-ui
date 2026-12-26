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

unit UnitJournalsBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  UnitImportCommon;

procedure ImportDefinition(var aImportData: TImportData);
function GetId(const Value: string): variant;

implementation

uses
  Db,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDatamodule,
  UnitAccountsBase;

//------------------------------------------------------------------------
//  Import
//------------------------------------------------------------------------
procedure ImportDefinition(var aImportData: TImportData);

begin
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'Journals';
  aImportData.HelpPage := 'Import_Journals';
  aImportData.AddImportField('Code');
  aImportData.AddImportField('LinkedAccountId', ftInteger, @UnitAccountsBase.GetId);
  aImportData.AddImportField('CloseDate', ftDateTime, @DateConversion);
  aImportData.AddImportField('JournalClass', ftInteger);
  aImportData.AddImportField('ManualEntry', ftBoolean, @BooleanConversion );
  aImportData.AddImportField('Name');
end;

//------------------------------------------------------------------------
//  Convert Journal to JournalId
//------------------------------------------------------------------------
function GetId(const Value: string): variant;

begin
  Result := Datamodule1.Db.SelectSqlInteger(
    'SELECT Id FROM Journals WHERE Code = ' + StringSql(Value));
  if Result = 0 then
    raise Exception.Create(TranslateMessage('TFormJournals',
      'JournalCodeNotFound', [Value]));
end;

end.

