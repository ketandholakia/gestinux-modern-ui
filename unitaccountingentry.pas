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

unit UnitAccountingEntry;

{$mode objfpc}{$H+}

interface

uses
  GDbConnection,
  GDbConnectionBase,
  GEdit,
  GGrid,
  GCheckBox,
  GRadioGroup,
  GButton,
  GForm,
  GDateEdit,
  GDbGrid,
  GComboBox,
  GCommon,
  GLabel,
  GPanel,
  UnitDataModule,
  UnitFrameAccountList,
  UnitFrameJournalList,
  UnitImport,
  UnitImportCommon,
  Classes,
  SysUtils,
  DB,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  Grids,
  LclType,
  LR_Pars;

const
  MaxRecordsSelected = 1000;

const
  Col_RecordId = 0;
  Col_Journal = 1;
  Col_Date = 2;
  Col_Text = 3;
  Col_Account = 4;
  Col_Debit = 5;
  Col_Credit = 6;
  Col_Reconciliation = 7;
  Col_Matched = 8;
  // next columns are copy of initial value of the first columns
  // to know if some edit was done
  Col_RecordId_dup = 9;
  // next columns are populated from accounting templates
  Col_Computation = 17;
  Col_NoDebit = 18;
  Col_NoCredit = 19;
  // if account is reconciliable
  Col_Reconciliation_Allowed = 20;
  // Id of accounting line to help for reconciliation
  Col_LineId = 21;
  // if accounting line is not modifiable at all (''=unknown, '0'=ReadWrite, '1'=ReadOnly)
  Col_ReadOnly = 22;
  // if line from a template, or from a copy, to force validation of account and text
  Col_Force_validation = 23;
  // when closed fiscal period or journal (implies readonly)
  Col_Closed = 24;

type
  TObjDateTime = class
    DateTime: TDateTime;
    constructor Create(const aDateTime: TDateTime);
  end;

type
  TCol = record
    FieldName: string;
    Width: integer;
  end;

  TColArray = array of TCol;

type
  TFormAccountingEntries = class(TGForm)
    BtnDisplay: TGButton;
    BtnEdit: TGButton;
    Btnadvancedsearch: TGSpeedButton;
    Btnclear: TGButton;
    Btnjournals: TGButton;
    BtnNew: TGButton;
    BtnCancellation: TGButton;
    BtnValidation: TGButton;
    BtnDelete: TGButton;
    EditText: TGEdit;
    EditCanChangeJournal: TGCheckBox;
    DatasourceAdvancedSearch: TDatasource;
    AccountList: TFrameAccountList;
    EditPeriod: TGPeriodEdit;
    LabelBalanceCredit: TGLabel;
    LabelBalanceDebit: TGLabel;
    LabelBalanceCount: TGLabel;
    PanelBalance: TGPanel;
    PanelAdvancedSearchBottom: TGPanel;
    GridAdvancedSearch: TGDbGrid;
    IdleTimer: TIdleTimer;
    JournalList: TFrameJournalList;
    EditAmount: TGEdit;
    EditAccuracy: TGEdit;
    EditNew: TGComboBox;
    LabelNotAllSelected: TGLabel;
    PanelAdvancedSearchRight: TGPanel;
    PanelAdvancedSearchLeft: TGPanel;
    Paneladvancedsearch: TGPanel;
    Grid: TGGrid;
    PanelBottom: TGPanel;
    Paneltop: TGPanel;
    Paneltopentryleft: TGPanel;
    Paneltopentryright: TGPanel;
    Queryadvancedsearch: TGquery;
    Queryadvancedsearchaccount: Tstringfield;
    Queryadvancedsearchaccountname: Tstringfield;
    Queryadvancedsearchamount: Tlargeintfield;
    Queryadvancedsearchcredit1: Tstringfield;
    Queryadvancedsearchdebit1: Tstringfield;
    QueryAdvancedSearchId: TLongintField;
    Queryadvancedsearchjournalname: Tstringfield;
    Queryadvancedsearchmovedate: Tdatefield;
    Queryadvancedsearchmovenumber: Tlongintfield;
    Queryadvancedsearchmovetext: Tstringfield;
    Queryadvancedsearchreconciliationstring: Tstringfield;
    RadioGroupReconcilied: TGRadioGroup;
    RadioGroupMatched: TGRadioGroup;
    procedure Btnaccountsclick(Sender: TObject);
    procedure Btnadvancedsearchclick(Sender: TObject);
    procedure BtnDeleteClick(Sender: TObject);
    procedure Btnjournalsclick(Sender: TObject);
    procedure EditAccountsChange(Sender: TObject);
    procedure Editaccuracychange(Sender: TObject);
    procedure Editamountchange(Sender: TObject);
    procedure EditCanChangeJournalChange(Sender: TObject);
    procedure EditJournalsButtonClick(Sender: TObject);
    procedure EditNewChange(Sender: TObject);
    procedure Editnewselect(Sender: TObject);
    procedure EditPeriodChange(Sender: TObject);
    procedure EnterSearchMode(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var Canclose: boolean);
    procedure FormKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure FormShow(Sender: TObject);
    procedure GridAdvancedSearchColumnMoved(Sender: TObject;
      FromIndex, ToIndex: integer);
    procedure GridAdvancedSearchColumnSized(Sender: TObject);
    procedure GridAdvancedSearchEdit(Sender: TObject);
    procedure GridBeforeSelection(Sender: TObject; aCol, aRow: integer);
    procedure GridDrawCell(Sender: TObject; aCol, aRow: integer;
      aRect: TRect; aState: TGridDrawState);
    procedure GridExit(Sender: TObject);
    procedure GridGetCellSelectable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
    procedure GridKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure Gridselection(Sender: TObject; Acol, Arow: integer);
    procedure GridSetEditText(Sender: TObject; ACol, ARow: integer;
      const Value: string);
    procedure GridTopLeftChanged(Sender: TObject);
    procedure IdleTimerTimer(Sender: TObject);
    procedure UpdateEntryGridReadWriteFlag(const aFirstRowToUpdate, aRowNumber: integer);
    procedure GridValidateEntry(Sender: TObject; aCol, aRow: integer;
      const OldValue: string; var NewValue: string);
    procedure NewLineBefore;
    procedure NewLineAfter;
    procedure BtnCancellationClick(Sender: TObject);
    procedure BtnValidationClick(Sender: TObject);
    procedure Display(Sender: TObject);
    procedure BtnNewClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure GridEditButtonClick(Sender: TObject);
    procedure GridSelectEditor(Sender: TObject; aCol, aRow: integer;
      var Editor: TWinControl);
    procedure PanelTopEnter(Sender: TObject);
    procedure Queryadvancedsearchcalcfields(Dataset: Tdataset);
    procedure RadiogroupChange(Sender: TObject);
  private
    Initialized_CurrentConfiguration: string;
    function BasicWhereClause: string;
    procedure BeginEditing;
    function CheckEditableEntry(const aMoveId: TId; const aMoveDate: TDateTime;
      const aManualEntry: boolean; const aCloseDate: TDateTime;
      const aJournalClass: byte): boolean;
    procedure ClearEntryGrid(out Row: integer; out PreviousRecordId: string);
    procedure ComputeRow(const aStartRow, aRow: integer);
    procedure ComputeNextRows(const aRow: integer);
    function ConfirmCancellation: boolean;
    procedure CopyAccountingRecord;
    procedure CopyToEntryGrid(var aRow: integer; var aPreviousRecordId: string;
      const aRecordId: string);
    procedure CreateColArray(out aColArray: TColArray);
    procedure DeleteRow;
    procedure DelRow(const aRow: integer);
    procedure DisplayBalance(const aFrom, aWhere: string);
    procedure DisplayEntryGrid(const aSql: string);
    procedure DisplayNotSelected;
    procedure DuplicateLine(const aRow: integer);
    procedure FillEntryGrid(const aWhereclause: string);
    procedure FillEntryGridRow(const Row: integer; var PrevRecordId: string;
      const Fields: Tfields);
    procedure FillGridAmount(const aGrid: TGGrid; const aRow: integer;
      const aAmount: TAmount; const aCol_debit, aCol_Credit: integer);
    procedure FillSearchGrid(const Whereclause: string);
    procedure FinishEditing;
    procedure FinishNewEntry;
    function FirstColOfRow(const aRow: integer): integer;
    procedure GenerateTemplate;
    procedure GetStartEndModDates(out aStartModDate, aEndModDate: TDateTime);
    procedure GetStartEndRows(const Arow: integer);
    function Get_DateTime(const aCol, aRow: integer): TDateTime;
    function Get_Id(const aCol, aRow: integer): TId;
    procedure Init;
    procedure InvertAccountingRecord;
    procedure UpdateBalanceControl(const aFieldName: string;
      const aLabel: TGLabel; const aColArray: TColArray);
    procedure MajAfterEntry;
    procedure Set_DateTime(const aCol, aRow: integer; const aDateTime: TDateTime);
    procedure Set_Id(const aCol, aRow: integer; const aId: TId);
    procedure NewAccountingRecord(const aTemplateCode: string);
    procedure NewAccountingLine(const aAccount: string; const aAmount: TAmount;
      const Computation: string; const aNoDebit, aNoCredit: boolean;
      const aForce_validation: boolean);
    procedure NextCell;
    procedure SaveAccountingRecord;
    function EmptyRow(const aRow: integer): boolean;
    procedure CopyAccountingRecordHeader(const aRowDst, aRowSrc: integer);
    procedure Reconciliation(const aRow: integer);
    function RowReadOnly(Arow: integer): boolean;
    function SelectableCell(aCol, aRow: integer): boolean;
    procedure SelectTemplates(const JournalClass: string; const JournalId: TId);
    procedure UpdateBalanceControls(const aColArray: TColArray);
    procedure UpdateBtnDelete(Arow: integer);
    procedure UpdateInsertControls;
    function ValidJournalAndDate(const aJournalId: TId; const Adate: Tdatetime): boolean;
    procedure ValidJournal(const aRow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidDate(const aRow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidText(const aRow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidAccount(const aRow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidDebit(const aRow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidCredit(const aRow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidAmount(const aCol, aRow: integer; const OldValue: string;
      var NewValue: string);

    function AccountingRecordBalance: TAmount;
    procedure WriteAmount(const Aamount: TAmount; const Arow: integer);
  public
    // When returning in the search grid, do not display, wait for Button
    NewSearch: boolean;
    // When returning in the search grid, search again
    RefreshSearch: boolean;
    // Currently editing entry
    StartRow: integer;
    EndRow: integer;
    Editing: string;
    CellInitialValue: string;
    // When a journal is locked, no entry possible
    EditAllowed: boolean;
    // Period where edit is possible
    StartModDate, EndModDate: TDateTime;
    LastDate: TDateTime;
    LastJournalCode: string;
    LastJournalId: TId;
    LastEntryGridWhereClause: string;
    // to translate LabelNotAllSelected:
    NumberSelected: integer;
    // to update RW rows
    LastRowUpdated: integer;
    // Rows to delete before saving
    DeletedMoveIds: string;
    function GetAccountingRecordId: string;
    procedure Translate; override;
    class procedure Launch;
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
  end;

var
  FormAccountingEntries: TFormAccountingEntries;

implementation

{$R *.lfm}

uses
  StrUtils,
  GTranslationsBase,
  GMessage,
  UnitAccountsBase,
  UnitJournals,
  UnitAccounts,
  UnitReconciliation,
  UnitAccount,
  UnitFiscalPeriods,
  UnitAccountingTemplate,
  UnitAccountingEntryQueries,
  UnitAccountingEntriesBase,
  UnitMenu;

const
  NEWRECORD_ID = '*';

{ TObjDateTime }

constructor TObjDateTime.Create(const aDateTime: TDateTime);
begin
  inherited Create;
  DateTime := aDateTime;
end;

//------------------------------------------------------------------------------
// Save last used journal and form characteristics
//------------------------------------------------------------------------------
procedure TFormAccountingEntries.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);

begin
  // workaround for bug 34930
  Grid.Options := Grid.Options - [goAlwaysShowEditor];

  IdleTimer.AutoEnabled := False;
  IdleTimer.Enabled := False;
  DeleteJournalLocks;
  JournalList.WriteIniFile(CurrentConfiguration, 'Journal');
  IniFileParam.WriteString(CurrentConfiguration, 'StartDate',
    LangIndepSymbolicDateToStr(EditPeriod.StartText));
  IniFileParam.WriteString(CurrentConfiguration, 'EndDate',
    LangIndepSymbolicDateToStr(EditPeriod.EndText));
  IniFileParam.WriteBool(CurrentConfiguration, 'CanChangeJournal',
    EditCanChangeJournal.Checked);
  RefreshSearch := True;
end;

//------------------------------------------------------------------------------
// Create the form, Save last used journal and form characteristics
//------------------------------------------------------------------------------
procedure TFormAccountingEntries.FormCreate(Sender: TObject);

var
  I: integer;

begin
  Grid.DeleteAllRows;
  Editing := EmptyString;

  // Hide columns used to store invisible data
  for i := Col_Matched + 1 to Grid.ColCount - 1 do
    Grid.Columns[I].Visible := False;

  // init events destroyed by a bug with frames
  JournalList.EditJournals.OnChange := @EnterSearchMode;
  EditPeriod.OnChange := @EnterSearchMode;
  AccountList.EditAccounts.OnChange := @EditAccountsChange;

  LabelNotAllSelected.Font.Color := clRed;

  // Init radiogroups
  RadioGroupMatched.ItemIndex := 2;
  RadioGroupReconcilied.ItemIndex := 2;
end;

// ----------------------------------------------------------------------------
// Moves to the next selectable cell, excepted reconciliation col
// or to the date if no selectable cell
// ----------------------------------------------------------------------------
procedure TFormAccountingEntries.NextCell;

var
  Col, Row: integer;

begin
  Col := Grid.Col;
  Row := Grid.Row;
  repeat
    Col := Col + 1;
    if SelectableCell(Col, Row) then
    begin
      Grid.Row := Row;
      Grid.Col := Col;
      exit;
    end;
    if Col >= Col_Reconciliation then
    begin
      Col := Col_Account;
      if Row >= EndRow then
      begin
        Grid.Row := StartRow;
        Grid.Col := Col_Date;
        exit;
      end;
      Row := Row + 1;
    end;

  until False;
end;

// ----------------------------------------------------------------------------
// Open form to reconcile the current acccounting record
// Changing account is not allowed
// Form is closed when clicking OK
// ----------------------------------------------------------------------------
procedure TFormAccountingEntries.Reconciliation(const aRow: integer);

var
  Row, Col: integer;

begin
  if FormReconciliation = nil then
    Application.CreateForm(TFormReconciliation, FormReconciliation);
  FormReconciliation.EditAccount.Id := Get_Id(Col_account, aRow);
  FormReconciliation.EditAccount.Text := Grid.Cells[Col_account, aRow];
  FormReconciliation.EditAccount.Enabled := False;
  FormReconciliation.InitialLineId := Grid.Cells[Col_LineId, aRow];
  FormReconciliation.ReconciliationString := Grid.Cells[Col_Reconciliation, aRow];
  FormReconciliation.FillGrid;
  FormReconciliation.BtnOk.Visible := Grid.Cells[Col_Closed, aRow] <> BoolSql(True);
  FormReconciliation.BtnOk.ModalResult := mrOk;
  FormReconciliation.BtnNextAccount.Visible := False;
  FormReconciliation.BtnPrevAccount.Visible := False;
  if FormReconciliation.ShowModal = mrOk then
  begin
    // refresh grid in case a move was deleted by deleting a reconciliation regularization)
    Col := Grid.Col;
    Row := Grid.Row;
    FillEntryGrid(LastEntryGridWhereClause);
    Grid.GotoCell(Col, Row);
    UpdateBtnDelete(Grid.Row);
  end;
end;

// ----------------------------------------------------------------------------
// Edit Button clicked (for account select)
// ----------------------------------------------------------------------------
procedure TFormAccountingEntries.GridEditButtonClick(Sender: TObject);

var
  Id: TId;
  OldValue, NewValue: string;
  ReadOnly: boolean;

begin
  ReadOnly := RowReadOnly(Grid.Row);
  OldValue := Grid.Cells[Grid.Col, Grid.Row];
  case Grid.Col of
    Col_Account:
    begin
      Id := Get_Id(Col_Account, Grid.Row);
      if not ReadOnly and TFormAccounts.Select(Id) then
      begin
        NewValue := FormAccounts.QueryAccount.AsString + ' ' +
          FormAccounts.QueryName.Value;
        if FormAccounts.QueryHeader.AsInteger <> Header_Regular then
          AbortMessage('WrongAccountHeader', [NewValue]);
        if NewValue <> OldValue then
        begin
          BeginEditing;
          ValidAccount(Grid.Row, OldValue, NewValue);
          Grid.Cells[col_account, Grid.Row] := NewValue;
        end;
        NextCell;
      end;
    end; // Col_Account
    Col_Journal:
    begin
      Id := Get_Id(Col_journal, Grid.Row);
      if not ReadOnly and TformJournals.Select(Id, 'ManualEntry=1', False) then
      begin
        NewValue := FormJournals.QueryCode.AsString;
        BeginEditing;
        Set_Id(Col_Journal, Grid.Row, Id);
        ValidJournal(Grid.Row, OldValue, NewValue);
        Grid.Cells[col_journal, Grid.Row] := NewValue;
        NextCell;
      end;
    end; // Col_Journal
    Col_Reconciliation:
      if Grid.Cells[Col_Reconciliation_Allowed, Grid.Row] = '1' then
        Reconciliation(Grid.Row);
  end; // case
end;

//-----------------------------------------------------------------------------
//   Fill a grid cell with an amount
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.FillGridAmount(const aGrid: TGGrid;
  const aRow: integer; const aAmount: TAmount; const aCol_debit, aCol_Credit: integer);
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
end;

// ---------------------------------------------------------------------
// create a new accounting line
// ---------------------------------------------------------------------
procedure TFormAccountingEntries.NewAccountingLine
  (const aAccount: string; const aAmount: TAmount; const Computation: string;
  const aNoDebit, aNoCredit: boolean; const aForce_validation: boolean);

var
  R: integer;

begin
  Grid.InsertColRow(False, Grid.RowCount);
  R := Grid.RowCount - 1;
  Grid.Cells[Col_RecordId_dup, R] := NEWRECORD_ID;
  Grid.Cells[col_Account, R] := aAccount;
  Grid.Cells[col_Computation, R] := Computation;
  Grid.Cells[Col_Force_validation, R] := BoolSql(aForce_validation);
  if aNoDebit then
    Grid.Cells[col_NoDebit, R] := 'N';
  if aNoCredit then
    Grid.Cells[col_NoCredit, R] := 'N';
  FillGridAmount(Grid, R, aAmount, Col_Debit, Col_Credit);
  Grid.Cells[Col_ReadOnly, R] := BoolSql(False);
  Grid.Cells[Col_Closed, R] := BoolSql(False);
  Grid.SetColDefaultSize;
  EndRow := R;
end;

// ---------------------------------------------------------------------
// Returns first selectable col of arow
// TODO : make GGrid.FirstColOfRow public and use it.
// ---------------------------------------------------------------------
function TFormAccountingEntries.FirstColOfRow(const aRow: integer): integer;

begin
  if aRow = StartRow then
  begin
    if EditCanChangeJournal.Checked then
      Result := Col_Journal
    else
      Result := Col_Date;
  end
  else
    Result := Col_account;
end;

// ---------------------------------------------------------------------
// Final process after creating a new accounting record
// ---------------------------------------------------------------------
procedure TFormAccountingEntries.FinishNewEntry;

begin
  Grid.Cells[Col_RecordId, StartRow] := NEWRECORD_ID;
  Grid.Cells[Col_date, StartRow] := DateToStr(LastDate);

  // must be before showing first line
  Grid.EndUpdate;

  // goto last line of the new accounting record to show it
  if Grid.Col <> Col_Account then
    Grid.GotoCell(Col_account, EndRow);

  // And then goto first cell of the new accounting record
  Grid.GotoCell(FirstColOfRow(StartRow), StartRow);

  // enter update mode
  BeginEditing;
end;

// ---------------------------------------------------------------------
// compute an expression from previous values
// TODO : share with template management
// ---------------------------------------------------------------------
procedure TFormAccountingEntries.ComputeRow(const aStartRow, aRow: integer);

var
  b, e, n: integer;
  NewComp: string;
  Amount, Debit: TAmount;
  Parser: TfrParser;

begin
  Amount := 0;
  NewComp := StringReplace(Grid.Cells[Col_Computation, aRow], ' ', '', [rfReplaceAll]);
  if NewComp = '' then
    exit;

  // replace line numbers by values to obtain an expression
  B := 1;
  repeat
    B := pos('[', NewComp);
    if B = 0 then
      break;
    if aRow = aStartRow then
      AbortMessage('NoLineNumberOnFirstLine', []);
    E := pos(']', NewComp);
    if E = 0 then
      AbortMessage('MissingClosingBrackets', [Grid.Cells[Col_Computation, aRow]]);
    N := StrToIntDef(Copy(NewComp, B + 1, E - B - 1), 0);
    if (N <= 0) or (N >= aRow - aStartRow + 1) then
      AbortMessage('InvalidLineNumberInExpression', [Copy(NewComp, B + 1, E - B - 1)]);
    if N >= aRow then
      AbortMessage('LineNumberTooHigh', ['[' + IntToStr(N) + ']']);
    N := aStartRow + N - 1;
    Debit := DecodeAmount(Grid.Cells[Col_Debit, N]);
    Amount := Debit - DecodeAmount(Grid.Cells[Col_Credit, N]);
    NewComp := copy(NewComp, 1, B - 1) + ' (' + FormatAmount(Amount) +
      ') ' + copy(NewComp, E + 1, length(NewComp) - E);
  until False;

  Parser := TfrParser.Create;
  try
    try
      Amount := Parser.Calc(newcomp) * DecimalMultiplicator;
      if Amount <> 0 then
        WriteAmount(Amount, aRow);
    except
      On E: Exception do
      begin
        DisplayMessage(Self, 'General', 'InvalidExpression', [chr(13) + E.Message],
          mtWarning, 'AccountingTemplates');
        Abort;
      end;
    end;
  finally
    Parser.Free;
  end;

end;

// ---------------------------------------------------------------------
// create a new accounting entry from a template
// ---------------------------------------------------------------------
procedure TFormAccountingEntries.NewAccountingRecord(const aTemplateCode: string);

var
  Query: TGQuery;
  Row: integer;
  MoveText: string;
  Amount: TAmount;
  Computation: string;

begin
  // cancel if editing in progress
  if Editing <> EmptyString then
  begin
    BtnCancellationClick(nil);
    if Editing <> EmptyString then
      // not cancelled
      exit;
  end;

  Grid.BeginUpdate;
  if aTemplateCode = '0' then
  begin
    // no template, insert 2 empty rows
    NewAccountingLine(EmptyString, 0, EmptyString, False, False, False);
    NewAccountingLine(EmptyString, 0, EmptyString, False, False, False);
    StartRow := Grid.RowCount - 2;
    EndRow := Grid.RowCount - 1;
    Grid.Cells[Col_journal, StartRow] := LastJournalCode;
    Set_Id(Col_journal, StartRow, LastJournalId);
  end
  else
  begin
    // select a template
    Row := 0;
    Query := TGQuery.Create(DataModule1.Db,
      'SELECT MLT.Computation,AC.Account,AC.Name,MLT.NoDebit,MLT.NoCredit,' + //-
      '       J.Code,J.Id, AC.Id, MT.MoveText                             ' + //-
      'FROM MoveLinesTemplates MLT                                        ' + //-
      'INNER JOIN MoveTemplates MT ON MT.Id = MLT.TemplateNumber          ' + //-
      'LEFT OUTER JOIN Journals J ON J.Id=MT.JournalId                    ' + //-
      'LEFT OUTER JOIN Accounts AC ON AC.Id=MLT.AccountId                 ' + //-
      'WHERE MLT.TemplateNumber = ' + aTemplateCode + '                   ' + //-
      'ORDER BY MLT.LineNumber');
    try
      MoveText := Query.Fields[8].AsString;
      while not Query.EOF do
      begin
        Inc(Row);
        // if computation is not an expression, display amount now
        Computation := Query.Fields[0].AsString;
        if (Computation = '') or (pos('[', Computation) > 0) then
          Amount := 0
        else
        begin
          try
            Amount := DecodeAmount(Query.Fields[0].AsString);
            // in case of success
            Computation := '';
          except
            Amount := 0;
          end;
        end;
        NewAccountingLine(Query.Fields[1].AsString + ' ' +
          Query.Fields[2].AsString, Amount,
          Computation, Query.Fields[3].Value <> 0,
          Query.Fields[4].Value <> 0, True);
        if Row = 1 then
        begin
          StartRow := EndRow;
          Grid.Cells[Col_journal, StartRow] := Query.Fields[5].AsString;
          Set_Id(Col_journal, StartRow, Query.Fields[6].AsInteger);
        end;
        Set_Id(Col_Account, StartRow + Row - 1, Query.Fields[7].AsInteger);
        Query.Next;
      end;
    finally
      Query.Free;
    end;
    Grid.Cells[Col_Text, StartRow] := MoveText;
    Grid.SetColDefaultSize;
  end;
  FinishNewEntry;
end;

// ------------------------------------------------------------------------------
// copy the record header between from aRowSrc to aRowDst
// and clear the record header for aRowSrc
// ------------------------------------------------------------------------------
procedure TFormAccountingEntries.CopyAccountingRecordHeader(
  const aRowDst, aRowSrc: integer);

var
  Col: integer;

begin
  for Col := Col_RecordId to Col_Text do
  begin
    Grid.Cells[Col, aRowDst] := Grid.Cells[Col, aRowSrc];
    ;
    Grid.Cells[Col + Col_RecordId_dup, aRowDst] := Grid.Cells[Col, aRowSrc];
    Grid.Cells[Col, aRowSrc] := EmptyString;
    if Col <> Col_RecordId then
      Grid.Cells[Col + Col_RecordId_dup, aRowSrc] := EmptyString;
  end;
  Grid.Objects[Col_Journal, aRowDst] := Grid.Objects[Col_Journal, aRowSrc];
  Grid.Objects[Col_Journal, aRowSrc] := nil;
end;

// ---------------------------------------------------------------------
// delete one row and release associated objects
// TODO : Move this to GGrid in Gestinux_util
// ---------------------------------------------------------------------
procedure TFormAccountingEntries.DelRow(const aRow: integer);

var
  C: integer;

begin
  // free objects
  for C := 0 to Grid.ColCount - 1 do
    if Grid.Objects[C, aRow] <> nil then
    begin
      Grid.Objects[C, aRow].Free;
      Grid.Objects[C, aRow] := nil;
    end;
  Grid.DeleteColRow(False, aRow);
end;

// ---------------------------------------------------------------------
// delete one line, and the entire record if it was the last line
// ---------------------------------------------------------------------
procedure TFormAccountingEntries.DeleteRow;

var
  R: integer;

begin
  // Make sure that the initial date entered is in fiscal period and after journal close date
  if (Grid.Cells[Col_Date + Col_RecordId_dup, StartRow] <> '') and
    not ValidJournalAndDate(Get_Id(Col_Journal, StartRow),
    StrToDate(Grid.Cells[Col_Date + Col_RecordId_dup, StartRow])) then
    exit;

  // Confirm when the accounting line is matched with bank statement
  if Grid.Cells[Col_Matched, Grid.Row] <> EmptyString then
    if ConfirmationMessage('ConfirmDeleteMatchedLine', [], HelpKeyWord) = mrNo then
      exit;

  if Grid.Cells[Col_LineId, Grid.Row] <> '' then
  begin
    // Confirm when accounting line is recorded as customer payment
    // Deletion is performed by cascading constraint when line is actually deleted
    if DataModule1.Db.ExistingQuery('SELECT 1                      ' + //-
      'FROM CustomerDuesPayments CDP ' + //-
      'WHERE CDP.MoveLineId=' + Grid.Cells[Col_LineId, Grid.Row]) then
      if ConfirmationMessage('ConfirmDeleteCustomerPayment', [], HelpKeyWord) = mrNo then
        exit;
  end;

  // Can't delete when accounting move was generated by invoice validation
  if DataModule1.Db.ExistingQuery( //-
    'SELECT 1                      ' + //-
    'FROM SalesInvoicesMoves SIM   ' + //-
    'WHERE SIM.MoveId=' + IdSql(Get_id(Col_RecordId, Grid.Row))) then
    AbortMessage('CantDeleteInvoiceMove', [], HelpKeyWord);

  // Existing MoveLine must be deleted when saving
  if Grid.Cells[Col_LineId, Grid.Row] <> '' then
  begin
    if DeletedMoveIds <> '' then
      DeletedMoveIds += ',';
    DeletedMoveIds += Grid.Cells[Col_LineId, Grid.Row];
  end;

  if EndRow > StartRow then
  begin
    // More than one entry row
    // line > 1 : delete line in the Grid, not in the database
    BeginEditing;
    if Grid.Row = StartRow then
    begin
      CopyAccountingRecordHeader(StartRow + 1, StartRow);
      DelRow(StartRow);
    end
    else
    begin
      if Grid.Row < EndRow then
      begin
        DelRow(Grid.Row);
      end
      else
      begin
        Grid.Row := Grid.Row - 1;
        DelRow(Grid.Row + 1);
      end;
    end;
    Dec(EndRow);
    // after a line is deleted, templates can become invalid
    // for now, we remove all templates. This could be optimized.
    for R := StartRow to EndRow do
    begin
      Grid.Cells[Col_Computation, R] := EmptyString;
      Grid.Cells[Col_NoCredit, R] := EmptyString;
      Grid.Cells[Col_NoDebit, R] := EmptyString;
      Grid.Cells[Col_Closed, R] := EmptyString;
      Grid.Cells[Col_ReadOnly, R] := EmptyString;
      Grid.InvalidateRow(R);
    end;
    Grid.GotoCell(FirstColOfRow(Grid.row), Grid.Row);
    UpdateBtnDelete(Grid.Row);
  end
  else
  begin
    // last line remaining
    if Grid.Cells[Col_RecordId, StartRow] <> NEWRECORD_ID then
    begin
      // already inserted : confirm and delete in database
      if ConfirmationMessage('ConfirmAccountingRecordDeletion', []) <> mrYes then
        exit;
      if Grid.Cells[Col_RecordId, StartRow] <> NEWRECORD_ID then
      begin
        try
          // delete BankStatementsMoveLines records
          Datamodule1.Db.ExecSql(//-
            'DELETE                                                               ' + //-
            'FROM BankStatementsMoveLines                                         ' + //-
            'WHERE MoveLineId IN                                                  ' + //-
            '   ( SELECT MoveLineId FROM MoveLines AEL                            ' + //-
            '     WHERE AEL.MoveNumber=' + Grid.Cells[Col_RecordId, StartRow] + ')');
          // delete the accounting record (and the last line, as defined in Database by cascading delete in foreign key)
          Datamodule1.Db.ExecSql('DELETE FROM Moves WHERE Id = ' +
            Grid.Cells[Col_RecordId, StartRow]);
          // update FiscalPeriod in case this accounting result is a storing result
          Datamodule1.Db.ExecSql(
            'UPDATE FiscalYears SET ResultMoveId = NULL WHERE ResultMoveId=' +
            Grid.Cells[Col_RecordId, StartRow]);
          Datamodule1.Db.Commit;
        except
          Datamodule1.Db.Rollback;
          raise;
        end;
      end;
    end;
    DelRow(Grid.Row);
    GetStartEndRows(Grid.Row);
    Grid.GotoCell(FirstColOfRow(StartRow), StartRow);
    UpdateInsertControls;
    //EndRow := -1;
    FinishEditing;
  end;
end;

//------------------------------------------------------------------------------------------------
//  Tell if a row can't be edited
//------------------------------------------------------------------------------------------------
function TFormAccountingEntries.RowReadOnly(aRow: integer): boolean;

begin
  assert(aRow < grid.RowCount);
  Result := Grid.Cells[Col_ReadOnly, aRow] = BoolSql(True);
end;

// ----------------------------------------------------------------------------------
// updates first and last row of an accounting record  (global vars)
// ----------------------------------------------------------------------------------
procedure TFormAccountingEntries.GetStartEndRows(const aRow: integer);

begin
  StartRow := aRow;
  if aRow = 0 then
  begin
    EndRow := -1;
    exit;
  end;
  while (StartRow > 1) and (Grid.Cells[Col_RecordId, StartRow] = EmptyString) do
    Dec(StartRow);
  EndRow := aRow;
  while (EndRow < Grid.RowCount - 1) and (Grid.Cells[Col_RecordId, EndRow + 1] =
      EmptyString) do
    Inc(EndRow);
end;

//------------------------------------------------------------------------------
//  Return true if a cell can be selected
//------------------------------------------------------------------------------

function TFormAccountingEntries.SelectableCell(aCol, aRow: integer): boolean;

begin
  // Do not select invisible cells used for title or memo
  if (aRow = 0) or (aCol > Col_Reconciliation) then
  begin
    Result := False;
    exit;
  end;

  if ((Grid.Cells[Col_NoDebit, aRow] <> EmptyString) and (aCol = Col_Debit)) or
    ((Grid.Cells[Col_NoCredit, aRow] <> EmptyString) and (aCol = Col_Credit)) then
  begin
    // Do not select debit or credit when not allowed by template
    Result := False;
    exit;
  end;

  // can't select the first columns when not in first line of an accounting record
  if (aCol in [col_journal, col_date, col_text]) and
    (Grid.Cells[Col_RecordId, aRow] = EmptyString) then
  begin
    Result := False;
    exit;
  end;

  // can't select record id, or journal when not modifiable
  if (aCol = Col_RecordId) or ((aCol = Col_Journal) and not
    EditCanChangeJournal.Checked) then
  begin
    Result := False;
    exit;
  end;

  // can't select a line not belonging to edited accounting record
  if (aCol <> Col_Reconciliation) and (Editing <> '') and
    (Grid.Cells[Col_RecordId_dup, aRow] <> Editing) then
  begin
    Result := False;
    exit;
  end;

  // can't select reconciliation when editing or when if account is not reconciliable
  if (aCol = Col_Reconciliation) and ((Editing <> '') or
    (Grid.Cells[Col_Reconciliation_Allowed, aRow] <> '1')) then
  begin
    Result := False;
    exit;
  end;

  Result := True;
end;

// ----------------------------------------------------------------------------------
// write signed amount in the appropriate column
// ----------------------------------------------------------------------------------
procedure TFormAccountingEntries.WriteAmount(const aAmount: TAmount;
  const aRow: integer);

begin
  if aAmount > 0 then
    Grid.Cells[Col_debit, aRow] := FormatAmount(aAmount)
  else
    Grid.Cells[Col_debit, aRow] := EmptyString;

  if aAmount < 0 then
    Grid.Cells[Col_credit, aRow] := FormatAmount(-aAmount)
  else
    Grid.Cells[Col_credit, aRow] := EmptyString;
end;

// ----------------------------------------------------------------------------------
// Compute row with computation below the current line
// ----------------------------------------------------------------------------------
procedure TFormAccountingEntries.ComputeNextRows(const aRow: integer);

var
  R: integer;

begin
  GetStartEndRows(aRow);
  for R := aRow + 1 to EndRow do
    ComputeRow(StartRow, R);
end;

// --------------------------------------------------------------------------
// Deactivate Edit when cell is ReadOnly
// else add a button in the column Account
// --------------------------------------------------------------------------
procedure TFormAccountingEntries.GridSelectEditor(Sender: TObject;
  aCol, aRow: integer; var Editor: TWinControl);

var
  R: integer;

begin
  // cant't edit any row when entry is readonly, except Reconciliation (handled below)
  if ((aCol <> Col_Reconciliation) and RowReadOnly(aRow)) or
    // can't edit Account,Debit or Credit when entry is reconcilied
    ((aCol in [Col_Account, Col_Debit, Col_Credit]) and
    (Grid.Cells[Col_Reconciliation, aRow] <> EmptyString)) or
    // can't edit Account, Journal or Amounts when entry is checked
    ((aCol in [Col_Account, Col_Journal, Col_debit, Col_credit]) and
    (Grid.Cells[Col_matched, aRow] <> EmptyString)) or
    // can't click the reconciliation button if closed except to show when reconcilied
    ((acol = Col_Reconciliation) and (Grid.Cells[Col_Closed, aRow] = BoolSql(True)) and
    (Grid.Cells[Col_Reconciliation, aRow] = '')) then
  begin
    Editor := nil;
    exit;
  end;

  if aCol = Col_Account then
  begin
    Editor := Grid.EditorByStyle(cbsEllipsis);
    exit;
  end;

  if aCol = Col_Journal then
  begin
    if not EditCanChangeJournal.Checked then
    begin
      Editor := nil;
      exit;
    end;
    // Check if no line is matched
    R := aRow;
    repeat
      if Grid.Cells[Col_Matched, R] <> EmptyString then
      begin
        Editor := nil;
        exit;
      end;
      R += 1;
    until (R >= Grid.RowCount) or (Grid.Cells[Col_RecordId_dup, R] <>
        Grid.Cells[Col_RecordId_dup, aRow]);

    Editor := Grid.EditorByStyle(cbsEllipsis);
  end;

end;

procedure TFormAccountingEntries.PanelTopEnter(Sender: TObject);
begin
  DeleteJournalLocks;
end;

// --------------------------------------------------------------------------
// Format cells from integer fields Debit & Credit
// --------------------------------------------------------------------------
procedure TFormAccountingEntries.Queryadvancedsearchcalcfields(Dataset: Tdataset);

begin
  if Dataset.FieldByName('Amount').Value > 0 then
  begin
    Dataset.FieldByName('Debit').Value :=
      FormatAmount(Dataset.FieldByName('Amount').Value);
    Dataset.FieldByName('Credit').Value := EmptyString;
  end
  else
  begin
    Dataset.FieldByName('Debit').Value := EmptyString;
    Dataset.FieldByName('Credit').Value :=
      FormatAmount(-Dataset.FieldByName('Amount').Value);
  end;
end;

// --------------------------------------------------------------------------
// When Radiogroup to select reconcilied lines or not is changed
// --------------------------------------------------------------------------
procedure TFormAccountingEntries.RadiogroupChange(Sender: TObject);
begin
  EnterSearchMode(Sender);
end;

// --------------------------------------------------------------------------
// Returns true if no amount is entered
// --------------------------------------------------------------------------
function TFormAccountingEntries.EmptyRow(const aRow: integer): boolean;

var
  Col: integer;

begin
  Result := True;
  for Col := Col_Account to Col_Credit do
  begin
    if Grid.Cells[Col, aRow] <> EmptyString then
    begin
      Result := False;
      break;
    end;
  end;
end;

//--------------------------------------------------------------------------------------------------
//  Store an Id for a Grid's cell
//--------------------------------------------------------------------------------------------------
procedure TFormAccountingEntries.Set_Id(const aCol, aRow: integer; const aId: TId);

begin
  assert((aCol >= Grid.FixedCols) and (aCol < Grid.ColCount) and
    (aRow >= Grid.FixedRows) and (aRow < Grid.RowCount));
  if Grid.Objects[aCol, aRow] = nil then
    Grid.Objects[aCol, aRow] := TObjId.Create(aId)
  else
    TObjId(Grid.Objects[aCol, aRow]).Id := aId;
end;

//--------------------------------------------------------------------------------------------------
//  Store a Date for a Grid's cell
//--------------------------------------------------------------------------------------------------
procedure TFormAccountingEntries.Set_DateTime(const aCol, aRow: integer;
  const aDateTime: TDateTime);

begin
  if Grid.Objects[aCol, aRow] <> nil then
    TObjId(Grid.Objects[aCol, aRow]).Free;
  Grid.Objects[aCol, aRow] := TObjDateTime.Create(aDateTime);
end;

//--------------------------------------------------------------------------------------------------
//  Get Id stored for a Grid's cell
//--------------------------------------------------------------------------------------------------
function TFormAccountingEntries.Get_Id(const aCol, aRow: integer): TId;

begin
  if Grid.Objects[aCol, aRow] = nil then
    Result := 0
  else
    Result := TObjId(Grid.Objects[aCol, aRow]).Id;
end;

//--------------------------------------------------------------------------------------------------
//  Get DateTime stored for a Grid's cell
//--------------------------------------------------------------------------------------------------
function TFormAccountingEntries.Get_DateTime(const aCol, aRow: integer): TDateTime;

begin
  if Grid.Objects[aCol, aRow] = nil then
    Result := 0
  else
    Result := TObjDateTime(Grid.Objects[aCol, aRow]).DateTime;
end;

//--------------------------------------------------------------------------------------------------
//  Check journal is valid. Don't check close date here, it will be checked for the line
//--------------------------------------------------------------------------------------------------
procedure TFormAccountingEntries.ValidJournal(const aRow: integer;
  const OldValue: string; var NewValue: string);

var
  JournalCode: string;
  Query: TGQuery;
  I: integer;
  InList: boolean;

begin
  JournalCode := NewValue;
  // Journal in list ?
  if JournalList.Items.Count <> 0 then
  begin
    InList := False;
    for I := 0 to JournalList.Items.Count - 1 do
      if JournalCode = JournalList.Items[I] then
      begin
        InList := True;
        break;
      end;
    if not InList then
      AbortMessage('JournalNotInList', [JournalCode], HelpKeyWord);
  end;
  // Journal valid ?
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT ManualEntry,Id FROM Journals WHERE Code=' + StringSql(JournalCode));
  if Query.EOF then
    AbortMessage('InvalidJournal', [JournalCode], HelpKeyWord);

  if not Query.Fields[0].AsBoolean then
    AbortMessage('JournalNoManualEntry', [JournalCode], HelpKeyWord);

  // Memo JournalCode Id
  Set_Id(Col_journal, aRow, Query.Fields[1].AsInteger);
end;

//--------------------------------------------------------------------------------------------------
//  Check date is valid and included in an active fiscal period, and not before journal close date
//--------------------------------------------------------------------------------------------------
function TFormAccountingEntries.ValidJournalAndDate(const aJournalId: TId;
  const Adate: Tdatetime): boolean;
begin
  try
    CheckAccountingDate(aJournalId, aDate);
    Result := True;
  except
    on e: Exception do
    begin
      ErrorMessage(e.message, [], HelpKeyWord);
      Result := False;
      exit;
    end;
  end;
end;

//--------------------------------------------------------------------------------------------------
//  Check date entry is valid
//--------------------------------------------------------------------------------------------------
procedure TFormAccountingEntries.ValidDate(const aRow: integer;
  const OldValue: string; var NewValue: string);

var
  TheDate: TDateTime;

begin
  // check format
  try
    TheDate := GStrToDate(NewValue, LastDate);
    NewValue := DateToStr(TheDate);
  except
    DisplayMessage(Self, 'General', 'InvalidDate',
      [NewValue, DefaultFormatSettings.ShortDateFormat], mtWarning, HelpUrl);
    Abort;
  end;

  // check date is in range of modifiable dates
  if TheDate < StartModDate then
    AbortMessage('DateBeforeStartModDate', [DateToStr(StartModDate)]);

  if TheDate > EndModDate then
    AbortMessage('DateAfterEndModDate', [DateToStr(EndModDate)]);

  if (Grid.Cells[Col_Date, aRow] <> Grid.Cells[Col_Date + Col_RecordId_dup, aRow]) and
    (NewValue = Grid.Cells[Col_Journal + Col_RecordId_dup, aRow]) then
  begin
    // if journal is modified and date is changed : old and new date must be active for journal
    // if journal and date are changed, the validation is at line level
    if (Grid.Cells[Col_Date + Col_RecordId_dup, aRow] <> EmptyString) and
      not ValidJournalAndDate(Get_Id(Col_Journal, aRow),
      StrToDate(Grid.Cells[Col_Date + Col_RecordId_dup, aRow])) then
      abort;
    if not ValidJournalAndDate(Get_Id(Col_Journal, aRow), TheDate) then
      abort;
  end;
end;

//--------------------------------------------------------------------------------------------------
//  Check text is not left blank
//--------------------------------------------------------------------------------------------------
procedure TFormAccountingEntries.ValidText(const aRow: integer;
  const OldValue: string; var NewValue: string);

begin
  if trim(Grid.Cells[Col_Text, aRow]) = EmptyString then
    AbortMessage('EnterSomeText', []);
end;

//--------------------------------------------------------------------------------------------------
//  Check account
//--------------------------------------------------------------------------------------------------
procedure TFormAccountingEntries.ValidAccount(const aRow: integer;
  const OldValue: string; var NewValue: string);

var
  Code: string;
  Query: TGQuery;

begin
  NewValue := trim(NewValue);
  if NewValue = EmptyString then
    AbortMessage('AccountRequired', [], HelpKeyWord);

  if Grid.Cells[Col_Force_validation, aRow] = '1' then
  begin
    // if the account was from a template, we must check the header
    Code := AccountCode(NewValue);
    Query := TGQuery.Create(Datamodule1.Db,
      'SELECT  Header                       ' + //-
      'FROM Accounts                        ' + //-
      'WHERE Account = ' + StringSql(Code));
    try
      if Query.Fields[0].AsInteger <> Header_Regular then
        AbortMessage('WrongAccountHeader', [NewValue]);
      Grid.Cells[Col_Force_validation, aRow] := '0'; // ok
    finally
      Query.Free;
    end;
  end;

  if NewValue <> OldValue then
  begin
    // account is changed
    if (Grid.Cells[Col_Date + Col_RecordId_dup, aRow] <> EmptyString) and
      not ValidJournalAndDate(Get_Id(Col_Journal, aRow),
      StrToDate(Grid.Cells[Col_Date + Col_RecordId_dup, aRow])) then
      abort;

    Code := AccountCode(NewValue);
    try
      Query := TGQuery.Create(Self);
      if Code = EmptyString then
      begin
        // not starting with a number : account name searched
        Query.Select(DataModule1.Db,
          'SELECT Account, Name, Reconciliation, Id, Header        ' + //-
          'FROM Accounts                                           ' + //-
          'WHERE Name Like ' + StringSql('%' + NewValue + '%') + ' ' + //-
          '  AND Header = ' + IntToStr(Header_regular));
        if Query.EOF then
          AbortMessage('NoAccountNameStartsWith', [NewValue], HelpKeyWord);
      end
      else
      begin
        // starting with a number : account code searched
        Query.Select(DataModule1.Db,
          'SELECT  Account, Name, Reconciliation, Id, Header      ' + //-
          ' FROM Accounts                                         ' + //-
          ' WHERE Account Like ' + StringSql(Code + '%') + '      ' + //-
          ' AND Header = ' + IntToStr(Header_regular) + '         ' + //-
          ' AND NOT (Account = ' + StringSql(Code) + '            ' + //-
          '          AND Header <> ' + IntToStr(Header_regular) + ')' + //-

          'ORDER BY Account                                       ');
        if Query.EOF then
          AbortMessage('NoAccountNumberStartsWith', [Code], HelpKeyWord);
      end;

      // reformat
      NewValue := Query.Fields[0].AsString + ' ' + Query.Fields[1].AsString;
      Set_Id(Col_Account, aRow, Query.Fields[3].AsInteger);
      Grid.Cells[Col_Reconciliation_Allowed, aRow] := Query.Fields[2].AsString;
    finally
      Query.Free;
    end;

  end;
end;

//-------------------------------------------------------------------
//  Validate an amount and reformat
//-------------------------------------------------------------------
procedure TFormAccountingEntries.ValidAmount(const aCol, aRow: integer;
  const OldValue: string; var NewValue: string);

var
  Amount: TAmount;

begin
  if NewValue <> OldValue then
  begin
    // amount is changed
    if (Grid.Cells[Col_Date + Col_RecordId_dup, aRow] <> EmptyString) and
      not ValidJournalAndDate(Get_Id(Col_Journal, aRow), StrToDate(
      Grid.Cells[Col_Date + Col_RecordId_dup, aRow])) then
      abort;

    // amount is not editable when line is matched with bank statement
    if Grid.Cells[Col_Matched, aRow] <> EmptyString then
    begin
      ErrorMessage('CantChangeAmountOfMatchedLine', [], HelpKeyWord);
      Grid.Cells[aCol, aRow] := OldValue;
      Abort;
    end;

    // amount is not editable when line is recorded as a customer payment
    if (Grid.Cells[Col_LineId, aRow] <> EmptyString) and
      DataModule1.Db.ExistingQuery(
      'SELECT 1 FROM CustomerDuesPayments WHERE MoveLineId=' +
      Grid.Cells[Col_LineId, aRow]) then
    begin
      ErrorMessage('CantChangeAmountOfCustomerPayment', [], HelpKeyWord);
      Grid.Cells[aCol, aRow] := OldValue;
      Abort;
    end;

    // erase computation from template
    Grid.Cells[Col_Computation, aRow] := EmptyString;
  end;

  try
    Amount := DecodeAmount(Grid.Cells[aCol, aRow]);
  except
    DisplayMessage(Self, 'General', 'InvalidAmount', [NewValue],
      mtWarning, HelpKeyWord);
    Abort;
  end;

  // reformat
  if Amount = 0 then
    Grid.Cells[aCol, aRow] := ''
  else
    Grid.Cells[aCol, aRow] := FormatAmount(Amount);

  // Compute amounts using formulas of template
  ComputeNextRows(aRow);
end;

//-----------------------------------------------------------------------------
//  Validate a debit amount, reformat and erase credit when debit is not nul
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.ValidDebit(const aRow: integer;
  const OldValue: string; var NewValue: string);

begin
  ValidAmount(Col_Debit, aRow, Grid.Cells[Col_Debit + Col_RecordId_dup, aRow], NewValue);
  // Erase credit after debit was entered
  if NewValue <> EmptyString then
    Grid.Cells[Col_credit, aRow] := EmptyString;
end;

//-----------------------------------------------------------------------------
//  Validate a credit amount, reformat and erase debit when credit is not nul
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.ValidCredit(const aRow: integer;
  const OldValue: string; var NewValue: string);

begin
  ValidAmount(Col_Credit, aRow, Grid.Cells[Col_Credit + Col_RecordId_dup, aRow],
    NewValue);
  // Erase debit after credit was entered
  if NewValue <> EmptyString then
    Grid.Cells[Col_debit, aRow] := EmptyString;
end;

//-----------------------------------------------------------------------------
//   Returns the minimum of 2 dates
//-----------------------------------------------------------------------------
function Min(const Date1, Date2: TDateTime): TDateTime;

begin
  if Date1 < Date2 then
  begin
    Result := Date1;
  end
  else
  begin
    Result := Date2;
  end;
end;

//-----------------------------------------------------------------------------
//   Returns the maximum of 2 dates
//-----------------------------------------------------------------------------
function Max(const Date1, Date2: TDateTime): TDateTime;

begin
  if Date1 > Date2 then
  begin
    Result := Date1;
  end
  else
  begin
    Result := Date2;
  end;
end;

//-----------------------------------------------------------------------------
//   Quoted item list for IN clause
//-----------------------------------------------------------------------------
function InQuotedList(const List: TStringList): string;

var
  i: integer;

begin
  Result := EmptyString;
  for i := 0 to List.Count - 1 do
  begin
    if i > 0 then
      Result := Result + ',';
    Result := Result + StringSql(List[i]);
  end;
  Result := 'IN (' + Result + ')';
end;

procedure TFormAccountingEntries.ClearEntryGrid(out Row: integer;
  out PreviousRecordId: string);

begin
  Editing := EmptyString;
  Grid.DeleteAllRows;
  PreviousRecordId := EmptyString;
  LastDate := 0;
  if JournalList.Items.Count = 0 then
  begin
    LastJournalCode := EmptyString;
    LastJournalId := 0;
  end
  else
  begin
    LastJournalCode := JournalList.Items[0];
    LastJournalId := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM Journals WHERE Code = ' + StringSql(LastJournalCode));
  end;
  Row := 0;
end;

//------------------------------------------------------------------------------
// Returns true when the entire accounting entry is ReadOnly
// except because of date in an inactive period (tested elsewhere)
//------------------------------------------------------------------------------
function TFormAccountingEntries.CheckEditableEntry(const aMoveId: TId;
  const aMoveDate: TDateTime; const aManualEntry: boolean;
  const aCloseDate: TDateTime; const aJournalClass: byte): boolean;

begin
  Result := not aManualEntry or //-
    ((aCloseDate > 0) and (aMoveDate <= aCloseDate)) or //-
    (aMoveDate < StartModDate) or  //-
    (aMoveDate > EndModDate);

  if not Result and (aJournalClass = Journal_sales) then
    // Accounting record created from Invoice
    Result := AccountingEntryQueries.IsValidatedInvoice(aMoveId);

  if not Result and (aJournalClass = Journal_general) then
    //  Accounting record 'a nouveau'
    Result := AccountingEntryQueries.IsANouveauEntry(aMoveId);
end;

//-----------------------------------------------------------------------------
//   The grid has been scrolled
//   If aRowNumber = 0 : update until IdleTimer is disabled
//   If aRowNumber > 0 : update all VisibleowNumber

//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.UpdateEntryGridReadWriteFlag(
  const aFirstRowToUpdate, aRowNumber: integer);

var
  R, LastRowToUpdate: integer;
  Id, LastId: TId;
  IsClosed, IsReadOnly: boolean;

begin
  Caption := Caption + '.';
  IdleTimer.AutoEnabled := False;
  //IdleTimer.Enabled := False;
  Grid.Enabled := False;
  LastId := 0;
  try
    if aFirstRowToUpdate = 0 then
    begin
      // update by idletimer
      R := LastRowUpdated + 1;
      LastRowToUpdate := R + aRowNumber - 1;
      if LastRowToUpdate >= Grid.RowCount then
        LastRowToUpdate := Grid.RowCount - 1;
    end
    else
    begin
      // update after scroll
      R := aFirstRowToUpdate;
      LastRowToUpdate := R + aRowNumber - 1;
    end;

    while (R <= LastRowToUpdate) and (R < Grid.RowCount) do
    begin
      if Grid.Cells[Col_ReadOnly, R] = EmptyString then
      begin
        // set the line ReadWrite or ReadOnly depending on AccountingEntry
        Id := Get_Id(Col_RecordId, R);
        if Id <> LastId then
        begin
          IsClosed := not AccountingEntryQueries.IsInActivePeriod(
            Get_DateTime(Col_Date, R));
          IsReadOnly := IsClosed or CheckEditableEntry(
            Id, Get_DateTime(Col_Date, R),
            Get_Id(Col_Text, R) = 1,
            Get_DateTime(Col_ReadOnly, R),
            Get_Id(Col_Computation,
            R));
          LastId := Id;
        end;
        Grid.Cells[Col_Closed, R] := BoolSql(IsClosed);
        Grid.Cells[Col_ReadOnly, R] := BoolSql(IsReadOnly);
        if LastRowUpdated < R then
          LastRowUpdated := R;
      end;
      Inc(R);
    end;
  finally
    if not Grid.IsEnabled then
      Grid.Enabled := True;
    if Grid.CanSetFocus then
      Grid.SetFocus;
    if LastRowUpdated < Grid.RowCount - 1 then
      // some rows remaining to update
      IdleTimer.AutoEnabled := True;
  end;
end;

//-----------------------------------------------------------------------------
//   Display one row
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.FillEntryGridRow(const Row: integer;
  var PrevRecordId: string; const Fields: TFields);
begin
  // Memo binary values
  Set_Id(Col_RecordId{Id}, Row, Fields[0].AsInteger);
  Set_Id(Col_Journal{JournalId}, Row, Fields[13].AsInteger);
  Set_DateTime(Col_Date {MoveDate}, Row, Fields[2].AsDateTime);
  Set_Id(Col_Account {AccountId}, Row, Fields[14].AsInteger);
  Set_Id(Col_Text {1=ManualEntry}, Row, Fields[10].AsInteger);
  Set_DateTime(Col_ReadOnly {Journal CloseDate}, Row, Fields[11].AsDateTime);
  Set_Id(Col_Computation {JournalClass}, Row, Fields[15].AsInteger);
  // Display
  if Fields[0].AsString <> PrevRecordId then
  begin
    Grid.Cells[Col_RecordId, Row] := Fields[0].AsString;
    Grid.Cells[Col_Journal, Row] := Fields[1].AsString;
    LastJournalCode := Fields[1].AsString;
    LastJournalId := Fields[13].AsInteger;
    Grid.Cells[Col_Date, Row] := Fields[2].AsString;
    LastDate := Max(Fields[2].Value, LastDate);
    Grid.Cells[Col_Text, Row] := Fields[3].AsString;
    PrevRecordId := Fields[0].AsString;
  end;
  Grid.Cells[Col_Account, Row] := Fields[4].AsString + ' ' + Fields[5].AsString;
  FillGridAmount(Grid, Row, Fields[6].AsInteger, Col_Debit, Col_Credit);
  Grid.Cells[Col_Reconciliation, Row] := Fields[7].AsString;
  Grid.Cells[Col_RecordId_dup, Row] := PrevRecordId;
  Grid.Cells[Col_Reconciliation_Allowed, Row] := Fields[8].AsString;
  Grid.Cells[Col_LineId, Row] := Fields[9].AsString;
  if Fields[12].IsNull then
    Grid.Cells[Col_Matched, Row] := '' // unmatched -> nocheckbox
  else
    Grid.Cells[Col_Matched, Row] := '1'; // matched -> checked checkbox
  Grid.Cells[Col_ReadOnly, Row] := EmptyString;
  Grid.Cells[Col_Closed, Row] := EmptyString;
  DuplicateLine(Row);
  LastRowUpdated := 0;
end;

procedure TFormAccountingEntries.UpdateBtnDelete(Arow: integer);

begin
  BtnDelete.Visible := not RowReadOnly(aRow) and
    (Grid.Cells[Col_Reconciliation, aRow] = EmptyString);
end;

//--------------------------------------------------------------------------
//  Get list of Items to translate and add in EditNew Combobox
//--------------------------------------------------------------------------
procedure TFormAccountingEntries.UpdateInsertControls;

var
  InsertAllowed: boolean;
  I: integer;
  Query: TGQuery;

begin
  EditNew.Items.Clear;
  InsertAllowed := False;
  // Insert items with names of accounting templates found for the selected journal(s)
  if JournalList.Items.Count = 0 then
  begin
    // for each journal available
    Query := TGQuery.Create(Datamodule1.Db,
      'SELECT JournalClass, Id, ManualEntry FROM Journals ORDER BY Code');
    try
      while not Query.EOF do
      begin
        SelectTemplates(Query.Fields[0].AsString, Query.Fields[1].AsInteger);
        // Insert is allowed when manual entry is allowed for at least one journal
        InsertAllowed := InsertAllowed or Query.Fields[2].AsBoolean;
        Query.Next;
      end;
    finally
      Query.Free;
    end;
  end
  else
  begin
    // for each journal in  the list
    for I := 0 to JournalList.Items.Count - 1 do
    begin
      // Templates for journal
      Query := TGQuery.Create(Datamodule1.Db,
        'SELECT JournalClass, Id, ManualEntry FROM Journals WHERE Code = ' +
        StringSql(JournalList.Items[I]));
      try
        SelectTemplates(Query.Fields[0].AsString, Query.Fields[1].AsInteger);
        // Insert is allowed when manual entry is allowed for at least one journal
        InsertAllowed := InsertAllowed or Query.Fields[2].AsBoolean;
      finally
        Query.Free;
      end;
    end;
  end;
  EditNew.Visible := InsertAllowed;
  BtnNew.Visible := InsertAllowed;
  if InsertAllowed then
  begin
    // Standard inserts
    EditNew.Items.Insert(0, TranslateText(ClassName, 'NewEntry'));
    if Grid.RowCount > 1 then
    begin
      // only if one or more move are displayed
      EditNew.Items.Insert(1, TranslateText(ClassName, 'NewLineAfter'));
      EditNew.Items.Insert(2, TranslateText(ClassName, 'NewLineBefore'));
      EditNew.Items.Insert(3, TranslateText(ClassName, 'CopyRecord'));
      EditNew.Items.Insert(4, TranslateText(ClassName, 'InvertRecord'));
      EditNew.Items.Insert(5, TranslateText(ClassName, 'GenerateTemplate'));
    end;
    EditNew.ItemIndex := 0;
  end;
end;

procedure TFormAccountingEntries.GetStartEndModDates(
  out aStartModDate, aEndModDate: TDateTime);

var
  Query: TGQuery;

begin
  // from entered dates
  aStartModDate := EditPeriod.StartDate;
  if EditPeriod.EndDate = 0 then
    aEndModDate := trunc(Now)
  else
    aEndModDate := EditPeriod.EndDate;

  // get start and end date where update is possible
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT MIN(StartDate), MAX(EndDate)      ' + //-
    'FROM FiscalYears                         ' + //-
    'WHERE ANouveauMoveId IS NULL AND Active=1');
  try
    if Query.EOF or Query.Fields[0].IsNull then
    begin
      aStartModDate := 0;
      aEndModDate := 0;
    end
    else
    begin
      aStartModDate := Max(Query.Fields[0].Value, aStartModDate);
      aEndModDate := Min(Query.Fields[1].Value, aEndModDate);
    end;
  finally
    Query.Free;
  end;
end;

//---------------------------------------------------------------------------------------
//  Fill entry grid and update buttons
//---------------------------------------------------------------------------------------
procedure TFormAccountingEntries.DisplayEntryGrid(const aSql: string);
var
  Query: TGQuery;
  Row: integer;
  PreviousRecordId: string;
begin
  Grid.Visible := False;
  if EditAllowed then
    Grid.Options := Grid.Options + [goEditing, goAlwaysShowEditor]
  else
    Grid.Options := Grid.Options - [goEditing, goAlwaysShowEditor];
  Grid.BeginUpdate;
  try
    ClearEntryGrid(Row, PreviousRecordId);
    Query := TGQuery.Create(Self);
    try
      Query.Select(DataModule1.Db, aSql);
      while not Query.EOF do
      begin
        Inc(Row);
        Grid.RowCount := Row + 1;
        // fill the row and update LastDate
        FillEntryGridRow(Row, PreviousRecordId, Query.Fields);
        Query.Next;
      end;  // while
    finally
      Query.Free;
    end;
    // min and max default date
    LastDate := Max(LastDate, StartModDate);
    LastDate := Min(LastDate, EndModDate);
    LastDate := Min(LastDate, Now);
    PanelBottom.Visible := EditAllowed;
    GetStartEndRows(1);
    if Grid.Rowcount > 1 then
      // goto first line of the new record to start entry
      Grid.GotoCell(FirstColOfRow(1), 1);
    Grid.SetColDefaultSize;
  finally
    Grid.EndUpdate;
  end;
  // Warning message
  if Grid.RowCount > MaxRecordsSelected then
  begin
    NumberSelected := MaxRecordsSelected;
    Row := Grid.RowCount - 1;
    // delete the last record
    PreviousRecordId := Grid.Cells[Col_RecordId_dup, Row];
    while Grid.Cells[Col_RecordId_dup, Row] = PreviousRecordId do
    begin
      DelRow(Row);
      Dec(Row);
    end;
  end
  else
    NumberSelected := 0;
  DisplayNotSelected;
  // Enter EntryMode
  BtnDisplay.Enabled := False;
  Grid.Visible := True;
  // set all visible rows to read write or read only
  UpdateEntryGridReadWriteFlag(1, Grid.VisibleRowCount);
  if Grid.Rowcount > 1 then
    GridSelection(nil, Grid.Col, Grid.Row);
  ActiveControl := Grid;
  IdleTimer.AutoEnabled := True;
end;

//-----------------------------------------------------------------------------
// Fills entry grid with selected accounting entries
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.FillEntryGrid(const aWhereclause: string);
begin
  DisplayEntryGrid(
    'SELECT M.Id,J.Code,M.MoveDate,M.MoveText,AC.Account,AC.Name,   ' + //-
    '       ML.Amount,RE.ReconciliationString,AC.Reconciliation,    ' + //-
    '       ML.MoveLineId,J.ManualEntry,J.CloseDate,BSML.MoveLineId,' + //-
    '       J.Id as JournalId,ML.AccountId,J.JournalClass           ' + //-
    'FROM Moves M                                                   ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id                  ' + //-
    'INNER JOIN Accounts AC ON AC.Id=ML.AccountId                   ' + //-
    'INNER JOIN Journals J ON J.Id=M.JournalId                      ' + //-
    'LEFT OUTER JOIN Reconciliations RE                             ' + //-
    '             ON RE.MoveLineId=ML.MoveLineId                    ' + //-
    'LEFT OUTER JOIN BankStatementsMoveLines BSML                   ' + //-
    '             ON BSML.MoveLineId=ML.MoveLineId                  ' + //-
    aWhereclause + ' ORDER BY M.Id,ML.LineNumber                    ' + //-
    ' LIMIT ' + IntToStr(MaxRecordsSelected));
  LastEntryGridWhereClause := aWhereclause;
  DeletedMoveIds := '';
end;

//-----------------------------------------------------------------------------
// Advanced Search : display balance
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.DisplayBalance(const aFrom, aWhere: string);
var
  Query: TGQuery;
  Sql: string;

begin
  Sql := 'SELECT SUM(ML.Amount),COUNT(*) ' + aFrom + aWhere;
  Query := TGQuery.Create(Datamodule1.Db, Sql);
  try
    LabelBalanceCount.Caption := Query.Fields[1].AsString;
    if Query.Fields[0].AsInteger > 0 then
    begin
      LabelBalanceDebit.Caption := FormatAmount(Query.Fields[0].AsInteger);
      LabelBalanceCredit.Caption := '';
    end
    else
    begin
      LabelBalanceCredit.Caption := FormatAmount(-Query.Fields[0].AsInteger);
      LabelBalanceDebit.Caption := '';
    end;
  finally
    Query.Free;
  end;
end;

//-----------------------------------------------------------------------------
// Advanced Search : list all accounting lines corresponding to search parameters
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.FillSearchGrid(const WhereClause: string);

var
  WhereClauseExt, WhereAccounts, From, Sql: string;
  I: integer;
  Amount, Accuracy: TAmount;
  ColArray: TColArray;

begin
  // Extend Where clause for advanced search
  WhereClauseExt := WhereClause;

  // Accounts list
  WhereAccounts := EmptyString;
  for I := 0 to AccountList.Items.Count - 1 do
  begin
    if WhereAccounts <> EmptyString then
      WhereAccounts := WhereAccounts + ' OR ';
    WhereAccounts := WhereAccounts + 'AC.Account LIKE ' +
      StringSql(AccountList.Items[I] + '%') + ' ';
  end;
  if WhereAccounts <> EmptyString then
    WhereClauseExt := AddWhereClause(WhereClauseExt, '( ' + WhereAccounts + ' ) ');

  // Amount
  if EditAmount.Text <> EmptyString then
  begin
    try
      Amount := DecodeAmount(EditAmount.Text);
    except
      On e: Exception do
      begin
        DisplayMessage(Self, 'General', 'InvalidAmount', [EditAmount.Text],
          mtWarning, HelpKeyWord);
        abort;
      end;
    end;
    if Amount < 0 then
      Amount := -Amount;

    // Accuracy
    if EditAccuracy.Text = EmptyString then
      Accuracy := 0
    else
    begin
      try
        Accuracy := DecodeAmount(EditAccuracy.Text);
      except
        On e: Exception do
        begin
          DisplayMessage(Self, 'General', 'InvalidAmount', [EditAccuracy.Text],
            mtWarning, HelpKeyWord);
          abort;
        end;
      end;
    end;

    if Accuracy = 0 then
      WhereClauseExt := AddWhereClause(WhereClauseExt, 'ABS(ML.Amount) = ' +
        IntToStr(Amount))
    else
    begin
      WhereClauseExt := AddWhereClause(WhereClauseExt, 'ABS(ML.Amount) >= ' +
        IntToStr(Amount - Accuracy) + ' AND ABS(ML.Amount) <= ' +
        IntToStr(Amount + Accuracy));
    end;
  end;

  case RadioGroupReconcilied.ItemIndex of
    // Reconcilied
    0: WhereClauseExt := AddWhereClause(WhereClauseExt,
        'COALESCE(RE.ReconciliationString,' + EmptyStringSql + ') <> ' +
        StringSql(EmptyString));
    // Unreconcilied
    1: WhereClauseExt := AddWhereClause(WhereClauseExt,
        'COALESCE(RE.ReconciliationString,' + EmptyStringSql + ') = ' +
        StringSql(EmptyString));
  end;

  case RadioGroupMatched.ItemIndex of
    // matched
    0: WhereClauseExt := AddWhereClause(WhereClauseExt, 'BSML.Id IS NOT NULL');
    // Unmatched
    1: WhereClauseExt := AddWhereClause(WhereClauseExt, 'BSML.Id IS NULL');
  end;

  if EditText.Text <> EmptyString then
    WhereClauseExt := AddWhereClause(WhereClauseExt, 'M.MoveText LIKE ' +
      StringSql('%' + EditText.Text + '%'));

  From :=
    'FROM MoveLines ML                                                         ' + //-
    'INNER JOIN Moves M ON M.Id=ML.MoveNumber                                  ' + //-
    'INNER JOIN Accounts AC ON AC.Id=ML.AccountId                              ' + //-
    'INNER JOIN Journals J ON J.Id=M.JournalId                                 ' + //-
    'LEFT OUTER JOIN Reconciliations RE ON RE.MoveLineId=ML.MoveLineId         ';

  if RadioGroupMatched.ItemIndex in [0, 1] then
    From += ' LEFT OUTER JOIN BankStatementsMoveLines BSML ON BSML.MoveLineId=ML.MoveLineId ';

  Sql :=
    'SELECT ML.MoveLineId, M.Id AS MoveNumber, J.Name as JournalName,          ' + //-
    '       M.MoveDate,M.MoveText,AC.Account,AC.Name as AccountName,ML.Amount, ' + //-
    '       RE.ReconciliationString, M.Id                                      ' + //-
    From;


  Sql += WhereClauseExt + ' ORDER BY M.MoveDate,M.Id,ML.LineNumber ' +
    ' LIMIT ' + IntToStr(MaxRecordsSelected);

  QueryAdvancedSearch.Active := False;
  QueryAdvancedSearch.Sql.Text := Sql;
  GridAdvancedSearch.OpenQuery;
  CreateColArray(ColArray);
  UpdateBalanceControls(ColArray);
  DisplayBalance(From, WhereClauseExt);
  if QueryAdvancedSearch.RecordCount >= MaxRecordsSelected then
    NumberSelected := MaxRecordsSelected
  else
    NumberSelected := 0;
  DisplayNotSelected;
end;

//-----------------------------------------------------------------------------------------
//  Read templates for the given journal and class
//-----------------------------------------------------------------------------------------
procedure TFormAccountingEntries.SelectTemplates(const JournalClass: string;
  const JournalId: TId);

var
  Query: TGQuery;
  Sql: string;

begin
  Query := TGQuery.Create(Self);
  try
    Sql :=
      'SELECT Id, TemplateName, MoveText                ' + //-
      'FROM MoveTemplates                               ' + //-
      'WHERE (Language =' + StringSql(GetCurrentLanguage) +
      '                        OR Language=' + EmptyStringSql +
      '                        OR Language is NULL)';
    if JournalClass <> EmptyString then
      Sql := Sql + ' AND (JournalClass = ' + JournalClass +
        ' OR JournalClass=0 OR JournalClass IS NULL)';
    if JournalId <> 0 then
      Sql := Sql + ' AND (JournalId = ' + IdSql(JournalId) +
        ' OR JournalId IS NULL)';
    Sql += ' ORDER BY TemplateName';
    Query.Select(DataModule1.Db, Sql);
    while not Query.EOF do
    begin
      EditNew.AddItem(Query.Fields[1].Value, Query.Fields[0].AsString);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

//-----------------------------------------------------------------------
// Build WhereClause commmon for all queries
//-----------------------------------------------------------------------
function TFormAccountingEntries.BasicWhereClause: string;

begin
  Result := EmptyString;
  if JournalList.Items.Count = 1 then
    Result := AddWhereClause(Result, 'J.Code = ' + StringSql(JournalList.Items[0]))
  else if JournalList.Items.Count > 1 then
    Result := AddWhereClause(Result, 'J.Code ' + InQuotedList(JournalList.Items));

  if EditPeriod.StartDate <> 0 then
    Result := AddWhereClause(Result, 'M.MoveDate >= ' + DateSql(EditPeriod.StartDate));

  if EditPeriod.EndDate <> 0 then
    Result := AddWhereClause(Result, 'M.MoveDate <= ' + DateSql(EditPeriod.EndDate));
end;

//-----------------------------------------------------------------------
// When the display button is clicked
// Populate Entry and Search Grids
//-----------------------------------------------------------------------
procedure TFormAccountingEntries.Display(Sender: TObject);

begin
  if Editing <> EmptyString then
    BtnCancellationClick(Sender);
  GetStartEndModDates(StartModDate, EndModDate);
  EditAllowed := (EndModDate > 0) and (EndModDate >= StartModDate);
  if EditAllowed then
    try
      CheckConcurrentJournals(JournalList.Items, StartModDate, EndModDate);
    except
      on e: Exception do
      begin
        InformationMessage(e.message, []);
        EditAllowed := False;
      end;
    end;

  try
    PanelAdvancedSearch.Visible := BtnAdvancedSearch.Down;
    if BtnAdvancedSearch.Down then
    begin
      if NewSearch or RefreshSearch then
        // New query, only if search criteria were changed
        FillSearchGrid(BasicWhereClause);
      GridAdvancedSearch.Align := alClient;
      PanelAdvancedSearchBottom.Visible := True;
      BtnEdit.Visible := True;
      PanelBottom.Visible := False;
    end
    else
      FillEntryGrid(BasicWhereClause);
  finally
    DataModule1.Db.Commit;
  end;
  NewSearch := False;
  RefreshSearch := False;

  UpdateInsertControls;

  // this must be done after panel is made visible otherwise enabled remains false
  if PanelBottom.Visible then
  begin
    EditCanChangeJournal.Enabled := JournalList.Items.Count <> 1;
    EditCanChangeJournal.Checked :=
      (EditCanChangeJournal.Checked and EditCanChangeJournal.Enabled) or
      (JournalList.Items.Count = 0);
  end;
end;

//-----------------------------------------------------------------------------
//   Copy the current record
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.CopyAccountingRecord;

var
  SourceStartRow, SourceEndRow, Col, Row: integer;

begin
  // cancel if editing is in progress
  if Editing <> '' then
  begin
    BtnCancellationClick(nil);
    if Editing <> '' then
      // not cancelled
      exit;
  end;
  Grid.BeginUpdate;
  SourceStartRow := StartRow;
  SourceEndRow := EndRow;
  StartRow := Grid.RowCount;
  for Row := SourceStartRow to SourceEndRow do
  begin
    NewAccountingLine(EmptyString, 0, EmptyString, False, False, True);
    Grid.Cells[Col_RecordId_dup, EndRow] := NEWRECORD_ID;
    for Col := 0 to Grid.ColCount - 1 do
      if Col in [Col_Journal..Col_Credit] then
      begin
        Grid.Cells[Col, EndRow] := Grid.Cells[Col, Row];
        Set_id(Col, EndRow, Get_id(Col, Row));
      end;
  end;
  FinishNewEntry;
end;

//-----------------------------------------------------------------------------
//   Copy the current record inverted
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.InvertAccountingRecord;

var
  Row: integer;
  Tmp: string;

begin
  // cancel if editing in progress
  if Editing <> '' then
  begin
    BtnCancellationClick(nil);
    if Editing <> '' then
      // not cancelled
      exit;
  end;
  CopyAccountingRecord;
  for Row := StartRow to EndRow do
  begin
    // exchange debit and credit
    Tmp := Grid.Cells[Col_credit, Row];
    Grid.Cells[Col_credit, Row] := Grid.Cells[Col_debit, Row];
    Grid.Cells[Col_debit, Row] := Tmp;
  end;
end;

//-----------------------------------------------------------------------------
//   Copy the current record to the FormAccountingTemplate to be saved
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.GenerateTemplate;

var
  R: integer;
  Query: TGQuery;
  Debit: TAmount;

begin
  // Get journal data
  Query := TGQuery.Create(DataModule1.Db, //-
    'SELECT Id,Name,JournalClass ' + //-
    'FROM Journals               ' + //-
    'WHERE Id = ' + IdSql(Get_Id(Col_Journal, StartRow)));
  Assert(not Query.EOF);

  // Show a form to create the new template
  TFormAccountingTemplate.LaunchHeader(Query.Fields[0].AsInteger,
    Query.Fields[1].AsString,
    Query.Fields[2].AsInteger, Grid.Cells[Col_Text + Col_RecordId_dup, Grid.Row]);
  for R := StartRow to EndRow do
  begin
    Debit := DecodeAmount(Grid.Cells[Col_Debit, R]);
    FormAccountingTemplate.ShowAccountingTemplatesLines(
      Get_Id(Col_Account, R),
      Grid.Cells[Col_Account, R],
      Debit - DecodeAmount(Grid.Cells[Col_Credit, R]));
  end;

  if FormAccountingTemplate.ShowModal = mrOk then
  begin
    // reload templates
    R := EditNew.ItemIndex;
    UpdateInsertControls;
    EditNew.ItemIndex := R;
  end;
end;

//-----------------------------------------------------------------------------
//   When a new item is selected
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.BtnNewClick(Sender: TObject);

begin
  if Editing = EmptyString then
  begin
    if Grid.RowCount <= 1 then
      // no current entry
      NewAccountingRecord(EditNew.ItemCode(EditNew.ItemIndex))
    else
      // special functions relative to current entry
      case EditNew.ItemIndex of
        1: NewLineAfter;
        2: NewLineBefore;
        3: CopyAccountingRecord;
        4: InvertAccountingRecord;
        5: GenerateTemplate;
        else
          NewAccountingRecord(EditNew.ItemCode(EditNew.ItemIndex));
      end;
  end
  else
    NewLineAfter;
end;

//--------------------------------------------------------------------------------------------------
//  Copy values of each column in another place to detect change later
//--------------------------------------------------------------------------------------------------
procedure TFormAccountingEntries.DuplicateLine(const aRow: integer);

var
  Col: integer;

begin
  // duplicate columns
  for Col := Col_Journal to Col_Credit do
    Grid.Cells[Col + Col_RecordId_dup, aRow] := Grid.Cells[Col, aRow];
  Set_Id(Col_Journal + Col_RecordId_dup, aRow, Get_Id(Col_Journal, aRow));
  Set_Id(Col_Account + Col_RecordId_dup, aRow, Get_Id(Col_Account, aRow));
end;

//--------------------------------------------------------------------------------------------------
//  Compute the balance of a record
//--------------------------------------------------------------------------------------------------
function TFormAccountingEntries.AccountingRecordBalance: TAmount;

var
  Row: integer;

begin
  Result := 0;
  for Row := StartRow to EndRow do
    Result := Result - DecodeAmount(Grid.Cells[Col_Debit, Row]) +
      DecodeAmount(Grid.Cells[Col_Credit, Row]);
end;

//--------------------------------------------------------------------------------------------------
//  Returns the current RecordId (as a string to reduce conversions)
//--------------------------------------------------------------------------------------------------
function TFormAccountingEntries.GetAccountingRecordId: string;

begin
  Result := Grid.Cells[Col_RecordId, StartRow];
end;

procedure TFormAccountingEntries.DisplayNotSelected;

begin
  if NumberSelected = 0 then
    LabelNotAllSelected.Caption := ''
  else
    LabelNotAllSelected.Caption :=
      Format(TranslateText(ClassName, 'NotAllRecordsSelected'), [MaxRecordsSelected]);
end;

procedure TFormAccountingEntries.Translate;
begin
  inherited Translate;
  DisplayNotSelected;
  UpdateInsertControls;
end;

//--------------------------------------------------------------------------------------------------
//  Update a record header
//  Not in UnitAccountsBase because should not be called from any other unit
//  EntryDate will be Updated by trigger after Lines insertion, update or delete
//--------------------------------------------------------------------------------------------------
procedure UpdateAccountingRecord(const aId: string; const aDate: TDateTime;
  const aJournalId: TId; const aText: string);

begin
  // update header
  DataModule1.Db.ExecSql(
    'UPDATE Moves SET                        ' + //-
    '  MoveDate = ' + DateSql(aDate) + ',    ' + //-
    '  JournalId = ' + IdSql(aJournalId) + ',' + //-
    '  MoveText = ' + StringSql(aText) + '   ' + //-
    'WHERE Id = ' + aId);
end;

//--------------------------------------------------------------------------------------------------
//  Update a line
//  Not in UnitAccountsBase because should not be called from any other unit
//--------------------------------------------------------------------------------------------------
procedure UpdateLine(const aMoveId: TId; const aMoveLineId: integer;
  const aAccountId: TId; const aAmount: TAmount; const aAccount: string = ''{to remove});

begin
  DataModule1.Db.ExecSql(
    'UPDATE MoveLines SET                     ' + //-
    '  AccountId = ' + IdSql(aAccountId) + ', ' + //-
    '  Amount  = ' + IntToStr(aAmount) + '    ' + //-
    'WHERE Id=' + IdSql(aMoveLineId));
end;

//-----------------------------------------------------------------------------
// Update, insert or delete in the database
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.SaveAccountingRecord;

var
  NewDate: TDateTime;
  Row: integer;
  Debit, Amount: TAmount;
  Account: string;
  NewRecordId: TId;
  LineId: TId;

begin
  NewDate := StrToDate(Grid.Cells[Col_Date, StartRow]);

  // insert or update record header
  if Grid.Cells[Col_RecordId, StartRow] = NEWRECORD_ID then
  begin
    // Insert
    NewRecordId := InsertAccountingRecord(NewDate, Get_Id(Col_Journal, StartRow),
      Grid.Cells[Col_Text, StartRow]);
    Grid.Cells[Col_RecordId, StartRow] := IdSql(NewRecordId);
  end
  else
  begin
    // Update
    UpdateAccountingRecord(GetAccountingRecordId, NewDate, Get_Id(Col_Journal, StartRow),
      Grid.Cells[Col_Text, StartRow]);
    NewRecordId := StrToInt(GetAccountingRecordId);
  end;

  // Insert or update rows
  for Row := StartRow to EndRow do
  begin
    Account := AccountCode(Grid.Cells[Col_Account, Row]);
    Debit := DecodeAmount(Grid.Cells[Col_Debit, Row]);
    Amount := Debit - DecodeAmount(Grid.Cells[Col_Credit, Row]);
    // check amount in debit or credit (TODO in Grid.OnValidRow when it works)
    if Amount = 0 then
    begin
      if Grid.Cells[Col_NoDebit, Row] <> 'N' then
        Grid.GotoCell(Col_Debit, Row)
      else if Grid.Cells[Col_NoCredit, Row] <> 'N' then
        Grid.GotoCell(Col_Credit, Row);
      AbortMessage('AmountRequired', []);
    end;
    if Grid.Cells[Col_Account + Col_RecordId_dup, Row] = EmptyString then
    begin
      // new line to be inserted
      LineId := InsertAccountingLine(NewRecordId, Row - StartRow +
        1, Get_Id(Col_Account, Row), Amount);
      Grid.Cells[Col_LineId, Row] := IdSql(LineId);
    end
    else
    begin
      // update existing line
      UpdateLine(NewRecordId, StrToInt(Grid.Cells[Col_LineId,Row]), Get_Id(Col_Account, Row),
        Amount, Account);

      //UpdateLine(NewRecordId, Row - StartRow + 1, Get_Id(Col_Account, Row),
      //  Amount, Account);
    end;
    Grid.Cells[Col_RecordId_dup, Row] := IdSql(NewRecordId);
    Grid.Cells[Col_ReadOnly, Row] := BoolSql(False);
  end;

  // update EntryDate
  DataModule1.Db.ExecSql('UPDATE Moves SET EntryDate = NOW()          ' + //-
    'WHERE Id = ' + IdSql(NewRecordId));

  // Update next proposed date
  LastDate := NewDate;
end;

procedure TFormAccountingEntries.MajAfterEntry;

var
  Row: integer;

begin
  for Row := StartRow to EndRow do
  begin
    Grid.Cells[Col_Reconciliation_Allowed, Row] :=
      DataModule1.Db.SelectSQL('SELECT Reconciliation FROM Accounts WHERE Id = ' +
      IdSql(Get_id(Col_account, Row)));

    Grid.Cells[Col_NoDebit, Row] := '';
    Grid.Cells[Col_NoCredit, Row] := '';
    Grid.InvalidateRow(Row);
  end;
  Grid.MemoValues(Grid.Row);
end;

//-------------------------------------------------------------------------------------
//  F2 pressed or BtnValidation clicked
//-------------------------------------------------------------------------------------
procedure TFormAccountingEntries.BtnValidationClick(Sender: TObject);

var
  PrevAccount: string;
  DiffAccount: boolean;
  Row, Col: integer;
  Balance: TAmount;
begin
  PrevAccount := EmptyString;
  DiffAccount := False;
  for Row := StartRow to EndRow do
  begin
    if EmptyRow(Row) then
    begin
      ErrorMessage('NoAccountingLine', []);
      Grid.SetFocus;
      exit;
    end;
    Grid.ValidateRow(Row);
    // computations
    DiffAccount := DiffAccount or (Row > StartRow) and
      (PrevAccount <> Grid.Cells[Col_Account, Row]);
    PrevAccount := Grid.Cells[Col_Account, Row];
    // compute the amount if empty
    if (Grid.Cells[col_debit, Row] = '') and (Grid.Cells[col_credit, Row] = '') then
      ComputeRow(StartRow, Row);
    // not valid if empty except last row
    if (Row < EndRow) and (Grid.Cells[col_debit, Row] = '') and
      (Grid.Cells[col_credit, Row] = '') then
    begin
      ErrorMessage('AmountRequired', []);
      Grid.GotoCell(Col_Debit, Row);
      exit;
    end;
  end;

  if not DiffAccount then
  begin
    ErrorMessage('SameAccountsOnAllLines', [], HelpKeyWord);
    ActiveControl := Grid;
    exit;
  end;

  Balance := AccountingRecordBalance;
  if Balance <> 0 then
  begin
    if (Grid.Cells[Col_Debit, EndRow] = EmptyString) and
      (Grid.Cells[Col_Credit, EndRow] = EmptyString) then
    begin
      // this is a trick to allow change of the cell's content
      // while it is currently in edit state but should not be validated
      // Something simpler should be found !
      Col := Grid.Col;
      Grid.OnValidateEntry := nil;
      try
        Grid.Col := Col_Account;
        WriteAmount(Balance, EndRow);
        Grid.Col := Col;
      finally
        Grid.OnValidateEntry := @GridValidateEntry;
      end;
      // end of the trick
    end
    else
    begin
      ErrorMessage('UnbalancedEntry', [], HelpKeyWord);
      ActiveControl := Grid;
      exit;
    end;
  end;

  try
    if DeletedMoveIds <> '' then
      Datamodule1.Db.ExecSql('DELETE FROM MoveLines WHERE Id IN (' + DeletedMoveIds + ')');

    SaveAccountingRecord;
    DataModule1.Db.Commit;
    CellInitialValue := Grid.Cells[Grid.Col, Grid.Row];
    FinishEditing;
    MajAfterEntry;
    Grid.SetFocus;
  except
    on e: Exception do
    begin
      DataModule1.Db.Rollback;
      raise;
    end;
  end;
  // back to record headers
  ActiveControl := Grid;
  UpdateInsertControls;
  RefreshSearch := True;
end;

//-------------------------------------------------------------------------
//  Ask confirmation for cancelling entry. Back into grid if not.
//-------------------------------------------------------------------------
function TFormAccountingEntries.ConfirmCancellation: boolean;

begin
  Result := ConfirmationMessage('CancelEntry', []) = mrYes;
  if not Result then
  begin
    ActiveControl := Grid;
    abort;
  end;
end;

//-------------------------------------------------------------------------
//  Cancel new entry, new lines, updates or deletions
//  The database is read to allow restoration of deleted lines
//-------------------------------------------------------------------------
procedure TFormAccountingEntries.BtnCancellationClick(Sender: TObject);

var
  R: integer;
  Query: TGquery;
  PreviousRecordId: string;

begin
  ConfirmCancellation;

  // Delete rows after the first one
  Grid.GotoCell(FirstColOfRow(StartRow), StartRow);
  for R := StartRow + 1 to EndRow do
    DelRow(StartRow + 1);

  if Grid.Cells[Col_RecordId, StartRow] = NEWRECORD_ID then
  begin
    R := StartRow;
    // new record, not stored in database
    // Before, get out !
    if StartRow = 1 then
    begin
      EditPeriod.Enabled := True;
      EditPeriod.SetFocus;
      StartRow := 0;
      EndRow := -1;
    end
    else
    begin
      GetStartEndRows(StartRow - 1);
      Grid.GotoCell(FirstColOfRow(StartRow), StartRow);
    end;
    // Delete remaining first row
    DelRow(R);
    FinishEditing;
    exit;
  end;

  // reread lines from database
  R := StartRow - 1;
  EndRow := StartRow;
  PreviousRecordId := EmptyString;
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT M.Id,J.Code,M.MoveDate,M.MoveText,AC.Account,               ' + //-
    '       AC.Name,ML.Amount,RE.ReconciliationString,AC.Reconciliation,' + //-
    '       ML.MoveLineId,J.ManualEntry,J.CloseDate,BSML.MoveLineId,    ' + //-
    '       J.Id as JournalId,ML.AccountId,J.JournalClass               ' + //-
    'FROM Moves M                                                       ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id                      ' + //-
    'INNER JOIN Accounts AC ON AC.Id=ML.AccountId                       ' + //-
    'INNER JOIN Journals J ON J.Id=M.JournalId                          ' + //-
    'LEFT OUTER JOIN Reconciliations RE ON RE.MoveLineId=ML.MoveLineId  ' + //-
    'LEFT OUTER JOIN BankStatementsMoveLines BSML                       ' + //-
    '             ON BSML.MoveLineId=ML.MoveLineId                      ' + //-
    'WHERE M.Id = ' + GetAccountingRecordId + '                         ' + //-
    'ORDER BY M.Id,ML.LineNumber                                        ');
  try
    while not Query.EOF do
    begin
      Inc(R);
      if R > EndRow then
      begin
        // add new line (deleted previously)
        Grid.InsertColRow(False, R);
        EndRow := R;
      end;
      FillEntryGridRow(R, PreviousRecordId, Query.Fields);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
  Grid.Row := StartRow;
  CellInitialValue := Grid.Cells[Grid.Col, Grid.Row];
  FinishEditing;
end;

// ------------------------------------------------------------------------------
// Starts the editing mode allowing only the current entry to be edited
// ------------------------------------------------------------------------------
procedure TFormAccountingEntries.BeginEditing;

begin
  JournalList.EditJournals.Enabled := False;
  EditPeriod.Enabled := False;
  AccountList.EditAccounts.Enabled := False;
  AccountList.EditAccounts.DirectInput := False;
  // should be made automatic in gestinux_util
  EditAmount.Enabled := False;
  EditAccuracy.Enabled := False;
  RadioGroupReconcilied.Enabled := False;
  RadioGroupMatched.Enabled := False;
  EditText.Enabled := False;

  BtnAdvancedsearch.Enabled := False;
  BtnDisplay.Enabled := False;
  BtnValidation.Visible := True;
  BtnCancellation.Visible := True;
  Editing := Grid.Cells[Col_RecordId, StartRow];
  Grid.Invalidate;
  IdleTimer.AutoEnabled := False;
  //IdleTimer.Enabled := IdleTimer.AutoEnabled;
end;

// ------------------------------------------------------------------------------
// Stops the editing mode allowing any read-write row to be updated
// ------------------------------------------------------------------------------
procedure TFormAccountingEntries.FinishEditing;

var
  Row: integer;

begin
  for Row := StartRow to EndRow do
    DuplicateLine(Row);
  BtnValidation.Visible := False;
  BtnCancellation.Visible := False;
  JournalList.EditJournals.Enabled := True;
  EditPeriod.Enabled := True;
  AccountList.EditAccounts.Enabled := True;
  AccountList.EditAccounts.DirectInput := True;
  EditAmount.Enabled := True;
  EditAccuracy.Enabled := True;
  RadioGroupReconcilied.Enabled := True;
  RadioGroupMatched.Enabled := True;
  EditText.Enabled := True;
  Btnadvancedsearch.Enabled := True;
  JournalList.EditJournals.Enabled := True;
  EditPeriod.Enabled := True;
  AccountList.EditAccounts.Enabled := True;
  AccountList.EditAccounts.DirectInput := True; // should be automatic in gestinux_util
  EditAmount.Enabled := True;
  EditAccuracy.Enabled := True;
  RadioGroupReconcilied.Enabled := True;
  RadioGroupMatched.Enabled := True;
  EditText.Enabled := True;
  Btnadvancedsearch.Enabled := True;
  EditNew.Enabled := True;
  DeletedMoveIds := EmptyString;
  Editing := EmptyString;
  UpdateBtnDelete(Grid.Row);
  Grid.Invalidate;
  IdleTimer.AutoEnabled := True;
  //IdleTimer.Enabled := IdleTimer.AutoEnabled;
end;
// ------------------------------------------------------------------------------
// inserts a blank row after the current record
// ------------------------------------------------------------------------------
procedure TFormAccountingEntries.NewLineAfter;

begin
  // Can't insert in a readonly record
  if Grid.Cells[Col_ReadOnly, StartRow] = BoolSql(True) then
    exit;
  Grid.InsertColRow(False, Grid.Row + 1);
  Inc(EndRow);
  Grid.Cells[Col_RecordId_dup, Grid.Row + 1] := Grid.Cells[Col_RecordId, StartRow];
  Grid.Cells[Col_ReadOnly, Grid.Row + 1] := BoolSql(False);
  Grid.Cells[Col_Closed, Grid.Row + 1] := BoolSql(False);
  Grid.GotoCell(Col_Account, Grid.Row + 1);
  BeginEditing;
end;

// ----------------------------------------------------------------------------
// inserts a row before the current line
// ----------------------------------------------------------------------------
procedure TFormAccountingEntries.NewLineBefore;

var
  FirstLine: boolean;

begin
  // Can't insert in a readonly record
  if Grid.Cells[Col_ReadOnly, StartRow] = BoolSql(True) then
    exit;
  FirstLine := Grid.Row = StartRow;
  Grid.InsertColRow(False, Grid.Row);
  Inc(EndRow);
  if FirstLine then
  begin
    CopyAccountingRecordHeader(Grid.Row - 1, Grid.Row);
    DuplicateLine(Grid.Row - 1);
    DuplicateLine(Grid.Row);
  end;
  Grid.Cells[Col_RecordId_dup, Grid.Row - 1] := Grid.Cells[Col_RecordId_dup, Grid.Row];
  Grid.Cells[Col_ReadOnly, Grid.Row - 1] := BoolSql(False);
  // move to the new row
  Grid.GotoCell(Col_Account, Grid.Row - 1);
  BeginEditing;
end;

//------------------------------------------------------------------------------------------------
//  Delete a line
//------------------------------------------------------------------------------------------------
procedure TFormAccountingEntries.BtnDeleteClick(Sender: TObject);

begin
  DeleteRow;
  RefreshSearch := True;
end;

procedure TFormAccountingEntries.Btnjournalsclick(Sender: TObject);

begin
  if Editing <> EmptyString then
    BtnCancellationClick(Sender);
  Journallist.EditJournalsButtonClick(Sender);
  EnterSearchMode(Sender);
end;

procedure TFormAccountingEntries.EditAccountsChange(Sender: TObject);

begin
  Accountlist.Editaccountschange(Sender);
  EnterSearchMode(Sender);
end;

procedure TFormAccountingEntries.Editaccuracychange(Sender: TObject);

begin
  EnterSearchMode(Sender);
end;

//---------------------------------------------------------------------------------------
// When button Advanced Search is clicked we hide the EntryGrid and show the SearchGrid
//---------------------------------------------------------------------------------------
procedure TFormAccountingEntries.Editamountchange(Sender: TObject);

begin
  EditAccuracy.Enabled := EditAmount.Text <> EmptyString;
  EnterSearchMode(Sender);
end;

//---------------------------------------------------------------------------------------
// When checkbox ChangeJournal is clicked we must repaint the grid
//---------------------------------------------------------------------------------------
procedure TFormAccountingEntries.EditCanChangeJournalChange(Sender: TObject);

begin
  if Grid.Visible then
  begin
    // do not stay in not selectable column
    if (Grid.Col = Col_Journal) and not EditCanChangeJournal.Checked then
      NextCell;
    Grid.Invalidate;
    ActiveControl := Grid;
  end;
end;

procedure TFormAccountingEntries.EditJournalsButtonClick(Sender: TObject);

begin
  JournalList.EditJournalsButtonClick(Sender);
end;

procedure TFormAccountingEntries.EditNewChange(Sender: TObject);

begin
  BtnNew.Enabled := EditNew.ItemIndex >= 0;
end;

procedure TFormAccountingEntries.Editnewselect(Sender: TObject);
begin
  BtnNewClick(Sender);
end;

procedure TFormAccountingEntries.EditPeriodChange(Sender: TObject);
begin
  EnterSearchMode(Sender);
end;

//---------------------------------------------------------------------------------------
// When button Advanced Search is clicked we hide the EntryGrid and show the SearchGrid
//---------------------------------------------------------------------------------------
procedure TFormAccountingEntries.Btnadvancedsearchclick(Sender: TObject);

begin
  if Editing <> EmptyString then
    try
      BtnCancellationClick(Sender);
    except
      // in case of abort, after a negative answer to cancellation, we must restore the button
      BtnAdvancedSearch.Down := not BtnAdvancedSearch.Down;
      exit;
    end;

  PanelAdvancedSearch.Visible := BtnAdvancedSearch.Down;
  if BtnAdvancedSearch.Down then
  begin
    BtnAdvancedSearch.Hint :=
      TranslateText(ClassName, 'BtnAdvancedSearch.Hint', EmptyString);
  end
  else
  begin
    BtnAdvancedSearch.Hint := TranslateText(ClassName, 'BtnAdvancedSearch.Hint.Up');
  end;
  EnterSearchMode(Sender);
end;

//---------------------------------------------------------------------------------------
//  Click Accounts button to select lines with acounts in the accounts list
//---------------------------------------------------------------------------------------
procedure TFormAccountingEntries.Btnaccountsclick(Sender: TObject);

begin
  if Editing <> EmptyString then
    BtnCancellationClick(Sender);
  Accountlist.EditAccountsButtonClick(Sender);
  EnterSearchMode(Sender);
end;

//---------------------------------------------------------------------------------------
// When in Search mode, we hide the Grids and the bottom panel
//---------------------------------------------------------------------------------------
procedure TFormAccountingEntries.EnterSearchMode(Sender: TObject);

begin
  NumberSelected := 0;
  DisplayNotSelected;
  BtnDisplay.Enabled := True;
  BtnDisplay.Default := True;
  PanelBottom.Visible := False;
  Grid.Visible := False;
  PanelAdvancedSearchBottom.Visible := False;
  NewSearch := True;
  RefreshSearch := False;
end;

//---------------------------------------------------------------------------------------
// Confirm before closing the form if editing or entry is in progress
//---------------------------------------------------------------------------------------
procedure TFormAccountingEntries.FormCloseQuery(Sender: TObject; var Canclose: boolean);

begin
  if Editing <> EmptyString then
    BtnCancellationClick(Sender);
  CanClose := True;
end;

//---------------------------------------------------------------------------------------
//  When a key is pressed
//---------------------------------------------------------------------------------------
procedure TFormAccountingEntries.FormKeyDown(Sender: TObject;
  var Key: word; Shift: TShiftState);

begin
  case Key of
    VK_ESCAPE: if ActiveControl = Grid then
        // because this key is not transmitted, for unknown reason
        GridKeyDown(Sender, Key, Shift);

    VK_F12:
    begin
      if BtnNew.Enabled and EditAllowed then
      begin
        BtnNewClick(Sender);
        Key := 0;
      end;
    end;

  end;
  inherited;
end;

procedure TFormAccountingEntries.FormShow(Sender: TObject);

begin
  if not Assigned(AccountingEntryQueries) then
    AccountingEntryQueries := TAccountingEntryQueries.Create(Self);
  AccountingEntryQueries.Init(Datamodule1.Db);
  if Initialized_CurrentConfiguration = CurrentConfiguration then
    exit;
  // get last used journals
  JournalList.ReadIniFile(CurrentConfiguration, 'Journal');
  // get last used dates
  EditPeriod.StartText := LangIndepStrToSymbolicDate(IniFileParam.ReadString(
    CurrentConfiguration, 'StartDate', EmptyString));
  EditPeriod.EndText := LangIndepStrToSymbolicDate(IniFileParam.ReadString(
    CurrentConfiguration, 'EndDate', EmptyString));
  EditCanChangeJournal.Checked :=
    IniFileParam.ReadBool(CurrentConfiguration, 'CanChangeJournal', False);
  Btnadvancedsearchclick(Sender);
  NewSearch := True;
  Initialized_CurrentConfiguration := CurrentConfiguration;
  // workaround for bug 34930
  Grid.Options := Grid.Options + [goAlwaysShowEditor];
end;

procedure TFormAccountingEntries.CreateColArray(out aColArray: TColArray);
var
  i: integer;
begin
  SetLength(aColArray, GridAdvancedSearch.Columns.Count);
  for i := 0 to GridAdvancedSearch.Columns.Count - 1 do
  begin
    aColArray[i].FieldName := GridAdvancedSearch.Columns[i].FieldName;
    aColArray[i].Width := GridAdvancedSearch.Columns[i].Width;
  end;
end;

procedure TFormAccountingEntries.GridAdvancedSearchColumnMoved(Sender: TObject;
  FromIndex, ToIndex: integer);
// when this event executes the columns are still in the previous order
// we must build the future order to find the new position of the balance fields
var
  ColArray: TColArray;
  i: integer;
begin
  CreateColArray(ColArray);
  // copy all
  for i := 0 to GridAdvancedSearch.Columns.Count - 1 do
  begin
    ColArray[i].FieldName := GridAdvancedSearch.Columns[i].FieldName;
    ColArray[i].Width := GridAdvancedSearch.Columns[i].Width;
  end;
  if FromIndex < ToIndex then
    // shift left
    for i := FromIndex - 1 to ToIndex - 2 do
    begin
      ColArray[i].FieldName := ColArray[i + 1].FieldName;
      ColArray[i].Width := ColArray[i + 1].Width;
    end
  else
    // shift right
    for i := FromIndex - 1 downto ToIndex do
    begin
      ColArray[i].FieldName := ColArray[i - 1].FieldName;
      ColArray[i].Width := ColArray[i - 1].Width;
    end;
  // put from
  ColArray[ToIndex - 1].FieldName := GridAdvancedSearch.Columns[FromIndex - 1].FieldName;
  ColArray[ToIndex - 1].Width := GridAdvancedSearch.Columns[FromIndex - 1].Width;
  UpdateBalanceControls(ColArray);
end;

procedure TFormAccountingEntries.GridAdvancedSearchColumnSized(Sender: TObject);
var
  ColArray: TColArray;
begin
  CreateColArray(ColArray);
  UpdateBalanceControls(ColArray);
end;


procedure TFormAccountingEntries.UpdateBalanceControl(const aFieldName: string;
  const aLabel: TGLabel; const aColArray: TColArray);
var
  i, w: integer;
begin
  {$warnings off}
  w := TStringGrid(GridAdvancedSearch).ColWidths[0];
  {$warnings on}
  for i := 0 to GridAdvancedSearch.Columns.Count - 1 do
  begin
    if aColArray[i].FieldName = aFieldName then
    begin
      aLabel.Width := aColArray[i].Width + 1;
      break;
    end;
    w += aColArray[i].Width;
  end;
  aLabel.Left := w;
end;

procedure TFormAccountingEntries.UpdateBalanceControls(const aColArray: TColArray);
begin
  UpdateBalanceControl('MoveNumber', LabelBalanceCount, aColArray);
  UpdateBalanceControl('Debit', LabelBalanceDebit, aColArray);
  UpdateBalanceControl('Credit', LabelBalanceCredit, aColArray);
end;

//---------------------------------------------------------------------------------------
//  Before switching to entry mode, copy a record from search grid to the entry grid
//---------------------------------------------------------------------------------------
procedure TFormAccountingEntries.CopyToEntryGrid(var aRow: integer;
  var aPreviousRecordId: string; const aRecordId: string);
begin
  DisplayEntryGrid(
    'SELECT M.Id,J.Code,M.MoveDate,M.MoveText,AC.Account,               ' + //-
    '       AC.Name,ML.Amount,RE.ReconciliationString,AC.Reconciliation,' + //-
    '       ML.MoveLineId,J.ManualEntry,J.CloseDate,BSML.MoveLineId,    ' + //-
    '       J.Id as JournalId,ML.AccountId,J.JournalClass               ' + //-
    'FROM Moves M                                                       ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id                      ' + //-
    'INNER JOIN Accounts AC ON AC.Id=ML.AccountId                       ' + //-
    'INNER JOIN Journals J ON J.Id=M.JournalId                          ' + //-
    'LEFT OUTER JOIN Reconciliations RE                                 ' + //-
    '             ON RE.MoveLineId=ML.MoveLineId                        ' + //-
    'LEFT OUTER JOIN BankStatementsMoveLines BSML                       ' + //-
    '             ON BSML.MoveLineId=ML.MoveLineId                      ' + //-
    'WHERE M.Id = ' + aRecordId + '                                     ' + //-
    'ORDER BY M.Id,ML.LineNumber                                        '
    );
end;

// --------------------------------------------------------------------------------
// DblClick on SearchGrid => edit all selected accounting records
// --------------------------------------------------------------------------------
procedure TFormAccountingEntries.GridAdvancedSearchEdit(Sender: TObject);

var
  I, Row: integer;
  PreviousRecordId: string;
  RecordIdList: TStringList;
  TheRecordId: string;

begin
  // clear entry grid
  Grid.BeginUpdate;
  try
    ClearEntryGrid(Row, PreviousRecordId);

    if GridAdvancedSearch.DataSource.Dataset.RecordCount = 0 then
    begin
      // nothing in search result, we can only add new entries
      if LastDate = 0 then
        LastDate := EditPeriod.StartDate;
      if LastDate = 0 then
        LastDate := Trunc(Now);
    end
    else
    begin
      // extract and deduplicate selected RecordIds
      RecordIdList := TStringList.Create;
      try
        if GridAdvancedSearch.SelectedRows.Count = 0 then
        begin
          // No selected row, take the first one (which is shown as selected)
          RecordIdList.Add(QueryAdvancedSearch.Fields[1].AsString);
        end
        else
        begin
          for I := 0 to GridAdvancedSearch.SelectedRows.Count - 1 do
          begin
            QueryAdvancedSearch.GotoBookmark(GridAdvancedSearch.SelectedRows[I]);
            TheRecordId := QueryAdvancedSearch.Fields[1].AsString;
            if RecordIdList.IndexOf(TheRecordId) < 0 then
              RecordIdList.Add(TheRecordId);
          end;
        end;
        // copy distinct selected records to entry grid
        for I := 0 to RecordIdList.Count - 1 do
          CopyToEntryGrid(Row, PreviousRecordId, RecordIdList[I]);
      finally
        RecordIdList.Free;
      end;
    end;

    // Hide GridAdvancedSearch
    PanelAdvancedSearchBottom.Visible := False;
    BtnEdit.Visible := False;

    // Show the entry grid
    Grid.Align := alClient;
    Grid.Row := 1;
  finally
    Grid.EndUpdate;
  end;
  GetStartEndRows(Grid.Row);
  Grid.Visible := True;
  Btnadvancedsearch.Down := False;
  PanelAdvancedSearch.Visible := False;
  BtnAdvancedSearch.Hint := TranslateText(ClassName, 'BtnAdvancedSearch.Hint.Up');

  // Show and enable bottom panel
  PanelBottom.Visible := EditAllowed;
  UpdateInsertControls;
  UpdateBtnDelete(Grid.Row);
  BtnDisplay.Enabled := True;
  ActiveControl := Grid;
end;

// --------------------------------------------------------------------------------
// The selected line will change
// --------------------------------------------------------------------------------
procedure TFormAccountingEntries.GridBeforeSelection(Sender: TObject;
  aCol, aRow: integer);

begin
  if aRow <> Grid.Row then
    GetStartEndRows(aRow);
end;

// ------------------------------------------------------------
// Draw only checked entries in "Matched" column
// ------------------------------------------------------------
procedure TFormAccountingEntries.GridDrawCell(Sender: TObject;
  aCol, aRow: integer; aRect: TRect; aState: TGridDrawState);

begin
  if (aRow > 0) and (aCol = Col_Matched) and (Grid.Cells[aCol, aRow] <> '1') then
  begin
    // Hide unchecked checkbox
    Grid.Canvas.Pen.Color := FIXED_COLOR;
    Grid.Canvas.Brush.Color := FIXED_COLOR;
    Grid.Canvas.Rectangle(aRect);
  end;
end;

// ------------------------------------------------------------
// Can't attach this method to OnGridExit
// ------------------------------------------------------------
procedure TFormAccountingEntries.GridExit(Sender: TObject);

begin
  if Editing <> EmptyString then
    BtnCancellationClick(Sender);
end;

procedure TFormAccountingEntries.GridGetCellSelectable(Sender: TObject;
  ACol, ARow: integer; var Value: boolean);
begin
  Value := SelectableCell(Acol, ARow);
end;

// -------------------------------------------------------------------
// Process special keys (some are processed before at form's level)
// -------------------------------------------------------------------
procedure TFormAccountingEntries.GridKeyDown(Sender: TObject;
  var Key: word; Shift: TShiftState);

begin
  case Key of

    VK_F3:
    begin
      if Editing <> EmptyString then
      begin
        BtnValidationClick(Sender);
        Key := 0;
      end;
    end;

    VK_F7:
    begin
      if (Editing = EmptyString) and
        (Grid.Cells[Col_Reconciliation_Allowed, Grid.Row] = '1') then
        Reconciliation(Grid.Row);
    end;

    VK_F8:
    begin
      NewLineBefore;
      Key := 0;
    end;

    VK_F9:
    begin
      NewLineAfter;
      Key := 0;
    end;

    VK_F10:
    begin
      if not RowReadOnly(Grid.Row) then
        BtnDeleteClick(Sender);
      Key := 0;
    end;

    VK_ESCAPE:
      if Editing <> EmptyString then
      begin
        Key := 0;
        ModalResult := mrNone;
        BtnCancellationClick(Sender);
      end;

    VK_END:
    begin
      if (ssCtrl in Shift) and (Grid.RowCount > 1) then
      begin
        // Ctrl+End : goto end of record
        Grid.Row := EndRow;
        Key := 0;
      end;
    end;

    VK_HOME:
    begin
      if (ssCtrl in Shift) and (Grid.RowCount > 1) then
      begin
        // Ctrl+End : goto record header
        Grid.Row := StartRow;
        Key := 0;
      end;
    end;

  end;
end;

//-----------------------------------------------------------------------------
//   Focus was changed, we update the buttons
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.GridSelection(Sender: TObject; Acol, Arow: integer);

begin
  if Editing = EmptyString then
    UpdateBtnDelete(aRow);

  if (Grid.Cells[Col_Reconciliation_Allowed, aRow] = '1') and
    (Editing = EmptyString) then
    Grid.Columns[Col_Reconciliation].ButtonStyle := cbsButton
  else
    Grid.Columns[Col_Reconciliation].ButtonStyle := cbsNone;

  if acol in [Col_Account] then
    Grid.Columns[aCol].Alignment := taLeftJustify;

  // for GridSetEditText below
  CellInitialValue := Grid.Cells[aCol, aRow];
end;

//-----------------------------------------------------------------------------
//   Detect changes in cells before cell is exited
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.GridSetEditText(Sender: TObject;
  ACol, ARow: integer; const Value: string);

begin
  if (Editing = EmptyString) and (Value <> CellInitialValue) and
    (aCol <> Col_Reconciliation) then
    BeginEditing;
end;

procedure TFormAccountingEntries.GridTopLeftChanged(Sender: TObject);

begin
  UpdateEntryGridReadWriteFlag(Grid.TopRow, Grid.VisibleRowCount);
  if Grid.CanSetFocus then
    Grid.SetFocus;
end;

//------------------------------------------------------------------------------
// In case of inactivity some more lines are flagged
//------------------------------------------------------------------------------
procedure TFormAccountingEntries.IdleTimerTimer(Sender: TObject);

begin
  if LastRowUpdated < Grid.RowCount - 1 then
    UpdateEntryGridReadWriteFlag(0, 20);
end;

//-----------------------------------------------------------------------------
//   Event called by TGGrid when a cell has been edited
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.GridValidateEntry(Sender: TObject;
  aCol, aRow: integer; const OldValue: string; var NewValue: string);

begin
  if ActiveControl = BtnCancellation then
  begin
    Grid.CancelRow(Grid.Row);
    exit;
  end;

  if (Editing = '') and (NewValue <> OldValue) and (aCol <> Col_Reconciliation) then
    BeginEditing;

  case aCol of
    Col_Journal: ValidJournal(aRow, OldValue, NewValue);
    Col_Date: ValidDate(aRow, OldValue, NewValue);
    Col_Text: ValidText(aRow, OldValue, NewValue);
    Col_Account: ValidAccount(aRow, OldValue, NewValue);
    Col_Debit: ValidDebit(aRow, OldValue, NewValue);
    Col_Credit: ValidCredit(aRow, OldValue, NewValue);
  end;

  CellInitialValue := NewValue;
end;

//-----------------------------------------------------------------------------
//   Check requested tables
//-----------------------------------------------------------------------------
procedure TFormAccountingEntries.Init;

begin
  Initialized_CurrentConfiguration := '';
  while not DataModule1.Db.ExistingQuery('SELECT 1 FROM FiscalYears') do
  begin
    if ConfirmationMessage('NoFiscalYears', [], 'Initial_setup') <> mrYes then
      abort;
    TFormFiscalPeriods.Launch;
  end;
end;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class procedure TFormAccountingEntries.Launch;

begin
  if FormAccountingEntries = nil then
    Application.CreateForm(TFormAccountingEntries, FormAccountingEntries);
  FormAccountingEntries.Init;
  // show form in tab if available, otherwise use modal
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(TFormAccountingEntries, 'Accounting Entries')
  else
    FormAccountingEntries.ShowModal;
end;

//------------------------------------------------------------------------
//  Specific call to import accounting records
//------------------------------------------------------------------------
class function TFormAccountingEntries.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitAccountingEntriesBase.ImportDefinition, aParamFileName);
end;

function ImportAccountingRecords(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormAccountingEntries.Import(aChained, aParamFileName);
end;

end.
