//**********************************************************//
//    Copyright (c) 2010-2021 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitSalesDocCopy;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  FileUtil,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  LCLType,
  GCommon,
  GForm,
  GPanel,
  GCombobox,
  GButton,
  GDbConnection,
  GDbConnectionBase,
  UnitDataModule,
  UnitSalesDocsBase;

type

  { TFormSalesDocCopy }

  TFormSalesDocCopy = class(TGForm)
    BtnCopy: TGButton;
    CbxDestination: TGComboBox;
    PanelBottom: TGPanel;
    procedure CbxDestinationKeyDown(Sender: TObject; var Key: word;
      Shift: TShiftState);
    procedure FormCreate(Sender: TObject);
  private
    procedure CopyDoc(const aParentForm: TGForm; const aIdSource: TId;
      const aSourceType, aDestinType: TSalesDocType);
    function CopyLine(aSourceDocType, aDestinDocType: TSalesDocType;
      aSourceLineId, aDestinDocId, aNewSuppDocId: TId): TId;
    procedure Display;
    { private declarations }
  public
    { public declarations }
    class function Launch(const aParentForm: TGForm; const aIdSource: TId;
      const aSourceType: TSalesDocType; const aCreditNote: boolean = False): boolean;
    procedure Translate; override;
  end;

var
  FormSalesDocCopy: TFormSalesDocCopy;

implementation

uses GTranslations, GTable, UnitQuote, UnitOrder, UnitDeliveryBill, UnitSalesInvoice;

{$R *.lfm}

{ TFormSalesDocCopy }

procedure TFormSalesDocCopy.Translate;

var
  I: integer;

begin
  inherited;
  for I := 0 to CbxDestination.Items.Count - 1 do
    CbxDestination.Items[I] := SalesDocTypeLabel(TSalesDocType(StrToIntDef(CbxDestination.ItemCode(I),0)));
end;

procedure TFormSalesDocCopy.Display;

begin
  Translate;
end;

procedure TFormSalesDocCopy.CbxDestinationKeyDown(Sender: TObject;
  var Key: word; Shift: TShiftState);
begin
  if key = VK_F4 then
    key := 0;
end;

procedure TFormSalesDocCopy.FormCreate(Sender: TObject);

begin
  CbxDestination.AddItem('', SalesDocTypeSql(Quote));
  CbxDestination.AddItem('', SalesDocTypeSql(Order));
  CbxDestination.AddItem('', SalesDocTypeSql(DeliveryBill));
  CbxDestination.AddItem('', SalesDocTypeSql(SalesInvoice));
  CbxDestination.ItemIndex := 0;
end;

function TFormSalesDocCopy.CopyLine(aSourceDocType, aDestinDocType: TSalesDocType;
  aSourceLineId, aDestinDocId, aNewSuppDocId: TId): TId;

var
  I: integer;
  FieldName, FieldListSource, FieldListDestin: string;
  TableSource, TableDestin: TGTable;

begin
  // Copy standard fields for the line in SalesDocLines
  DataModule1.Db.ExecSql( //-
    'INSERT INTO SalesDocsLines                           ' + //-
    '  ( DocId,OrderNum,RowType,Quantity,Unitid,ProductId,' + //-
    '   Description,Description2,AccountId,UnitPrice,     ' + //-
    '   WareHouseId,UpdateDate,UpdateUser )               ' + //-
    'SELECT                                               ' + //-
    IdSql(aDestinDocId) + ',                              ' + //-
    'OrderNum,RowType,Quantity,Unitid,ProductId,          ' + //-
    'Description,Description2,AccountId,UnitPrice,        ' + //-
    'WareHouseId,NOW(),CURRENT_USER()                     ' + //-
    'FROM SalesDocsLines                                  ' + //-
    'WHERE Id = ' + IdSql(aSourceLineId));
  Result := DataModule1.Db.LastInsertedId('SalesDocsLines');

  TableSource := SalesDocTypeLinesTable(aSourceDocType);
  TableDestin := SalesDocTypeLinesTable(aDestinDocType);

  // find specific fields
  FieldListSource := '';
  FieldListDestin := '';
  if Assigned(TableSource) and Assigned(TableDestin) then
  begin
    for I := 0 to TableDestin.Fields.Count - 1 do
    begin
      FieldName := TableDestin.Fields[I].FieldName;
      if (FieldName <> 'Id') and (FieldName <> 'DocId') and
        (FieldName <> 'DocLineId') and (FieldName <> 'UpdateDate') and
        (FieldName <> 'UpdateUser') then
      begin
        FieldListDestin += ',' + FieldName;
        if Assigned(TableSource.FindField(FieldName)) then
          FieldListSource += ',' + FieldName
        else
          FieldListSource += ', NULL';
      end;
    end;
  end;

  if FieldListSource <> '' then
  begin
    // copy same fields in source and destin specific tables
    FieldListSource := copy(FieldListSource, 2, Length(FieldListSource) - 1);
    FieldListDestin := copy(FieldListDestin, 2, Length(FieldListDestin) - 1);
    DataModule1.Db.ExecSql( //-
      'INSERT INTO ' + TableDestin.TableName + '                     ' + //-
      '  ( DocLineId,' + FieldListDestin + ',UpdateDate,UpdateUser ) ' + //-
      'SELECT                                                        ' + //-
      IdSql(Result) + ',' + FieldListSource + ',NOW(),CURRENT_USER() ' + //-
      'FROM ' + TableSource.TableName + '                            ' + //-
      'WHERE DocLineId = ' + IdSql(aSourceLineId));
  end;

end;

procedure TFormSalesDocCopy.CopyDoc(const aParentForm: TGForm;
  const aIdSource: TId; const aSourceType, aDestinType: TSalesDocType);

var
  NewDocId, NewSuppDocId, NewLineId: TId;
  Query: TGQuery;

begin
  // Close current form
  Close;

  // any changes are now committed
  if DataModule1.Db.InTransaction then
    DataModule1.Db.Commit;

  // we start a new transaction, rollbacked later
  try
    // Copy Header
    DataModule1.Db.ExecSql( //-
      'INSERT INTO SalesDocs                                             ' + //-
      '( DocDate,DocType,DocCode,CustomerAccountId,CustomerId,           ' + //-
      '  CustomerName,InvoiceEdiCode,InvoiceContactName,InvoiceAddress1, ' + //-
      '  InvoiceAddress2,InvoiceCity,InvoicePostCode,InvoiceCountryId,   ' + //-
      '  TariffId,CategoryId,PaymentModeId,AreaId,DeliveryContactName,   ' + //-
      '  DeliveryAddressId,DeliveryEdiCode,                              ' + //-
      '  DeliveryAddress1,DeliveryAddress2,DeliveryCity,DeliveryPostCode,' + //-
      '  DeliveryCountryId,LayoutId,ExternalReference,EdiChrono,EdiDate, ' + //-
      '  DocNumber,Validated,UpdateDate,UpdateUser )                     ' + //-
      'SELECT                                                            ' + //-
      DateSql(Now) + ',' + SalesDocTypeSql(aDestinType) + ',NULL,        ' + //-
      'CustomerAccountId,CustomerId,                                     ' + //-
      'CustomerName,InvoiceEdiCode,InvoiceContactName,InvoiceAddress1,   ' + //-
      'InvoiceAddress2,InvoiceCity,InvoicePostCode,InvoiceCountryId,     ' + //-
      'TariffId,CategoryId,PaymentModeId,AreaId,DeliveryContactName,     ' + //-
      'DeliveryAddressId,DeliveryEdiCode,                                ' + //-
      'DeliveryAddress1,DeliveryAddress2,DeliveryCity,DeliveryPostCode,  ' + //-
      'DeliveryCountryId,LayoutId,ExternalReference,NULL,NULL,NULL,0,    ' + //-
      'NOW(),CURRENT_USER()                                              ' + //-
      'FROM SalesDocs                                                    ' + //-
      'WHERE Id = ' + IdSql(aIdSource));
    NewDocId := DataModule1.Db.LastInsertedId('SalesDocs');

    NewSuppDocId := 0;

    Query := TGQuery.Create(Datamodule1.Db, //-
      'SELECT Id                        ' + //-
      'FROM SalesDocsLines              ' + //-
      'WHERE DocId = ' + IdSql(aIdSource));
    try
      while not Query.EOF do
      begin
        NewLineId := CopyLine(aSourceType, aDestinType,
          Query.Fields[0].AsInteger, NewDocId, NewSuppDocId);

        // Copy Taxes for the line
        DataModule1.Db.ExecSql( //-
          'INSERT INTO SalesDocsLinesTaxes                       ' + //-
          '  ( LineId,TaxId,Amount,UpdateDate,UpdateUser)        ' + //-
          'SELECT                                                ' + //-
          IdSql(NewLineId) + ',TaxId,Amount,NOW(),CURRENT_USER() ' + //-
          'FROM SalesDocsLinesTaxes           ' + //-
          'WHERE LineId = ' + Query.Fields[0].AsString);

        Query.Next;
      end;
    finally
      Query.Free;
    end;

    // Show destination form (Display data created above, Rollback, and wait for Save or Validate)
    case aDestinType of
      Quote: TFormQuote.Launch(NewDocId, False, True);
      Order: TFormOrder.Launch(NewDocId, True);
      DeliveryBill: TFormDeliveryBill.Launch(NewDocId, True);
      SalesInvoice: TFormSalesInvoice.Launch(Self, NewDocId, False, True);
      else
        raise Exception.Create('Invalid destin !');
    end;

  except
    DataModule1.Db.Rollback;
    raise;
  end;
end;

class function TFormSalesDocCopy.Launch(const aParentForm: TGForm;
  const aIdSource: TId; const aSourceType: TSalesDocType;
  const aCreditNote: boolean = False): boolean;

begin
  if FormSalesDocCopy = nil then
    Application.CreateForm(TFormSalesDocCopy, FormSalesDocCopy);
  FormSalesDocCopy.Display;
  Result := FormSalesDocCopy.ShowModal = mrOk;
  if Result then
  begin
    FormSalesDocCopy.CopyDoc(aParentForm, aIdSource, aSourceType,
      TSalesDocType(StrToInt(FormSalesDocCopy.CbxDestination.ItemIndexCode) - 1));
  end;
end;

end.
