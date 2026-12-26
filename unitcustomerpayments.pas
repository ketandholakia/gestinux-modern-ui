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
unit UnitCustomerPayments;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes,
  SysUtils,
  FileUtil,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  Buttons,
  Menus,
  ExtCtrls,
  LCLType,
  DBCtrls,
  GEdit,
  GGrid,
  GEditButton,
  GDateEdit,
  GLabel,
  GButton,
  GForm,
  GCommon,
  GMenu,
  GPanel,
  UnitDatamodule;

type
  TSelectedRows = set of byte;

type

  { TFormCustomerPayments }

  TFormCustomerPayments = class(TGForm)
    BtnRecordPayment: TGButton;
    EditPaymentDate: TGDateEdit;
    EditBank: TGEditButton;
    EditReference: TGEdit;
    EditAmount: TGEdit;
    EditCustomer: TGEditButton;
    LabelTotalChecked: TGLabel;
    PanelTop: TGPanel;
    PopupMenuGrid: TGPopupMenu;
    GridDues: TGGrid;
    MenuItem_Exclude: TMenuItem;
    PanelBottom: TGPanel;
    procedure BtnRecordPaymentClick(Sender: TObject);
    procedure DisplayDues(Sender: TObject);
    procedure EditAmountChange(Sender: TObject);
    procedure EditBankButtonClick(Sender: TObject);
    procedure EditCustomerButtonClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormShow(Sender: TObject);
    procedure GridDuesColRowMoved(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure GridDuesGetCellSelectable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
    procedure GridDuesMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure MenuItem_ExcludeClick(Sender: TObject);
  private
    StatusMessage: string;
    StatusParam1, StatusParam2: string;
    procedure CheckOrUnCheck(const aRow: integer);
    procedure AutomaticAffectation;
    procedure FindGeneralJournal(const aDate: TDateTime);
    function FindMatch(const aRemainingAmount: TAmount;
      const aSelectedRows: TSelectedRows; const aAccountId: TId): TSelectedRows;
    procedure Gridkeydown(Sender: TObject; var Key: word; Shift: Tshiftstate);
    procedure GridKeyUp(Sender: TObject; var Key: word; Shift: Tshiftstate);
    procedure InitEntry;
    procedure ManualAffectation;
    procedure Reconciliation(const aDocId: TId);
    procedure DisplayStatusMessage;
    procedure TaxesDuesOnPayment(const aDocId: TId; const aPaidAmount: TAmount);
  public
    SelectedRows: TSelectedRows;
    SelectedAccountId: TId;
    CashAccountId: TId;
    Automatic: boolean;
    procedure Translate; override;
    class procedure Launch;
  end;

var
  FormCustomerPayments: TFormCustomerPayments;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  GMessage,
  GDbConnection,
  GDbConnectionBase,
  UnitJournals,
  UnitCustomers,
  UnitAccountsBase,
  UnitReconciliation;

const
  Col_Dues_CustomerName = 1;
  Col_Dues_InvoiceCode = 2;
  Col_Dues_DocId = 2;
  Col_Dues_InvoiceDate = 3;
  Col_Dues_DueDate = 4;
  Col_Dues_DueAmount = 5;
  Col_Dues_SalesDocDueId = 5;
  Col_Dues_Selected = 6;

var
  // Id and close date of the general journal used for tax regularization
  GeneralJournalId: TId = 0;
  GeneralJournalCloseDate: TDateTime = 0;

class procedure TFormCustomerPayments.Launch;

begin
  if FormCustomerPayments = nil then
    Application.CreateForm(TFormCustomerPayments, FormCustomerPayments);
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormCustomerPayments)
  else
    FormCustomerPayments.ShowModal;
end;

procedure TFormCustomerPayments.DisplayDues(Sender: TObject);

var
  Query: TGQuery;
  R: integer;
  Sql: string;

begin
  BtnRecordPayment.Enabled := False;
  GridDues.Columns[Col_Dues_CustomerName - 1].Visible := EditCustomer.Id = 0;
  GridDues.DeleteAllRows;
  Sql :=
    'SELECT C.Name, SD.DocCode, SD.DocDate, SDD.DueDate,                  ' + //-
    '       SDD.Amount+IFNULL(SUM(ML.Amount),0), C.AccountId,             ' + //-
    '       SD.Id, SDD.Id                                                 ' + //-
    'FROM SalesDocsDues SDD                                               ' + //-
    'INNER JOIN SalesDocs SD ON SD.Id = SDD.DocId                         ' + //-
    'INNER JOIN Customers C ON C.Id = SD.CustomerId                       ' + //-
    'LEFT OUTER JOIN CustomerDuesPayments CDP ON CDP.SalesDocDueId=SDD.Id ' + //-
    'LEFT OUTER JOIN MoveLines ML ON ML.Id=CDP.MoveLineId                 ' + //-
    // Only validated invoices
    'WHERE COALESCE(SD.DocCode,'''') <> ''''                              ' + //-
    '  AND SD.DocType = 4                                                 ';

  if EditCustomer.Id > 0 then
    // Customer defined, select only this customer
    Sql += '  AND C.Id = ' + IdSql(EditCustomer.Id) + '                   ';  //-

  Sql += 'GROUP BY C.Name, SD.DocCode, SD.DocDate, SDD.DueDate,           ' + //-
    '         SDD.Amount, C.AccountId                                     ' + //-
    'HAVING SDD.Amount+IFNULL(SUM(ML.Amount),0) > 0                       ' + //-
    'ORDER BY SDD.DueDate, SD.DocDate, SD.Id                              ';

  Query := TGQuery.Create(Datamodule1.Db, Sql);
  try
    while not Query.EOF do
    begin
      R := GridDues.RowCount;
      GridDues.AddRow;
      GridDues.Cells[Col_Dues_CustomerName, R] := Query.Fields[0].AsString;
      GridDues.Cells[Col_Dues_InvoiceCode, R] := Query.Fields[1].AsString;
      GridDues.Cells[Col_Dues_InvoiceDate, R] := Query.Fields[2].AsString;
      GridDues.Cells[Col_Dues_DueDate, R] := Query.Fields[3].AsString;
      GridDues.Cells[Col_Dues_DueAmount, R] := FormatAmount(Query.Fields[4].AsInteger);
      GridDues.Cells[Col_Dues_Selected, R] := '0';
      // Store Account Id
      GridDues.Objects[Col_Dues_CustomerName, R] :=
        TObjId.Create(Query.Fields[5].AsInteger);
      // Store DocId
      GridDues.Objects[Col_Dues_DocId, R] := TObjId.Create(Query.Fields[6].AsInteger);
      // Store SalesDocDueId
      GridDues.Objects[Col_Dues_SalesDocDueId, R] :=
        TObjId.Create(Query.Fields[7].AsInteger);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
  if EditCustomer.Id > 0 then
    AutomaticAffectation
  else
    ManualAffectation;
  GridDues.AutoSizeColumns;
  GridDues.Visible := True;
end;

// ----------------------------------------------------------------------
// Amount changed, uncheck all
// ----------------------------------------------------------------------
procedure TFormCustomerPayments.EditAmountChange(Sender: TObject);

var
  R: integer;

begin
  for R := GridDues.FixedRows to GridDues.RowCount - 1 do
    GridDues.Cells[Col_Dues_Selected, R] := '0';
  GridDues.Visible := False;
end;

procedure TFormCustomerPayments.AutomaticAffectation;

var
  R: integer;

begin
  BtnRecordPayment.Enabled := False;
  if EditAmount.Text = '' then
  begin
    StatusMessage := 'EnterAmount';
    DisplayStatusMessage;
    EditAmount.SetFocus;
    exit;
  end;

  for R := 1 to GridDues.RowCount - 1 do
    GridDues.Cells[Col_Dues_Selected, R] := '0';

  SelectedRows := FindMatch(DecodeAmount(EditAmount.Text), [], SelectedAccountId);

  for R := 1 to GridDues.RowCount - 1 do
    if R in SelectedRows then
      GridDues.Cells[Col_Dues_Selected, R] := '1'
    else
      GridDues.Cells[Col_Dues_Selected, R] := '0';

  if SelectedRows = [] then
    StatusMessage := 'ExactTotalNotFound'
  else
  begin
    StatusMessage := 'CanRecordPayment';
    BtnRecordPayment.Enabled := (CashAccountId > 0) and (EditBank.Id <> 0);
    Automatic := True;
  end;
  DisplayStatusMessage;
end;

procedure TFormCustomerPayments.EditBankButtonClick(Sender: TObject);

begin
  if TFormJournals.Select(EditBank,
    'LinkedAccountId is not null and LinkedAccountId <> 0 AND JournalClass= ' +
    IdSql(Journal_cash)) then
  begin
    CashAccountId := Datamodule1.Db.SelectSqlInteger(
      'SELECT AC.Id FROM Journals J                           ' + //-
      ' INNER JOIN Accounts AC ON AC.Id=J.LinkedAccountId     ' + //-
      ' WHERE J.Id = ' + IdSql(EditBank.Id));
  end;
end;


procedure TFormCustomerPayments.Reconciliation(const aDocId: TId);

var
  Query: TGQuery;
  ReconciliationString: string;
  CustomerMoveLineId: TId;

begin
  // is the invoice completely paid ?
  if Datamodule1.Db.SelectSqlInteger(
    // due
    'SELECT SUM(SDD.Amount)                                              ' + //-
    'FROM SalesDocsDues SDD                                              ' + //-
    'WHERE SDD.DocId = ' + IdSql(aDocId)) +
  // paid
  Datamodule1.Db.SelectSqlInteger(
    '    SELECT SUM(IFNULL(ML.Amount,0))                                 ' + //-
    '    FROM SalesDocsDues SDD                                          ' + //-
    '    INNER JOIN CustomerDuesPayments CDP ON CDP.SalesDocDueId=SDD.Id ' + //-
    '    INNER JOIN MoveLines ML ON ML.Id=CDP.MoveLineId                 ' + //-
    '    WHERE SDD.DocId = ' + IdSql(aDocId)) <> 0 then
    exit;

  ReconciliationString := NewReconciliationString;

  // Get customer debit accounting line for Invoice
  CustomerMoveLineId := Datamodule1.Db.SelectSqlInteger(
    'SELECT ML.Id                                              ' + //-
    'FROM SalesDocs SD                                         ' + //-
    'INNER JOIN SalesInvoicesMoves SIM ON SIM.SalesDocId=SD.Id ' + //-
    'INNER JOIN Customers C ON C.Id=SD.CustomerId              ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=SIM.MoveId       ' + //-
    '                        AND ML.AccountId=C.AccountId      ' + //-
    'WHERE SD.Id =' + IdSql(aDocId));
  Assert(CustomerMoveLineId <> 0);

  Datamodule1.Db.InsertSql('Reconciliations', 'MoveLineId,ReconciliationString',
    IdSql(CustomerMoveLineId) + ',' + StringSql(ReconciliationString));

  // Get customer credit accounting line for Invoice
  Query := TGQuery.Create(Datamodule1.Db,
    'SELECT ML.Id                                                    ' +
    'FROM SalesDocsDues SDD                                          ' +
    'INNER JOIN CustomerDuesPayments CDP ON CDP.SalesDocDueId=SDD.Id ' +
    'INNER JOIN MoveLines ML ON ML.Id=CDP.MoveLineId                 ' +
    'WHERE SDD.DocId = ' + IdSql(aDocId));
  try
    while not Query.EOF do
    begin
      Datamodule1.Db.InsertSql('Reconciliations', 'MoveLineId,ReconciliationString',
        Query.Fields[0].AsString + ',' + StringSql(ReconciliationString));
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

// -----------------------------------------------------------------------------------------
//  Find Journal to record tax regularization
//  Must be a general and opend journal
// ----------------------------------------------------------------------------------------
procedure TFormCustomerPayments.FindGeneralJournal(const aDate: TDateTime);

var
  Query: TGQuery;
  aJournalName: string;

begin
  if (GeneralJournalId > 0) and ((aDate < GeneralJournalCloseDate) or
    (GeneralJournalCloseDate = 0)) then
    // do not ask for a general journal
    exit;

  Query := TGQuery.Create(Datamodule1.Db,
    'SELECT Name,Id,CloseDate                              ' + //-
    'FROM Journals                                         ' + //-
    'WHERE (CloseDate is NULL OR                           ' + //-
    '       CloseDate < ' + DateSql(aDate) + ')            ' + //-
    '  AND JournalClass =' + IntToStr(Journal_general) + ' ' + //-
    'ORDER BY Id');
  try
    if Query.EOF then
      AbortMessage('NoGeneralJournalAvailable', []);
    aJournalName := Query.Fields[0].AsString;
    GeneralJournalId := Query.Fields[1].AsInteger;
    GeneralJournalCloseDate := Query.Fields[2].AsDateTime;
    // Is there other general journals  ?
    Query.Next;
    if not Query.EOF then
    begin
      if ConfirmationMessage('WriteTaxRegularizationInJournal',
        [aJournalName]) = mrNo then
        abort;
    end;
  finally
    Query.Free;
  end;
end;

//-----------------------------------------------------------------------------
// For taxes dues on payment, and for invoices paid in one time, record accounting record
//-----------------------------------------------------------------------------
procedure TFormCustomerPayments.TaxesDuesOnPayment(const aDocId: TId;
  const aPaidAmount: TAmount);

var
  Query: TGQuery;
  AccountingRecordId, TaxId, MoveLineId_db, MoveLineId_cr, AccountId: TId;
  TotalAmountToPay, TotalAmountPaid, TaxAmount: TAmount;
  PercentPaid: double;
  ReconciliationString: string;

begin
  // Exit if there is no tax due on customer payment
  if not Datamodule1.Db.ExistingQuery(
    'SELECT 1                                          ' + //-
    'FROM SalesDocsLinesTaxes SDLT                     ' + //-
    'JOIN SalesDocsLines SDL on SDL.id = SDLT.LineId   ' + //-
    'JOIN SalesDocs SD ON SD.Id = SDL.DocId            ' + //-
    'JOIN Taxes T ON T.Id = SDLT.TaxId                 ' + //-
    'WHERE SDL.DocId = ' + IdSql(aDocId) + '           ' + //-
    '  AND T.SalesPaidAccountId IS NOT NULL            ') then
    exit;

  // Get journal for taxes regularizations (global var)
  FindGeneralJournal(EditPaymentDate.Date);

  // Total amount to pay
  TotalAmountToPay := Datamodule1.Db.SelectSqlInteger(//-
    'SELECT SUM(SDD.Amount)                              ' + //-
    'FROM SalesDocsDues SDD                              ' + //-
    'WHERE SDD.DocId = ' + IdSql(aDocId));

  // Total amount paid (including this payment)
  TotalAmountPaid := Datamodule1.Db.SelectSqlInteger(
    'SELECT COALESCE(SUM(-ML.Amount),0)                              ' + //-
    'FROM SalesDocsDues SDD                                          ' + //-
    'INNER JOIN CustomerDuesPayments CDP ON CDP.SalesDocDueId=SDD.Id ' + //-
    'INNER JOIN MoveLines ML ON ML.Id=CDP.MoveLineId                 ' + //-
    'WHERE SDD.DocId = ' + IdSql(aDocId));

  // Is the invoice completely paid ?
  if TotalAmountPaid < TotalAmountToPay then
    PercentPaid := aPaidAmount / TotalAmountToPay
  else
    PercentPaid := 1;

  // for each tax applicable
  Query := TGQuery.Create(Datamodule1.Db,
    'SELECT SD.Id, T.Id, T.SalesAccountId, T.SalesPaidAccountId,' + //-
    '       A.Reconciliation, SCU.Name, SD.DocCode,             ' + //-
    '       SUM(SDLT.Amount)                                    ' + //-
    'FROM SalesDocsLinesTaxes SDLT                              ' + //-
    'JOIN SalesDocsLines SDL on SDL.Id = SDLT.LineId            ' + //-
    'JOIN SalesDocs SD ON SD.Id = SDL.DocId                     ' + //-
    'JOIN Customers SCU ON SCU.Id = SD.CustomerId               ' + //-
    'JOIN Taxes T ON T.Id = SDLT.TaxId                          ' + //-
    'JOIN Accounts A ON A.Id = T.SalesPaidAccountId             ' + //-
    'WHERE SD.Id = ' + IdSql(aDocId) + '                        ' + //-
    '  AND T.SalesPaidAccountId IS NOT NULL                     ' + //-
    'GROUP BY T.Id, T.SalesAccountId, T.SalesPaidAccountId,     ' + //-
    '         A.Reconciliation,SD.DocCode, SCU.Name                ');

  while not Query.EOF do
  begin
    if PercentPaid < 1 then
      // tax to regularize is computed prorata current payment
      TaxAmount := Round(Query.Fields[7].AsInteger * PercentPaid)
    else
    begin
      // last payment : compute the remaining tax to regularize, to avoid rounding errors
      TaxId := Query.Fields[1].AsInteger;
      TaxAmount := Query.Fields[7].AsInteger - //-
        Datamodule1.Db.SelectSqlInteger( //-
        'SELECT SUM(ML.Amount)                            ' + //-
        'FROM SalesInvoicesTaxesPayments SITP             ' + //-
        'JOIN MoveLines ML ON ML.MoveNumber = SITP.MoveId ' + //-
        'WHERE SITP.DocId = ' + IdSql(aDocId) + '         ' + //-
        '  AND SITP.TaxId = ' + IdSql(TaxId) + '          ' + //-
        '  AND ML.Amount > 0                              ');
    end;

    Assert(TaxAmount > 0, 'Regularization existing for DocId = ' + IntToStr(aDocId));
    AccountId := Query.Fields[2].AsInteger;

    // Create new accounting record for tax regularization
    AccountingRecordId := InsertAccountingRecord(EditPaymentDate.Date, GeneralJournalId,
      TranslateMessage(ClassName, 'PaymentFrom',
      [Query.Fields[6].AsString, Query.Fields[5].AsString]));
    // Lines
    InsertAccountingLine(AccountingRecordId, 1, Query.Fields[3].AsInteger, -TaxAmount);
    MoveLineId_db := InsertAccountingLine(AccountingRecordId, 2, AccountId, +TaxAmount);

    // store MoveId of regularisation for next payments
    Datamodule1.Db.InsertSql('SalesInvoicesTaxesPayments',
      'DocId,TaxId,MoveId',
      IdSql(aDocId) + ',' + Query.Fields[1].AsString + ',' +
      IdSql(AccountingRecordId),
      'Id');

    // automatic reconcilation
    // find tax move line (sale)
    MoveLineId_cr := DataModule1.Db.SelectSqlInteger(//-
      'SELECT MoveLineId                               ' +
      'FROM SalesInvoicesMoves sim                     ' +
      'JOIN MoveLines ml ON ml.MoveNumber = sim.MoveId ' +
      'WHERE sim.SalesDocId = ' + IdSql(aDocId) + '       ' +
      '  AND ml.accountid = ' + IdSql(AccountId) + '     ' +
      '  AND ml.Amount = ' + IntToStr(-TaxAmount));
    if MoveLineId_cr > 0 then
    begin
      // get letter
      ReconciliationString := NewReconciliationString;
      // insert reconciliation
      Datamodule1.Db.InsertSql('Reconciliations', 'MoveLineId,ReconciliationString',
        IdSql(MoveLineId_cr) + ',' + StringSql(ReconciliationString));
      Datamodule1.Db.InsertSql('Reconciliations', 'MoveLineId,ReconciliationString',
        IdSql(MoveLineId_db) + ',' + StringSql(ReconciliationString));
    end;

    Query.Next;
  end;

  Query.Free;
end;


procedure TFormCustomerPayments.DisplayStatusMessage;

begin
  LabelTotalChecked.Caption :=
    TranslateMessage(ClassName, StatusMessage, [StatusParam1, StatusParam2]);

end;

procedure TFormCustomerPayments.Translate;

begin
  inherited Translate;
  DisplayStatusMessage;
end;

procedure TFormCustomerPayments.InitEntry;

begin
  EditAmount.Clear;
  EditAmount.SetFocus;
  EditCustomer.Clear;
  GridDues.Visible := False;
  LabelTotalChecked.Caption := TranslateText(ClassName, 'EnterAmount');
  BtnRecordPayment.Enabled := False;
end;

//------------------------------------------------------------------------------
// Button OK is clicked : check, record payment and generate accounting entries
//------------------------------------------------------------------------------
procedure TFormCustomerPayments.BtnRecordPaymentClick(Sender: TObject);

var
  AccountingRecordId, AccountingLineId, SalesDocDueId, DocId: TId;
  AmountPaid, Remaining: TAmount;
  R: integer;

begin
  // Check opened fiscalperiod
  if not Datamodule1.Db.ExistingQuery
      ( 'SELECT 1 FROM FiscalYears      ' + //-
        'WHERE ANouveauMoveId IS NULL   ' + //-
        '  AND '+DateSql(EditPaymentDate.Date)+ ' >= StartDate ' + //-
        '  AND '+DateSql(EditPaymentDate.Date)+ ' <= EndDate   ') then
    AbortMessage('FiscalPeriodNotOpened', [EditPaymentDate.Text] );

  if ConfirmationMessage('RecordPayment', [], '') = mrNo then
    exit;

  // Find first selected due
  R := 1;
  while GridDues.Cells[Col_Dues_Selected, R] <> '1' do
  begin
    Inc(R);
    Assert(R < GridDues.RowCount);
  end;

  Remaining := DecodeAmount(EditAmount.Text);
  try
    // Create accounting record for payment
    AccountingRecordId := InsertAccountingRecord(EditPaymentDate.Date,
      EditBank.Id, TranslateMessage(ClassName, 'PaymentFrom',
      [GridDues.Cells[Col_Dues_InvoiceCode, R],
      GridDues.Cells[Col_Dues_CustomerName, R]]));
    // Bank or cash credit
    InsertAccountingLine(AccountingRecordId, 2, CashAccountId, Remaining);
    // for each selected due
    repeat
      if GridDues.Cells[Col_Dues_Selected, R] = '1' then
      begin
        DocId := TObjId(GridDues.Objects[Col_Dues_DocId, R]).Id;
        SalesDocDueId := TObjId(GridDues.Objects[Col_Dues_SalesDocDueId, R]).Id;
        AmountPaid := DecodeAmount(GridDues.Cells[Col_Dues_DueAmount, R]);
        if AmountPaid > Remaining then
          // Partial payment
          AmountPaid := Remaining;
        Remaining := Remaining - AmountPaid;
        // Customer debit
        AccountingLineId := InsertAccountingLine(AccountingRecordId,
          1, TObjId(GridDues.Objects[Col_Dues_CustomerName, R]).Id, -AmountPaid);
        //  mark due as paid
        Datamodule1.Db.InsertSql('CustomerDuesPayments',
          'SalesDocDueId,MoveLineId,Reference',
          IdSql(SalesDocDueId) + ',' + IdSql(AccountingLineId) +
          ',' + StringSql(EditReference.Text));
        // Reconcile when all dues are paid
        Reconciliation(DocId);
        // Create accounting records for taxes dues on payment
        TaxesDuesOnPayment(DocId, AmountPaid);
      end;
      Inc(R);
    until (R >= GridDues.RowCount) or (Remaining <= 0);
    Datamodule1.Db.Commit;
    // Reinitialize entry
    InitEntry;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;

//-------------------------------------------------------------------------
//   Try to find a due <= to remaining amount
//   Called recursively to get any combination
//-------------------------------------------------------------------------

function TFormCustomerPayments.FindMatch(const aRemainingAmount: TAmount;
  const aSelectedRows: TSelectedRows; const aAccountId: TId): TSelectedRows;

var
  R: integer;
  Amount: integer;
  OtherRows: TSelectedRows;
  AccountId: TId;

begin
  Result := [];
  for R := 1 to GridDues.RowCount - 1 do
  begin
    Amount := DecodeAmount(GridDues.Cells[Col_Dues_DueAmount, R]);
    AccountId := TobjId(GridDues.Objects[Col_Dues_CustomerName, R]).Id;
    if not (R in aSelectedRows) and ((aAccountId = 0) or (aAccountId = AccountId)) then
    begin
      // Exact amount found
      if Amount = aRemainingAmount then
      begin
        Result := aSelectedRows + [R];
        exit;
      end;
      // lower amount found, try to find other due(s) for the same customer to make amount
      if Amount < aRemainingAmount then
      begin
        OtherRows := FindMatch(aRemainingAmount - Amount, aSelectedRows +
          [R], AccountId);
        if OtherRows <> [] then
        begin
          Result := OtherRows;
          exit;
        end;
      end;
    end;
  end;
end;

procedure TFormCustomerPayments.EditCustomerButtonClick(Sender: TObject);

var
  CustomerRecord: TCustomerRecord;

begin
  if TFormCustomers.Select(EditCustomer.Id, CustomerRecord, 'AccountId <> 0', True) then
  begin
    EditCustomer.Id := CustomerRecord.Id;
    EditCustomer.Text := CustomerRecord.Name;
    SelectedAccountId := CustomerRecord.AccountId;
    DisplayDues(Self);
  end;
end;

procedure TFormCustomerPayments.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  IniFileParam.WriteInteger(CurrentConfiguration, 'CustomerPaymentsJournal',
    EditBank.Id);
end;

procedure TFormCustomerPayments.FormShow(Sender: TObject);

var
  Id: TId;
  Query: TGQuery;

begin
  FormCustomerPayments.InitEntry;

  // Default values
  if EditPaymentDate.Date = 0 then
    EditPaymentDate.Date := trunc(Now);

  // Last bank or cash journal
  Id := IniFileParam.ReadInteger(CurrentConfiguration, 'CustomerPaymentsJournal', 0);
  Query := TGQuery.Create(Datamodule1.Db,
    'SELECT J.Name, AC.Id FROM Journals J               ' + //-
    ' INNER JOIN Accounts AC ON AC.Id=J.LinkedAccountId ' + //-
    ' WHERE J.Id = ' + IdSql(Id));
  if not Query.EOF then
  begin
    EditBank.Id := Id;
    EditBank.Text := Query.Fields[0].AsString;
    CashAccountId := Query.Fields[1].AsInteger;
  end;
  Query.Free;
end;

procedure TFormCustomerPayments.ManualAffectation;

var
  R, R2: integer;
  Amount, Total, Remaining: TAmount;

begin
  Automatic := False;
  if EditAmount.Text = '' then
  begin
    GridDues.Cells[Col_Dues_Selected, GridDues.Row] := '0';
    StatusMessage := 'EnterAmount';
    DisplayStatusMessage;
    EditAmount.SetFocus;
    exit;
  end;

  // Total checked ?
  Total := DecodeAmount(EditAmount.Text);
  Remaining := Total;
  R := 0;
  while (R < GridDues.RowCount - 1) and (Remaining > 0) do
  begin
    Inc(R);
    if GridDues.Cells[Col_Dues_Selected, R] = '1' then
      Remaining := Remaining - DecodeAmount(GridDues.Cells[Col_Dues_DueAmount, R]);
  end;

  if Remaining > 0 then
  begin
    StatusMessage := 'UnsufficientTotal';
    StatusParam1 := FormatAmount(Remaining);
  end
  else
  begin
    if Remaining = 0 then
    begin
      StatusMessage := 'CanRecordPayment';
      StatusParam1 := FormatAmount(Remaining);
    end
    else
    begin
      StatusMessage := 'CanRecordPartialPayment';
      Amount := DecodeAmount(GridDues.Cells[Col_Dues_DueAmount, R]);
      StatusParam1 := FormatAmount(Amount + Remaining);
      StatusParam2 := FormatAmount(Amount);
      GridDues.Row := R;
    end;
    // uncheck excedent
    for R2 := R + 1 to GridDues.RowCount - 1 do
      GridDues.Cells[Col_Dues_Selected, R2] := '0';
    BtnRecordPayment.Enabled := (CashAccountId > 0) and (EditBank.Id <> 0);
  end;
  DisplayStatusMessage;
end;

//--------------------------------------------------------------------------
//  Manual check or uncheck
//--------------------------------------------------------------------------
procedure TFormCustomerPayments.CheckOrUnCheck(const aRow: integer);

begin
  BtnRecordPayment.Enabled := False;

  // Toggle
  if GridDues.Cells[Col_Dues_Selected, aRow] = '1' then
    GridDues.Cells[Col_Dues_Selected, aRow] := '0'
  else
    GridDues.Cells[Col_Dues_Selected, aRow] := '1';

  ManualAffectation;
end;

procedure TFormCustomerPayments.GridDuesColRowMoved(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);
begin
  if Automatic then
    AutomaticAffectation
  else
    ManualAffectation;
end;

//------------------------------------------------------------------------------------------------
// Column for CustomerName is not selectable when invisible
// TODO : this should be handled in gestinux_util
//------------------------------------------------------------------------------------------------
procedure TFormCustomerPayments.GridDuesGetCellSelectable(Sender: TObject;
  ACol, ARow: integer; var Value: boolean);

begin
  Value := GridDues.Columns[aCol - 1].Visible;
end;

//------------------------------------------------------------------------------------------------
// To fix an issue detailed below (GridKeyUp)
//------------------------------------------------------------------------------------------------
procedure TFormCustomerPayments.Gridkeydown(Sender: TObject; var Key: word;
  Shift: Tshiftstate);

begin
  if ((Key = VK_UP) and (GridDues.row < 2)) or ((Key = VK_DOWN) and
    (GridDues.row >= GridDues.RowCount - 1)) then
    Key := 0;
end;

//------------------------------------------------------------------------------------------------
// When a checkbox is checked or unchecked with the SPACE Key
// Issue :
// Right after Up_Arrow was pressed on the first line, or down arrow on the last line, this event is not fired
// Fixed by GridKeyDown Event...
//------------------------------------------------------------------------------------------------
procedure TFormCustomerPayments.GridKeyUp(Sender: TObject; var Key: word;
  Shift: Tshiftstate);

begin
  if Key = VK_SPACE then
    CheckOrUncheck(GridDues.Row);
end;

//------------------------------------------------------------------------------------------------
// When a checkbox is checked or unchecked with the mouse
//------------------------------------------------------------------------------------------------
procedure TFormCustomerPayments.GridDuesMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: integer);

var
  Col, Row: integer;

begin
  Col := 0;
  Row := 0;
  GridDues.MouseToCell(x, y, Col, Row);
  if (ActiveControl = GridDues) and (Row > 0) and (Row < GridDues.RowCount) and
    (Col = Col_Dues_Selected) then
    CheckOrUncheck(Row);
end;

//------------------------------------------------------------------------------------------------
// Delete temporarily a row
//------------------------------------------------------------------------------------------------
procedure TFormCustomerPayments.MenuItem_ExcludeClick(Sender: TObject);

var
  Checked: boolean;

begin
  Checked := GridDues.Cells[Col_Dues_Selected, GridDues.Row] = '1';
  GridDues.DeleteRow(GridDues.Row);
  if Checked then
    // if the removed row was checked, and status are refreshed
    if EditCustomer.Id > 0 then
      AutomaticAffectation
    else
      ManualAffectation;
end;

end.
