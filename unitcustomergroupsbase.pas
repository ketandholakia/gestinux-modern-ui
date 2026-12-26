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


unit UnitCustomerGroupsBase;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, UnitImportCommon;

function GetId(const aValue: string): variant;
procedure ImportDefinition(var aImportData: TImportData);

implementation

uses
  Db,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDatamodule;

//------------------------------------------------------------------------
//  Convert CustomerGroup Name to Id
//------------------------------------------------------------------------
function GetId(const aValue: string): variant;

begin
  if aValue = '' then
    Result := 0
  else
  begin
    Result := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM CustomerGroups WHERE Name = ' + StringSql(aValue));
    if Result = 0 then
      raise Exception.Create(TranslateMessage('TFormCustomerGroups',
        'CustomerGroupNameNotFound', [aValue]));
  end;
end;

  //------------------------------------------------------------------------
//  Import
//------------------------------------------------------------------------
procedure ImportDefinition(var aImportData: TImportData);

begin
  // Conversion functions
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'CustomerGroups';
  aImportData.HelpPage := 'Import_CustomerGroups';
  aImportData.AddImportField('Name');
  aImportData.AddImportField('Color');
  aImportData.AddImportField('ParentId', ftInteger, @GetId);
end;

end.

