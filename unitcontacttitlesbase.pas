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

unit UnitContactTitlesBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  UnitImportCommon;

procedure ImportDefinition(var aImportData: TImportData);
function GetId(const aValue: string): variant;

implementation

uses
  UnitDatamodule,
  GDbConnectionBase,
  GTranslationsBase;

//------------------------------------------------------------------------
//  Convert ContactTitleName to ContactTitleId (for Import)
//------------------------------------------------------------------------
function GetId(const aValue: string): variant;

begin
  if aValue = '' then
    Result := 0
  else
  begin
    Result := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM ContactTitles WHERE Name = ' + StringSql(aValue));
    if Result = 0 then
      raise Exception.Create(TranslateMessage('TFormContactTitles',
        'ContactTitleNameNotFound', [aValue]));
  end;
end;

procedure ImportDefinition(var aImportData: TImportData);

begin
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'ContactTitles';
  aImportData.HelpPage := 'ImportContactTitles';
  aImportData.AddImportField('Name');
end;

end.

