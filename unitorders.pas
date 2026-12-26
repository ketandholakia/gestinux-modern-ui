//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitOrders;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes,
  SysUtils,
  DB,
  FileUtil,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  GCommon,
  GForm,
  GNavButtons,
  GDbgrid,
  GButton,
  GPanel,
  GDbConnection,
  GDbConnectionBase,
  UnitSalesDocs,
  UnitSalesDocCopy,
  UnitSalesDocsBase,
  UnitEdi;

type
  { TFormOrders }
  TFormOrders = class(TFormSalesDocs)
    procedure BtnCopyClick(Sender: TObject);
    procedure DatasourceSalesDocsDataChange(Sender: TObject; Field: TField);
    procedure GridDblClick(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
  private
    { private declarations }
    procedure DeleteOrder;
  protected
    function SalesDocType: TSalesDocType; override;
    function SalesDocKeyName : string; override;
    function ImportEdiFactDocument(const aFileName: TFileName): TId; override;
  public
    { public declarations }
    class procedure Launch(const aFilter: string = '');
    procedure ReturnKey; override;
  end;

type

  TEdiOrderSpecificRow = class
    DeliveryDate : TDateTime;
  end;

  { TEDIOrder }

  TEDIOrder = class(TEDISalesDoc)
  private
    DeliveryDate : TDateTime;
    procedure ComputeTaxes;
    procedure DecodeDTM;
    procedure DecodeFTX;
    procedure DecodeNAD;
    procedure DecodeLIN;
    procedure DecodeUNS;
    procedure DecodeCUX;
    procedure DecodeNAD_BY;
    procedure DecodeNAD_DP;
    procedure DecodeNAD_SE;
    procedure DecodeQTY;
    procedure DecodePRI;
    procedure DecodeMOA;
    procedure DecodeTAX;
    procedure FindAddress(const aCustomerId: TId; const aMessage: string; var aEdiCode, aAddress1, aAddress2, aCity, aPostCode: string; var aCountryId,
      aSalesCategoryId: TId);
    procedure FindTaxes(const aProductId, aSalesCategoryId: TId;
      var aTaxes: TEdiSalesDocLineTaxes);
    procedure InsertDues(const aSalesDocId, aPaymentModeId: TId;
      const aDocDate: TDateTime; const aTotalAmount: TAmount);
  protected
    procedure InsertRows(const aSalesDocId: TId); override;
  public
    procedure Save; override;
    procedure DecodeSegment; override;
    procedure DecodeUNB;
    procedure DecodeBGM;
    end;

var
  FormOrders: TFormOrders;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  UnitDataModule,
  UnitOrder;

{ TEDIOrder }



//----------------------------------------------------------------------------------------
//  Insert SalesDoc dues, generated from Customer and stored PaymentMode
//----------------------------------------------------------------------------------------
procedure TEDIOrder.InsertDues(const aSalesDocId, aPaymentModeId : TId; const aDocDate : TDateTime; const aTotalAmount : TAmount );

var
  Remaining, Amount: TAmount;
  Query : TGQuery;
  Delay,PaymentDay :integer;
  DueDate : TDateTime;
  DuePercent : TPercent;
  Y, M, D : word;

begin
  Remaining := aTotalAmount;

  // store dues
  Datamodule1.Db.ExecSql( //-
    'DELETE FROM SalesDocsDues  ' + //-
    'WHERE DocId = ' + IdSql(aSalesDocId));

  Query := TGQuery.Create(DataModule1.Db,
    'SELECT PMD.Percent, PMD.DelayInDays, PMD.PaymentDay     ' + //-
    'FROM PaymentModesDues PMD                               ' + //-
    'WHERE PMD.PaymentModeId = ' + IdSql(aPaymentModeId)+ '  ' + //-
    'ORDER BY PMD.DelayInDays, PMD.PaymentDay                ');
  try
    if Query.EOF then
    begin
      // No payment mode selected or found : default
      DataModule1.Db.InsertSql('SalesDocsDues', 'DocId,DueDate,Amount',
        IdSql(aSalesDocId) + ',' + //-
        DateSql(aDocDate) + ',' +  //-
        IntToStr(aTotalAmount), //-
        'Id');
    end
    else
    begin
      while not Query.EOF do
      begin
        // compute due date
        DuePercent := Query.Fields[0].AsInteger;
        Delay := Query.Fields[1].AsInteger;
        PaymentDay := Query.Fields[2].AsInteger;
        DueDate := aDocDate + Delay;
        if PaymentDay in [1..27] then
        begin
          // shift to payment day
          DecodeDate(DueDate, Y, M, D);
          Delay := Query.Fields[1].AsInteger - D;
          DueDate := DueDate + Delay;
        end;
        if PaymentDay > 27 then
        begin
          // shift to end of month (I.E day before begin of next month)
          DecodeDate(DueDate, Y, M, D);
          if M < 12 then
            Inc(M)
          else
          begin
            M := 1;
            Inc(Y);
          end;
          DueDate := EncodeDate(Y, M, 1) - 1;
        end;
        Query.Next;
        if Query.Eof then
          // last term
          Amount := Remaining
        else
          Amount := Round(DuePercent * aTotalAmount / 10000);
        Remaining := Remaining - Amount;
        // insert the due
        DataModule1.Db.InsertSql('SalesDocsDues', 'DocId,DueDate,Amount',
          IdSql(aSalesDocId) + ',' + //-
          DateSql(DueDate) + ',' +  //-
          IntToStr(Amount), //-
          'Id');
      end;
    end;
  finally
    Query.Free;
  end;
end;

procedure TEDIOrder.Save;
begin
  Id := 0;
  // Save data
  if Id = 0 then
  begin
    // insert new sale doc
    Id := DataModule1.Db.InsertSql('SalesDocs',
      'DocType,DocDate,CustomerId,CustomerName,                        ' + //-
      'InvoiceContactName,InvoiceAddress1,InvoiceAddress2,             ' + //-
      'InvoiceCity,InvoicePostCode,InvoiceCountryId,                   ' + //-
      'TariffId,CategoryId,PaymentModeId,AreaId,DeliveryContactName,   ' + //-
      'DeliveryAddress1,DeliveryAddress2,DeliveryCity,DeliveryPostCode,' + //-
      'DeliveryCountryId,LayoutId,DeliveryEDICode                      ',  //-
      SalesDocTypeSql(Order) + ',                                      ' + //-
      DateSql(DocDate) + ',                                            ' + //-
      IdSql(CustomerId) + ',                                           ' + //-
      StringSql(CustomerName) + ',                                     ' + //-
      StringSql(InvoiceContactName) + ',                               ' + //-
      StringSql(InvoiceAddress1) + ',                                  ' + //-
      StringSql(InvoiceAddress2) + ',                                  ' + //-
      StringSql(InvoiceCity) + ',                                      ' + //-
      StringSql(InvoicePostCode) + ',                                  ' + //-
      IdSql(InvoiceCountryId) + ',                                     ' + //-
      IdSql(TariffId) + ',                                             ' + //-
      IdSql(SalesCategoryId) + ',                                      ' + //-
      IdSql(PaymentModeId) + ',                                        ' + //-
      IdSql(AreaId) + ',                                               ' + //-
      StringSql(DeliveryContactName) + ',                              ' + //-
      StringSql(DeliveryAddress1) + ',                                 ' + //-
      StringSql(DeliveryAddress2) + ',                                 ' + //-
      StringSql(DeliveryCity) + ',                                     ' + //-
      StringSql(DeliveryPostCode) + ',                                 ' + //-
      IdSql(DeliveryCountryId) + ',                                    ' + //-
      IdSql(LayoutId) + ',                                             ' + //-
      StringSql(DeliveryEDICode),
      'Id');
  end
  else
  begin
    // update sale doc
    Datamodule1.Db.ExecSql('UPDATE SalesDocs SET                         ' + //-
      'DocDate = ' + DateSql(DocDate) + ',                               ' + //-
      'CustomerId = ' + IdSql(CustomerId) + ',                           ' + //-
      'CustomerName = ' + StringSql(CustomerName) + ',                   ' + //-
      'InvoiceContactName = ' + StringSql(InvoiceContactName) + ',       ' + //-
      'InvoiceAddress1 = ' + StringSql(InvoiceAddress1) + ',             ' + //-
      'InvoiceAddress2 = ' + StringSql(InvoiceAddress2) + ',             ' + //-
      'InvoiceCity = ' + StringSql(InvoiceCity) + ',                     ' + //-
      'InvoicePostCode = ' + StringSql(InvoicePostCode) + ',             ' + //-
      'InvoiceCountryId = ' + IdSql(InvoiceCountryId) + ',               ' + //-
      'TariffId = ' + IdSql(TariffId) + ',                               ' + //-
      'CategoryId = ' + IdSql(SalesCategoryId) + ',                      ' + //-
      'PaymentModeId = ' + IdSql(PaymentModeId) + ',                     ' + //-
      'AreaId = ' + IdSql(AreaId) + ',                                   ' + //-
      'DeliveryContactName = ' + StringSql(DeliveryContactName) + ',     ' + //-
      'DeliveryAddress1 = ' + StringSql(DeliveryAddress1) + ',           ' + //-
      'DeliveryAddress2 = ' + StringSql(DeliveryAddress2) + ',           ' + //-
      'DeliveryCity = ' + StringSql(DeliveryCity) + ',                   ' + //-
      'DeliveryPostCode = ' + StringSql(DeliveryPostCode) + ',           ' + //-
      'DeliveryCountryId = ' + IdSql(DeliveryCountryId) + ',             ' + //-
      'LayoutId = ' + IdSql(LayoutId) + ',                               ' + //-
      'DeliveryEDICode = ' + StringSql(DeliveryEDICode)+'                ' + //-
      'WHERE Id = ' + IdSql(Id));
  end;
  InsertRows(Id);
  InsertDues(Id,PaymentModeId, DocDate, TotalTaxable+TotalTaxes );
end;

//----------------------------------------------------------------------------------------
//  Insert Order rows
//----------------------------------------------------------------------------------------
procedure TEDIOrder.InsertRows(const aSalesDocId: TId);

var
  R: integer;
begin
  inherited;
  // save common delivery date, if any, in each row
  if DeliveryDate <> 0 then
    for R := 0 to Length(Rows) - 1 do
    begin
      DataModule1.Db.InsertSql( 'OrdersLines', //-
         'DocLineId,DeliveryDate',  //-
         IdSql(Rows[R].Id)+','+DateSql(DeliveryDate) );
    end;
end;

//----------------------------------------------------------------------------
//   Read and process one line
//----------------------------------------------------------------------------
procedure TEDIOrder.DecodeSegment;
var
  SegmentCode:string;
begin
  SegmentCode := CurrentSegment.Value(0,0);
  if SegmentCode = 'UNB' then
    begin
    DecodeUNB ;
    exit;
    end;
  if SegmentCode = 'UNH' then
    begin
    DecodeUNH ;
    exit;
    end;
  if SegmentCode = 'BGM' then
    begin
    DecodeBGM ;
    exit;
    end;
  if SegmentCode = 'DTM' then
    begin
    DecodeDTM;
    exit;
    end;
  if SegmentCode = 'FTX' then
    begin
    DecodeFTX;
    exit;
    end;
  if SegmentCode = 'NAD' then
    begin
    DecodeNAD ;
    exit;
    end;
  if SegmentCode = 'CUX' then
    begin
    DecodeCUX;
    exit;
    end;
  if SegmentCode = 'LIN' then
    begin
    DecodeLIN ;
    exit;
    end;
  if SegmentCode = 'QTY' then
    begin
    DecodeQTY ;
    exit;
    end;
  if SegmentCode = 'PRI' then
    begin
    DecodePRI ;
    exit;
    end;
  if SegmentCode = 'MOA' then
    begin
    DecodeMOA ;
    exit;
    end;
  if SegmentCode = 'TAX' then
    begin
    DecodeTAX;
    exit;
    end;
  if SegmentCode = 'UNS' then
    begin
    DecodeUNS;
    exit;
    end;
  if SegmentCode = 'UNT' then
    begin
    DecodeUNT;
    exit;
    end;
  if SegmentCode = 'UNZ' then
    begin
    DecodeUNZ;
    exit;
    end;
end;

procedure TEDIOrder.DecodeUNB;
begin
  inherited;
  // Sender must be either as a Customer or Customer address
  EdiSenderCustomerId := DataModule1.Db.SelectSqlInteger(
        'SELECT CustomerId                                   ' + //-
        'FROM CustomerAddresses                              ' + //-
        'WHERE EdiCode = ' + Stringsql(EdiSenderCode) + '    ' + //-
        'UNION                                               ' + //-
        'SELECT Id                                           ' + //-
        'FROM Customers                                      ' + //-
        'WHERE RecipientEdiCode = ' + Stringsql(EdiSenderCode) );
  if EdiSenderCustomerId <> 1 then
    RaiseError ( 'UnknownEdiSenderCode', [2,EdiSenderCode]);
  EdiSellerCode := DataModule1.Db.SelectSql( 'SELECT EdiSellerCode FROM Company');
  if EdiSellerCode = '' then
    RaiseError ( 'EdiSellerCodeUndefined', []);
end;

procedure TEDIOrder.DecodeBGM;
begin
  CurrentSegment.CheckValue(1,0,'220');
  ExternalReference := CurrentSegment.Value(2,0);
  LastSegmentRead := 'BGM';
end;

procedure TEDIOrder.DecodeDTM;
var
  Qualifier:string;
begin
  if LastSegmentRead = 'BGM' then
    begin
    // date after BGM
    Qualifier := CurrentSegment.Value(1,0);
    if Qualifier = '4' then
      begin
      // order date
      DocDate := CurrentSegment.ValueDate(1);
      end;
    if Qualifier = '11' then
      begin
      // delivery/despatch date at order's level
      DeliveryDate := CurrentSegment.ValueDate(1);
      end;
    end;

end;

procedure TEDIOrder.DecodeFTX;

begin
  // FTX+AAI+4+R:42:ZZZ+Réassort'
  AddInformationalRow ( CurrentSegment.Value(4,0) );
end;

procedure TEDIOrder.FindAddress(const aCustomerId: TId; const aMessage:string;
                             var aEdiCode,aAddress1,aAddress2,aCity,aPostCode:string;
                             var aCountryId,aSalesCategoryId : TId);
var
  Query : TGQuery;
  CountryCode: string;
begin
  // Search for address with the right EDICode
  aEdiCode := CurrentSegment.Value(2,0)+EDIItmSep+CurrentSegment.Value(2,1)+EDIItmSep+CurrentSegment.Value(2,2);
  Query := TGQuery.Create(DataModule1.Db, //-
                          'SELECT ca.SalesCategoryId, cc.id AS CountryId,     ' + //-
                          '       ca.Address1,ca.Address2,ca.City,ca.PostCode ' + //-
                          'FROM CustomerAddresses ca                          ' + //-
                          'JOIN CountryCodes cc ON cc.id = ca.countryid       ' + //-
                          'WHERE ca.CustomerId ='+IdSql(aCustomerId) + '      ' + //-
                          '  AND ca.EdiCode = '+StringSql(aEdiCode)+'         ' );
  try
    aAddress1 := Query.FieldByName('Address1').AsString;
    aAddress2 := Query.FieldByName('Address2').AsString;
    aCity := Query.FieldByName('City').AsString;
    aPostCode := Query.FieldByName('PostCode').AsString;
    aCountryId:= Query.FieldByName('CountryId').AsInteger;
    if Query.FieldByName('SalesCategoryId').AsInteger > 0 then
      // override customer's
      aSalesCategoryId:= Query.FieldByName('SalesCategoryId').AsInteger;
    if not Query.Eof then
      // found
      exit;
  finally
    Query.Free;
    end;

  // Search for an exact address without EdiCode
  aAddress1 := CurrentSegment.Value(5,0);
  aAddress2 := CurrentSegment.Value(5,1);
  aCity := CurrentSegment.Value(6,0);
  aPostCode := CurrentSegment.Value(8,0);
  CountryCode := CurrentSegment.Value(9,0);
  Query := TGQuery.Create(DataModule1.Db, //-
                          'SELECT ca.SalesCategoryId, cc.id AS CountryId                 ' + //-
                          'FROM CustomerAddresses ca                                     ' + //-
                          'JOIN CountryCodes cc ON cc.id = ca.countryid                  ' + //-
                          'WHERE ca.CustomerId ='+IdSql(aCustomerId) + '                 ' + //-
                          '  AND UPPER(ca.Address1) = UPPER('+StringSql(aAddress1)+')    ' + //-
                          '  AND UPPER(ca.Address2) = UPPER('+StringSql(aAddress2)+')    ' + //-
                          '  AND UPPER(ca.City) = UPPER('+StringSql(aCity)+')' + '       ' + //-
                          '  AND UPPER(ca.PostCode) =  UPPER('+StringSql(aPostCode)+')   ' + //-
                          '  AND cc.Code = UPPER('+StringSql(CountryCode)+')'
                          );
  try
    aCountryId:= Query.FieldByName('CountryId').AsInteger;
    if Query.FieldByName('SalesCategoryId').AsInteger > 0 then
      // override customer's
      aSalesCategoryId:= Query.FieldByName('SalesCategoryId').AsInteger;
    if not Query.Eof then
      // found
      exit;
  finally
    Query.Free;
    end;
  // Search for address in same city and country
  Query := TGQuery.Create(DataModule1.Db, //-
                          'SELECT ca.SalesCategoryId, cc.id AS InvoiceCountryId     ' + //-
                          'FROM CustomerAddresses ca                                ' + //-
                          'JOIN CountryCodes cc ON cc.id = ca.countryid             ' + //-
                          'WHERE ca.CustomerId ='+IdSql(aCustomerId) + '            ' + //-
                          '  AND UPPER(ca.City) = UPPER('+StringSql(aCity)+')' + '  ' + //-
                          '  AND cc.Code = UPPER('+StringSql(CountryCode)+')'
                          );
  try
    aCountryId:= Query.FieldByName('InvoiceCountryId').AsInteger;
    if Query.FieldByName('SalesCategoryId').AsInteger > 0 then
      // override customer's
      aSalesCategoryId:= Query.FieldByName('SalesCategoryId').AsInteger;
    if not Query.Eof then
      // found
      exit;
  finally
    Query.Free;
    end;
  // not found
  RaiseError ( aMessage, [aAddress1,aAddress2,aCity,aPostCode,CountryCode]);
end;

procedure TEDIOrder.DecodeNAD_BY;
var
  Query : TGQuery;
begin
  CustomerEdiCode := CurrentSegment.Value(2,0)+EDIItmSep+CurrentSegment.Value(2,1)+EDIItmSep+CurrentSegment.Value(2,2);
  // search for customer
  Query := TGQuery.Create(DataModule1.Db, //-
                          'SELECT c.Id, c.Name, c.accountId,c.salesCategoryId,' + //-
                          '   c.PaymentModeId,c.tariffId,c.orderLayoutId      ' + //-
                          'FROM Customers c                                   ' + //-
                          'WHERE c.customerEdiCode='+StringSql(CustomerEdiCode) );
  try
    if Query.Eof then
      RaiseError ( 'UnknownCustomerEdiCode', [2,CustomerEdiCode]);
    CustomerId:= Query.FieldByName('Id').AsInteger;
    CustomerName:= Query.FieldByName('Name').AsString;
    CustomerAccountId:= Query.FieldByName('AccountId').AsInteger;
    SalesCategoryId:= Query.FieldByName('SalesCategoryId').AsInteger;
    PaymentModeId:= Query.FieldByName('PaymentModeId').AsInteger;
    if PaymentModeId = 0 then
      RaiseError ( 'UnknownPaymentModeForCustomer', [2,CustomerName]);
    TariffId:= Query.FieldByName('TariffId').AsInteger;
    if TariffId=0 then
      RaiseError ( 'InvalidTariff' );
    // layout for customer
    LayoutId:= Query.FieldByName('OrderLayoutId').AsInteger;
    if LayoutId=0 then
      // layout for salescategory
      LayoutId := Datamodule1.Db.SelectSqlInteger ( //-
                    'SELECT OrderLayoutId                  ' + //-
                    'FROM SalesCategories                  ' + //-
                    'WHERE Id = ' + IdSql(SalesCategoryId) );
    if LayoutId=0 then
      // default for country
      LayoutId := Datamodule1.Db.SelectSqlInteger ( //-
                    'SELECT Id                                                  ' + //-
                    'FROM ReportLayouts                                         ' + //-
                    'WHERE ReportType = ' + StringSql('SalesDoc') + '           ' + //-
                    '  AND LayoutName = ' + StringSql(GetCountryCode + '_default'));
    if LayoutId = 0 then
      // global default
      LayoutId := Datamodule1.Db.SelectSqlInteger ( //-
              'SELECT Id                                        ' + //-
              'FROM ReportLayouts                               ' + //-
              'WHERE ReportType = ' + StringSql('SalesDoc') + ' ' + //-
              '  AND LayoutName = ' + StringSql('_default'));

  finally
    Query.Free;
  end;
  FindAddress(CustomerId, 'UnknownInvoiceAddress',
              CustomerEdiCode, InvoiceAddress1, InvoiceAddress2, InvoiceCity, InvoicePostCode, InvoiceCountryId, SalesCategoryId );
end;

procedure TEDIOrder.DecodeNAD_SE;
var
  ReceivedSellerCode : string;
begin
  ReceivedSellerCode := CurrentSegment.Value(2,0)+EDIItmSep+CurrentSegment.Value(2,1)+EDIItmSep+CurrentSegment.Value(2,2);
  if ReceivedSellerCode <> EdiSellerCode then
    RaiseError ( 'InvalidSellerCode', [2,ReceivedSellerCode,EdiSellerCode] );
end;

procedure TEDIOrder.DecodeNAD_DP;
begin
  DeliveryEdiCode := CurrentSegment.Value(2,0)+EDIItmSep+CurrentSegment.Value(2,1)+EDIItmSep+CurrentSegment.Value(2,2);
  FindAddress(CustomerId, 'UnknownDeliveryAddress',
              DeliveryEdiCode, DeliveryAddress1, DeliveryAddress2, DeliveryCity, DeliveryPostCode, DeliveryCountryId, SalesCategoryId );
end;

procedure TEDIOrder.DecodeNAD;
var
  PartyQualifier:string;
begin
PartyQualifier := CurrentSegment.Value(1,0);
if PartyQualifier = 'BY' then
  begin
  DecodeNAD_BY;
  exit;
  end;
if PartyQualifier = 'SE' then
  begin
  DecodeNAD_SE;
  exit;
  end;
if PartyQualifier = 'DP' then
  begin
  DecodeNAD_DP;
  exit;
  end;
end;

procedure TEDIOrder.DecodeCUX;
begin
  CurrentSegment.CheckValue(1,1, DefaultCurrency );
end;
//------------------------------------------------------------------------------------------------------
// find all applicable taxes for product
//------------------------------------------------------------------------------------------------------
procedure TEDIOrder.FindTaxes ( const aProductId,aSalesCategoryId:TId; var aTaxes : TEdiSalesDocLineTaxes);
var
  Query : TGQuery;
  L :integer;
begin
  Query := TGQuery.Create( DataModule1.db, //-
                'SELECT t.code,t.rate, t.id                               ' + //-
                'FROM ProductTaxes pt                                     ' + //-
                'JOIN Taxes t ON t.Id = pt.taxId                          ' + //-
                'WHERE pt.ProductId = '+IdSql(aProductId) + '             ' + //-
                '  AND pt.SalesCategoryId = '+IdSql(aSalesCategoryId) + ' ');
  try
    L := 0;
    while not Query.Eof do
    begin
      inc(L);
      SetLength( aTaxes,L);
      aTaxes[L - 1] := TEdiSalesDocLineTax.Create;
      aTaxes[L - 1].Code := Query.FieldByName('Code').asString;
      aTaxes[L - 1].Rate := Query.FieldByName('Rate').asInteger;
      aTaxes[L - 1].TaxId:= Query.FieldByName('Id').asInteger;
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

//------------------------------------------------------------------------------------------------------
// decode and check LIN segment
//------------------------------------------------------------------------------------------------------
procedure TEDIOrder.DecodeLIN;
var
  SalesDocRow : TEDISalesDocRow;
  Query : TGQuery;
begin
  if Assigned(LastRow) then
    ComputeTaxes;
  // create new row
  SalesDocRow := TEDISalesDocRow.Create;
  try
    // check row numbering
    inc(LastRowIndex);
    CurrentSegment.CheckValue( 1, 0, intToStr(LastRowIndex) );
    // check customer defined data
    if TariffId=0 then
      RaiseError ( 'InvalidTariff');
    if SalesCategoryId = 0 then
      RaiseError ( 'InvalidSalesCategory' );
    // find product
    SalesDocRow.ProductCode:= CurrentSegment.Value (3,0);
    Query := TGQuery.Create( DataModule1.db, //-
                 'SELECT p.id, p.name, p.salesunitid, pt.id as tariffid,            ' + //-
                 '       psa.id as salescategoryid, psa.salesaccountid,             ' + //-
                 '       u.code as unitcode, u.id as unitid,pt.price                ' + //-
                 'FROM Products p                                                   ' + //-
                 'LEFT JOIN ProductTariffs pt ON pt.productid=p.id                  ' + //-
                 '      AND pt.tariffid = ' + IdSql(TariffId)+'                     ' + //-
                 'LEFT JOIN ProductSalesAccounts psa ON psa.productid=p.id          ' + //-
                 '      AND psa.salescategoryid = ' + IdSql(SalesCategoryId) + '    ' + //-
                 'LEFT JOIN Units u ON u.id=p.salesunitid                           ' + //-
                 'WHERE p.code = '+StringSql(SalesDocRow.ProductCode) + '           ' + //-
                 ''
                 );
    try
      if Query.eof then
        RaiseError ( 'UnknownProductCode', [3,0,SalesDocRow.ProductCode] );
      SalesDocRow.ProductId := Query.FieldByName('id').asInteger;
      SalesDocRow.Description := Query.FieldByName('name').asString;
      SalesDocRow.UnitId := Query.FieldByName('salesunitid').asInteger;
      if Query.FieldByName('tariffid').asInteger = 0 then
        RaiseError ( 'TarifNotDefined', [SalesDocRow.ProductCode] );
      SalesDocRow.UnitPrice := Query.FieldByName('Price').asInteger;
      SalesDocRow.AccountId := Query.FieldByName('salesaccountid').asInteger;
      if SalesDocRow.AccountId = 0 then
        // default account id
        SalesDocRow.AccountId := DataModule1.Db.SelectSqlInteger( //-
              'SELECT DefaultSalesAccountId FROM salescategories WHERE id='+idsql(SalesCategoryId));
      if SalesDocRow.AccountId = 0 then
        RaiseError ( 'SalesCategoryNotDefined', [SalesDocRow.ProductCode] );
      FindTaxes ( SalesDocRow.ProductId, SalesCategoryId, SalesDocRow.Taxes );
      SalesDocRow.UnitId := Query.FieldByName('UnitId').AsInteger;
      if SalesDocRow.UnitId = 0 then
        RaiseError ( 'NoUnitForProduct', [SalesDocRow.ProductCode] );
      SalesDocRow.UnitCode := Query.FieldByName('UnitCode').AsString;
      if SalesDocRow.UnitCode = '' then
        RaiseError ( 'NoCodeForProductUnit', [SalesDocRow.ProductCode] );
      SalesDocRow.RowType:= 0;
    finally
      Query.Free;
    end;
    SetLength(Rows,LastRowIndex);
    Rows[LastRowIndex-1] := SalesDocRow;
    LastRow := SalesDocRow;
    LastSegmentRead := 'LIN';
  except
    SalesDocRow.Free;
    raise;
  end;
end;

procedure TEDIOrder.DecodeQTY;
var
  UnitCode: string;
  ProductId : TId;
begin
  if LastSegmentRead <> 'LIN' then
    RaiseError ( 'SegmentExpectedAfter', ['QTY','LIN'] );
  if CurrentSegment.Value (1,0) <> '21' then
    exit;
  UnitCode := CurrentSegment.Value (1,2);
  if UnitCode = '' then
    RaiseError ( 'UnitCodeExpected', [1,2] );
  ProductId := LastRow.ProductId;
  if ProductId = 0 then
    RaiseError ( 'QTYBeforeProduct' );
  if LastRow.UnitCode <> UnitCode then
    RaiseError ( 'UnitCodeNotMatching', [1,2,UnitCode,LastRow.UnitCode] );
  LastRow.Quantity:= CurrentSegment.ValueWord(1,1);
end;

procedure TEDIOrder.DecodePRI;
var
  Qualifier:string;
  Price_read:TAmount;
begin
  if LastSegmentRead <> 'LIN' then
    RaiseError ( 'SegmentExpectedAfter', ['PRI','LIN'] );
  if LastSegmentRead <> 'LIN' then
    RaiseError ( 'SegmentExpectedAfter', ['PRI','LIN'] );
  Qualifier := CurrentSegment.Value(1,0);
  if Qualifier = 'AAB' then
    begin
    // check the price for the tariff
    Price_read := CurrentSegment.ValueAmount (1,1);
    if Price_read < LastRow.UnitPrice then
      RaiseError ( 'UnitPriceTooLow', [LastRow.ProductCode,FormatAmount(Price_read),FormatAmount(LastRow.UnitPrice)] );
    LastRow.UnitPrice := Price_read;
    LastRow.UnitPriceFound:= True;
    end;
end;

procedure TEDIOrder.DecodeMOA;
var
  Qualifier:string;
  Price:TAmount;
begin
  if LastSegmentRead = 'LIN' then
  begin
    //MOA+203:0.00'
    Qualifier := CurrentSegment.Value(1,0);
    if Qualifier = '203' then
    begin
      Price := CurrentSegment.ValueAmount(1,1);
      LastRow.TotalPrice:=Price;
      LastRow.TotalPriceFound:= True;
      TotalTaxable := TotalTaxable + LastRow.TotalPrice;
    end;
  end
  else
    if LastSegmentRead = 'UNS' then
    begin
      // check message totals
      Qualifier := CurrentSegment.Value(1,0);
      if (Qualifier = '124') or (Qualifier = '125') or (Qualifier = '128') then
      begin
        Price := CurrentSegment.ValueAmount(1,1);
        if (Qualifier = '124') and (Price <> TotalTaxes) then
          RaiseError('InconsistentTotal', [FormatAmount(Price),FormatAmount(TotalTaxes)] );
        if (Qualifier = '125') and (Price <> TotalTaxable) then
          RaiseError('InconsistentTotal', [FormatAmount(Price),FormatAmount(TotalTaxable)] );
        if (Qualifier = '128') and (Price <> TotalTaxable+TotalTaxes) then
          RaiseError('InconsistentTotal', [FormatAmount(Price),FormatAmount(TotalTaxable+TotalTaxes)] );
      end;
    end;
end;

procedure TEDIOrder.DecodeTAX;
var
  Code:string;
  Rate:TAmount;
  I : integer;
  Ok : boolean;
begin
  if LastSegmentRead = 'LIN' then
    begin
    //TAX+7+VAT+++:::20.00'
    Code := CurrentSegment.Value(2,0);
    Rate := CurrentSegment.ValueAmount(5,3);
    ok := false;
    for I := 0 to Length(LastRow.Taxes)-1 do
      begin
      if LastRow.Taxes[I].Code = Code then
        begin
        LastRow.Taxes[I].Found := true;
        if LastRow.Taxes[I].Rate <> Rate then
          RaiseError('TaxCodeAndRateInconsistent', [Code,FormatAmount(LastRow.Taxes[I].Rate),FormatAmount(Rate)] );
        Ok := true;
        // LastRow.Taxes[I].Amount := (lastRow.TotalPrice * Rate) div 100;
        break;
        end;
      end;
      if not Ok then
        RaiseError('TaxCodeNotFoundForProduct', [Code,LastRow.productCode] );
    end;
end;

procedure TEDIOrder.ComputeTaxes;
var
  I : integer;
begin
  For I := 0 to Length(LastRow.Taxes)-1 do
    begin
    if not LastRow.Taxes[I].Found then
      RaiseError ( 'TaxNotspecified',  [LastRow.Taxes[I].Code] );
    LastRow.Taxes[I].Amount := Round(LastRow.Taxes[I].Rate * LastRow.TotalPrice /10000);
    TotalTaxes := TotalTaxes + LastRow.Taxes[I].Amount;
    end;
end;

procedure TEDIOrder.DecodeUNS;

begin
  if not LastRow.Quantity=0 then
    RaiseError( 'QuantityNotFound');
  if not LastRow.UnitPriceFound then
    RaiseError( 'UnitPriceNotFound');
  if not LastRow.TotalPriceFound then
    RaiseError( 'TotalPriceNotFound');
  if LastRow.Quantity * LastRow.UnitPrice <> LastRow.TotalPrice then
    RaiseError( 'TotalPriceNotConsistentWithUnitPriceAndQuantity', [FormatAmount(LastRow.TotalPrice), FormatAmount(LastRow.UnitPrice),                                                                   InttoStr(LastRow.Quantity)]);
  ComputeTaxes;
  LastSegmentRead := 'UNS';
end;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure TFormOrders.Launch(const aFilter: string);

begin
  if FormOrders = nil then
    Application.CreateForm(TFormOrders, FormOrders);

  FormOrders.SelectMode := False;
  FormOrders.DefineQuery( aFilter);
  FormOrders.Grid.OpenQuery;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormOrders)
  else
    FormOrders.ShowModal;
end;

{==============================================================

This form inherits from FormSalesDoc and must contain only
specific code for Orders

==============================================================}

procedure TFormOrders.BtnCopyClick(Sender: TObject);
begin
  Assert(QueryId.AsInteger > 0 );
  TFormSalesDocCopy.Launch(Self, QueryId.AsInteger, Order, False);
end;

//----------------------------------------------------------------------------
// Selected order changes
//----------------------------------------------------------------------------
procedure TFormOrders.DatasourceSalesDocsDataChange(Sender: TObject;
  Field: TField);
begin
  BtnCopy.Enabled := QueryId.AsInteger > 0;
end;

//----------------------------------------------------------------------------
// Double-click on a line
//----------------------------------------------------------------------------
procedure TFormOrders.GridDblClick(Sender: TObject);
begin
  ReturnKey;
end;

//----------------------------------------------------------------------------
//  When Return, select the current line
//----------------------------------------------------------------------------
procedure TFormOrders.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormOrders.NavButtonsClickAdd(Sender: TObject);
begin
  TFormOrder.Launch(0);
end;

//----------------------------------------------------------------------------
//   Delete a Order if not validated
//---------------------------------------------------------------------------
procedure TFormOrders.DeleteOrder;

begin
  if ConfirmationMessage('DeleteOrder', [], '') = mrNo then
    exit;

  // Delete document
  try
    DataModule1.Db.ExecSql('DELETE FROM SalesDocs WHERE Id = ' + QueryId.AsString);
    DataModule1.Db.Commit;
  except
    DataModule1.Db.Rollback;
    raise;
  end;
  Grid.OpenQuery;
end;

function TFormOrders.SalesDocType: TSalesDocType;

begin
  result := Order;
end;

function TFormOrders.SalesDocKeyName: string;
begin
  result := 'Order';
end;

function TFormOrders.ImportEdiFactDocument(const aFileName: TFileName): TId;
var
  Lines : TStringList;
  Order : TEDIOrder;
  I : integer;
begin
  Result :=0;
  Order := TEDIOrder.Create(aFileName,0);
  try
    Lines := TStringList.Create;
    try
      Lines.LoadFromFile ( aFileName );
      For I := 0 to Lines.Count-1 do
        Order.ReadLine ( Lines[I], I+1 );
    finally
      Lines.Free;
    end;
    try
      Order.Save;
      Result := Order.Id;
      Datamodule1.db.Commit;
    except
      Datamodule1.db.Rollback;
      raise;
    end;
  finally
    Order.Free;
  end;
end;

procedure TFormOrders.NavButtonsClickEdit(Sender: TObject);

begin
  TFormOrder.Launch(Query.FieldByName('Id').AsInteger);
end;


end.

