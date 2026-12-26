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

unit UnitWarehousesBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  UnitImportCommon;

procedure ImportDefinition(var aImportData: TImportData);
function GetWarehouseId(const aValue: string): variant;

implementation

uses
  UnitDatamodule,
  GDbConnection,
  GDbConnectionBase,
  GTranslationsBase;

  //------------------------------------------------------------------------
//  Import
//------------------------------------------------------------------------
procedure ImportDefinition(var aImportData: TImportData);

begin
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'Warehouses';
  aImportData.HelpPage := 'ImportWarehouses';
  aImportData.AddImportField('Name');
end;

//------------------------------------------------------------------------
//  Convert WarehouseName to WarehouseId (for Import)
//------------------------------------------------------------------------
function GetWarehouseId(const aValue: string): variant;

begin
  if aValue = '' then
    Result := 0
  else
  begin
    Result := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM Warehouses WHERE Name = ' + StringSql(aValue));
    if Result = 0 then
      raise Exception.Create(TranslateMessage('TFormWarehouses',
        'WarehouseNameNotFound', [aValue]));
  end;
end;

end.

