//**********************************************************//
//    Copyright (c) 2010-2022 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitCustomersBase;

{$mode objfpc}{$H+}

interface


uses
  Classes,
  SysUtils,
  UnitImportCommon;

const
  // Values for invoicing schedule
  Invoicing_unknown = 0;
  Invoicing_monthly = 1;
  Invoicing_bimonthly = 2;
  Invoicing_decadely = 3;
  Invoicing_weekly = 4;
  Invoicing_daily = 5;
  InvoicingScheduleLib: array[1..6] of string =
    ('Unknown', 'Monthly', 'Bimonthly', 'Decadely', 'Weekly', 'Daily');

procedure ImportEnd(const Aimportdata: Timportdata);
procedure ImportPost(const Aimportdata: Timportdata);
procedure ImportDefinition(var aImportData: TImportData);
function LibInvoicingSchedule(Code: byte): string;

implementation

uses
  Db,
  GCommon,
  GDbConnection,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDatamodule,
  UnitAccountsBase,
  UnitSalesCategoriesBase,
  UnitTariffsBase,
  UnitReportLayoutsBase,
  UnitCustomerGroupsBase,
  UnitAreasBase,
  UnitContactTitlesBase,
  UnitPaymentModesBase,
  UnitCountriesBase
  ;

//------------------------------------------------------------------------
//  Convert InvoicingSchedule to Id; not required
//------------------------------------------------------------------------
function GetInvoicingScheduleId(const aValue: string): variant;

var
  I: integer;

begin
  Result := 0;
  for I := low(InvoicingScheduleLib) to high(InvoicingScheduleLib) do
    if uppercase(InvoicingScheduleLib[I]) = uppercase(aValue) then
      Result := I;
end;

//------------------------------------------------------------------------

procedure ImportDefinition(var aImportData: TImportData);

begin
  // Conversion functions
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'Customers';
  aImportData.HelpPage := 'ImportCustomers';
  aImportData.ImportPostProc:= @UnitCustomersBase.ImportPost;
  aImportData.ImportEndProc := @UnitCustomersBase.ImportEnd;
  aImportData.AddImportField('Identification');
  aImportData.AddImportField('CustomerName');
  aImportData.AddImportField('GroupName', ftInteger, @UnitCustomerGroupsBase.GetId);
  aImportData.AddImportField('AccountCode', ftInteger, @UnitAccountsBase.GetId);
  aImportData.AddImportField('SalesCategoryName', ftInteger, @UnitSalesCategoriesBase.GetId);
  aImportData.AddImportField('PaymentModeName', ftInteger, @UnitPaymentModesBase.GetId);
  aImportData.AddImportField('LockedAccount', ftInteger, @BooleanConversion);
  aImportData.AddImportField('TariffName', ftInteger, @UnitTariffsBase.GetId);
  aImportData.AddImportField('InvoicingSchedule', ftInteger, @GetInvoicingScheduleId);
  aImportData.AddImportField('QuoteLayoutName', ftInteger, @UnitReportLayoutsBase.GetId);
  aImportData.AddImportField('InvoiceLayoutName', ftInteger, @UnitReportLayoutsBase.GetId);
  aImportData.AddImportField('Address1');
  aImportData.AddImportField('Address2');
  aImportData.AddImportField('City');
  aImportData.AddImportField('CountryId', ftString, @UnitCountriesBase.GetId);
  aImportData.AddImportField('AreaName', ftInteger, @UnitAreasBase.GetId);
  aImportData.AddImportField('ContactTitleName', ftInteger, @UnitContactTitlesBase.GetId);
  aImportData.AddImportField('FirstName');
  aImportData.AddImportField('MiddleName');
  aImportData.AddImportField('LastName');
  aImportData.AddImportField('ContactFunction');
  aImportData.AddImportField('Email');
  aImportData.AddImportField('Phone');
  aImportData.AddImportField('MobilePhone');
  aImportData.AddImportField('Fax');
  aImportData.AddImportField('PostCode');
end;

//------------------------------------------------------------------------
//  Specific procedure to import Customers in 3 tables
//------------------------------------------------------------------------
procedure ImportPost(const Aimportdata: Timportdata);

var
  FieldList, FieldValues: string;
  NewCustomer: boolean;
  AddressId: TId;
  ContactId: TId;
  CountryId : TId;
  //CountryCode: string;

begin
  NewCustomer := aImportData.GetValue('Identification') <> aImportData.LastExternalId;
  if NewCustomer then
  begin
    // Header data changes
    if aImportData.LastExternalId <> '' then
      // if a Customer was previously inserted, check and commit previous Customer
      ImportEnd(aImportData);

    // Insert new Customer header
    aImportData.LastExternalId := aImportData.GetValue('Identification');
    FieldList :=
      'Name,AccountId,LockedAccount,GroupId,SalesCategoryId,PaymentModeId,TariffId,InvoiceLayoutId';
    FieldValues := StringSql(aImportData.GetValue('CustomerName')) + ',' +
      IdSql(aImportData.GetValue('AccountCode')) + ',' +
      BoolSql(aImportData.GetValue('LockedAccount')) + ',' +
      IdSql(aImportData.GetValue('GroupName')) + ',' +
      IdSql(aImportData.GetValue('SalesCategoryName')) + ',' +
      IdSql(aImportData.GetValue('PaymentModeName')) + ',' +
      IdSql(aImportData.GetValue('TariffName')) + ',' +
      IdSql(aImportData.GetValue('InvoiceLayoutName'));
    aImportData.LastNumber := Datamodule1.Db.Insertsql(
      'Customers', FieldList, FieldValues, 'Id');
    Inc(aImportData.LinesWritten);
  end;

  if StopImportProcess then
    exit;

  // insert address
  if (aImportData.GetValue('Address1') <> '') or
    (aImportData.GetValue('Address2') <> '') or
    (aImportData.GetValue('City') <> '') or
    (aImportData.GetValue('PostCode') <> '') or
    (aImportData.GetValue('CountryName') <> 0) or
    (aImportData.GetValue('AreaName') <> 0) then
  begin
    FieldList := 'CustomerId,Address1,Address2,City,PostCode,CountryId,AreaId,CountryCode';
    CountryId := aImportData.GetValue('CountryName');
    FieldValues := IntToStr(aImportData.LastNumber) + ',' +
      StringSql(aImportData.GetValue('Address1')) + ',' +
      StringSql(aImportData.GetValue('Address2')) + ',' +
      StringSql(aImportData.GetValue('City')) + ',' +
      StringSql(aImportData.GetValue('PostCode')) + ',' +
      IdSql(CountryId) + ',' +
      IdSql(aImportData.GetValue('AreaName')  );
    AddressId := Datamodule1.Db.Insertsql('CustomerAddresses', FieldList,
      FieldValues, 'Id');
  end
  else
    AddressId := 0 ;

  if StopImportProcess then
    exit;

  // Contact
  if (aImportData.GetValue('FirstName') <> '') or
    (aImportData.GetValue('MiddleName') <> '') or
    (aImportData.GetValue('LastName') <> '') or
    (aImportData.GetValue('ContactFunction') <> '') or
    (aImportData.GetValue('Phone') <> '') or
    (aImportData.GetValue('MobilePhone') <> '') or
    (aImportData.GetValue('Email') <> '') or
    (aImportData.GetValue('ContactTitleName') <> 0) then
  begin
    // insert Contact
    FieldList := 'FirstName,MiddleName,LastName,ContactFunction,Phone,MobilePhone,Email,Fax,ContactTitleId';
    FieldValues := StringSql(aImportData.GetValue('FirstName')) + ',' +
      StringSql(aImportData.GetValue('MiddleName')) + ',' +
      StringSql(aImportData.GetValue('LastName')) + ',' +
      StringSql(aImportData.GetValue('ContactFunction')) + ',' +
      StringSql(aImportData.GetValue('Phone')) + ',' +
      StringSql(aImportData.GetValue('MobilePhone')) + ',' +
      StringSql(aImportData.GetValue('Email')) + ',' +
      StringSql(aImportData.GetValue('Fax')) + ',' +
      IdSql(aImportData.GetValue('ContactTitleName'));
    ContactId := Datamodule1.Db.Insertsql('Contacts', FieldList, FieldValues, 'Id');
    // Insert CustomerContact
    FieldList := 'CustomerId,ContactId';
    FieldValues := IdSql(aImportData.LastNumber) + ',' + IdSql(ContactId);
    Datamodule1.Db.Insertsql( 'CustomerContacts', FieldList, FieldValues );
  end
  else
    ContactId := 0;

  if NewCustomer then
  begin
    if (ContactId > 0) and (AddressId > 0) then
      // both main, update in one pass
      Datamodule1.Db.ExecSql('UPDATE Customers SET ' +
        '  MainAddressId = ' + IdSql(AddressId) + ',' +
        '  MainContactId = ' + IdSql(ContactId) + ',' +
        '  MainDeliveryAddressId = ' + IdSql(AddressId) + ',' +
        '  MainDeliveryContactId = ' + IdSql(ContactId) +
        ' WHERE Id = ' + IntToStr(aImportData.LastNumber))
    else
    begin
      // not both main
      if AddressId > 0 then
        Datamodule1.Db.ExecSql('UPDATE Customers SET ' +
          '  MainAddressId = ' + IdSql(AddressId) + ',' +
          '  MainDeliveryAddressId = ' + IdSql(AddressId) + ' ' +
          ' WHERE Id = ' + IdSql(aImportData.LastNumber));
      if ContactId > 0 then
        Datamodule1.Db.ExecSql('UPDATE Customers SET ' +
          '  MainContactId = ' + IdSql(ContactId) + ',' +
          '  MainDeliveryContactId = ' + IdSql(ContactId) +
          ' WHERE Id = ' + IdSql(aImportData.LastNumber));
    end;
  end;
end;

//------------------------------------------------------------------------
//  Specific procedure to finish import
//------------------------------------------------------------------------
procedure ImportEnd(const Aimportdata: Timportdata);

begin
  DataModule1.Db.Commit;
end;

// ---------------------------------------------------------------------
// Get Invoicing schedule from code
// ---------------------------------------------------------------------
function LibInvoicingSchedule(Code: byte): string;

begin
  case Code of
    Invoicing_monthly: Result :=
        TranslateText('TFormCustomer', 'EditInvoicingSchedule.PickList.0', 'Monthly');
    Invoicing_bimonthly: Result :=
        TranslateText('TFormCustomer', 'EditInvoicingSchedule.PickList.1', 'Bimonthly');
    Invoicing_weekly: Result :=
        TranslateText('TFormCustomer', 'EditInvoicingSchedule.PickList.2', 'Weekly');
    Invoicing_daily: Result :=
        TranslateText('TFormCustomer', 'EditInvoicingSchedule.PickList.3', 'Daily');
    else
      Result := EmptyString;
  end;
end;

end.

