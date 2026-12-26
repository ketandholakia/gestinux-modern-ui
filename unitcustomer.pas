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
unit UnitCustomer;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  Fileutil,
  Lresources,
  Forms,
  Graphics,
  Dialogs,
  ComCtrls,
  ExtCtrls,
  DBCtrls,
  Buttons,
  DBGrids,
  Grids,
  GCommon,
  Gedit,
  GEditButton,
  GDbGrid,
  GDbConnection,
  GCheckBox,
  GComboBox,
  GButton,
  GForm,
  GPagecontrol,
  GPanel,
  GDateEdit,
  UnitAccountingReports;

type

   { TFormCustomer }

   TFormCustomer = class(TGForm)
    BtnAccounting: TGButton;
    BtnDeleteAddress: TGButton;
    BtnDeleteContact: TGButton;
    BtnEditAddress: TGButton;
    BtnEditContact: TGButton;
    BtnNewAddress: TGButton;
    BtnNewContact: TGButton;
    BtnOk: TGButton;
    BtnSelectTitle: TGButton;
    BtnCancel: TGButton;
    DatasourceAccounting: TDataSource;
    EditAccount: TGEditButton;
    EditAccountingPeriod: TGPeriodEdit;
    EditBalance: TGEdit;
    EditCustomerEdiCode: TGEdit;
    EditGroup: TGEditButton;
    EditInvoicingSchedule: TGComboBox;
    EditLockedAccount: TGCheckBox;
    EditName: TGEdit;
    DatasourceContacts: TDatasource;
    DatasourceAddresses: TDatasource;
    EditQuoteLayout: TGEditButton;
    EditOrderLayout: TGEditButton;
    EditDeliveryBillLayout: TGEditButton;
    EditInvoiceLayout: TGEditButton;
    EditPaymentMode: TGEditButton;
    EditRecipientEdiCode: TGEdit;
    EditSalesCategory: TGEditButton;
    EditTariff: TGEditButton;
    EntryPanelEdi: TGEntryPanel;
    GridAccounting: TGDbGrid;
    GridAddresses: TGDbGrid;
    GridContacts: TGDbGrid;
    PageControl: TGPageControl;
    PanelAccounting: TGPanel;
    PanelAddress: TGPanel;
    PanelAddress1: TGPanel;
    EntryPanel: TGEntryPanel;
    PanelSales: TGPanel;
    QueryAccounting: TGQuery;
    QueryAccountingAmount: TFloatField;
    QueryAccountingId: TLongintField;
    QueryAccountingJournal: TStringField;
    QueryAccountingMatched: TFloatField;
    QueryAccountingMoveDate: TDateField;
    QueryAccountingMoveText: TStringField;
    QueryAccountingReconciliationString: TStringField;
    QueryAccountingReference: TStringField;
    QueryAccountingSalesDocId: TLongintField;
    QueryAddresses: TGQuery;
    QueryAddressesAddress1: TStringField;
    QueryAddressesAddress2: TStringField;
    QueryAddressesAreaId: TLongintField;
    QueryAddressesAreaName: TStringField;
    QueryAddressesCity: TStringField;
    QueryAddressesCountryId: TLongintField;
    QueryAddressesCountryName: TStringField;
    QueryAddressesId: TLongintField;
    QueryAddressesMainAddressId: TLongintField;
    QueryAddressesMainDeliveryAddressId: TLongintField;
    QueryAddressesPostCode: TStringField;
    LabelTitleName: TDBText;
    PanelBottom: TGPanel;
    QueryContacts: TGQuery;
    QueryContactsContactFunction: TStringField;
    QueryContactsContactId: TLongintField;
    QueryContactsContactTitleId: TLongintField;
    QueryContactsContactTitleName: TStringField;
    QueryContactsCustomerId: TLongintField;
    QueryContactsEmail: TStringField;
    QueryContactsFax: TStringField;
    QueryContactsFirstName: TStringField;
    QueryContactsId: TLongintField;
    QueryContactsLastName: TStringField;
    QueryContactsMainContactId: TLongintField;
    QueryContactsMainDeliveryContactId: TLongintField;
    QueryContactsMiddleName: TStringField;
    QueryContactsMobilePhone: TStringField;
    QueryContactsPhone: TStringField;
    SplitterContacts: TSplitter;
    TabSheetEDI: TTabSheet;
    TabSheetAccounting: TTabSheet;
    TabSheetAddresses: TTabSheet;
    TabSheetContacts: TTabSheet;
    TabSheetSales: TTabSheet;
    procedure BtnDeleteAddressClick(Sender: TObject);
    procedure BtnDeleteContactclick(Sender: TObject);
    procedure BtnEditAddressClick(Sender: TObject);
    procedure BtnEditContactClick(Sender: TObject);
    procedure BtnNewAddressClick(Sender: TObject);
    procedure BtnNewContactClick(Sender: TObject);
    procedure BtnOkClick(Sender: TObject);
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnSelectAccountClick(Sender: TObject);
    procedure BtnSelectGroupClick(Sender: TObject);
    procedure BtnSelectPaymentModeClick(Sender: TObject);
    procedure Btnselectsalescategoryclick(Sender: TObject);
    procedure Btnselecttariffclick(Sender: TObject);
    procedure BtnAccountingClick(Sender: TObject);
    procedure DatasourceAccountingDataChange(Sender: TObject; Field: TField);
    procedure EditAccountingPeriodChange(Sender: TObject);
    procedure EditGroupChange(Sender: TObject);
    procedure EditLayoutButtonClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure GridAccountingDblClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var Canclose: boolean);
    procedure FormShow(Sender: TObject);
    procedure GridAddressesPrepareCanvas(Sender: TObject; Datacol: integer;
      Column: Tcolumn; Astate: Tgriddrawstate);
    procedure Gridcontactspreparecanvas(Sender: TObject; Datacol: integer;
      Column: Tcolumn; Astate: Tgriddrawstate);
    procedure QueryAccountingAmountGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
    procedure TabSheetAccountingShow(Sender: TObject);
  private
    DefaultLayoutText: string;
    procedure Btnselectlayoutclick(Sender: TObject);
    procedure DisplayAddresses(const aCustomerId: TId);
    procedure DisplayContacts(const aCustomerId: TId);
    procedure Display(const aCustomerId: TId);
    procedure GenerateAccount(const aEditAccount: TGeditButton);
    procedure SetModified(const State: boolean);
    procedure ProcessDefaultLayout(const aEdit: TGEditButton);
  public
    GroupId: TId;
    CountryCode: string;
    ContactTitleId: TId;
    AreaId: TId;
    MainAddressId: TId;
    MainDeliveryAddressId: TId;
    ContactId: TId;
    Modified: boolean;
    procedure Translate; override;
    class procedure Launch(const aCustomerId: TId);
  end;

var
  FormCustomer: TFormCustomer;

implementation

{$R *.lfm}

uses
  System.UITypes,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDataModule,
  UnitAccounts,
  UnitAccountsBase,
  UnitCustomerGroups,
  UnitTariffs,
  UnitSalesCategories,
  UnitPaymentModes,
  UnitCustomerAddress,
  UnitCustomerContact,
  UnitReportLayoutsBase,
  UnitReportLayouts,
  UnitSalesInvoice,
  UnitEdi;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure TFormCustomer.Launch(const aCustomerId: TId);

begin
  if FormCustomer = nil then
    Application.CreateForm(TFormCustomer, FormCustomer);
  FormCustomer.Display(aCustomerId);
  FormCustomer.ActiveControl := FormCustomer.EditName;
  FormCustomer.ShowModal;
end;

{ TFormCustomer }

//----------------------------------------------------------------------------
//   Use special style to show main addresses
//----------------------------------------------------------------------------
procedure TFormCustomer.GridAddressesPrepareCanvas(Sender: TObject;
  Datacol: integer; Column: Tcolumn; Astate: Tgriddrawstate);

begin
  if QueryAddresses.FieldByName('Id').AsInteger = QueryAddresses.FieldByName('MainAddressId').AsInteger then
    GridAddresses.Canvas.Font.Style := GridAddresses.Canvas.Font.Style + [fsBold]
  else
    GridAddresses.Canvas.Font.Style := GridAddresses.Canvas.Font.Style - [fsBold];

  if QueryAddresses.FieldByName('Id').AsInteger = QueryAddresses.FieldByName('MainDeliveryAddressId').AsInteger then
    GridAddresses.Canvas.Font.Style := GridAddresses.Canvas.Font.Style + [fsItalic]
  else
    GridAddresses.Canvas.Font.Style := GridAddresses.Canvas.Font.Style - [fsItalic];
end;

//----------------------------------------------------------------------------
//   Use special type to show main contacts
//----------------------------------------------------------------------------
procedure TFormCustomer.Gridcontactspreparecanvas(Sender: TObject;
  Datacol: integer; Column: Tcolumn; Astate: Tgriddrawstate);

begin
  if QueryContacts.FieldByName('MainContactId').AsInteger =
    QueryContacts.FieldByName('ContactId').AsInteger then
    GridContacts.Canvas.Font.Style := GridContacts.Canvas.Font.Style + [fsBold]
  else
    GridContacts.Canvas.Font.Style := GridContacts.Canvas.Font.Style - [fsBold];

  if QueryContacts.FieldByName('MainDeliveryContactId').AsInteger =
    QueryContacts.FieldByName('ContactId').AsInteger then
    GridContacts.Canvas.Font.Style := GridContacts.Canvas.Font.Style + [fsItalic]
  else
    GridContacts.Canvas.Font.Style := GridContacts.Canvas.Font.Style - [fsItalic];
end;

procedure TFormCustomer.QueryAccountingAmountGetText(Sender: TField;
  var aText: string; DisplayText: boolean);

begin
  aText := FormatAmount(QueryAccountingAmount.AsInteger);
end;

//----------------------------------------------------------------------------------
//   Display Accounting TabSheet for the first time
//----------------------------------------------------------------------------------
procedure TFormCustomer.TabSheetAccountingShow(Sender: TObject);
begin
  if not QueryAccounting.Active then
    BtnAccounting.Click;
end;

//------------------------------------------------------------------------------------------------
//  Select a Layout in database
//------------------------------------------------------------------------------------------------
procedure TFormCustomer.Btnselectlayoutclick(Sender: TObject);

begin
  TFormReportLayouts.Select('SalesInvoice', TGEditButton(Sender), False, nil);
  ProcessDefaultLayout(TGEditButton(Sender));
end;

procedure TFormCustomer.FormShow(Sender: TObject);

begin
  EditName.SetFocus;
end;

//----------------------------------------------------------------------------
//   Find and create a new account code for this customer
//----------------------------------------------------------------------------
procedure TFormCustomer.GenerateAccount(const aEditAccount: TGeditButton);

var
  Account1, Account2, Account3: string;
  L, Num: integer;

begin
  if FormCustomer.EditAccount.Id <> 0 then
    exit;

  // find customer header account code
  Account1 := Datamodule1.Db.SelectSql(
    'SELECT MAX(Account) FROM Accounts WHERE Header = ' + IntToStr(Header_customers));
  if Length(Account1) < 4 then
    AbortMessage('NoAccountWithHeaderCustomers', []);

  // Count and remove trailing zeroes
  L := Length(Account1);
  while (L > 3) and (Account1[L] = '0') do
  begin
    Dec(L);
    Account1 := copy(Account1, 1, L);
  end;

  // last used account containing header account
  Account2 := Datamodule1.Db.SelectSql('SELECT MAX(Account) FROM Accounts' +
    ' WHERE Header IN (' + IntToStr(Header_regular) + ',' +
    IntToStr(Header_customers) + ') ' + ' AND Account LIKE ' +
    StringSql(Account1 + '%'));
  Assert(Account2 <> '');

  // get last number used
  Num := StrToIntDef(Copy(Account2, Length(Account1) + 1, Length(Account2) -
    Length(Account1)), -1);

  if Length(IntToStr(Num + 1)) > L then
    AbortMessage('NoAvailableCustomerAccount', []);

  Account3 := IntToStr(Num + 1);
  while Length(Account3) < Length(Account2) - Length(Account1) do
    Account3 := '0' + Account3;
  Account3 := Account1 + Account3;

  // create this new account
  aEditAccount.Id := Datamodule1.Db.Insertsql('Accounts',
    'Account,Reconciliation,ANouveau,Name,Header', Account3 +
    ',1,1,' + StringSql(FormCustomer.EditName.Text) + ',' +
    IntToStr(Header_regular), 'Id');

  // display this account
  aEditAccount.Text := Account3;
end;

//----------------------------------------------------------------------------
//   Save customer
//----------------------------------------------------------------------------
procedure TFormCustomer.BtnSaveClick(Sender: TObject);

begin
  ModalResult := mrNone;

  // Check entries
  if Trim(EditName.Text) = EmptyString then
    AbortMessage('CustomerNameRequired', []);

  DefaultEDISeparators;
  if not UnbEdiCodeValid(EditRecipientEDICode.Text) then
    begin
    PageControl.ActivePage := TabSheetEDI;
    EditRecipientEDICode.SetFocus;
    AbortMessage('InvalidRecipientEDICode', [EDIItmSep] );
    end;

  if not AddressEDICodeValid(EditCustomerEdiCode.Text) then
    begin
    PageControl.ActivePage := TabSheetEDI;
    EditCustomerEdiCode.SetFocus;
    AbortMessage('InvalidCustomerEdiCode', [EDIItmSep] );
    end;

  try
    GenerateAccount(EditAccount);
    EntryPanel.SaveToTable;
    TabSheetAddresses.Enabled := True;
    TabSheetContacts.Enabled := True;
    DataModule1.Db.Commit;
    SetModified(False);
    ModalResult := mrOk;
  except
    DataModule1.Db.Rollback;
    raise;
  end;
end;

procedure TFormCustomer.BtnNewAddressclick(Sender: TObject);

begin
  if TFormCustomerAddress.Launch(EntryPanel.Id, 0) then
  begin
    MainAddressId := FormCustomerAddress.MainAddressId;
    MainDeliveryAddressId := FormCustomerAddress.MainDeliveryAddressId;
    DisplayAddresses(EntryPanel.Id);
    SetModified(Modified or FormCustomerAddress.Confirmed);
  end;
end;

procedure TFormCustomer.BtnNewContactclick(Sender: TObject);

begin
  if TFormCustomerContact.Launch(EntryPanel.Id, 0) then
  begin
    DisplayContacts(EntryPanel.Id);
    SetModified(Modified);
  end;
end;

procedure TFormCustomer.BtnOkClick(Sender: TObject);
begin
  if Modified then
    BtnSaveClick(Self);
  Datamodule1.Db.Commit;
end;

procedure TFormCustomer.BtnDeleteContactclick(Sender: TObject);

begin
  DeleteContact(Self, EntryPanel.Id, QueryContacts.FieldByName('ContactId').AsInteger,
    QueryContacts.FieldByName('MainContactId').AsInteger,
    QueryContacts.FieldByName('MainDeliveryContactId').AsInteger);
  DisplayContacts(EntryPanel.Id);
end;

procedure TFormCustomer.BtnEditAddressClick(Sender: TObject);

begin
  TFormCustomerAddress.Launch(EntryPanel.Id, QueryAddresses.Fields[0].AsInteger);
  SetModified(Modified or FormCustomerAddress.Confirmed);
  MainAddressId := FormCustomerAddress.MainAddressId;
  MainDeliveryAddressId := FormCustomerAddress.MainDeliveryAddressId;
  DisplayAddresses(EntryPanel.Id);
end;

procedure TFormCustomer.BtnEditContactClick(Sender: TObject);

begin
  TFormCustomerContact.Launch(EntryPanel.Id,
    QueryContacts.FieldByName('ContactId').AsInteger);
  DisplayContacts(EntryPanel.Id);
  SetModified(Modified);
end;

procedure TFormCustomer.BtnDeleteAddressClick(Sender: TObject);

begin
  DeleteAddress(Self, EntryPanel.Id, QueryAddresses.FieldByName('Id').AsInteger,
    MainAddressId, MainDeliveryAddressId);
  DisplayAddresses(EntryPanel.Id);
end;

procedure TFormCustomer.BtnSelectAccountClick(Sender: TObject);

begin
  TFormAccounts.Select(EditAccount);
end;

procedure TFormCustomer.BtnSelectGroupClick(Sender: TObject);

begin
  TFormCustomerGroups.Select(EditGroup, GroupId);
end;

procedure TFormCustomer.BtnSelectPaymentModeClick(Sender: TObject);

begin
  TFormPaymentModes.Select(EditPaymentMode, True);
end;

procedure TFormCustomer.Btnselectsalescategoryclick(Sender: TObject);

begin
  TFormSalesCategories.Select(EditSalesCategory, True);
end;

procedure TFormCustomer.Btnselecttariffclick(Sender: TObject);

begin
  TFormTariffs.Select(EditTariff);
end;

procedure TFormCustomer.BtnAccountingClick(Sender: TObject);

var
  Sql, WhereClause: string;

begin
  EditAccountingPeriod.Validate;

  Sql :=
    'SELECT ML.Id, M.MoveDate, J.Code as Journal,               ' + //-
    '       M.MoveText, ML.Amount, RE.ReconciliationString,     ' + //-
    '       COALESCE(BSML.Id,0)/COALESCE(BSML.Id,1) as Matched, ' + //-
    '       SIM.SalesDocId,                                     ' + //-
    '       CDP.Reference                                       ' + //-
    'FROM Moves M                                               ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id              ' + //-
    'INNER JOIN Journals J ON J.Id = M.JournalId                ' + //-
    'INNER JOIN Accounts AC ON AC.Id=ML.AccountId               ' + //-
    'LEFT JOIN Reconciliations RE ON RE.MoveLineId=ML.Id        ' + //-
    'LEFT JOIN BankStatementsMoveLines BSML                     ' + //-
    '             ON BSML.MoveLineId=ML.Id                      ' + //-
    'LEFT JOIN SalesInvoicesMoves SIM ON SIM.MoveId = M.Id      ' + //-
    'LEFT JOIN CustomerDuesPayments CDP ON CDP.MoveLineId=ML.Id ';

  WhereClause := 'WHERE ML.AccountId = ' + IdSql(EditAccount.Id);

  // start date
  if EditAccountingPeriod.StartText <> '' then
    WhereClause := AddWhereClause(WhereClause, 'M.MoveDate >= ' +
      DateSql(EditAccountingPeriod.StartDate));

  // end date
  if EditAccountingPeriod.EndText <> '' then
    WhereClause := AddWhereClause(WhereClause, 'M.MoveDate <= ' +
      DateSql(EditAccountingPeriod.EndDate));

  WhereClause += GetANouveauToExclude(EditAccountingPeriod.StartDate,
    EditAccountingPeriod.EndDate);

  QueryAccounting.Active := False;
  QueryAccounting.SQL.Text := Sql + WhereClause +
    ' ORDER BY M.MoveDate desc, ML.MoveNumber desc';
  QueryAccounting.Active := True;
end;

//--------------------------------------------------------------------------
//  Refresh balance
//--------------------------------------------------------------------------
procedure TFormCustomer.DatasourceAccountingDataChange(Sender: TObject; Field: TField);

var
  Query: TGQuery;
  WhereClause: string;

begin
  if QueryAccountingId.AsString = '' then
    EditBalance.Clear
  else
  begin
    WhereClause := 'WHERE ML.AccountId = ' + IdSql(EditAccount.Id) + '    ' + //-
      '  AND ML.Id <= ' + QueryAccountingId.AsString;

    // start date
    if EditAccountingPeriod.StartText <> '' then
      WhereClause := AddWhereClause(WhereClause, 'M.MoveDate >= ' +
        DateSql(EditAccountingPeriod.StartDate));

    // end date
    if EditAccountingPeriod.EndText <> '' then
      WhereClause := AddWhereClause(WhereClause, 'M.MoveDate <= ' +
        DateSql(EditAccountingPeriod.EndDate));

    WhereClause += GetANouveauToExclude(EditAccountingPeriod.StartDate,
      EditAccountingPeriod.EndDate);

    Query := TGQuery.Create(Datamodule1.Db, //-
      'SELECT SUM(ML.Amount)                                  ' + //-
      'FROM Moves M                                           ' + //-
      'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id          ' + //-
      'INNER JOIN Accounts AC ON AC.Id=ML.AccountId           ' + //-
      WhereClause);
    try
      EditBalance.Text := FormatAmount(Query.Fields[0].AsInteger);
    finally
      Query.Free;
    end;
  end;
end;

procedure TFormCustomer.EditAccountingPeriodChange(Sender: TObject);
begin
  QueryAccounting.Active := False;
  EditBalance.Clear;
end;

procedure TFormCustomer.EditGroupChange(Sender: TObject);

begin
  EditGroup.Font.Color := Datamodule1.Db.SelectSqlInteger(
    'SELECT Color FROM CustomerGroups WHERE Id=' + IdSql(EditGroup.Id));
  EditChange(Sender);
end;

procedure TFormCustomer.EditLayoutButtonClick(Sender: TObject);
begin
  TFormReportLayouts.Select('SalesDoc', TGEditButton(Sender), False, nil);
  ProcessDefaultLayout(TGEditButton(Sender));
end;

procedure TFormCustomer.FormCreate(Sender: TObject);

begin
  EditInvoicingSchedule.AddItem('', '0');
  EditInvoicingSchedule.AddItem('', '1');
  EditInvoicingSchedule.AddItem('', '2');
  EditInvoicingSchedule.AddItem('', '3');
  EditInvoicingSchedule.AddItem('', '4');
  EditInvoicingSchedule.Translate;
end;

//--------------------------------------------------------------------------
//  Show invoice
//--------------------------------------------------------------------------
procedure TFormCustomer.GridAccountingDblClick(Sender: TObject);

begin
  if not QueryAccounting.FieldByName('SalesDocId').IsNull then
    TFormSalesInvoice.Launch(
      Self, QueryAccounting.FieldByName('SalesDocId').AsInteger);
end;

procedure TFormCustomer.EditChange(Sender: TObject);

begin
  SetModified(True);
end;

//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormCustomer.FormCloseQuery(Sender: TObject; var Canclose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  QueryAccounting.Close;
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

//------------------------------------------------------------------------
//  Activate buttons
//------------------------------------------------------------------------
procedure TFormCustomer.SetModified(const State: boolean);

begin
  Modified := State;
  BtnOk.Enabled := Modified;
  BtnCancel.Enabled := Modified;
end;

procedure TFormCustomer.ProcessDefaultLayout(const aEdit: TGEditButton);
begin
  // translate the default text
  if TGEditButton(aEdit).Text = DEFAULT_LAYOUT then
    TGEditButton(aEdit).Text := DefaultLayoutText;
  // to allow dynamic translation
  if TGEditButton(aEdit).Text = DefaultLayoutText then
    aEdit.Tag := 1
  else
    aEdit.Tag := 0;
end;

//------------------------------------------------------------------------
//  Specific translation
//------------------------------------------------------------------------
procedure TFormCustomer.Translate;
begin
  inherited Translate;
  // To translate the layout name when it is the default one
  DefaultLayoutText := TranslateDefaultLayoutName;
  if EditQuoteLayout.Tag = 1 then
    EditQuoteLayout.Text := DefaultLayoutText;
  if EditOrderLayout.Tag = 1 then
    EditOrderLayout.Text := DefaultLayoutText;
  if EditDeliveryBillLayout.Tag = 1 then
   EditDeliveryBillLayout.Text := DefaultLayoutText;
  if EditInvoiceLayout.Tag = 1 then
    EditInvoiceLayout.Text := DefaultLayoutText;
end;

//------------------------------------------------------------------------
//  Display all customer addresses
//------------------------------------------------------------------------
procedure TFormCustomer.DisplayAddresses(const aCustomerId: TId);

begin
  QueryAddresses.Select(
    'SELECT CA.Id, CA.Address1, CA.Address2, CA.PostCode, CA.City,     ' + //-
    '       CAC.CountryCode As CountryCode,CAC.CountryName,            ' + //-
    '       A.Id as AreaId, A.Name as AreaName,C.MainAddressId,        ' + //-
    '       C.MainDeliveryAddressId, CAC.Id As CountryId               ' + //-
    'FROM CustomerAddresses CA                                         ' + //-
    'INNER JOIN Customers C on C.Id = CA.CustomerId                    ' + //-
    'LEFT OUTER JOIN Countries CAC                                     ' + //-
    '              ON CAC.CountryCodeId=CA.CountryId                   ' + //-
    '             AND CAC.UserLanguage=' + StringSql(GetCurrentLanguage) + //-
    'LEFT OUTER JOIN Areas A ON A.Id=CA.AreaId                         ' + //-
    'WHERE C.Id = ' + IdSql(aCustomerId) + '                           ' + //-
    'ORDER BY CA.Id, CA.Address1, CA.Address2                          ');
  GridAddresses.OpenQuery;
end;

//------------------------------------------------------------------------
//  Display all customer contacts
//------------------------------------------------------------------------
procedure TFormCustomer.DisplayContacts(const aCustomerId: TId);

begin
  QueryContacts.Select(
    'SELECT CC.Id, C.MainContactId, C.MainDeliveryContactId,            ' + //-
    '       CT.Id AS ContactId, CC.CustomerId AS CustomerId,            ' + //-
    '       CTT.Id as ContactTitleId, CTT.Name as ContactTitleName,     ' + //-
    '       CT.FirstName, CT.MiddleName,CT.LastName, CT.ContactFunction,' + //-
    '       CT.Email, CT.Phone, CT.Fax, CT.MobilePhone                  ' + //-
    'FROM Customers C                                                   ' + //-
    'JOIN CustomerContacts CC ON CC.CustomerId = C.Id                   ' + //-
    'JOIN Contacts CT ON CT.Id=CC.ContactId                             ' + //-
    'LEFT OUTER JOIN ContactTitles CTT ON CTT.Id=CT.ContactTitleId      ' + //-
    'WHERE C.Id = ' + IdSql(aCustomerId) + '                            ' + //-
    'ORDER BY CT.LastName, CT.FirstName                                 ');
  GridContacts.OpenQuery;
end;

//------------------------------------------------------------------------
//  Display customer
//------------------------------------------------------------------------
procedure TFormCustomer.Display(const aCustomerId: TId);

begin
  EntryPanel.ReadFromQuery(aCustomerId,
    'SELECT CU.Name,                                                     ' + //-
    '  CU.AccountId,                                                     ' + //-
    '  Concat(AC.Account,'' '', AC.Name ) as AccountText,                ' + //-
    '  CU.GroupId, CG.Name AS GroupText,                                 ' + //-
    '  CU.LockedAccount,CU.InvoicingSchedule,                            ' + //-
    '  CU.TariffId, TR.Name AS TariffText,                               ' + //-
    '  CU.SalesCategoryId, SC.Name AS SalesCategoryText,                 ' + //-
    '  CU.PaymentModeId, PM.Name AS PaymentModeText,                     ' + //-
    '  CU.QuoteLayoutId, RLQ.LayoutName AS QuoteLayoutText,              ' + //-
    '  CU.OrderLayoutId, RLO.LayoutName AS OrderLayoutText,              ' + //-
    '  CU.DeliveryBillLayoutId, RLD.LayoutName AS DeliveryBillLayoutText,' + //-
    '  CU.InvoiceLayoutId, RLI.LayoutName AS InvoiceLayoutText,          ' + //-
    '  CU.MainAddressId, CU.MainDeliveryAddressId,                       ' + //-
    '  CU.MainContactId, CU.MainDeliveryContactId,                       ' + //-
    '  CU.RecipientEdiCode,CU.CustomerEdiCode                            ' + //-
    'FROM Customers CU                                                   ' + //-
    'LEFT JOIN Accounts AC ON AC.Id = CU.AccountId                       ' + //-
    'LEFT JOIN CustomerGroups CG ON CG.Id = CU.GroupId                   ' + //-
    'LEFT JOIN Tariffs TR ON TR.Id = CU.TariffId                         ' + //-
    'LEFT JOIN SalesCategories SC ON SC.Id = CU.SalesCategoryId          ' + //-
    'LEFT JOIN PaymentModes PM ON PM.Id = CU.PaymentModeId               ' + //-
    'LEFT JOIN ReportLayouts RLQ ON RLQ.Id = CU.QuoteLayoutId            ' + //-
    'LEFT JOIN ReportLayouts RLO ON RLO.Id = CU.OrderLayoutId            ' + //-
    'LEFT JOIN ReportLayouts RLD ON RLD.Id = CU.DeliveryBillLayoutId     ' + //-
    'LEFT JOIN ReportLayouts RLI ON RLI.Id = CU.InvoiceLayoutId          ' + //-
    'WHERE CU.Id = ' + IdSql(aCustomerId), WITH_LOCK);

  ProcessDefaultLayout(EditQuoteLayout);
  ProcessDefaultLayout(EditOrderLayout);
  ProcessDefaultLayout(EditDeliveryBillLayout);
  ProcessDefaultLayout(EditInvoiceLayout);
  TabSheetAddresses.Enabled := aCustomerId <> 0;
  TabSheetContacts.Enabled := TabSheetAddresses.Enabled;
  if aCustomerId = 0 then
  begin
    FormCustomer.PageControl.ActivePage := FormCustomer.TabSheetAddresses;
    EditInvoicingSchedule.ItemIndex := 4;  // Daily by default
  end;

  DisplayAddresses(aCustomerId);
  DisplayContacts(aCustomerId);
  SetModified(False);
end;

end.
