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

unit UnitCloseFiscalPeriod;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  GCommon,
  GDbConnection,
  GEdit,
  GDateEdit,
  GCheckBox,
  GButton,
  GForm,
  GPanel,
  GEditbutton,
  GLabel;

type

  { TFormEndFiscalPeriod }

  TFormEndFiscalPeriod = class(TGForm)
    BtnHelp: TGButton;
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditDeficitAccount: TGEditButton;
    EditProfitAccount: TGEditButton;
    EditResultJournal: TGEditButton;
    EntryPanel: TGEntryPanel;
    EditANouveauJournal: TGEditButton;
    EditResultAmount: TGEdit;
    GLabel1: TGLabel;
    EditFiscalYear: TGPeriodEdit;
    PanelBottom: TGPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditANouveauJournalButtonClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure EditAccountButtonClick(Sender: TObject);
    procedure EditResultJournalButtonClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
  private
    FId: TId;
    procedure LockAllJournals(const aStartModDate, aEndModDate: TDateTime);
    procedure SelectJournals(const aFiscalYearId: TId);
    procedure SelectJournalsAndAccounts(const aFiscalYearId: TId);
    procedure SelectResultAccounts(const aFiscalYearId: TId);
    procedure StoreResult(const aStartDate, aEndDate: TDateTime);
    procedure StoreANouveau(const aStartDate, aEndDate: TDateTime);
    procedure Display(const aId: TId);
  public
    Modified: boolean;
    class procedure Launch(const aId: TId);
  end;

var
  FormEndFiscalPeriod: TFormEndFiscalPeriod;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  GDbConnectionBase,
  UnitDatamodule,
  UnitJournals,
  UnitAccounts,
  UnitAccountsBase;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class procedure TFormEndFiscalPeriod.Launch(const aId: TId);

begin
  if FormEndFiscalPeriod = nil then
    Application.CreateForm(TFormEndFiscalPeriod, FormEndFiscalPeriod);

  FormEndFiscalPeriod.FId := aId;
  FormEndFiscalPeriod.Display(aId);
  FormEndFiscalPeriod.ShowModal;
end;

// -----------------------------------------------------------------------------------------
//  Close fiscal period, create A Nouveau
// -----------------------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.StoreANouveau(const aStartDate, aEndDate: TDateTime);

var
  NextStartDate: TDateTime;
  Query: TGQuery;
  AccountingRecordId: TId;
  N: integer;
  T: TAmount;

begin
  NextStartDate := aEndDate + 1;

  // Extract a balance
  Query := TGQuery.Create(Datamodule1.Db,
    ' SELECT AC.Id, SUM(ML.Amount) as Amount        ' + //-
    ' FROM Moves M                                  ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id  ' + //-
    'INNER JOIN Accounts AC ON AC.Id=ML.AccountId   ' + //-
    'WHERE M.MoveDate >= ' + DateSql(aStartDate) + '' + //-
    '  AND M.MoveDate <= ' + DateSql(aEndDate) + '  ' + //-
    '  AND AC.ANouveau = 1                          ' + //-
    'GROUP BY AC.Account, AC.Name                   ' + //-
    'HAVING SUM(ML.Amount) <> 0                     ' + //-
    'ORDER BY AC.Account                            ');
  try
    N := 0;
    T := 0;
    AccountingRecordId := InsertAccountingRecord(NextStartDate,
      EditANouveauJournal.Id, TranslateText(ClassName, 'ANouveau', 'A nouveau'));
    while not Query.EOF do
    begin
      Inc(N);
      T := T + Query.Fields[1].AsInteger;
      InsertAccountingLine(AccountingRecordId, N, Query.Fields[0].AsInteger,
        Query.Fields[1].AsInteger);
      Query.Next;
    end;
  finally
    Query.Free;
  end;

  if T <> 0 then
    AbortMessage('UnbalancedAccounting', [T]);

  // End
  Datamodule1.Db.ExecSql(
    'UPDATE FiscalYears                                                ' + //-
    'SET Active=0, AnouveauMoveId=' + IdSql(AccountingRecordId) + ' ' + //-
    'WHERE StartDate = ' + DateSql(aStartDate));
end;

// -----------------------------------------------------------------------------------------
//  Create an accounting record for net profit or deficit
// ----------------------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.StoreResult(const aStartDate, aEndDate: TDateTime);

var
  Query: TGQuery;
  AccountId: TId;
  N: integer;
  Total: TAmount;
  ProfitOrDeficitRecordId: TId;

begin
  // Get Journal and Accounts
  if EditProfitAccount.Visible then
    AccountId := EditProfitAccount.Id
  else if EditDeficitAccount.Visible then
    AccountId := EditDeficitAccount.Id
  else
    Assert(False, 'NullResultNotAllowed');

  // Extract a balance
  Query := TGQuery.Create(Datamodule1.Db,
    'SELECT AC.Id, SUM(ML.Amount)                   ' + //-
    'FROM Moves M                                   ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id  ' + //-
    'INNER JOIN Accounts AC ON AC.Id=ML.AccountId   ' + //-
    'WHERE M.MoveDate >= ' + DateSql(aStartDate) + '' + //-
    '  AND M.MoveDate <= ' + DateSql(aEndDate) + '  ' + //-
    '  AND AC.ANouveau = 0                          ' + //-
    'GROUP BY AC.Account, AC.Name                   ' + //-
    'HAVING SUM(ML.Amount) <> 0                     ' + //-
    'ORDER BY AC.Account                            ');
  try
    N := 0;
    Total := 0;
    ProfitOrDeficitRecordId :=
      InsertAccountingRecord(aEndDate, EditResultJournal.Id, EditResultAmount.Caption);
    while not Query.EOF do
    begin
      Inc(N);
      Total += Query.Fields[1].AsInteger;
      InsertAccountingLine(ProfitOrDeficitRecordId, N,
        Query.Fields[0].AsInteger, -Query.Fields[1].AsInteger);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
  Assert(N > 0);
  Assert(Total <> 0);
  InsertAccountingLine(ProfitOrDeficitRecordId, N + 1, AccountId, Total);
  Datamodule1.Db.ExecSql(
    'UPDATE FiscalYears                                         ' + //-
    'SET ResultMoveId=' + IdSql(ProfitOrDeficitRecordId) + ' ' + //-
    'WHERE StartDate = ' + DateSql(aStartDate));

end;

//-----------------------------------------------------------------------------
//   Button to end
//-----------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.BtnSaveClick(Sender: TObject);

var
  ResultAmount: TAmount;

begin
  ModalResult := mrNone;
  ResultAmount := DecodeAmount(EditResultAmount.Text);

  if ResultAmount = 0 then
    if ConfirmationMessage('NullResultNotAllowed', []) <> mrYes then
    begin
      ModalResult := mrCancel;
      exit;
    end;

  if ResultAmount <> 0 then
  begin
    // --------------Check -------------------------------
    if not Datamodule1.db.ExistingQuery(
      'SELECT 1 FROM Journals                                         ' + //-
      'WHERE Id=' + IdSql(EditResultJournal.Id) + '                   ' + //-
      '  AND (CloseDate IS NULL                                       ' + //-
      '       OR CloseDate <= ' + DateSql(EditFiscalYear.EndDate) + ')' + //-
      '  AND JournalClass=' + IntToStr(Journal_general)) then
      AbortMessage('ResultJournalNotValid', []);

    if EditProfitAccount.Visible and not Datamodule1.db.ExistingQuery(
      'SELECT 1 FROM Accounts                         ' + //-
      'WHERE Id=' + IdSql(EditProfitAccount.Id) + '   ' + //-
      '  AND (ANouveau = 1)                           ' + //-
      '  AND (Header=' + IntToStr(Header_regular) + ')') then
      AbortMessage('ResultAccountNotValid', []);

    if EditDeficitAccount.Visible and not Datamodule1.db.ExistingQuery(
      'SELECT 1 FROM Accounts                          ' + //-
      'WHERE Id=' + IdSql(EditDeficitAccount.Id) + '   ' + //-
      '  AND (ANouveau = 1)                            ' + //-
      '  AND (Header=' + IntToStr(Header_regular) + ')') then
      AbortMessage('ResultAccountNotValid', []);
  end;

  if not Datamodule1.db.ExistingQuery(
    'SELECT 1 FROM Journals                                             ' + //-
    'WHERE Id=' + IdSql(EditANouveauJournal.Id) + '                     ' + //-
    '  AND (CloseDate IS NULL                                           ' + //-
    '       OR CloseDate <= ' + DateSql(EditFiscalYear.EndDate + 1) + ')' + //-
    '  AND JournalClass=' + IntToStr(Journal_general)) then
    AbortMessage('ANouveauJournalNotValid', []);

  try
    if ResultAmount <> 0 then
      StoreResult(EditFiscalYear.StartDate, EditFiscalYear.EndDate);
    StoreANouveau(EditFiscalYear.StartDate, EditFiscalYear.EndDate);
    Datamodule1.Db.Commit;
    InformationMessage('FiscalPeriodClosed', [EditFiscalYear.EndText]);
  except
    Datamodule1.Db.Rollback;
    raise;
  end;

  ModalResult := mrOk;
end;

//--------------------------------------------------------------------------
//  Select the A Nouveau Journal
//  Must be a general journal and open upto startdate of next fiscalyear
//--------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.EditANouveauJournalButtonClick(Sender: TObject);
begin
  TFormJournals.Select(EditANouveauJournal,
    '(CloseDate IS NULL OR CloseDate <= ' + DateSql(EditFiscalYear.EndDate + 1) +
    ')' + ' AND JournalClass=' + IntToStr(Journal_general));
end;

//--------------------------------------------------------------------------
//  Enable Save Button when all journals and account are set
//--------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.EditChange(Sender: TObject);

begin
  BtnSave.Enabled :=
    (EditResultJournal.Id <> 0) and (EditANouveauJournal.Id <> 0) and
    ((EditProfitAccount.Id <> 0) or not EditProfitAccount.Visible) and
    ((EditDeficitAccount.Id <> 0) or not EditDeficitAccount.Visible) and
    (Glabel1.Font.Color = clGreen);
end;

//--------------------------------------------------------------------------
//  Select the profit Account
//--------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.EditAccountButtonClick(Sender: TObject);

begin
  TFormAccounts.Select(TGEditButton(Sender), 'ANouveau=1', False);
end;

//--------------------------------------------------------------------------
//  Select the result Journal
//  Must be a general journal and open upto enddate
//--------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.EditResultJournalButtonClick(Sender: TObject);

begin
  TFormJournals.Select(EditResultJournal,
    '(CloseDate IS NULL OR CloseDate <= ' + DateSql(EditFiscalYear.EndDate) +
    ')' + ' AND JournalClass=' + IntToStr(Journal_general));
end;

procedure TFormEndFiscalPeriod.FormClose(Sender: TObject; var CloseAction: TCloseAction);

begin
  DeleteJournalLocks;
end;

//--------------------------------------------------------------------------
//  Find Profit or Deficit Accounts in a previous FiscalYear
//--------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.SelectResultAccounts(const aFiscalYearId: TId);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT AEL.Amount, ACC.Id, ACC.Account                       ' + //-
    'FROM FiscalYears AFY                                         ' + //-
    'JOIN Moves AEH ON AEH.Id = AFY.ResultMoveId                  ' + //-
    'JOIN MoveLines AEL ON AEL.MoveNumber = AEH.Id                ' + //-
    'JOIN Accounts ACC ON ACC.Id = AEL.AccountId AND ANouveau = 1 ' + //-
    'WHERE AFY.Id = ' + IdSql(aFiscalYearId) + ';');
  try
    if not Query.EOF then
      if Query.Fields[0].AsInteger < 0 then
      begin
        EditProfitAccount.Id := Query.Fields[1].AsInteger;
        EditProfitAccount.Text := Query.Fields[2].AsString;
      end
      else if Query.Fields[0].AsInteger > 0 then
      begin
        EditDeficitAccount.Id := Query.Fields[1].AsInteger;
        EditDeficitAccount.Text := Query.Fields[2].AsString;
      end;
  finally
    Query.Free;
  end;
end;

//--------------------------------------------------------------------------
//  Find Result and ANouveau Journals in previous Fiscal Year
//--------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.SelectJournals(const aFiscalYearId: TId);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT ARH.JournalId, ARJ.Name, AAH.JournalId, AAJ.Name ' + //-
    'FROM FiscalYears AFY                                    ' + //-
    'JOIN Moves ARH ON ARH.Id = AFY.ResultMoveId             ' + //-
    'JOIN Journals ARJ ON ARJ.Id = ARH.JournalId             ' + //-
    'JOIN Moves AAH ON AAH.Id = AFY.ANouveauMoveId           ' + //-
    'JOIN Journals AAJ ON AAJ.Id = AAH.JournalId             ' + //-

    'WHERE AFY.Id = ' + IdSql(aFiscalYearId) + ';');
  try
    EditResultJournal.Id := Query.Fields[0].AsInteger;
    EditResultJournal.Text := Query.Fields[1].Text;
    EditANouveauJournal.Id := Query.Fields[2].AsInteger;
    EditANouveauJournal.Text := Query.Fields[3].Text;
  finally
    Query.Free;
  end;
end;

//--------------------------------------------------------------------------
//  Find Profit or Deficit Journals and Accounts, and ANouveau Journal
//--------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.SelectJournalsAndAccounts(const aFiscalYearId: TId);

var
  Query: TGQuery;

begin
  // default
  EditResultJournal.Clear;
  EditProfitAccount.Clear;
  EditDeficitAccount.Clear;
  EditANouveauJournal.Clear;

  Query := TGQuery.Create(DataModule1.Db,   //-
    'SELECT AFY.Id                      ' + //-
    'FROM FiscalYears AFY               ' + //-
    'WHERE AFY.ResultMoveId IS NOT NULL ' + //-
    'ORDER BY AFY.StartDate DESC        ');
  try
    // Search Journals in the first previous one
    SelectJournals(Query.Fields[0].AsInteger);
    // Search Accounts in all previous fiscal years
    while ((EditProfitAccount.Id = 0) or (EditDeficitAccount.Id = 0)) and
      not Query.EOF do
    begin
      SelectResultAccounts(Query.Fields[0].AsInteger);
      Query.Next;
    end;
  finally
    Query.Free;
  end;

  if EditResultJournal.Id = 0 then
  begin
    // Select most populated general journal opened at end date
    Query := TGQuery.Create(DataModule1.Db,
      'SELECT AJN.Id, AJN.Name                                            ' + //-
      'FROM Journals AJN                                                  ' + //-
      'LEFT JOIN Moves AEH ON AEH.JournalId = AJN.Id                      ' + //-
      'WHERE AJN.JournalClass = ' + IntToStr(Journal_general) + '         ' + //-
      '  AND (AJN.CloseDate IS NULL                                       ' + //-
      '       OR AJN.CloseDate < ' + DateSql(EditFiscalYear.EndDate) + ') ' + //-
      'GROUP BY AJN.Id                                                    ' + //-
      'ORDER BY COALESCE(COUNT(*),0) DESC                                 ');
    try
      EditResultJournal.Id := Query.Fields[0].AsInteger;
      EditResultJournal.Text := Query.Fields[1].AsString;
    finally
      Query.Free;
    end;
  end;

  if EditANouveauJournal.Id = 0 then
  begin
    // Select less populated general journal opened at end date + 1
    Query := TGQuery.Create(DataModule1.Db,
      'SELECT AJN.Id, AJN.Name                                                ' + //-
      'FROM Journals AJN                                                      ' + //-
      'LEFT JOIN Moves AEH ON AEH.JournalId = AJN.Id                          ' + //-
      'WHERE AJN.JournalClass = ' + IntToStr(Journal_general) + '             ' + //-
      '  AND (AJN.CloseDate IS NULL                                           ' + //-
      '       OR AJN.CloseDate < ' + DateSql(EditFiscalYear.EndDate + 1) + ') ' + //-
      'GROUP BY AJN.Id                                                        ' + //-
      'ORDER BY COALESCE(COUNT(*),0) ASC                                      ');
    try
      EditANouveauJournal.Id := Query.Fields[0].AsInteger;
      EditANouveauJournal.Text := Query.Fields[1].AsString;
    finally
      Query.Free;
    end;
  end;

end;

//--------------------------------------------------------------------------
//  Check every Journal is not already locked, and set a lock
//--------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.LockAllJournals(
  const aStartModDate, aEndModDate: TDateTime);

var
  List: TStringList;

begin
  List := TStringList.Create;
  try
    try
      CheckConcurrentJournals(List, aStartModDate, aEndModDate + 1);
      glabel1.Caption := '';
      glabel1.Font.Color := clGreen;
    except
      on e: Exception do
      begin
        glabel1.Caption := e.message;
        glabel1.Font.Color := clRed;
      end;
    end;
  finally
    List.Free;
  end;
end;

//--------------------------------------------------------------------------
//  Display data on Form
//--------------------------------------------------------------------------
procedure TFormEndFiscalPeriod.Display(const aId: TId);

var
  Query: TGQuery;
  ResultAmount: TAmount;

begin
  BtnSave.Enabled := False;
  EditProfitAccount.Visible := False;
  EditDeficitAccount.Visible := False;
  assert(aId <> 0);

  // Existing FiscalYear
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT StartDate,EndDate,Active        ' + //-
    'FROM FiscalYears FYE                   ' + //-
    'WHERE Id = ' + IdSql(aId), WITHOUT_LOCK);
  try
    EditFiscalYear.StartDate := Query.Fields[0].AsDateTime;
    EditFiscalYear.EndDate := Query.Fields[1].AsDateTime;

    // Compute ResultAmount
    ResultAmount := Datamodule1.Db.SelectSqlInteger(
      'SELECT SUM(ML.Amount)                                        ' + //-
      'FROM Moves M                                                 ' + //-
      'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id                ' + //-
      'INNER JOIN Accounts AC ON AC.Id=ML.AccountId                 ' + //-
      'WHERE M.MoveDate >= ' + DateSql(EditFiscalYear.StartDate) + '' + //-
      '  AND M.MoveDate <= ' + DateSql(EditFiscalYear.EndDate) + '  ' + //-
      '  AND AC.ANouveau = 0                                        ');

    // update form depending on profit or deficit
    if ResultAmount > 0 then
    begin
      EditResultAmount.Caption :=
        TranslateText(ClassName, 'EditResultAmount.Caption.Deficit');
      EditDeficitAccount.Visible := True;
    end
    else
    begin
      EditResultAmount.Caption :=
        TranslateText(ClassName, 'EditResultAmount.Caption.Profit');
      EditProfitAccount.Visible := True;
      // display absolute value
      ResultAmount := -ResultAmount;
    end;
    EditResultAmount.Text := FormatAmount(ResultAmount);
  finally
    Query.Free;
  end;

  // Find journals and accounts used in a previous fiscal year
  SelectJournalsAndAccounts(aId);
  FId := aId;
  LockAllJournals(EditFiscalYear.StartDate, EditFiscalYear.EndDate);
  EditChange(nil);
end;

end.







