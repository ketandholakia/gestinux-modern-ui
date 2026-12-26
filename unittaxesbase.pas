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

unit UnitTaxesBase;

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
  DB,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDatamodule,
  UnitAccountsBase;

function GetId(const aValue: string): variant;

begin
  if aValue = '' then
    Result := 0
  else
  begin
    Result := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM Taxes WHERE Code = ' + StringSql(aValue));
    if Result = 0 then
      raise Exception.Create(TranslateMessage('TFormTaxes',
        'TaxCodeNotFound', [aValue]));
  end;
end;

//------------------------------------------------------------------------
procedure ImportDefinition(var aImportData: TImportData);

begin
  // Conversion functions
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'Taxes';
  aImportData.HelpPage := 'Import_Taxes';

  aImportData.AddImportField('Name');
  aImportData.AddImportField('Code');
  aImportData.AddImportField('GroupId', ftInteger);
  aImportData.AddImportField('Rate', ftInteger, @PercentConversion);
  aImportData.AddImportField('SalesAccountId', ftInteger, @UnitAccountsBase.GetId);
  aImportData.AddImportField('SalesPaidAccountId',
    ftInteger, @UnitAccountsBase.GetId);
  aImportData.AddImportField('SalesDefault', ftInteger, @BooleanConversion);
end;

end.

