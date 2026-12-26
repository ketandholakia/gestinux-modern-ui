//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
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

unit UnitProductGroupsBase;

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
  DB,
  UnitDatamodule,
  GDbConnectionBase,
  GTranslationsBase,
  UnitUnitsBase;

//------------------------------------------------------------------------
//  Convert ProductGroup Name to Id
//------------------------------------------------------------------------
function GetId(const Value: string): variant;

begin
  if Value = '' then
    Result := 0
  else
  begin
    Result := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM ProductGroups WHERE Name = ' + StringSql(Value));
    if Result = 0 then
      raise Exception.Create(TranslateMessage('TFormProductGroups',
        'ProductGroupNameNotFound', [Value]));
  end;
end;

procedure ImportDefinition(var aImportData: TImportData);

begin
  // Conversion functions
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'ProductGroups';
  aImportData.HelpPage := 'Import_ProductGroups';
  aImportData.AddImportField('Name');
  aImportData.AddImportField('ParentId', ftInteger, @GetId);
  aImportData.AddImportField('PublicDescription');
  aImportData.AddImportField('InternalNotes');
  aImportData.AddImportField('StockManaged', ftBoolean, @BooleanConversion);
  aImportData.AddImportField('SalesUnitId', ftInteger, @UnitUnitsBase.GetId);
  aImportData.AddImportField('StockUnitId', ftInteger, @UnitUnitsBase.GetId);
  aImportData.AddImportField('CoeffStockSales', ftInteger, @CoeffConversion );
end;

end.

