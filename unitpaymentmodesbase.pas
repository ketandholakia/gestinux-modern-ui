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

unit UnitPaymentModesBase;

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
//  Convert PaymentModeName to PaymentModeId
//------------------------------------------------------------------------
function GetId(const aValue: string): variant;

begin
  Result := Datamodule1.Db.SelectSqlInteger(
    'SELECT Id FROM PaymentModes WHERE Name = ' + StringSql(aValue));
  if Result = 0 then
    raise Exception.Create(TranslateMessage('TFormPaymentModes',
      'PaymentModeNameNotFound', [aValue]));
end;

//------------------------------------------------------------------------
//  Import
//------------------------------------------------------------------------
procedure ImportDefinition(var aImportData: TImportData);

begin
  // Conversion functions
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'PaymentModes';
  aImportData.HelpPage := 'Import_PaymentModes';
  aImportData.AddImportField('Name');
  aImportData.AddImportField('InvoiceText');
end;

end.

