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

unit UnitSalesCategoriesBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  UnitImportCommon;

function GetId(const Value: string): variant;
procedure ImportDefinition(var aImportData: TImportData);

implementation

uses
  Db,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDatamodule,
  UnitAccountsBase,
  UnitReportLayoutsBase;

function GetId(const Value: string): variant;

begin
  if Value = '' then
    Result := 0
  else
  begin
    Result := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM SalesCategories WHERE Name = ' + StringSql(Value));
    if Result = 0 then
      raise Exception.Create(TranslateMessage('TFormSalesCategories',
        'SalesCategoryNameNotFound', [Value]));
  end;
end;

//------------------------------------------------------------------------
//  Import
//------------------------------------------------------------------------
procedure ImportDefinition(var aImportData: TImportData);

begin
  // Conversion functions
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'SalesCategories';
  aImportData.HelpPage := 'Import_SalesCategories';
  aImportData.AddImportField('Name');
  aImportData.AddImportField('DefaultPurchasesAccountId',
    ftInteger, @UnitAccountsBase.GetId);
  aImportData.AddImportField('DefaultSalesAccountId',
    ftInteger, @UnitAccountsBase.GetId);
  aImportData.AddImportField('InvoiceLayoutId', ftInteger, @UnitReportLayoutsBase.GetId);
  aImportData.AddImportField('QuoteLayoutId', ftInteger, @UnitReportLayoutsBase.GetId);
end;

end.

