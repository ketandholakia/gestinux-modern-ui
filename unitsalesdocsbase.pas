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
unit UnitSalesDocsBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  GCommon,
  GTable,
  UnitEDI;

type
  TSalesDocType = (Quote, Order, DeliveryBill, SalesInvoice);

function SalesDocTypeSql(aSalesDocType: TSalesDocType): string;
function SalesDocTypeLabel(aSalesDocType: TSalesDocType): string;
function SalesDocTypeLinesTable(aSalesDocType: TSalesDocType): TGTable;

type

  { TEdiSalesDocLineTax }

  TEdiSalesDocLineTax = class(TEDIObject)
    TaxId : TId;
    Code:string;
    Rate:TPercent;
    Found : boolean;
    Amount: TAmount;
  private
    public
      constructor Create; override;
      procedure Save(const aRowId: TId);
    end;

  TEdiSalesDocLineTaxes = array of TEdiSalesDocLineTax;

type
  TEdiSalesDocRow = class(TEDIObject)
    AccountId: TId;
    Description: string;
    Description2: string;
    OrderNum: integer;
    ProductId: TId;
    ProductCode:string;
    Quantity: integer;
    RowType: word;
    UnitId: TId;
    UnitCode: string;
    UnitPrice: TAmount;
    UnitPriceFound : boolean;
    TotalPrice:TAmount;
    TotalPriceFound: boolean;
    Taxes : TEdiSalesDocLineTaxes;
    public
      constructor Create; override;
      procedure Save ( const aSalesDocId : TId );
    end;

type
  { TObjTaxes }
  TTax = record
    GroupId: integer;
    Required: boolean;
    TaxId: TId;
    Rate: integer;
    Code: string;
    Name: string;
    Amount: integer;
    AccountId: TId;
  end;

  TTaxes = array of TTax;

  TObjTaxes = class
    Taxes: TTaxes;
  public
    constructor Create;
    function List: string;
    procedure Clear;
    procedure ComputeTotalTaxes(const aBase: integer);
  end;

type
  TEdiSalesDoc = class(TMainEDIObject)
    DefaultProductAccountId: TId;
    EdiSenderCustomerId : TId;
    EdiSellerCode:string;
    DocCode: string;
    DocDate: TDateTime;
    DocNumber: integer;
    DocType: word;
    CustomerAccountId: TId;
    CustomerId: TId;
    CustomerName: string;
    CustomerEdiCode: string;
    InvoiceAddress1: string;
    InvoiceAddress2: string;
    InvoiceCity: string;
    InvoiceContactName: string;
    InvoiceCountryId: TId;
    InvoicePostCode: string;
    PaymentModeId: TId;
    TariffId: TId;
    SalesCategoryId: TId;
    DeliveryAddress1: string;
    DeliveryAddress2: string;
    DeliveryCity: string;
    DeliveryContactName: string;
    DeliveryCountryCode: string;
    DeliveryPostCode: string;
    DeliveryAddressId: TId;
    DeliveryEdiCode: string;
    DeliveryCountryId: TId;
    AreaId: TId;
    LayoutId: TId;
    EdiDate: TDateTime;
    Rows : array of TEdiSalesDocRow;
    LastRowIndex : integer;
    LastRow:TEdiSalesDocRow;
    TotalTaxes:TAmount;
    TotalTaxable: TAmount;
    ExternalReference:string;
    // move to ancestor :
    ObjDefaultTaxes: TObjTaxes;
    protected
      procedure Clear; override;
      procedure AddInformationalRow(const aDescription: string);
      procedure InsertRows(const aSalesDocId: TId); virtual;
    public
      procedure Save; override; abstract;
    end ;

implementation

uses
  GTranslationsBase,
  GDbConnectionBase,
  UnitDataModule;

function SalesDocTypeSql(aSalesDocType: TSalesDocType): string;
begin
  Result := IntToStr(Ord(aSalesDocType) + 1);
end;

function SalesDocTypeLabel(aSalesDocType: TSalesDocType): string;
begin
  Result := TranslateText('TFormSalesDocCopy', 'SalesDocType_' + IntToStr(Ord(aSalesDocType)) );
end;

function SalesDocTypeLinesTable(aSalesDocType: TSalesDocType): TGTable;
begin
  case aSalesDocType of
    Quote: Result := Datamodule1.TableQuotesLines;
    Order: Result := Datamodule1.TableOrdersLines;
    SalesInvoice: Result := Datamodule1.TableSalesInvoiceLines;
    else
      Result := nil;
  end;
end;

{ TEdiSalesDoc }

procedure TEdiSalesDoc.Clear;
var
  I : integer;
begin
  DocCode:= '';
  DocDate:=0;
  DocNumber:= 0;
  DocType:=0;
  CustomerAccountId:= 0;
  CustomerId:= 0;
  CustomerName:= '';
  InvoiceContactName:= '';
  InvoiceAddress1:= '';
  InvoiceAddress2:= '';
  InvoiceCity:= '';
  InvoiceCountryId:= 0;
  InvoicePostCode:= '';
  CustomerEdiCode:= '';
  SalesCategoryId:= 0;
  DeliveryContactName:= '';
  DeliveryAddress1:= '';
  DeliveryAddress2:= '';
  DeliveryCity:= '';
  DeliveryCountryCode:= '';
  DeliveryPostCode:= '';
  DeliveryAddressId:= 0;
  DeliveryEdiCode:= '';
  DeliveryCountryId:= 0;
  AreaId:= 0;
  LayoutId:= 0;
  PaymentModeId:= 0;
  TariffId:= 0;
  EDIDate := 0;
  for I := 0 to Length(Rows)-1 do
    Rows[I].Free;
  SetLength( Rows, 0);
  LastRowIndex := 0;
  LastRow := nil;
  TotalTaxes := 0;
  TotalTaxable := 0;
  if Assigned(ObjDefaultTaxes) then
    ObjDefaultTaxes.Free;
  ObjDefaultTaxes:= nil;
  Test := TRUE;
end;


{ TEdiSalesDocRow }

constructor TEdiSalesDocRow.Create;
begin
  inherited Create;
  AccountId := 0;
  Description := '';
  Description2 := '';
  OrderNum := 0;
  ProductId := 0;
  ProductCode := '';
  Quantity := 0;
  RowType := 0;
  UnitId := 0;
  UnitPrice := 0;
  UnitPriceFound := false;
  TotalPrice := 0;
  TotalPriceFound := false;
  SetLength(Taxes,0);
end;
//----------------------------------------------------------------------------------------
//  Insert a tax for the SalesDoc row
//----------------------------------------------------------------------------------------
procedure TEdiSalesDocLineTax.Save(const aRowId: TId);

begin
  DataModule1.Db.InsertSql('SalesDocsLinesTaxes',
    'LineId,TaxId,Amount',
    IntToStr(aRowId) + ',' + IdSql(TaxId) + ',' + IntToStr(Amount),
    'Id');
end;

//----------------------------------------------------------------------------------------
//  Insert a salesdoc row
//----------------------------------------------------------------------------------------
procedure TEdiSalesDocRow.Save(const aSalesDocId: TId);
var
  I: integer;
begin
  // normal line
  Id := DataModule1.Db.InsertSql( //-
    'SalesDocsLines', //-
    'DocId,OrderNum,RowType,Quantity,Unitid,    ' + //-
    'ProductId,Description,Description2,        ' + //-
    'AccountId,UnitPrice                        ',  //-
    IdSql(aSalesDocId) + ',                     ' + //-
    IntToStr(OrderNum) + ',                     ' + //-
    IntToStr(RowType) + ',                      ' + //-
    //- Subtotal level
    IntToStr(Quantity) + ',                     ' + //-
    IdSql(UnitId) + ',                          ' + //-
    IdSql(ProductId) + ',                       ' + //-
    StringSql(Description) + ',                 ' + //-
    //- Free comment
    StringSql(Description2) + ',                ' +
    IdSql(AccountId) + ',                       ' + //-
    IntToStr(UnitPrice), 'Id');
  // store taxes
  for I := 0 to Length(Taxes) - 1 do
    Taxes[I].Save(Id);
end;

//----------------------------------------------------------------------------------------
//  Add a row in memory for information, not for product
//----------------------------------------------------------------------------------------
procedure TEdiSalesDoc.AddInformationalRow(const aDescription : string );
var
  I : integer;
  SalesDocRow : TEDISalesDocRow;
begin
  SalesDocRow := TEDISalesDocRow.Create;
  I :=  Length(Rows);
  SalesDocRow.OrderNum:= I+1;
  SalesDocRow.Description:= aDescription;
  SetLength( Rows, I+1 );
  Rows[I] := SalesDocRow;
end;

//----------------------------------------------------------------------------------------
//  Insert SalesDoc rows
//----------------------------------------------------------------------------------------
procedure TEdiSalesDoc.InsertRows(const aSalesDocId: TId);

var
  R: integer;
begin
  // delete all children rows (Cascading for LinesTaxes)
  DataModule1.Db.ExecSql(
    'DELETE FROM SalesDocsLines            ' + //-
    'WHERE DocId = ' + IdSql(aSalesDocId));
  // recording new or updated lines
  for R := 0 to Length(Rows) - 1 do
    Rows[R].Save(aSalesDocId);
end;

{ TEdiSalesDocLineTax }

constructor TEdiSalesDocLineTax.Create;
begin
  inherited Create;
  TaxId := 0;
  Code := '';
  Amount := 0;
  Found := false;
end;

{ TObjTaxes }
constructor Tobjtaxes.Create;
begin
  inherited Create;
  SetLength(Taxes, 0);
end;

function Tobjtaxes.List: string;

var
  I: integer;

begin
  Result := '';
  for I := 0 to Length(Taxes) - 1 do
  begin
    if Taxes[I].TaxId > 0 then
    begin
      if Result <> '' then
        Result += '; ';
      Result += Taxes[I].Code;
    end;
  end;
end;

procedure TObjTaxes.Clear;

begin
  SetLength(Taxes, 0);
end;

//--------------------------------------------------------------------------
//  Compute all taxes amounts
//--------------------------------------------------------------------------
procedure TObjTaxes.ComputeTotalTaxes(const aBase: integer);

var
  I: integer;
  NewBase: integer;

begin
  NewBase := aBase;
  for I := 0 to Length(Taxes) - 1 do
  begin
    Taxes[I].Amount := AmountByRate(NewBase, Taxes[I].Rate);
    NewBase += Taxes[I].Amount;
  end;
end;


end.
