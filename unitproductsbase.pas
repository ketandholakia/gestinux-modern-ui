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
unit UnitProductsBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  UnitImportCommon;

procedure ImportDefinition(var aImportData: TImportData);
procedure ImportPost(const Aimportdata: Timportdata);

implementation

uses
  DB,
  GCommon,
  GDbConnectionBase,
  GTranslations,
  UnitDatamodule,
  UnitUnitsBase,
  UnitProductGroupsBase,
  UnitSalesCategoriesBase,
  UnitAccountsBase,
  UnitTaxesBase,
  UnitTariffsBase;

//------------------------------------------------------------------------
//  Specific procedure to import Products in 3 tables
//------------------------------------------------------------------------
procedure ImportDefinition(var aImportData: TImportData);

begin
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'Products';
  aImportData.HelpPage := 'ImportProducts';
  aImportData.ImportPostProc := @UnitProductsBase.ImportPost;
  // Products
  aImportData.AddImportField('Code');
  aImportData.AddImportField('Group', ftInteger, @UnitProductGroupsBase.GetId);
  aImportData.AddImportField('InternalNotes');
  aImportData.AddImportField('Name');
  aImportData.AddImportField('PublicDescription');
  aImportData.AddImportField('SalesUnit', ftInteger, @UnitUnitsBase.GetId);
  // ProductSalesAccounts
  aImportData.AddImportField('SalesCategory', ftInteger, @UnitSalesCategoriesBase.GetId);
  aImportData.AddImportField('Account', ftInteger, @UnitAccountsBase.GetId);
  aImportData.AddImportField('Tax', ftInteger, @UnitTaxesBase.GetId);
  // table ProductTariffs
  aImportData.AddImportField('Tariff', ftInteger, @UnitTariffsBase.GetId);
  aImportData.AddImportField('Price', ftInteger, @AmountConversion);
end;

//------------------------------------------------------------------------
//  Specific procedure to import Products in 3 tables : Products, ProductTaxes, ProductTariffs
//------------------------------------------------------------------------
procedure ImportPost(const Aimportdata: Timportdata);

var
  ProductId: TId;
  SalesCategoryId: TId;
  AccountId, ProductSalesAccountId: TId;
  TaxId, TaxGroupId, ProductTaxesId: TId;
  TariffId, ProductTariffId: TId;

begin
  ProductId := Datamodule1.Db.SelectSqlInteger(
    'SELECT Id FROM Products WHERE Code = ' + aImportData.GetAsStringSql('Code'));
  if (aImportData.GetValue('Group') <> 0) or
    (aImportData.GetValue('InternalNotes') <> '') or
    (aImportData.GetValue('Name') <> '') or
    (aImportData.GetValue('PublicDescription') <> '') or
    (aImportData.GetValue('SalesUnit') <> 0) then
  begin
    if ProductId = 0 then
      ProductId := Datamodule1.Db.Insertsql('Products',
        'Code,GroupId,InternalNotes,Name,PublicDescription,SalesUnitId',
        aImportData.GetAsStringSql('Code') + ',' + aImportData.GetAsString('Group') +
        ',' + aImportData.GetAsStringSql('InternalNotes') + ',' +
        aImportData.GetAsStringSql('Name') + ',' +
        aImportData.GetAsStringSql('PublicDescription') + ',' +
        aImportData.GetAsString('SalesUnit'), 'Id')
    else
      Datamodule1.Db.ExecSql('UPDATE Products SET ' + 'GroupId = ' +
        aImportData.GetAsString('Group') + ',' + 'InternalNotes = ' +
        aImportData.GetAsStringSql('InternalNotes') + ',' + 'Name = ' +
        aImportData.GetAsStringSql('Name') + ',' + 'PublicDescription = ' +
        aImportData.GetAsStringSql('PublicDescription') + ',' +
        'SalesUnitId=' + aImportData.GetAsString('SalesUnit') + ' ' +
        'WHERE Id = ' + IntToStr(ProductId));
  end;

  if StopImportProcess then
    exit;

  if ProductId <> 0 then
  begin
    aImportData.LinesWritten := aImportData.LinesWritten + 1;
    SalesCategoryId := aImportData.GetValue('SalesCategory');
    if SalesCategoryId <> 0 then
    begin
      AccountId := aImportData.GetValue('Account');
      if AccountId <> 0 then
      begin
        // ProductSalesAccounts
        ProductSalesAccountId :=
          Datamodule1.Db.SelectSqlInteger(
          'SELECT Id                                   ' + //-
          'FROM ProductSalesAccounts                   ' + //-
          'WHERE ProductId=' + IntToStr(ProductId) + ' ' + //-
          '  AND SalesCategoryId=' + IntToStr(SalesCategoryId));
        if ProductSalesAccountId = 0 then
          ProductSalesAccountId :=
            Datamodule1.Db.Insertsql('ProductSalesAccounts',
            'ProductId,SalesCategoryId,SalesAccountId',
            IntToStr(ProductId) + ',' + IntToStr(SalesCategoryId) +
            ',' + IntToStr(AccountId), 'Id')
        else
          Datamodule1.Db.ExecSql('UPDATE ProductSalesAccounts SET ' +
            'SalesAccountId = ' + IntToStr(AccountId) + '         ' +
            'WHERE ProductId = ' + IntToStr(ProductId) + '        ' +
            '  AND SalesCategoryId=' + IntToStr(SalesCategoryId));
      end;

      TaxId := aImportData.GetValue('Tax');
      if TaxId <> 0 then
        begin
        // ProductSalesAccounts
        TaxGroupId := Datamodule1.Db.SelectSqlInteger(
          'SELECT GroupId FROM Taxes WHERE Id = ' + IdSql(TaxId));
        ProductTaxesId := Datamodule1.Db.SelectSqlInteger(
          'SELECT Id                                    ' + //-
          'FROM ProductTaxes                            ' + //-
          'WHERE ProductId=' + IdSql(ProductId) + '     ' + //-
          '  AND GroupId=' + IdSql(TaxGroupId) + '      ' + //-
          '  AND SalesCategoryId= ' + IdSql(SalesCategoryId));
        if ProductTaxesId = 0 then
          ProductTaxesId := Datamodule1.Db.Insertsql(
            'ProductTaxes', 'ProductId,SalesCategoryId,GroupId,TaxId',
            IdSql(ProductId) + ',' + IdSql(SalesCategoryId) +
            ',' + IdSql(TaxGroupId) + ',' + IdSql(TaxId), 'Id')
        else
          Datamodule1.Db.ExecSql(
            'UPDATE ProductTaxes         SET             ' + //-
            '   TaxId = ' + IdSql(TaxId) + '             ' + //-
            'WHERE ProductId = ' + IdSql(ProductId) + '  ' + //-
            '  AND GroupId=' + IdSql(TaxGroupId) + '     ' + //-
            '  AND SalesCategoryId=' + IdSql(SalesCategoryId));
      end;
    end;

    if StopImportProcess then
      exit;

    // Tariffs
    TariffId := aImportData.GetValue('Tariff');
    if TariffId <> 0 then
    begin
      ProductTariffId := Datamodule1.Db.SelectSqlInteger(
        'SELECT Id                            ' + //-
        'FROM ProductTariffs                  ' + //-
        'WHERE ProductId=' + IntToStr(ProductId) + '  AND TariffId=' +
        IntToStr(TariffId));
      if ProductTariffId = 0 then
        ProductTariffId := Datamodule1.Db.Insertsql(
          'ProductTariffs', 'ProductId,TariffId,Price',
          IntToStr(ProductId) + ',' + IntToStr(TariffId) + ',' +
          aImportData.GetAsString('Price'), 'Id')
      else
        Datamodule1.Db.ExecSql('UPDATE ProductTariffs SET ' +
          'Price = ' + aImportData.GetAsString('Price') + ' ' +
          'WHERE ProductId = ' + IntToStr(ProductId) + '  AND TariffId=' +
          IntToStr(TariffId));
    end;
  end;

end;

end.

