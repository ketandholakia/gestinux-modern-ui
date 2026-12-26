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

unit UnitReconciliation;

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
  ExtCtrls,
  Buttons,
  Grids,
  GGrid,
  GForm,
  GButton,
  GLabel,
  GCommon,
  GEditbutton,
  GPanel;

type

  { TObjAmount }

  TObjAmount = class
  private
    FAmount : TAmount;
  public
    constructor Create ( const aAmount : TAmount );
    property Amount : TAmount read FAmount;
  end;

  TReconciliedRows = array of string;

  { TFormReconciliation }

  TFormReconciliation = class(TGForm)
    BtnRegularisation: TGButton;
    BtnPrevAccount: TGButton;
    BtnNextAccount: TGButton;
    BtnDeleteRegul: TGButton;
    EditAccount: TGEditButton;
    LabelCheckedLines: TGLabel;
    PanelTop: TGPanel;
    Grid: TGGrid;
    BtnOk: TGButton;
    PanelBottom: TGPanel;
    LabelBalanceValue: TGLabel;
    LabelBalance: TGLabel;
    procedure BtnDeleteRegulClick(Sender: TObject);
    procedure BtnNextAccountClick(Sender: TObject);
    procedure BtnOkClick(Sender: TObject);
    procedure BtnPrevAccountClick(Sender: TObject);
    procedure BtnRegularisationClick(Sender: TObject);
    procedure EditAccountButtonClick(Sender: TObject);
    procedure EditAccountChange(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure GridGetRowDeletable(Sender: TObject; ARow: integer;
      var Value: boolean);
    procedure GridHeaderClick(Sender: TObject; IsColumn: boolean; Index: integer);
    procedure Gridkeydown(Sender: TObject; var Key: word; Shift: Tshiftstate);
    procedure Gridkeyup(Sender: TObject; var Key: word; Shift: Tshiftstate);
    procedure Gridmouseup(Sender: TObject; Button: Tmousebutton;
      Shift: Tshiftstate; X, Y: integer);
    procedure GridSelectCell(Sender: TObject; aCol, aRow: Integer;
      var CanSelect: Boolean);
  private
    RegulJournalId : TId;
    RegulJournalCode : string;
    RegulDebitAccountId : TId;
    RegulCreditAccountId : TId;
    RegulMax : TAmount;
    procedure CheckOrUncheck(Arow: integer);
    procedure FillGridAmount(const aGrid: TGGrid; const aRow: integer;
      const aAmount: TAmount; const aCol_debit, aCol_Credit: integer);
    function GetAmount(aRow: integer): TAmount;
    procedure Initaccountreconciliation;
    procedure InsertRegularisation;
    procedure UpdatePanelBottom(const aReconciliationString: string);
    procedure DisplayCaption;
  public
    AccountToReconcile: string;
    ReconciliationString: string;
    ReconciliedRows: TReconciliedRows;
    InitialLineId: string;
    procedure FirstAccount;
    procedure FillGrid;
    procedure Translate; override;
    class procedure Launch_AccountReconciliation;
  end;

function NewReconciliationString: string;

var
  FormReconciliation: TFormReconciliation;

implementation

{$R *.lfm}

uses
  LclType,
  GTranslationsBase,
  GDbConnection,
  GDbConnectionBase,
  UnitDataModule,
  UnitJournals,
  UnitAccounts,
  UnitAccountsBase;

const
  Col_Journal = 0;
  Col_Date = 1;
  Col_Text = 2;
  Col_Debit = 3;
  Col_Credit = 4;
  Col_Reconcile = 5;
  Col_Date_Sort = 6;
  Col_Amount_sort = 7;
  Col_AccountingLineId = 8;

{ TObjAmount }

constructor TObjAmount.Create(const aAmount: TAmount);
begin
  Inherited Create;
  FAmount := aAmount;
end;

//-----------------------------------------------------------------------------
//   Fill a grid cell with an amount
//-----------------------------------------------------------------------------
procedure TFormReconciliation.FillGridAmount(const aGrid: TGGrid; const aRow: integer;
  const aAmount: TAmount; const aCol_debit, aCol_Credit: integer);
begin
  if aAmount > 0 then
  begin
    aGrid.Cells[aCol_Debit, aRow] := FormatAmount(aAmount);
    aGrid.Cells[aCol_Credit, aRow] := EmptyString;
  end;
  if aAmount < 0 then
  begin
    aGrid.Cells[aCol_Debit, aRow] := EmptyString;
    aGrid.Cells[aCol_Credit, aRow] := FormatAmount(-aAmount);
  end;
  aGrid.Cells[Col_Amount_sort, aRow] := IntToStr(1000000000000 + Abs(aAmount) );
  aGrid.Objects[Col_Amount_sort, aRow] := TObjAmount.Create(aAmount);
end;

//-----------------------------------------------------------------------------
//  Enable buttons and display balance on bottom panel
//-----------------------------------------------------------------------------
procedure TFormReconciliation.UpdatePanelBottom(const aReconciliationString: string);

var
  Row: integer;
  Balance: integer;
  CheckedRows: integer;

begin
  // compute balance
  CheckedRows := 0;
  Balance := 0;
  for Row := 1 to Grid.RowCount - 1 do
  begin
    if Grid.Cells[Col_Reconcile, Row] = '1' then
    begin
      Inc(CheckedRows);
      Balance := Balance + GetAmount(Row);
    end;
  end;

  if aReconciliationString = '' then
  begin
    BtnOk.Enabled := (Balance = 0) and (CheckedRows > 0);
    if BtnOk.Enabled then
      LabelBalance.Font.Color := clGreen
    else
      LabelBalance.Font.Color := clRed;
    LabelBalanceValue.Font.Color := LabelBalance.Font.Color;
    LabelBalanceValue.Caption := FormatAmount(Balance);
    LabelCheckedLines.Caption := '(' + IntToStr(CheckedRows) + ')';
    LabelBalance.Visible := True;
    LabelBalanceValue.Visible := True;
    BtnRegularisation.Visible := (RegulJournalId > 0) and
                                 ((RegulDebitAccountId > 0) or (Balance < 0)) and
                                 ((RegulCreditAccountId > 0) or (Balance > 0)) and
                                 (Balance <> 0) and
                                 (Abs(Balance) < RegulMax) and
                                 (CheckedRows > 1);
    BtnDeleteRegul.Visible := Grid.Cells[Col_AccountingLineId,Grid.row] = '';
  end
  else
  begin
    BtnOk.Enabled := True;
    BtnRegularisation.Visible := False;
    BtnDeleteRegul.Visible := False;
    LabelBalance.Visible := False;
    LabelBalanceValue.Visible := False;
  end;
end;

procedure TFormReconciliation.DisplayCaption;

begin
  if ReconciliationString = '' then
    Caption := TranslateText(ClassName, 'Reconciliation', 'Reconciliation')
  else
    Caption := TranslateText(ClassName, 'Unreconciliation', 'Unreconciliation');
end;

function TFormReconciliation.GetAmount(aRow: integer): TAmount;

var
  Debit: TAmount;

begin
  Debit := DecodeAmount(Grid.Cells[Col_Debit, aRow]);
  Result := Debit - DecodeAmount(Grid.Cells[Col_Credit, aRow]);
end;

//-----------------------------------------------------------------------------------------------
// Click header to sort
//-----------------------------------------------------------------------------------------------
procedure TFormReconciliation.GridHeaderClick(Sender: TObject;
  IsColumn: boolean; Index: integer);
begin
  Assert(IsColumn);
  case Index of
    Col_Date: Index := Col_Date_sort;
    Col_Debit, Col_Credit: Index := Col_Amount_sort;
    else;
  end;
  Grid.SortColRow(IsColumn, Index);
end;

//------------------------------------------------------------------------------------------------
// To fix an issue detailed below (GridKeyUp)
//------------------------------------------------------------------------------------------------
procedure Tformreconciliation.Gridkeydown(Sender: TObject; var Key: word;
  Shift: Tshiftstate);
begin
  if ((Key = VK_UP) and (Grid.row < 2)) or ((Key = VK_DOWN) and
    (Grid.row >= Grid.RowCount - 1)) then
    Key := 0;
end;

//------------------------------------------------------------------------------------------------
// Toggle the checkbox
// The grid is readonly. Attempts to set it readwrite failed. Issue to detect all changes
//------------------------------------------------------------------------------------------------

procedure Tformreconciliation.CheckOrUncheck(aRow: integer);

begin
  if (ReconciliationString = '') and (Grid.Cells[Col_AccountingLineId, aRow] <>
    InitialLineId) then
  begin
    if Grid.Cells[Col_Reconcile, aRow] = '1' then
      Grid.Cells[Col_Reconcile, aRow] := '0'
    else
      Grid.Cells[Col_Reconcile, aRow] := '1';
    UpdatePanelBottom('');
  end;
end;

//------------------------------------------------------------------------------------------------
// When a checkbox is checked or unchecked with the SPACE Key
// Issue :
// Right after Up_Arrow was pressed on the first line, or down arrow on the last line, this event is not fired
// Fixed by GridKeyDown Event...
//------------------------------------------------------------------------------------------------
procedure Tformreconciliation.Gridkeyup(Sender: TObject; var Key: word;
  Shift: Tshiftstate);

begin
  if Key = VK_SPACE then
    CheckOrUncheck(Grid.Row);
end;

//------------------------------------------------------------------------------------------------
// When a checkbox is checked or unchecked with the mouse
//------------------------------------------------------------------------------------------------
procedure Tformreconciliation.Gridmouseup(Sender: TObject; Button: Tmousebutton;
  Shift: Tshiftstate; X, Y: integer);

var
  Col, Row: integer;

begin
  Col := 0;
  Row := 0;
  Grid.MouseToCell(x, y, Col, Row);
  if Row > 0 then
    CheckOrUncheck(Row);
end;

procedure TFormReconciliation.GridSelectCell(Sender: TObject; aCol,
  aRow: Integer; var CanSelect: Boolean);
begin
  BtnDeleteRegul.Visible := Grid.Cells[Col_AccountingLineId,aRow] = '';
end;

//------------------------------------------------------------------------------------------
// Display accounting lines to reconcile for the first account following the current one
//------------------------------------------------------------------------------------------
procedure TFormReconciliation.FirstAccount;

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT AC2.Id,AC2.Account,AC2.Name                            ' + //-
    'FROM Accounts AC2                                             ' + //-
    'WHERE AC2.Account > ''' + AccountToReconcile + '''            ' + //-
    '    AND AC2.Account IN                                        ' + //-
    '    (SELECT MIN(AC.account)                                   ' + //-
    '     FROM Accounts AC                                         ' + //-
    '     INNER JOIN MoveLines ML ON ML.AccountId=AC.Id            ' + //-
    '     INNER JOIN Moves M ON M.Id=ML.MoveNumber                 ' + //-
    '     LEFT OUTER JOIN Reconciliations RE                       ' + //-
    '                  ON RE.MoveLineId=ML.Id                      ' + //-
    '     LEFT OUTER JOIN FiscalYears FY                           ' + //-
    '                  ON FY.ANouveauMoveId=M.Id                   ' + //-
    '     WHERE RE.ReconciliationString IS NULL                    ' + //-
    '       AND AC.Reconciliation=1                                ' + //-
    // ANouveau entries are never selected
    '       AND FY.Id IS NULL                                      ' + //-
    '             AND AC.Account > ''' + AccountToReconcile + ''') '   //-
    );
  try
    if Query.EOF then
    begin
      ActiveControl := Grid;
      if AccountToReconcile = '' then
        AbortMessage('NoAccountToReconcile', [], '')
      else
        AbortMessage('NoNextAccountToReconcile', [], '');
    end
    else
    begin
      EditAccount.Id := Query.Fields[0].AsInteger;
      EditAccount.Text := Query.Fields[1].AsString + ' ' + Query.Fields[2].AsString;
    end;
  finally
    Query.Free;
  end;
end;

procedure TFormReconciliation.FillGrid;

var
  Query: TGQuery;
  Row: integer;
begin
  Grid.DeleteAllRows;
  if ReconciliationString = '' then
  begin
    // new reconciliation, to insert
    Query := TGQuery.Create(Datamodule1.Db,
      'SELECT J.Code, M.MoveDate, M.MoveText, ML.Amount, ML.Id           ' + //-
      'FROM Moves M                                                      ' + //-
      'INNER JOIN Journals J ON J.Id=M.JournalId                         ' + //-
      'INNER JOIN MoveLines ML ON ML.MoveNumber = M.Id                   ' + //-
      'INNER JOIN Accounts AC ON AC.Id=ML.AccountId                      ' + //-
      'LEFT OUTER JOIN Reconciliations RE ON RE.MoveLineId=ML.Id         ' + //-
      'LEFT OUTER JOIN FiscalYears FY ON FY.ANouveauMoveId=M.Id          ' + //-
      'WHERE AC.Account= ' + StringSql(AccountToReconcile) + '           ' + //-
      '  AND RE.MoveLineId IS NULL                                       ' + //-
      // ANouveau entries are never selected
      '  AND FY.Id IS NULL                                               ' + //-
      'ORDER BY M.MoveDate, M.Id');
    Grid.Columns[Col_Reconcile].ReadOnly := False;
  end
  else
  begin
    // already reconcilied, to delete
    Query := TGQuery.Create(Datamodule1.Db,
      'SELECT J.Code, M.MoveDate, M.MoveText, ML.Amount, ML.Id            ' + //-
      'FROM Reconciliations RE                                            ' + //-
      'INNER JOIN MoveLines ML ON ML.Id = RE.MoveLineId                   ' + //-
      'INNER JOIN Accounts AC ON AC.Id=ML.AccountId                       ' + //-
      'INNER JOIN Moves M ON M.Id = ML.MoveNumber                         ' + //-
      'INNER JOIN Journals J ON J.Id=M.JournalId                          ' + //-
      'WHERE AC.Account= ' + StringSql(AccountToReconcile) + '            ' + //-
      '  AND RE.ReconciliationString = ' + StringSql(ReconciliationString) + //-
      'ORDER BY M.MoveDate, M.Id');
    Grid.Columns[Col_Reconcile].ReadOnly := True;
  end;
  DisplayCaption;
  try
    while not Query.EOF do
    begin
      Row := Grid.RowCount;
      Grid.AddRow;
      Grid.Cells[Col_Journal, Row] := Query.Fields[0].AsString;
      Grid.Cells[Col_Date, Row] := Query.Fields[1].AsString;
      Grid.Cells[Col_Text, Row] := Query.Fields[2].AsString;
      FillGridAmount(Grid, Row, Query.Fields[3].AsInteger, Col_Debit, Col_Credit);
      if (ReconciliationString <> '') or (Query.Fields[4].AsString = InitialLineId) then
      begin
        Grid.Cells[Col_Reconcile, Row] := '1';
        Grid.Row := Row;
      end
      else
        Grid.Cells[Col_Reconcile, Row] := '0';
      Grid.Cells[Col_Date_Sort, Row] := FormatDateTime('yyyymmdd', Query.Fields[1].Value);
      Grid.Cells[Col_AccountingLineId, Row] := Query.Fields[4].AsString;
      Query.Next;
    end;
  finally
    Query.Free;
  end;
  Grid.SetColDefaultSize;
  UpdatePanelBottom('');
  BtnOk.Caption := Caption;
  ActiveControl := Grid;
end;

procedure TFormReconciliation.Translate;
begin
  inherited Translate;
  DisplayCaption;
end;

function IncrementReconciliationString(const aReconciliationString: string): string;

var
  I: integer;

begin
  if aReconciliationString = '' then
  begin
    Result := 'AAA';
    exit;
  end;
  I := length(aReconciliationString);
  Assert(I > 0);
  if aReconciliationString[I] < 'Z' then
  begin
    Result := copy(aReconciliationString, 1, I - 1) + succ(aReconciliationString[I]);
    exit;
  end;
  Result := IncrementReconciliationString(Copy(aReconciliationString, 1, I - 1)) + 'A';
end;

//----------------------------------------------------------------------------------------------
//  returns a new reconciliation string
//----------------------------------------------------------------------------------------------
function NewReconciliationString: string;

var
  Query: TGQuery;

begin
  Result := '';
  Query := TGQuery.Create(Datamodule1.Db,
    'SELECT MAX(ReconciliationString) FROM Reconciliations');
  try
    // get a new reconciliation string
    Result := IncrementReconciliationString(Query.Fields[0].AsString);
  finally
    Query.Free;
  end;
end;

//----------------------------------------------------------------------------------------------
//  Create a regularisation move when requested
//----------------------------------------------------------------------------------------------
procedure TFormReconciliation.InsertRegularisation ;
var
  Row : integer;
  Done: boolean;
  RegulAccountId : TId;
  AccountingRecordId : TId;
  AccountingLineId : TId;
  Amount : TAmount;
begin
Assert (  RegulJournalId > 0);
Done := false;
for Row := 1 to Grid.RowCount - 1 do
begin
  if (Grid.Cells[Col_Reconcile, Row] = '1') and (Grid.Cells[Col_AccountingLineId, Row] = '') then
    begin
    Assert (Not Done);
    Amount := TObjAmount(Grid.Objects[Col_Amount_sort,Row]).Amount;
    if Amount < 0 then
      RegulAccountId := RegulDebitAccountId
    else
      RegulAccountId := RegulCreditAccountId;
    Assert (  RegulAccountId > 0);
    // move
    AccountingRecordId := InsertAccountingRecord( StrToDate(Grid.Cells[Col_Date, Row]), RegulJournalId, TranslateMessage(ClassName, 'ReconciliationRegularisation', [] ) );
    // move lines
    InsertAccountingLine(AccountingRecordId, 1, RegulAccountId, -Amount  );
    AccountingLineId := InsertAccountingLine(AccountingRecordId, 2, EditAccount.Id, Amount  );
    Grid.Cells[Col_AccountingLineId, Row] := IdSql(AccountingLineId);
    Done := true;
    end;
  end ;
end;

//----------------------------------------------------------------------------------------------
//  Reconcile or Unreconcile checked lines
//----------------------------------------------------------------------------------------------
procedure TFormReconciliation.BtnOkClick(Sender: TObject);

var
  Row, NbChecked: integer;
  RegulMoveId : TId;

begin
  // Fill an array of checked rows
  // useful not only here, but also to update the reconciliation char in FormAccountingEntry
  NbChecked := 0;
  for Row := 1 to Grid.RowCount - 1 do
  begin
    if Grid.Cells[Col_Reconcile, Row] = '1' then
    begin
      Inc(NbChecked);
      SetLength(ReconciliedRows, NbChecked);
      ReconciliedRows[NbChecked - 1] := Grid.Cells[Col_AccountingLineId, Row];
    end;
  end;
  try
    if ReconciliationString <> '' then
    begin
      // find regularisation move
      RegulMoveId := Datamodule1.Db.SelectSqlInteger(
                          'SELECT mlr.MoveNumber                                         ' + //-
                          'FROM Reconciliations r                                        ' + //-
                          'JOIN MoveLines ml ON ml.Id = r.Movelineid                     ' + //-
                          'JOIN Moves m ON m.Id = ml.MoveNumber                          ' + //-
                          'JOIN MoveLines mlr ON mlr.MoveNumber = m.Id                   ' + //-
                          'WHERE r.ReconciliationString='+ StringSql(ReconciliationString) + //-
                          '  AND ( ((mlr.AccountId='+IdSql(RegulDebitAccountId) + ' )    ' + //-
                          '          AND (mlr.Amount > 0))                               ' + //-
                          '        OR                                                    ' + //-
                          '        ((mlr.AccountId='+IdSql(RegulCreditAccountId) + ')    ' + //-
                          '          AND (mlr.Amount < 0))                               ' + //-
                          '      )                                                       ');
      // delete reconciliation
      Datamodule1.Db.ExecSql( 'DELETE FROM Reconciliations WHERE ReconciliationString='+ StringSql(ReconciliationString) );
      if RegulMoveId > 0 then
        // delete regularisation move
        Datamodule1.Db.ExecSql( 'DELETE FROM Moves WHERE Id ='+ IdSql(RegulMoveId) );
      Datamodule1.Db.Commit;
      ReconciliationString := '';
    end
    else
    begin
      // get a new reconciliation string
      ReconciliationString := NewReconciliationString;
      if RegulJournalId > 0 then
        // create regul move if necessary
        InsertRegularisation ;
      // insert reconciliation rows
      Row := 1;
      while Row <= Grid.RowCount - 1 do
      begin
        if Grid.Cells[Col_Reconcile, Row] = '1' then
        begin
          Datamodule1.Db.InsertSql('Reconciliations',
            'MoveLineId,ReconciliationString', //-
            Grid.Cells[Col_AccountingLineId, Row] + ',' + StringSql(ReconciliationString));
          Grid.DeleteColRow(False, Row);
        end
        else
          Inc(Row);
      end;
      Datamodule1.Db.Commit;
      if BtnOk.ModalResult = mrNone then
      begin
        // Account reconciliation
        ReconciliationString := '';
      end;
    end;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
  UpdatePanelBottom(ReconciliationString);
end;

procedure TFormReconciliation.BtnPrevAccountClick(Sender: TObject);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db, //-
    'SELECT AC2.Id,AC2.Account,AC2.Name                            ' +
    'FROM Accounts AC2                                             ' +
    'WHERE AC2.Account < ' + StringSql(AccountToReconcile) + '     ' + //-
    '    AND AC2.Account IN                                        ' + //-
    '    (SELECT MAX(AC.account)                                   ' + //-
    '     FROM Accounts AC                                         ' + //-
    '     INNER JOIN MoveLines ML ON ML.AccountId=AC.Id            ' + //-
    '     INNER JOIN Moves M ON M.Id=ML.MoveNumber                 ' + //-
    '     LEFT OUTER JOIN Reconciliations RE                       ' + //-
    '                  ON RE.MoveLineId=ML.Id                      ' + //-
    '     LEFT OUTER JOIN FiscalYears FY                           ' + //-
    '                  ON FY.ANouveauMoveId=M.Id                   ' + //-
    '     WHERE RE.ReconciliationString IS NULL                    ' + //-
    '       AND AC.Reconciliation=1                                ' + //-
    // ANouveau entries are never selected
    '       AND FY.Id IS NULL                                      ' + //-
    '       AND AC.Account < ' + StringSql(AccountToReconcile) + ')' //-
    );
  try
    if Query.EOF then
    begin
      AbortMessage('NoPreviousAccountToReconcile', [], '');
      ActiveControl := Grid;
      exit;
    end
    else
    begin
      EditAccount.Id := Query.Fields[0].AsInteger;
      EditAccount.Text := Query.Fields[1].AsString + ' ' + Query.Fields[2].AsString;
    end;
  finally
    Query.Free;
  end;
end;

procedure TFormReconciliation.BtnRegularisationClick(Sender: TObject);
// Create a line for reconciliation regularisation
var
  Row, I : integer;
  RowDate, LastDate : TDateTime;
begin
// Find last checked line and max date
LastDate := 0;
Row := 0;
for I := 1 to Grid.RowCount-1 do
  if Grid.Cells[Col_Reconcile, I] = '1' then
    begin
    Row := I;
    RowDate := StrToDate( Grid.Cells[Col_Date, I]);
    if RowDate > LastDate Then
      LastDate := RowDate;
    end ;
Assert ( Row > 0);
// Insert a line after
if Row = Grid.RowCount-1 then
  begin
  Grid.AddRow;
  Row := Grid.RowCount-1;
  end
else
  begin
  inc(Row);
  Grid.InsertColRow(False, Row);
  end;
// Fill values
Grid.Cells[Col_Journal, Row] := RegulJournalCode;
Grid.Cells[Col_Date, Row] := DateToStr(LastDate);
FillGridAmount(Grid,Row, -DecodeAmount(LabelBalanceValue.Caption), Col_Debit, Col_Credit );
Grid.Cells[Col_Text,Row] := TranslateText ( ClassName, 'ReconciliationRegularisation' );
Grid.Cells[Col_Reconcile,Row] := '1';
Grid.Cells[Col_Date_Sort, Row] :=  FormatDateTime('yyyymmdd', Now);
Grid.Cells[Col_AccountingLineId,Row] := '';
UpdatePanelBottom('');
Grid.Row := Row;
end;

procedure TFormReconciliation.EditAccountButtonClick(Sender: TObject);

var
  Id: TId;

begin
  Id := EditAccount.Id;
  if TFormAccounts.Select(Id, 'Reconciliation=1', False) then
  begin
    EditAccount.Id := Id;
    EditAccount.Text := FormAccounts.QueryAccount.AsString + ' ' +
      FormAccounts.QueryName.AsString;
  end;
end;

procedure TFormReconciliation.EditAccountChange(Sender: TObject);
begin
  AccountToReconcile := Datamodule1.Db.SelectSql(
    'SELECT Account FROM Accounts WHERE Id=' + IdSql(EditAccount.Id));
  ReconciliationString := '';
  FillGrid;
end;

//----------------------------------------------------------------------------
//  Get parameters
//----------------------------------------------------------------------------
procedure TFormReconciliation.FormShow(Sender: TObject);
var
  Query : TGQuery;
begin
  Query := TGQuery.Create ( Datamodule1.Db,
        'SELECT C.ReconciliationRegulJournalId,                               ' + //-
        '       J.Code,                                                       ' + //-
        '       C.ReconciliationRegulDebitAccountId,                          ' + //-
        '       C.ReconciliationRegulCreditAccountId,                         ' + //-
        '       C.ReconciliationRegulMax                                      ' + //-
        'FROM Company  C                                                      ' + //-
        'JOIN Journals J ON J.Id = C.ReconciliationRegulJournalId             ' + //-
        '               AND J.JournalClass = ' + IntToStr(Journal_general)+ ' ' + //-
        'JOIN Accounts AD ON AD.Id = C.ReconciliationRegulDebitAccountId      ' + //-
        'JOIN Accounts AC ON AC.Id = C.ReconciliationRegulCreditAccountId     ');
  try
    RegulJournalId := Query.Fields[0].AsInteger;
    RegulJournalCode := Query.Fields[1].AsString;
    RegulDebitAccountId := Query.Fields[2].AsInteger;
    RegulCreditAccountId := Query.Fields[3].AsInteger;
    RegulMax := Query.Fields[4].AsInteger;
  finally
    Query.Free;
  end;
end;

//----------------------------------------------------------------------------
//  Only reconciliation regularization rows are deletable
//----------------------------------------------------------------------------
procedure TFormReconciliation.GridGetRowDeletable(Sender: TObject;
  ARow: integer; var Value: boolean);
begin
  Value := BtnDeleteRegul.Visible;
end;

//----------------------------------------------------------------------------
//  Get next account with unreconcilied lines
//----------------------------------------------------------------------------
procedure TFormReconciliation.BtnNextAccountClick(Sender: TObject);

begin
  FirstAccount;
end;

procedure TFormReconciliation.BtnDeleteRegulClick(Sender: TObject);
begin
  Assert( (Grid.Cells[Col_AccountingLineId,Grid.Row]='') and (Grid.Cells[Col_Reconcile,Grid.Row]='1'));
  Grid.DeleteRow(Grid.Row);
  UpdatePanelBottom('');
end;

//----------------------------------------------------------------------------
//  Initialization for Iterative reconciliation on accounts
//----------------------------------------------------------------------------
procedure TFormReconciliation.InitAccountReconciliation;

begin
  AccountToReconcile := '';
  EditAccount.Clear;
  FirstAccount;
  InitialLineId := '';
  BtnOk.ModalResult := mrNone;
  BtnNextAccount.Visible := True;
  BtnPrevAccount.Visible := True;
  EditAccount.Enabled := True;
  ShowModal;
end;

//----------------------------------------------------------------------------
//  Iterative reconciliation on accounts
//  Called from MainMenu
//----------------------------------------------------------------------------
class procedure TFormReconciliation.Launch_AccountReconciliation;

begin
  if FormReconciliation = nil then
  begin
    try
      Application.CreateForm(TFormReconciliation, FormReconciliation);
      FormReconciliation.InitAccountReconciliation;
    except
      FormReconciliation.Free;
      FormReconciliation := nil;
      raise;
    end;
  end
  else
  begin
    FormReconciliation.InitAccountReconciliation;
  end;
end;

end.
