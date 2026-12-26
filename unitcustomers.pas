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
unit UnitCustomers;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes,
  SysUtils,
  DB,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  DBCtrls,
  Buttons,
  BufDataset,
  GDbGrid,
  GDbConnection,
  GDbConnectionBase,
  GNavbuttons,
  GForm,
  GPanel,
  UnitImport,
  UnitImportCommon;

type
  TCustomerRecord = record
    Id: integer;
    Name: string;
    AccountId: integer;
    AccountCode: string;
    GroupId: integer;
    GroupName: string;
    MainAddressId: integer;
    MainDeliveryAddressId: integer;
    MainContactId: integer;
    MainDeliveryContactId: integer;
    SalesCategoryId: integer;
    SalesCategoryName: string;
    LockedAccount: boolean;
    InvoicingSchedule: integer;
    TariffId: integer;
    TariffName: string;
    PaymentModeId: integer;
    PaymentModeName: string;
    QuotesLayoutId: integer;
    QuotesLayoutName: string;
    OrdersLayoutId: integer;
    OrdersLayoutName: string;
    DeliveryBillsLayoutId: integer;
    DeliveryBillsLayoutName: string;
    SalesInvoicesLayoutId: integer;
    SalesInvoicesLayoutName: string;
  end;

type
  { TFormCustomers }
  TFormCustomers = class(TGForm)
    DatasourceCustomers: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    PanelTop: TGPanel;
    QueryAccountCode: TStringField;
    QueryAccountId: TLongintField;
    QueryCity: TStringField;
    QueryFirstName: TStringField;
    QueryGroupId: TLongintField;
    QueryGroupName: TStringField;
    QueryId: TLongintField;
    QueryInvoicingSchedule: TSmallintField;
    QueryLastName: TStringField;
    QueryLockedAccount: TSmallintField;
    QueryMainAddressId: TLongintField;
    QueryMainContactId: TLongintField;
    QueryMainDeliveryAddressId: TLongintField;
    QueryMainDeliveryContactId: TLongintField;
    QueryMiddleName: TStringField;
    QueryName: TStringField;
    QueryOrdersLayoutId: TLongintField;
    QueryOrdersLayoutName: TStringField;
    QueryPaymentModeId: TLongintField;
    QueryPaymentModeName: TStringField;
    QueryPostCode: TStringField;
    QueryQuotesLayoutId: TLongintField;
    QueryQuotesLayoutName: TStringField;
    QuerySalesCategoryId: TLongintField;
    QuerySalesCategoryName: TStringField;
    QuerySalesInvoicesLayoutId: TLongintField;
    QuerySalesInvoicesLayoutName: TStringField;
    QueryTariffId: TLongintField;
    QueryTariffName: TStringField;
    QueryUpdateDate: TDateTimeField;
    procedure Btndeleteclick(Sender: TObject);
    procedure Btneditclick(Sender: TObject);
    procedure BtnNewClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Griddblclick(Sender: TObject);
    procedure QueryLayoutNameGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
  private
    procedure InitQuery;
  public
    SelectMode: boolean;
    procedure ReturnKey; override;
    class procedure Launch;
    class function Select(const aId: integer; out aCustomerRecord: TCustomerRecord;
      const aFilter: string = ''; const aAllAllowed: boolean = False): boolean;
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
  end;

var
  FormCustomers: TFormCustomers;

implementation

{$R *.lfm}

uses
  LCLType,
  GCommon,
  GTranslations,
  UnitDataModule,
  UnitCustomer,
  UnitReportLayouts,
  UnitCustomersBase
  ;

procedure TFormcustomers.BtnNewClick(Sender: TObject);

begin
  TFormCustomer.Launch(0);
  Grid.OpenQuery;
end;

procedure TFormCustomers.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Return Key or DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormCustomers.ReturnKey;
begin
  if SelectMode then
    ModalResult := mrOk
  else
    BtnEditClick(Self);
end;

procedure TFormCustomers.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

procedure TFormCustomers.QueryLayoutNameGetText(Sender: TField;
  var aText: string; DisplayText: boolean);

begin
  aText := LayoutNameDisplayed(Sender.AsString);
end;

procedure Tformcustomers.BtnEditClick(Sender: TObject);

begin
  TFormCustomer.Launch(Query.FieldByName('Id').AsInteger);
  Grid.OpenQuery;
end;

procedure Tformcustomers.BtnDeleteClick(Sender: TObject);

begin
  // Check no invoice for this customer
  if Datamodule1.Db.ExistingQuery( //-
     'SELECT 1 FROM SalesDocs WHERE CustomerId =' + IdSql(Query.FieldByName('Id').AsInteger)) then
    AbortMessage('CustomerInvoiced', []);

  if ConfirmationMessage('ConfirmDeleteCustomer', []) <> mrYes then
    abort;

  Datamodule1.Db.ExecSql('DELETE FROM Customers WHERE Id = ' +
    Query.FieldByName('Id').AsString);
  Datamodule1.Db.Commit;
  Grid.OpenQuery;
end;

procedure TFormCustomers.InitQuery;

begin
  Query.Active := False;
  Query.Sql.Text :=
    'SELECT C.Id, C.Name, AC.Id as AccountId, AC.Account as AccountCode,         ' + //-
    '  C.MainAddressId, C.MainDeliveryAddressId,C.MainContactId,                 ' + //-
    '  C.MainDeliveryContactId,CG.Id as GroupId,CG.Name as GroupName,            ' + //-
    '  SC.Id as SalesCategoryId,SC.Name as SalesCategoryName,                    ' + //-
    '  C.LockedAccount,C.InvoicingSchedule,TR.Id as TariffId,                    ' + //-
    '  TR.Name as TariffName,PM.Id as PaymentModeId,PM.Name as PaymentModeName,  ' + //-
    '  QRL.Id as QuotesLayoutId,QRL.LayoutName as QuotesLayoutName,              ' + //-
    '  IRL.Id as SalesInvoicesLayoutId,IRL.LayoutName as SalesInvoicesLayoutName,' + //-
    '  CA.PostCode,CA.City,CT.FirstName,CT.MiddleName,CT.LastName,C.UpdateDate,  ' + //-
    '  ORL.Id as OrdersLayoutId, ORL.LayoutName as OrdersLayoutName              ' + //-
    'FROM Customers C                                                            ' + //-
    'LEFT OUTER JOIN Accounts AC ON AC.Id=C.AccountId                            ' + //-
    'LEFT OUTER JOIN CustomerAddresses CA ON CA.Id=C.MainAddressId               ' + //-
    'LEFT OUTER JOIN Contacts CT ON CT.Id=C.MainContactId                        ' + //-
    'LEFT OUTER JOIN CustomerGroups CG ON CG.Id=C.GroupId                        ' + //-
    'LEFT OUTER JOIN SalesCategories SC ON SC.Id=C.SalesCategoryId               ' + //-
    'LEFT OUTER JOIN Tariffs TR ON TR.Id=C.TariffId                              ' + //-
    'LEFT OUTER JOIN PaymentModes PM ON PM.Id=C.PaymentModeId                    ' + //-
    'LEFT OUTER JOIN ReportLayouts QRL ON QRL.Id = C.QuoteLayoutId               ' + //-
    'LEFT OUTER JOIN ReportLayouts IRL ON IRL.Id = C.InvoiceLayoutId             ' + //-
    'LEFT OUTER JOIN ReportLayouts ORL ON ORL.Id = C.OrderLayoutId               ' + //-
    'ORDER BY C.Name,AC.Account';
end;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure Tformcustomers.Launch;

begin
  if FormCustomers = nil then
    Application.CreateForm(TFormCustomers, FormCustomers);
  FormCustomers.InitQuery;
  FormCustomers.SelectMode := False;
  FormCustomers.NavButtons.BtnSelect := False;
  FormCustomers.Grid.OpenQuery;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormCustomers)
  else
    FormCustomers.ShowModal;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormCustomers.Select(const aId: integer;
  out aCustomerRecord: TCustomerRecord; const aFilter: string = '';
  const aAllAllowed: boolean = False): boolean;

var
  R: word;

begin
  if FormCustomers = nil then
    Application.CreateForm(TFormCustomers, FormCustomers);
  FormCustomers.InitQuery;
  FormCustomers.Grid.MultiSelect := False;
  FormCustomers.SelectMode := True;
  FormCustomers.NavButtons.BtnSelect := True;
  FormCustomers.NavButtons.BtnNone := aAllAllowed;
  ReplaceWhereClause(FormCustomers.Query, aFilter);
  FormCustomers.Grid.OpenQuery;
  if aId > 0 then
    FormCustomers.Query.Locate('Id', aId, []);

  FormCustomers.ModalResult := mrCancel;
  R := FormCustomers.ShowModal;

  Result := R in [mrOk, mrAll];

  if R = mrOk then
  begin
    aCustomerRecord.Id := FormCustomers.QueryId.AsInteger;
    aCustomerRecord.Name := FormCustomers.QueryName.AsString;
    aCustomerRecord.GroupId := FormCustomers.QueryGroupId.AsInteger;
    aCustomerRecord.GroupName := FormCustomers.QueryGroupName.AsString;
    aCustomerRecord.AccountId := FormCustomers.QueryAccountId.AsInteger;
    aCustomerRecord.AccountCode := FormCustomers.QueryAccountCode.AsString;
    aCustomerRecord.MainAddressId := FormCustomers.QueryMainAddressId.AsInteger;
    aCustomerRecord.MainDeliveryAddressId :=
      FormCustomers.QueryMainDeliveryAddressId.AsInteger;
    aCustomerRecord.MainContactId := FormCustomers.QueryMainContactId.AsInteger;
    aCustomerRecord.MainDeliveryContactId :=
      FormCustomers.QueryMainDeliveryContactId.AsInteger;
    aCustomerRecord.SalesCategoryId := FormCustomers.QuerySalesCategoryId.AsInteger;
    aCustomerRecord.SalesCategoryName := FormCustomers.QuerySalesCategoryName.AsString;
    aCustomerRecord.LockedAccount := FormCustomers.QueryLockedAccount.AsBoolean;
    aCustomerRecord.InvoicingSchedule := FormCustomers.QueryInvoicingSchedule.AsInteger;
    aCustomerRecord.TariffId := FormCustomers.QueryTariffId.AsInteger;
    aCustomerRecord.TariffName := FormCustomers.QueryTariffName.AsString;
    aCustomerRecord.PaymentModeId := FormCustomers.QueryPaymentModeId.AsInteger;
    aCustomerRecord.PaymentModeName := FormCustomers.QueryPaymentModeName.AsString;
    aCustomerRecord.QuotesLayoutId := FormCustomers.QueryQuotesLayoutId.AsInteger;
    aCustomerRecord.QuotesLayoutName := FormCustomers.QueryQuotesLayoutName.AsString;
    aCustomerRecord.OrdersLayoutId := FormCustomers.QueryOrdersLayoutId.AsInteger;
    aCustomerRecord.OrdersLayoutName := FormCustomers.QueryOrdersLayoutName.AsString;
    aCustomerRecord.SalesInvoicesLayoutId :=
      FormCustomers.QuerySalesInvoicesLayoutId.AsInteger;
    aCustomerRecord.SalesInvoicesLayoutName :=
      FormCustomers.QuerySalesInvoicesLayoutName.AsString;
  end;

  if R = mrAll then
  begin
    aCustomerRecord.Id := 0;
    aCustomerRecord.Name := '';
    aCustomerRecord.GroupId := 0;
    aCustomerRecord.GroupName := '';
    aCustomerRecord.AccountId := 0;
    aCustomerRecord.AccountCode := '';
    aCustomerRecord.MainAddressId := 0;
    aCustomerRecord.MainDeliveryAddressId := 0;
    aCustomerRecord.MainContactId := 0;
    aCustomerRecord.MainDeliveryContactId := 0;
    aCustomerRecord.SalesCategoryId := 0;
    aCustomerRecord.SalesCategoryName := '';
    aCustomerRecord.LockedAccount := False;
    aCustomerRecord.InvoicingSchedule := 0;
    aCustomerRecord.TariffId := 0;
    aCustomerRecord.TariffName := '';
    aCustomerRecord.PaymentModeId := 0;
    aCustomerRecord.PaymentModeName := '';
    aCustomerRecord.QuotesLayoutId := 0;
    aCustomerRecord.QuotesLayoutName := '';
    aCustomerRecord.SalesInvoicesLayoutId := 0;
    aCustomerRecord.SalesInvoicesLayoutName := '';
    aCustomerRecord.OrdersLayoutId := 0;
    aCustomerRecord.OrdersLayoutName := '';
  end;
end;

{===================================== IMPORT ===============================}

//------------------------------------------------------------------------
//  Specific call to import Customers
//------------------------------------------------------------------------
class function TFormCustomers.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitCustomersBase.ImportDefinition, aParamFileName);
end;

end.
