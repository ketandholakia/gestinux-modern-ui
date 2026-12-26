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

unit UnitBankStatements;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  UnitImport,
  UnitDatamodule,
  gedit,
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
  GGrid,
  DB,
  Grids,
  GEditButton,
  GDateEdit,
  GLabel,
  GButton,
  GForm,
  GCommon,
  GDbConnection,
  GPanel,
  UnitImportCommon;

type

  { TFormBankStatements }

  TFormBankStatements = class(TGForm)
    BtnImport: TGButton;
    BtnMatch: TGButton;
    BtnDelete: TGButton;
    BtnGenerateAccountingRecord: TGButton;
    EditFinalBalance: TGEdit;
    EditStartDate: TGEdit;
    EditBank: TGEditButton;
    EditInitialBalance: TGEdit;
    LabelFirstUnmatchedStatement: TGLabel;
    LabelFirstUnmatchedAccounting: TGLabel;
    LabelMatchingAccountingLines: TGLabel;
    LabelBankOperations: TGLabel;
    Gridbankstatements: TGGrid;
    GridAccounting: TGGrid;
    PanelRightTop: TGPanel;
    PanelRight: TGPanel;
    PanelLeftTop: TGPanel;
    PanelLeft: TGPanel;
    PanelBottom: TGPanel;
    PanelTop: TGPanel;
    Splitter1: Tsplitter;
    procedure Btnbanksclick(Sender: TObject);
    procedure BtnImportClick(Sender: TObject);
    procedure BtnDeleteClick(Sender: TObject);
    procedure BtnDisplayBankStatementsClick(Sender: TObject);
    procedure BtnMatchClick(Sender: TObject);
    procedure BtnGenerateAccountingRecordClick(Sender: TObject);
    procedure Formclose(Sender: TObject; var Closeaction: Tcloseaction);
    procedure FormCloseQuery(Sender: TObject; var Canclose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure FormShow(Sender: TObject);
    procedure GridBankStatementsGetCellEditable(Sender: TObject;
      ACol, ARow: integer; var Value: boolean);
    procedure GridBankStatementsKeyDown(Sender: TObject; var Key: word;
      Shift: TShiftState);
    procedure GridAccountingCompareCells(Sender: TObject;
      Acol, Arow, Bcol, Brow: integer; var Result: integer);
    procedure GridAccountingDblClick(Sender: TObject);
    procedure GridBankStatementsSelection(Sender: TObject; aCol, aRow: integer);
    procedure GridBankStatementsValidateEntry(Sender: TObject;
      aCol, aRow: integer; const OldValue: string; var NewValue: string);
    procedure GridBankStatementsValidRow(Sender: TObject; ARow: integer);
    procedure Translate; override;
  private
    // For selected bank
    InitialDate: TDateTime;
    LastDate: TDateTime;
    CurrentBalance: TAmount;
    EditingBankStatement: boolean;
    SelectedRow: integer;
    procedure BankStatementsChange(const aRow: integer);
    procedure CloseBankJournal;
    procedure DeleteBankStatement(aRow: integer);
    function EmptyRow(const aRow: integer): boolean;
    function GetAmount(const aCol, aRow: integer): TAmount;
    function GetBalance(const aRow: integer): TAmount;
    function Getbankstatementsmemo(const aCol, Arow: integer): string;
    function GetDate(const aRow: integer): TDateTime;
    procedure GetFirstUnmatchedStatement;
    procedure GetFirstUnmatchedAccountingRecord(const aStartDate: TDateTime);
    procedure InitBank;
    procedure InitForm;
    function Ismatched(const Arow: integer): boolean;
    procedure MemoBankStatementLine(const Arow: integer);
    procedure Setbankstatementsmemo(const ACol, Arow: integer; const Value: string);
    procedure ValidDate(const aOldValue: string; var aNewValue: string);
    procedure ValidText(const aOldValue: string; var aNewValue: string);
    procedure ValidAmount(var aNewValue: string);
    procedure ValidDebit(const aOldValue: string; var aNewValue: string;
      const aRow: integer);
    procedure ValidCredit(const aOldValue: string; var aNewValue: string;
      const aRow: integer);
    procedure WriteAmount(const aAmount: integer; const aRow: integer);
  public
    JournalCode: string;
    JournalId: TId;
    JournalAccount: string;
    JournalAccountId: TId;
    JournalCloseDate: TDateTime;
    StartDate: TDateTime;
    FirstUnmatchedStatementDate: TDateTime;
    FirstUnmatchedAccountingDate: TDateTime;
    class function Import(const aChained : boolean; const aParamFileName: TFileName): boolean;
    class procedure Launch(const aParentForm: TGForm);
  end;

var
  FormBankStatements: TFormBankStatements;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  GDbConnectionBase,
  GMessage,
  UnitJournals,
  UnitAccounts,
  UnitAccountsBase,
  UnitBankStatementsBase;

const
  Col_BankStatement_Date = 0;
  Col_BankStatement_Text = 1;
  Col_BankStatement_Debit = 2;
  Col_BankStatement_Credit = 3;
  Col_BankStatement_Max = Col_BankStatement_Credit;
  // only in Memo
  Col_BankStatement_Id = 5;
  Col_BankStatement_MatchedAccountingLine = 6;

type
  TBankStatementsMemo = class
    Memo: array[Col_BankStatement_Date..Col_BankStatement_MatchedAccountingLine] of
    string;
  end;

const
  Col_AccountingLine_Date = 0;
  Col_AccountingLine_Text = 1;
  Col_AccountingLine_Account = 2;
  Col_AccountingLine_Id = 3;

//-------------------------------------------------------------------------------------------
//  To show the form
//-------------------------------------------------------------------------------------------
class procedure TFormBankStatements.Launch(const aParentForm: TGForm);

var
  Ok: boolean;

begin
  // Check one cash journal is properly defined
  repeat
    Ok := Datamodule1.Db.ExistingQuery(//-
      'SELECT 1 FROM Journals J                            ' + //-
      'INNER JOIN Accounts AC ON AC.Id = J.LinkedAccountId ' + //-
      'WHERE JournalClass = ' + IntToStr(Journal_cash));
    if not Ok then
    begin
      if DisplayMessage(aParentForm, 'TFormBankStatements', 'DefineCashJournal',
        [], mtConfirmation, '') = mrNo then
        exit;
      TFormJournals.Launch;
    end;
  until Ok;

  if FormBankStatements = nil then
    Application.CreateForm(TFormBankStatements, FormBankStatements);

  FormBankStatements.InitForm;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormBankStatements)
  else
    FormBankStatements.ShowModal;
  // should not be useful...
  // but there is a bug at the second time the procedure is called after adding a bank statement line
  FormBankStatements.Free;
  FormBankStatements := nil;
end;

function TFormBankStatements.Getbankstatementsmemo(const aCol, Arow: integer): string;

begin
  assert(aCol <= Col_BankStatement_MatchedAccountingLine, 'Col=' + IntToStr(aCol));
  assert(aRow < GridBankStatements.RowCount, 'Row=' + IntToStr(aRow));
  if GridBankStatements.Objects[0, aRow] = nil then
    Result := EmptyString
  else
    Result := TBankStatementsMemo(GridBankStatements.Objects[0, aRow]).Memo[aCol];

end;

procedure TFormBankStatements.Setbankstatementsmemo(const ACol, Arow: integer;
  const Value: string);

begin
  assert(aCol <= Col_BankStatement_MatchedAccountingLine, 'Col=' + IntToStr(aCol));
  assert(aRow < GridBankStatements.RowCount, 'Row=' + IntToStr(aRow));
  if GridBankStatements.Objects[0, aRow] = nil then
    GridBankStatements.Objects[0, aRow] := TBankStatementsMemo.Create;
  TBankStatementsMemo(GridBankStatements.Objects[0, aRow]).Memo[aCol] := Value;
end;


procedure TFormBankStatements.InitForm;

begin
  BtnDelete.Enabled := False;
  BtnMatch.Enabled := False;
  BtnGenerateAccountingRecord.Enabled := False;
  GridBankStatements.Enabled := False;
  GridAccounting.Enabled := False;

  // get bank previously selected
  EditBank.Id := IniFileParam.ReadInteger(CurrentConfiguration, 'BankJournalId', 0);
  if EditBank.Id <> 0 then
    InitBank;
end;

//-------------------------------------------------------------------
//  Read translations
//-------------------------------------------------------------------
procedure TFormBankStatements.FormCreate(Sender: TObject);

begin
  // default values when no translation
  GridBankStatements.Cells[Col_BankStatement_Date, 0] := 'Date';
  GridBankStatements.Cells[Col_BankStatement_Text, 0] := 'Text';
  GridBankStatements.Cells[Col_BankStatement_Debit, 0] := 'Debit';
  GridBankStatements.Cells[Col_BankStatement_Credit, 0] := 'Credit';

  GridAccounting.Cells[Col_AccountingLine_Date, 0] := 'Date';
  GridAccounting.Cells[Col_AccountingLine_Text, 0] := 'Text';
  GridAccounting.Cells[Col_AccountingLine_Account, 0] := 'Account';

  // blank column to retain focus after a statement line entry
  GridBankStatements.ColWidths[Col_BankStatement_Max + 1] := 10;

  PanelLeft.Width := IniFileParam.ReadInteger(Name, 'PanelLeft.Width', PanelLeft.Width);

  // Hide column used to store invisible data (can't use invisible in 0.28.2)
  GridAccounting.ColWidths[Col_AccountingLine_Id] := 0;

end;

//-------------------------------------------------------------------
//  Save form size
//-------------------------------------------------------------------
procedure TFormBankStatements.CloseBankJournal;

var
  Date: TDateTime;
  Sql: string;

begin
  if Gridbankstatements.RowCount <= 1 then
    // no line
    exit;

  // find first accounting date unmatched
  Date := Datamodule1.Db.SelectSqlDate(//-
    'SELECT Min(M.MoveDate) FROM Moves M                             ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id                   ' + //-
    'LEFT JOIN BankStatementsMoveLines BSML ON BSML.MoveLineId=ML.Id ' + //-
    'WHERE M.JournalId = ' + IdSql(JournalId) + '                    ' + //-
    '  AND ML.AccountId = ' + IdSql(JournalAccountId) + '            ' + //-
    '  AND BSML.Id IS NULL ');

  // find last accounting date matched before this date
  Sql := 'SELECT Max(M.MoveDate) FROM Moves M                          ' +
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id                     ' +
    'INNER JOIN BankStatementsMoveLines BSML ON BSML.MoveLineId=ML.Id  ' +
    'WHERE M.JournalId = ' + IdSql(JournalId) + '                      ' +
    '  AND ML.AccountId = ' + IdSql(JournalAccountId);
  if Date > 0 then
    // no line unmatched
    Sql += ' AND M.MoveDate < ' + DateSql(Date);

  Date := Datamodule1.Db.SelectSqlDate(Sql);
  if Date = 0 then
    // no accounting line is matched
    exit;

  // check journal not already closed
  if Date <= DataModule1.Db.SelectSqlDate(
    'SELECT CloseDate FROM Journals WHERE Id = ' + IdSql(EditBank.Id)) then
    // journal already closed
    exit;

  if ConfirmationMessage('CloseBankJournal', [EditBank.Text, DateToStr(Date)]) =
    mrYes then
  begin
    DataModule1.Db.ExecSql('UPDATE Journals SET CloseDate = ' + DateSql(
      Date) + ' WHERE Id = ' + IdSql(EditBank.Id));
    Datamodule1.Db.Commit;
  end;
end;

//-------------------------------------------------------------------
//  Save form size
//-------------------------------------------------------------------
procedure TFormBankStatements.Formclose(Sender: TObject; var Closeaction: Tcloseaction);

begin
  // workaround for bug 34930
  Gridbankstatements.Options := Gridbankstatements.Options - [goAlwaysShowEditor];
  CloseBankJournal;
  IniFileParam.WriteInteger(Name, 'PanelLeft.Width', PanelLeft.Width);
end;

//----------------------------------------------------------------------
//  Confirm before closing form
//----------------------------------------------------------------------
procedure TFormBankStatements.FormCloseQuery(Sender: TObject; var Canclose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(EditingBankStatement);
  CanClose := True;
end;

//----------------------------------------------------------------------
//  Get the first unmatched line
//----------------------------------------------------------------------
procedure TFormBankStatements.GetFirstUnmatchedStatement;

begin
  FirstUnmatchedStatementDate := Datamodule1.Db.SelectSqlDate(  //-
    'SELECT Min(BS.Date)                   ' + //-
    'FROM BankStatements BS                ' + //-
    'LEFT JOIN BankStatementsMoveLines BSML' + //-
    '       ON BSML.BankStatementId=BS.Id  ' + //-
    'WHERE BS.JournalId = ' + IdSql(EditBank.Id) + //-
    '  AND BSML.Id IS NULL ');
end;

//----------------------------------------------------------------------
//  Get the first unmatched accounting record
//----------------------------------------------------------------------
procedure TFormBankStatements.GetFirstUnmatchedAccountingRecord(
  const aStartDate: TDateTime);

begin
  FirstUnmatchedAccountingDate := Datamodule1.Db.SelectSqlDate(  //-
    'SELECT Min(M.MoveDate)                                  ' + //-
    'FROM Moves M                                            ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id           ' + //-
    'LEFT JOIN BankStatementsMoveLines BSML                  ' + //-
    '       ON BSML.MoveLineId=ML.Id                         ' + //-
    'WHERE M.MoveDate >= ' + DateSql(aStartDate) + '         ' + //-
    '  AND M.JournalId = ' + IdSql(EditBank.Id) + '          ' + //-
    '  AND ML.AccountId = ' + IdSql(JournalAccountId) + '    ' + //-
    '  AND BSML.Id IS NULL                                   ');
end;

//-------------------------------------------------------------------
//  When a bank is selected
//-------------------------------------------------------------------
procedure TFormBankStatements.InitBank;

var
  Query: TGQuery;
  ANouveauId: TId;

begin
  Query := TGQuery.Create(Datamodule1.Db,
    'SELECT J.Code,J.Name,AC.Account,J.Id,AC.Id,J.CloseDate ' + //-
    'FROM Journals J                                        ' + //-
    'LEFT OUTER JOIN Accounts AC ON AC.Id=J.LinkedAccountId ' + //-
    'WHERE J.Id = ' + IdSql(EditBank.Id));
  if Query.EOF then
  begin
    ActiveControl := EditBank;
    AbortMessage('InvalidBankJournal', [], '');
  end;
  JournalCode := Query.Fields[0].AsString;
  JournalId := Query.Fields[3].AsInteger;
  EditBank.Text := Query.Fields[1].AsString;

  if Query.Fields[2].IsNull then
  begin
    ActiveControl := EditBank;
    AbortMessage('InvalidBankJournal', [], '');
  end;
  JournalAccount := Query.Fields[2].AsString;
  JournalAccountId := Query.Fields[4].AsInteger;
  JournalCloseDate := Query.Fields[5].AsDateTime;

  // Get last closed period
  InitialDate := DataModule1.Db.SelectSqlDate(
    'SELECT MIN(StartDate) FROM FiscalYears WHERE Active = 1');
  Assert(InitialDate >= 0);

  // Get ANouveau
  ANouveauId := DataModule1.Db.SelectSqlInteger(
    'SELECT ANouveauMoveId FROM FiscalYears WHERE EndDate = ' +
    DateSql(InitialDate - 1));
  if ANouveauId = 0 then
    CurrentBalance := 0
  else
    CurrentBalance := DataModule1.Db.SelectSqlInteger(
      'SELECT ML.Amount                                   ' + //-
      'FROM Moves M                                       ' + //-
      'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id      ' + //-
      'WHERE M.Id = ' + IdSql(ANouveauId) + '             ' + //-
      '  AND ML.AccountId = ' + IdSql(JournalAccountId));

  // Get first date with unmatched bankstatement
  GetFirstUnmatchedStatement;

  // Get first date with unmatched accounting line in the journal+Account
  GetFirstUnmatchedAccountingRecord(InitialDate);
  Translate;

  if FirstUnmatchedStatementDate = 0 then
  begin
    // start date is the first date after the last bank statement
    StartDate := Datamodule1.Db.SelectSqlDate(  //-
      'SELECT Max(BS.Date)                    ' + //-
      'FROM BankStatements BS                 ' + //-
      'WHERE BS.JournalId = ' + IdSql(EditBank.Id));
    if StartDate > 0 then
      StartDate := StartDate + 1;
  end
  else
  begin
    if (FirstUnmatchedStatementDate = 0) or (FirstUnmatchedAccountingDate <
      FirstUnmatchedStatementDate) then
      StartDate := FirstUnmatchedAccountingDate
    else
      StartDate := FirstUnmatchedStatementDate;
  end;

  if StartDate = 0 then
    StartDate := InitialDate;

  if StartDate = 0 then
    EditStartDate.Clear
  else
    EditStartDate.Text := DateToStr(StartDate);

  // Get matched balance in journal before this date
  CurrentBalance += DataModule1.Db.SelectSqlInteger(
    'SELECT SUM(ML.Amount)                                      ' + //-
    ' FROM Moves M                                              ' + //-
    ' INNER JOIN MoveLines ML                                   ' + //-
    '         ON ML.MoveNumber=M.Id                             ' + //-
    '        AND ML.AccountId = ' + IdSql(JournalAccountId) + ' ' + //-
    'LEFT JOIN BankStatementsMoveLines BSML                     ' + //-
    '       ON BSML.MoveLineId=ML.Id                            ' + //-
    'WHERE MoveDate >= ' + DateSql(InitialDate) + '             ' + //-
    '  AND MoveDate < ' + DateSql(StartDate) + '                ' + //-
    '  AND JournalId = ' + IdSql(EditBank.Id) + '               ' + //-
    '  AND AccountId = ' + IdSql(JournalAccountId) + '          ' + //-
    '  AND BSML.Id IS NOT NULL                                  ');
  EditInitialBalance.Text := FormatAmount(CurrentBalance);
  EditFinalBalance.Clear;

  BtnDisplayBankStatementsClick(nil);

  // memo selected bank
  IniFileParam.WriteInteger(CurrentConfiguration, 'BankJournalId', EditBank.Id);
  BtnImport.Enabled := True;
end;

//-------------------------------------------------------------------
//  Clicking button to select a bank
//-------------------------------------------------------------------
procedure TFormBankStatements.Btnbanksclick(Sender: TObject);

begin
  if TFormJournals.Select(EditBank,
    'LinkedAccountId IS NOT NULL AND LinkedAccountId <> 0 AND JournalClass=' +
    IntToStr(Journal_cash)) then
    InitBank;
end;


//------------------------------------------------------------------
//  Delete a bank statement and it's matching accounting line if any
//------------------------------------------------------------------
procedure TFormBankStatements.DeleteBankStatement(aRow: integer);

var
  Id: string;
  Delta: TAmount;

begin
  if not EmptyRow(aRow) and (ConfirmationMessage('DeleteBankStatement', []) <>
    mrYes) then
    Abort;

  // the matching
  Id := GetBankStatementsMemo(Col_BankStatement_MatchedAccountingLine, aRow);
  if Id = EmptyString then
    Delta := 0
  else
  begin
    // already matched, delete matching without confirmation
    DataModule1.Db.ExecSql('DELETE FROM BankStatementsMoveLines WHERE Id = ' + Id);
    Delta := GetBalance(aRow);
  end;
  // the bank statement line
  Id := GetBankStatementsMemo(Col_BankStatement_Id, aRow);
  if Id <> EmptyString then
    DataModule1.Db.ExecSql('DELETE FROM BankStatements WHERE Id = ' + Id);
  DataModule1.Db.Commit;
  CurrentBalance += Delta;
  EditFinalBalance.Text := FormatAmount(CurrentBalance);
  GridBankStatements.DeleteRow(aRow);
end;

//------------------------------------------------------------------
//  Delete with button
//------------------------------------------------------------------
procedure TFormBankStatements.BtnDeleteClick(Sender: TObject);

begin
  DeleteBankStatement(GridBankStatements.Row);
  GridBankStatements.Col := Col_BankStatement_Date;
  BankStatementsChange(GridBankStatements.Row);
  Gridbankstatements.Invalidate;
end;

// -------------------------------------------------------------------------------
// Memorize the grid value to detect changes
// -------------------------------------------------------------------------------
procedure TFormBankStatements.MemoBankStatementLine(const Arow: integer);

var
  K: integer;

begin
  assert(aRow < GridBankStatements.RowCount);
  for K := Col_BankStatement_Date to Col_BankStatement_Credit do
    SetBankStatementsMemo(K, aRow, GridBankStatements.Cells[K, aRow]);
end;

// -------------------------------------------------------------------------------
// Fill the bank statements grid (left pane)
// -------------------------------------------------------------------------------
procedure TFormBankStatements.BtnDisplayBankStatementsClick(Sender: TObject);

var
  Query: TGQuery;
  R: integer;

begin
  if EditBank.Text = '' then
    exit;

  GridBankStatements.BeginUpdate;
  try
    LastDate := StartDate;
    GridBankStatements.DeleteAllRows;
    R := 0;
    // get lines
    Query := TGQuery.Create(DataModule1.Db,
      'SELECT BS.Id, BS.Date, BS.Text, BS.Amount, BSML.Id ' + //-
      'FROM BankStatements BS                             ' + //-
      'LEFT JOIN BankStatementsMoveLines BSML             ' + //-
      '       ON BSML.BankStatementId=BS.Id               ' + //-
      'WHERE BS.JournalId = ' + IdSql(EditBank.Id) + '    ' + //-
      '  AND BS.Date   >= ' + DateSql(StartDate) + '      ' + //-
      'ORDER BY BS.Date, BS.Id');
    try
      while not Query.EOF do
      begin
        GridBankStatements.AddRow;
        Inc(R);
        LastDate := Query.Fields[1].AsDateTime;
        GridBankStatements.Cells[Col_BankStatement_Date, R] := Query.Fields[1].AsString;
        GridBankStatements.Cells[Col_BankStatement_Text, R] := Query.Fields[2].AsString;
        WriteAmount(Query.Fields[3].AsInteger, R);
        MemoBankStatementLine(R);
        SetBankStatementsMemo(Col_BankStatement_Id, R, Query.Fields[0].AsString);
        SetBankStatementsMemo(Col_BankStatement_MatchedAccountingLine, R,
          Query.Fields[4].AsString);
        Query.Next;
      end;
    finally
      Query.Free;
    end;

    // Last line remains empty for entry
    GridBankStatements.AddRow;
    MemoBankStatementLine(GridBankStatements.RowCount - 1);
    // goto first line
    GridBankStatements.Row := 1;
    BankStatementsChange(GridBankStatements.Row);
    FormBankStatements.GridBankStatements.Enabled := True;
    FormBankStatements.GridAccounting.Enabled := True;
    EditingBankStatement := False;
  finally
    GridBankStatements.SetColDefaultSize;
    GridBankStatements.EndUpdate;
  end;
  ActiveControl := GridBankStatements;
end;

//------------------------------------------------------------------
//  Match a bank statement with an accounting line
//------------------------------------------------------------------
procedure TFormBankStatements.BtnMatchClick(Sender: TObject);

var
  Id: TId;

begin
  // to be sure that the line is valid and stored with an Id
  GridBankStatements.ValidateRow(GridBankStatements.Row);

  if not IsMatched(GridBankStatements.Row) then
  begin
    // add match
    try
      Id := Datamodule1.Db.InsertSql('BankStatementsMoveLines',
        'BankStatementId, MoveLineId', //-
        GetBankStatementsMemo(Col_BankStatement_Id, GridBankStatements.Row) +
        ',' + GridAccounting.Cells[Col_AccountingLine_Id, GridAccounting.Row], 'Id');
      DataModule1.Db.Commit;
      SetBankStatementsMemo(Col_BankStatement_MatchedAccountingLine,
        GridBankStatements.Row, IdSql(Id));
      // update balance
      CurrentBalance -= GetBalance(GridBankStatements.Row);
    except
      DataModule1.Db.Rollback;
      raise;
    end;
  end
  else
  begin
    // unmatch
    try
      Datamodule1.Db.ExecSql('DELETE FROM BankStatementsMoveLines WHERE Id = ' +
        GetBankStatementsMemo(Col_BankStatement_MatchedAccountingLine,
        GridBankStatements.Row));
      SetBankStatementsMemo(Col_BankStatement_MatchedAccountingLine,
        GridBankStatements.Row, EmptyString);
      DataModule1.Db.Commit;
      // update balance
      CurrentBalance += GetBalance(GridBankStatements.Row);
    except
      DataModule1.Db.Rollback;
      raise;
    end;
  end;
  EditFinalBalance.Text := FormatAmount(CurrentBalance);
  GridBankStatements.SetFocus;
  if IsMatched(GridBankStatements.Row) then
  begin
    if GridBankStatements.Row = GridBankStatements.RowCount - 1 then
    begin
      // Add a new row
      GridBankStatements.AddRow;
    end
    else
    begin
      // goto next line
      GridBankStatements.Col := Col_BankStatement_Date;
      GridBankStatements.Row := GridBankStatements.Row + 1;
    end;
  end
  else
  begin
    // refresh
    GridBankStatements.Invalidate;
    BtnMatch.Caption := TranslateText(ClassName, 'BtnMatch.Caption');
  end;
  // refresh display
  GetFirstUnmatchedStatement;
  GetFirstUnmatchedAccountingRecord(InitialDate);
  Translate;
end;

//------------------------------------------------------------------
//  Create an accounting record (and match)
//------------------------------------------------------------------
procedure TFormBankStatements.BtnGenerateAccountingRecordClick(Sender: TObject);

var
  TheDate: TDateTime;
  NewAccountingRecordId: TId;
  Amount: TAmount;
  AccountId: TId;

begin
  GridBankStatements.ValidateRow(GridBankStatements.Row );
  TheDate := GetDate(GridBankStatements.Row);
  // Select counterpart AccountId
  AccountId := 0;
  if not TFormAccounts.Select(AccountId) then
    exit;

  // Check AccountId
  if (FormAccounts.QueryHeader.AsInteger <> Header_regular) or
    (FormAccounts.QueryId.AsInteger = JournalAccountId) then
  begin
    AbortMessage('CantChooseThisAccount', [FormAccounts.QueryAccount.AsString],
      HelpKeyWord);
  end;

  try
    // insert new accounting record
    NewAccountingRecordId := InsertAccountingRecord(TheDate, JournalId,
      GridBankStatements.Cells[Col_BankStatement_Text, GridBankStatements.Row]);

    Amount := GetBalance(GridBankStatements.Row);

    // First line (counterpart)
    InsertAccountingLine(NewAccountingRecordId, 1,
      FormAccounts.QueryId.AsInteger, +Amount);

    // Second line (bank)
    GridAccounting.Cells[Col_AccountingLine_Id, GridAccounting.Row] :=
      IdSql(InsertAccountingLine(NewAccountingRecordId, 2,
      JournalAccountId, -Amount));

    // transaction is committed in this procedure
    BtnMatchClick(Sender);
  except
    raise;
    DataModule1.Db.Rollback;
  end;

  // to update buttons and display
  BankStatementsChange(GridBankStatements.Row);
  GridBankStatements.Invalidate;
end;

//---------------------------------------------------------------------------------
//  Display Right panel
//  When changed or validated bank statement line
//  We do not use a SORT clause in the query, to have better portability on different DBMS
//---------------------------------------------------------------------------------
procedure TFormBankStatements.BankStatementsChange(const aRow: integer);

var
  Query, Query2: TGQuery;
  Sql: string;
  MatchedLine: string;
  Amount: TAmount;
  Date: TDateTime;

begin
  GridAccounting.BeginUpdate;
  try
    // clear right panel
    GridAccounting.DeleteAllRows;

    MatchedLine := GetBankStatementsMemo(Col_BankStatement_MatchedAccountingLine, aRow);
    Amount := getBalance(aRow);
    Date := getDate(aRow);

    if (Amount <> 0) and (Date <> 0) then
    begin
      // list matching accounting records
      Query := TGQuery.Create(Self);
      Query2 := TGQuery.Create(Self);
      try
        if MatchedLine = EmptyString then
          // matching accounting lines not already matched
          Sql := 'SELECT M.MoveDate,M.MoveText,ML.Id,M.Id         ' + //-
            'FROM Moves M                                         ' + //-
            'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id        ' + //-
            'INNER JOIN Accounts  AC ON AC.Id=ML.AccountId        ' + //-
            'LEFT JOIN BankStatementsMoveLines BSML               ' + //-
            '       ON BSML.MoveLineId=ML.Id                      ' + //-
            'WHERE ML.AccountId = ' + IdSql(JournalAccountId) + ' ' + //-
            '  AND ML.Amount  = ' + IntToStr(-Amount) + '         ' +
            '  AND BSML.Id IS NULL                                '
        else
          // matched accounting line
          Sql := 'SELECT M.MoveDate,M.MoveText,ML.Id,M.Id  ' + //-
            'FROM Moves M                                  ' + //-
            'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id ' + //-
            'INNER JOIN Accounts  AC ON AC.Id=ML.AccountId ' + //-
            'INNER JOIN BankStatementsMoveLines BSML       ' + //-
            '        ON BSML.MoveLineId=ML.Id              ' + //-
            'WHERE BSML.Id = ' + MatchedLine;

        Query.Select(Datamodule1.Db, Sql);
        while not Query.EOF do
        begin
          GridAccounting.AddRow;
          GridAccounting.Cells[Col_AccountingLine_Date, GridAccounting.RowCount - 1] :=
            Query.Fields[0].AsString;
          GridAccounting.Cells[Col_AccountingLine_Text, GridAccounting.RowCount - 1] :=
            Query.Fields[1].AsString;
          GridAccounting.Cells[Col_AccountingLine_Id, GridAccounting.RowCount - 1] :=
            Query.Fields[2].AsString;
          // find first counterpart
          Query2.Select(Datamodule1.Db,
            'SELECT AC.Account, AC.Name                          ' + //-
            'FROM MoveLines ML                                   ' + //-
            'INNER JOIN Accounts  AC                             ' + //-
            '        ON AC.Id=ML.AccountId                       ' + //-
            'WHERE ML.MoveNumber=' + Query.Fields[3].AsString + '' + //-
            '  AND ML.AccountId <> ' + IdSql(JournalAccountId));
          GridAccounting.Cells[Col_AccountingLine_Account,
            GridAccounting.RowCount - 1] :=
            Query2.Fields[0].AsString + ' ' + Query2.Fields[1].AsString;
          Query.Next;
        end;
      finally
        Query.Free;
        Query2.Free;
      end;
    end;
    if GridAccounting.RowCount > 1 then
    begin
      // sort the accounting grid
      GridAccounting.SortColRow(True, Col_AccountingLine_Date);
      GridAccounting.Row := 1;
    end;
  finally
    GridAccounting.EndUpdate;
    GridAccounting.SetColDefaultSize;
  end;

  // enable buttons
  BtnDelete.Enabled := (GridBankStatements.RowCount > 1);
  BtnGenerateAccountingRecord.Enabled :=
    BtnDelete.Enabled and (Amount <> 0) and ((Date > JournalCloseDate) or
    (JournalCloseDate = 0));
  BtnMatch.Enabled := BtnDelete.Enabled and (Amount <> 0) and
    (GridAccounting.RowCount > 1);

  if MatchedLine = EmptyString then
    BtnMatch.Caption := TranslateText(ClassName, 'BtnMatch.Caption')
  else
    BtnMatch.Caption := TranslateText(ClassName, 'BtnMatch.Caption.Unmatch');

end;

// ----------------------------------------------------------------------------------
// write signed amount in the appropriate column
// ----------------------------------------------------------------------------------
procedure TFormBankStatements.WriteAmount(const aAmount: TAmount; const aRow: integer);

begin
  if aAmount > 0 then
    GridBankStatements.Cells[Col_BankStatement_Debit, aRow] := FormatAmount(aAmount)
  else if aAmount < 0 then
    GridBankStatements.Cells[Col_BankStatement_Credit, aRow] := FormatAmount(-aAmount)
  else
    GridBankStatements.Cells[Col_BankStatement_Credit, aRow] := EmptyString;
end;

// --------------------------------------------------------------------------
// Returns true if no text or amount is entered
// --------------------------------------------------------------------------
function TFormBankStatements.EmptyRow(const aRow: integer): boolean;

var
  Col: integer;

begin
  Result := True;
  for Col := 0 to Col_BankStatement_Max do
  begin
    if (GridBankStatements.Cells[Col, aRow] <> EmptyString) then
    begin
      Result := False;
      break;
    end;
  end;
end;

//--------------------------------------------------------------------------------------------------
//  Check date is valid
//--------------------------------------------------------------------------------------------------
procedure TFormBankStatements.ValidDate(const aOldValue: string; var aNewValue: string);

var
  NewDate: TDateTime;

begin
  if aNewValue = '' then
    AbortMessage('DateRequired', [])
  else
  begin
    try
      // check format
      NewDate := GStrToDate(aNewValue, LastDate);
      aNewValue := DateToStr(NewDate);
      if aNewValue <> aOldValue then
        // check if period is active and journal is not closed
        CheckAccountingDate(JournalId, NewDate);
    except
      on e: Exception do
        AbortMessage(e.message, []);
    end;

    // Date is valid
    if LastDate < NewDate then
      LastDate := NewDate;
  end;
end;

procedure TFormBankStatements.ValidText(const aOldValue: string; var aNewValue: string);

begin
  if trim(aNewValue) = EmptyString then
    AbortMessage('EnterBankStatementText', []);
end;

procedure TFormBankStatements.ValidDebit(const aOldValue: string;
  var aNewValue: string; const aRow: integer);

begin
  try
    ValidAmount(aNewValue);
  except
    on e: Exception do
      AbortMessage(e.message, []);
  end;

  // Erase credit after debit is entered
  if aNewValue <> EmptyString then
    GridBankStatements.Cells[Col_BankStatement_Credit, aRow] := EmptyString;

end;

procedure TFormBankStatements.ValidCredit(const aOldValue: string;
  var aNewValue: string; const aRow: integer);

begin
  try
    ValidAmount(aNewValue);
  except
    on e: Exception do
      AbortMessage(e.message, []);
  end;

  // Erase debit after credit is entered
  if aNewValue <> EmptyString then
    GridBankStatements.Cells[Col_BankStatement_Debit, aRow] := EmptyString;

end;

//-------------------------------------------------------------------
//  Returns amount in a cell
//-------------------------------------------------------------------
function TFormBankStatements.GetAmount(const aCol, aRow: integer): TAmount;

begin
  Result := DecodeAmount(GridBankStatements.Cells[aCol, aRow]);
end;

//-------------------------------------------------------------------
//  Returns balance of a row
//-------------------------------------------------------------------
function TFormBankStatements.GetBalance(const aRow: integer): TAmount;

begin
  Result := GetAmount(Col_BankStatement_Debit, aRow) - GetAmount(
    Col_BankStatement_Credit, aRow);
end;

//-------------------------------------------------------------------
//  Returns date in a cell
//-------------------------------------------------------------------
function TFormBankStatements.GetDate(const aRow: integer): TDateTime;

var
  Val: string;

begin
  Val := GridBankStatements.Cells[Col_BankStatement_Date, aRow];
  if Val = '' then
    Result := 0
  else
    Result := GStrToDate(Val, LastDate);
end;


//-------------------------------------------------------------------
//  Validate an amount and reformat
//-------------------------------------------------------------------
procedure TFormBankStatements.ValidAmount(var aNewValue: string);

var
  Amount: TAmount;

begin
  try
    Amount := DecodeAmount(aNewValue);
  except
    on e: Exception do
      AbortMessage(e.message, []);
  end;

  // reformat
  if Amount = 0 then
    aNewValue := EmptyString
  else
    aNewValue := FormatAmount(Amount);
end;

//-------------------------------------------------------------------
//  Close the form on ESCAPE
//-------------------------------------------------------------------
procedure TFormBankStatements.FormKeyDown(Sender: TObject; var Key: word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
    if EditingBankStatement then
      ActiveControl := EditBank
    else
      Close;
end;

procedure TFormBankStatements.FormShow(Sender: TObject);
begin
  // workaround for bug 34930
  Gridbankstatements.Options := Gridbankstatements.Options + [goAlwaysShowEditor];
end;

//-------------------------------------------------------------------
//  To prevent editing a matched line
//-------------------------------------------------------------------
function TFormBankStatements.Ismatched(const Arow: integer): boolean;

begin
  Result := GetBankStatementsMemo(Col_BankStatement_MatchedAccountingLine, aRow) <>
    EmptyString;
end;

procedure TFormBankStatements.GridBankStatementsGetCellEditable(Sender: TObject;
  ACol, ARow: integer; var Value: boolean);

begin
  Value := not Ismatched(aRow) and (ACol <= Col_BankStatement_Credit);
end;

//-------------------------------------------------------------------
//  F2 key is pressed in BankStatement Grid : match
//-------------------------------------------------------------------
procedure TFormBankStatements.GridBankStatementsKeyDown(Sender: TObject;
  var Key: word; Shift: TShiftState);

begin
  case Key of
    VK_F3:
    begin
      Key := 0;
      BtnMatchClick(Sender);
    end;
  end;
end;

//------------------------------------------------------------------------------------
//  To sort against the absolute difference between bankstatement date and accounting date
//------------------------------------------------------------------------------------
procedure TFormBankStatements.GridAccountingCompareCells(Sender: TObject;
  Acol, Arow, Bcol, Brow: integer; var Result: integer);

var
  BankStatementDate: TDateTime;

begin
  Assert(aRow < GridAccounting.RowCount);
  Assert(bRow < GridAccounting.RowCount);
  if aCol = Col_AccountingLine_Date then
  begin
    BankStatementDate := GetDate(Gridbankstatements.Row);
    Result := abs(trunc(StrToDate(GridAccounting.Cells[ACol, ARow]) -
      BankStatementDate)) - abs(trunc(StrToDate(GridAccounting.Cells[BCol, BRow]) -
      BankStatementDate));
  end
  else
    Result := 0;
end;

//-----------------------------------------------------------------------------
//  Doubleclick to match or unmatch the line
//-----------------------------------------------------------------------------
procedure TFormBankStatements.GridAccountingDblClick(Sender: TObject);

begin
  if BtnMatch.Enabled then
    BtnMatchClick(Sender);
end;

//------------------------------------------------------------------------------
// A new row is selected. Selected Row is the previously selected row
//------------------------------------------------------------------------------
procedure TFormBankStatements.GridBankStatementsSelection(Sender: TObject;
  aCol, aRow: integer);
begin
  if aRow <> SelectedRow then
  begin
    SelectedRow := aRow;
    BankStatementsChange(aRow);
  end;
end;

//------------------------------------------------------------------------------
// Specific validation of a cell
//------------------------------------------------------------------------------
procedure TFormBankStatements.GridBankStatementsValidateEntry(Sender: TObject;
  aCol, aRow: integer; const OldValue: string; var NewValue: string);

begin
  if not EmptyRow(aRow) then
  begin
    case aCol of
      Col_BankStatement_Date: ValidDate(OldValue, NewValue);
      Col_BankStatement_Text: ValidText(OldValue, NewValue);
      Col_BankStatement_Debit: ValidDebit(OldValue, NewValue, aRow);
      Col_BankStatement_Credit: ValidCredit(OldValue, NewValue, aRow);
    end;
    if OldValue <> NewValue then
      BankStatementsChange(aRow);
  end;
end;

//------------------------------------------------------------------------------
// Specific validation of a Row (without individual cell validation)
//------------------------------------------------------------------------------
procedure TFormBankStatements.GridBankStatementsValidRow(Sender: TObject; ARow: integer);
var
  Id: TId;
begin
  if GetBalance(aRow) = 0 then
    AbortMessage('AmountRequired', []);
  try
    // insert or update in database
    if GetBankStatementsMemo(Col_BankStatement_Id, aRow) = EmptyString then
    begin
      // insert new bank statement
      Id := Datamodule1.Db.InsertSql(//-
        'BankStatements', 'JournalId,Date,Text,Amount                       ',//-
        IdSql(EditBank.Id) + ',                                             ' + //-
        DateSql(GetDate(aRow)) + ',                                         ' + //-
        StringSql(GridBankStatements.Cells[Col_BankStatement_Text, aRow]) + ',' + //-
        IntToStr(GetBalance(aRow)), 'Id');
      SetBankStatementsMemo(Col_BankStatement_Id, aRow, IdSql(Id));
    end
    else
    begin
      // update bank statement
      Datamodule1.Db.ExecSql( //-
        'UPDATE BankStatements SET                                                          '
        + //-
        '  Date = ' + DateSql(GetDate(aRow)) +
        ',                                           ' + //-
        '  Text = ' + StringSql(GridBankStatements.Cells[Col_BankStatement_Text, aRow]) +
        ',' + //-
        '  Amount = ' + IntToStr(GetBalance(aRow)) +
        '                                      ' + //-
        'WHERE Id = ' + GetBankStatementsMemo(Col_BankStatement_Id, aRow));
    end;
    Datamodule1.Db.Commit;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
  MemoBankStatementLine(aRow);
  EditingBankStatement := False;
end;

//------------------------------------------------------------------------
//  Dynamic translation
//------------------------------------------------------------------------
procedure TFormBankStatements.Translate;
begin
  inherited Translate;
  if FirstUnmatchedStatementDate > 0 then
    LabelFirstUnmatchedStatement.Caption :=
      TranslateMessage(ClassName, 'FirstUnmatchedStatement',
      [datetostr(FirstUnmatchedStatementDate)])
  else
    LabelFirstUnmatchedStatement.Caption := '';
  if FirstUnmatchedAccountingDate > 0 then
    LabelFirstUnmatchedAccounting.Caption :=
      TranslateMessage(ClassName, 'FirstUnmatchedAccounting',
      [datetostr(FirstUnmatchedAccountingDate)])
  else
    LabelFirstUnmatchedAccounting.Caption := '';
end;

//------------------------------------------------------------------------
//  Call to import bank statements
//------------------------------------------------------------------------
class function TFormBankStatements.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitBankStatementsBase.ImportDefinition,
                               aParamFileName );
end;

//-------------------------------------------------------------------
//  Clicking button to import bank statements
//-------------------------------------------------------------------
procedure TFormBankStatements.BtnImportClick(Sender: TObject);

var
  Code : string;
  ParamFileName: TFileName;

begin
  Assert(EditBank.Id <> 0);
  // get param filename depending on journal's id
  Code := 'BankStatements_' + IdSql(EditBank.Id);
  ParamFileName := IniFileParam.ReadString(Name, Code, '');
  if ParamFileName = '' then
    // default
    ParamFileName := ChangeFileExt(DIR_IMPORTS + Code, '.ini');
  Import(False, ParamFileName);
  // save param filename
  if Assigned(FormImport) and FileExists(FormImport.EditParamsFileName.FileName) then
    IniFileParam.WriteString ( Name, Code, FormImport.EditParamsFileName.FileName );
  InitBank;
end;


end.
