//**********************************************************//
//    Copyright (c) 2010-2024 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

unit UnitBalanceSheet;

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
  Grids,
  ExtCtrls,
  Menus,
  LR_Class,
  LR_Desgn,
  LR_Pars,
  LR_DBSet,
  GEdit,
  GEditButton,
  GDbConnection,
  GButton,
  GForm,
  GCommon,
  GGrid,
  GPanel,
  GDateedit,
  GLabel,
  GMenu,
  UnitFrameReport,
  UnitFrameAccountList;

type
  TAccountBalance = record
    Account: string;
    Amount: integer;
    Used: string;
  end;

  TErrorCalc = class
    StartChar: integer;
  end;

  TCharSet = set of char;

  TAccountsBalances = array of TAccountBalance;

  { TFormBalanceSheet }

  TFormBalanceSheet = class(TGForm)
    BtnPreview: TGButton;
    Btnsave: TGButton;
    EditPeriod: TGPeriodEdit;
    AccountList: TFrameAccountList;
    BtnRefresh: TGButton;
    MenuItemDeleteRow: TMenuItem;
    GridMenu: TGPopupMenu;
    GridUnusedAccounts: TGGrid;
    LabelUnusedAccountsTitle: TGLabel;
    PanelUnusedAccount: TGPanel;
    PanelUnusedAccountsTitle: TGPanel;
    Grid: TGGrid;
    Panel1: TPanel;
    PanelTop: TGPanel;
    PanelBottom: TGPanel;
    FrameReportCommon: TFrameReport;
    ReportQueryGL: TfrDBDataSet;
    procedure AccountListClick(Sender: TObject);
    procedure EditDefinitionButtonClick(Sender: TObject);
    procedure EditDefinitionChange(Sender: TObject);
    procedure EditLayoutButtonClick(Sender: TObject);
    procedure BtnPreviewClick(Sender: TObject);
    procedure BtnSaveclick(Sender: TObject);
    procedure ComputeAll(Sender: TObject);
    procedure EditLayoutChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var Canclose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure GridColRowDeleted(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure GridEditButtonClick(Sender: TObject);
    procedure GridGetCellEditable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
    procedure GridGetRowDeletable(Sender: TObject; ARow: integer;
      var Value: boolean);
    //procedure GridMouseUp(Sender: TObject; Button: TMouseButton;
    //  Shift: TShiftState; X, Y: integer);
    procedure Gridpreparecanvas(Sender: TObject; Acol, Arow: integer;
      Astate: Tgriddrawstate);
    procedure GridSelectEditor(Sender: TObject; aCol, aRow: integer;
      var Editor: TWinControl);
    procedure GridUnusedAccountsMouseMove(Sender: TObject; Shift: TShiftState;
      X, Y: integer);
    procedure GridValidateEntry(Sender: TObject; aCol, aRow: integer;
      const OldValue: string; var NewValue: string);
    procedure GridValidRow(Sender: TObject; ARow: integer);
    procedure MenuItemDeleteRowClick(Sender: TObject);
    procedure ReportGetValue(const ParName: string; var ParValue: variant);
  private
    function AccountsSelection: string;
    procedure CheckBalanceDispatch;
    procedure CheckOrUncheck(aCol, aRow: integer);
    procedure ComputeRows;
    procedure ComputeBalance;
    procedure ComputeRow(const I: integer);
    procedure EditAccountsChange(Sender: TObject);
    procedure EditFrameReportChange(Sender: TObject);
    procedure EditParameterChange(Sender: TObject);
    procedure Errorinparsing(const Arow: integer; const Mess: string;
      const Apos: integer);
    procedure SetModified(const aState: boolean);
    //procedure UpdateNotComputedVariables;
    procedure ParseExpression(aRow: integer);
    procedure Raz_balance_usage;
    procedure ReadDefinitionItems(const aReportId: TId);
    procedure ReadLayout;
    procedure ReplaceVariables(aRow: integer; var aExpression: string;
      out aErrorPos: integer);
    procedure DisplayCompanyData(const aRow: integer);
    procedure DisplayPeriodData(const aRow: integer);
    procedure ValidDefinition;
    function WriteDefinition(const DefinitionName: string): TId;
    { private declarations }
    procedure Reportuserfunction(const aName: string; P1, P2, P3: variant;
      var Val: variant);
  public
    { public declarations }
    Modified: boolean;
    ActiveDefinitionId: TId;
    ActiveLayoutId: TId;
    class procedure Launch;
    procedure Display;
  end;

var
  FormBalanceSheet: TFormBalanceSheet;

implementation

{$R *.lfm}

uses
  Variants,
  GTranslationsBase,
  GDbConnectionBase,
  UnitDataModule,
  UnitAccounts,
  UnitCompany,
  UnitReportDefinitions,
  UnitReportDefinitionsBase,
  UnitBalanceSheetFields;

const
  Col_ItemVariableName = 1;
  Col_ItemComputationType = 2;
  Col_ItemParameter = 3;
  Col_ItemComputedValue = 4;
  Col_ItemDuplicate = 5;

  Col_gridunused_account = 0;
  Col_gridunused_debit = 1;
  Col_gridunused_credit = 2;
  Col_gridunused_title = 3;

var
  Balance: TAccountsBalances;

//-----------------------------------------------------------------------------------------
// Get label of a numeric ItemType
//-----------------------------------------------------------------------------------------
function Decode_ItemType(Code: integer): string;

const
  ClassName = 'TFormBalanceSheet';

begin
  case Code of
    2: Result := TranslateText(ClassName, 'Grid.ComputationType.PickList.0', 'Constant');
    3: Result := TranslateText(ClassName, 'Grid.ComputationType.PickList.1',
        'CompanyData');
    4: Result := TranslateText(ClassName, 'Grid.ComputationType.PickList.2',
        'PeriodData');
    5: Result := TranslateText(ClassName, 'Grid.ComputationType.PickList.3',
        'AccountsBalanceUnique');
    6: Result := TranslateText(ClassName, 'Grid.ComputationType.PickList.4',
        'AccountsBalance');
    else
      Result := '';
  end;
end;

//-------------------------------------------------------------------------------
//  Get Numeric value of an ItemType from Lib
//-------------------------------------------------------------------------------
function Encode_ItemType(const aText: string): integer;

var
  I: integer;

begin
  Result := ItemType_unknown;
  for i := ItemType_Unknown + 1 to ItemType_Max do
    if aText = Decode_ItemType(I) then
    begin
      Result := i;
      exit;
    end;
end;


//-------------------------------------------------------------------------------
//  Return sum of amounts for an account list
//-------------------------------------------------------------------------------
procedure SumAccount(const RowName, AccountCode: string;
  const CheckDuplicate: boolean; out Amount: integer; out DuplicateAccounts: string);
var
  N: integer;
  OnlyDebit, OnlyCredit: boolean;
  Total: integer;
  Account: string;
begin
  Amount := 0;
  if Length(AccountCode) = 0 then
    exit;
  Account := AccountCode;
  OnlyDebit := (Uppercase(Account[1]) = 'D');
  OnlyCredit := (Uppercase(Account[1]) = 'C');
  if OnlyDebit or OnlyCredit then
    Account := Copy(Account, 2, length(Account) - 1);
  Total := 0;
  N := 0;
  DuplicateAccounts := '';
  // sum matching accounts
  for N := 0 to Length(Balance) - 1 do
    if copy(Balance[N].Account, 1, length(Account)) = Account then
      Total := Total + Balance[N].Amount;
  // take the value or not
  if (OnlyDebit and (Total > 0)) or (OnlyCredit and (Total < 0)) or
    not (OnlyDebit or OnlyCredit) then
  begin
    Amount := Total;
    if CheckDuplicate then
    begin
      // mark matching accounts
      for N := 0 to Length(Balance) - 1 do
      begin
        if copy(Balance[N].Account, 1, length(Account)) = Account then
        begin
          if (Balance[N].Used <> '') and (Balance[N].Used <> RowName) then
            // account already summed in another previous row
            DuplicateAccounts += Balance[N].Account + ' (' + Balance[N].Used + ') ,';
          Balance[N].Used := RowName;
        end;
      end;
    end;
  end // check dup
  else
    Amount := 0;
end;

//-------------------------------------------------------------------------------
//  Return sum of amounts for an account list
//-------------------------------------------------------------------------------
procedure SumAccounts(const RowName, AccountCodes: string;
  out TotalAmount: TAmount; const CheckDuplicate: boolean; out DuplicateList: string);
var
  List: TStringList;
  I: integer;
  Amount: integer;
  DuplicateAccounts: string;
begin
  TotalAmount := 0;
  DuplicateList := '';
  List := TStringList.Create;
  try
    List.CommaText := AccountCodes;
    for I := 0 to List.Count - 1 do
    begin
      SumAccount(RowName, List[I], CheckDuplicate, Amount, DuplicateAccounts);
      if DuplicateAccounts <> '' then
        DuplicateList += DuplicateAccounts;
      TotalAmount += Amount;
    end;
  finally
    List.Free;
  end;
end;

//-------------------------------------------------------------------------------
//  Make clause for selecting accounts
//-------------------------------------------------------------------------------
function TFormBalanceSheet.AccountsSelection: string;
var
  I: integer;
  AccountRoot: string;
begin
  // accounts
  Result := '';
  for I := 0 to AccountList.Items.Count - 1 do
  begin
    AccountRoot := AccountList.Items[I];
    if Result <> '' then
      Result += ' OR ';
    Result += 'AC.Account LIKE ' + QuotedStr(AccountRoot + '%') + ' ';
  end;
  if Result <> '' then
    Result := ' AND (' + Result + ')';
end;

//-------------------------------------------------------------------------------
//  Compute an intermediate balance
//  Array with one row for each account
//-------------------------------------------------------------------------------
procedure TFormBalanceSheet.ComputeBalance;

var
  Query: TGQuery;
  N: integer;
  Sql, SqlAccounts: string;
  ResultMoveId: TId;
  StartDate, EndDate: tdatetime;
  StartDateSql, EndDateSql: string;
begin
  try
    StartDate := EditPeriod.StartDate;
    EndDate := EditPeriod.EndDate;
  except
    exit;
  end;
  if (StartDate = 0) or (EndDate = 0) then
    exit;
  StartDateSql := DateSql(StartDate);
  EndDateSql := DateSql(EndDate);
  ResultMoveId := DataModule1.Db.SelectSqlInteger(
    'SELECT ResultMoveId                ' + //-
    'FROM FiscalYears                   ' + //-
    'WHERE EndDate = ' + EndDateSql);
  N := 0;
  SetLength(Balance, 0);
  Query := TGQuery.Create(nil);
  try
    Query.Connection := Datamodule1.Db;
    SqlAccounts := AccountsSelection;
    // First, select to avoid a bug in MySql
    // Do not allow a GROUP BY when no row is returned...
    Sql := //-
      'SELECT 1                                     ' + //-
      'FROM MoveLines ML                            ' + //-
      'INNER JOIN Moves M ON M.Id = ML.MoveNumber   ' + //-
      'INNER JOIN Accounts AC ON AC.Id=ML.AccountId ' + //-
      'WHERE M.MoveDate >= ' + StartDateSql + '     ' + //-
      '  AND M.MoveDate <= ' + EndDateSql + '       ' + //-
      '  AND ML.Amount <> 0                         ' + //-
      '  AND M.Id <> ' + IntToStr(ResultMoveId) + '   ' + //-
      SqlAccounts;
    Query.Select(Sql);
    if not Query.EOF then
    begin
      // cumulative amounts
      Sql := //-
        'SELECT AC.Account, SUM(ML.Amount)            ' + //-
        'FROM MoveLines ML                            ' + //-
        'INNER JOIN Moves M ON M.Id = ML.MoveNumber   ' + //-
        'INNER JOIN Accounts AC ON AC.Id=ML.AccountId ' + //-
        'WHERE M.MoveDate >= ' + StartDateSql + '     ' + //-
        '  AND M.MoveDate <= ' + EndDateSql + '       ' + //-
        '  AND ML.Amount <> 0                         ' + //-
        '  AND M.Id <> ' + IntToStr(ResultMoveId) + ' ' + //-
        SqlAccounts + 'GROUP BY AC.Account                          ';
      Query.Select(Sql);
      while not Query.EOF do
      begin
        Inc(N);
        SetLength(Balance, N + 1);
        Balance[N - 1].Account := Query.Fields[0].Value;
        Balance[N - 1].Amount := Query.Fields[1].AsInteger;
        Balance[N - 1].Used := '';
        Query.Next;
      end;
    end;
  finally
    Query.Free;
  end;
end;

//-------------------------------------------------------------------------------
//  Compute the number of different months between 2 dates
//-------------------------------------------------------------------------------
function Number_of_months(const aStartDate, aEndDate: TDateTime): integer;
var
  M, Y, D: word;
  FirstOfNextMonth: TDateTime;
begin
  Result := 0;
  if (aStartDate > 0) and (aEndDate > 0) then
  begin
    DecodeDate(aStartDate, Y, M, D);
    repeat
      Inc(Result);
      Inc(M);
      if M > 12 then
      begin
        M := 1;
        Inc(Y);
      end;
      FirstOfNextMonth := EncodeDate(Y, M, 1);
    until FirstOfNextMonth > aEndDate;
  end;
end;

//-------------------------------------------------------------------------------
//  Read or compute data from start and end dates
//-------------------------------------------------------------------------------
procedure TFormBalanceSheet.DisplayPeriodData(const aRow: integer);
var
  FieldName: string;
  N : integer;
begin
  assert(Grid.Objects[Col_ItemParameter, aRow] <> nil);
  FieldName := TObjField(Grid.Objects[Col_ItemParameter, aRow]).Name;
  if FieldName = 'StartDate' then
    Grid.Cells[Col_ItemComputedValue, aRow] := EditPeriod.StartText
  else if FieldName = 'EndDate' then
    Grid.Cells[Col_ItemComputedValue, aRow] := EditPeriod.EndText
  else if FieldName = 'NumberOfMonths' then
  begin
    N := Number_of_months(EditPeriod.StartDate, EditPeriod.EndDate);
    if N > 0 then
      Grid.Cells[Col_ItemComputedValue, aRow] := IntToStr(N)
    else
      Grid.Cells[Col_ItemComputedValue, aRow] := '?';
  end;
end;

//------------------------------------------------------------------------------------
// initialize error flag
//------------------------------------------------------------------------------------
procedure TFormBalanceSheet.ErrorInParsing(const Arow: integer;
  const Mess: string; const aPos: integer);

var
  ErrorCalc: TErrorCalc;

begin
  ErrorCalc := TErrorCalc(Grid.Objects[Col_ItemComputedValue, aRow]);
  if ErrorCalc = nil then
  begin
    ErrorCalc := TErrorCalc.Create;
    ErrorCalc.StartChar := aPos;
    Grid.Objects[Col_ItemComputedValue, aRow] := ErrorCalc;
    Grid.Cells[Col_ItemComputedValue, aRow] := Mess;
  end;
end;

//-------------------------------------------------------------------------------
//  Read data from table Company
//-------------------------------------------------------------------------------
procedure TFormBalanceSheet.DisplayCompanyData(const aRow: integer);

var
  FieldName: string;

begin
  assert(Grid.Objects[Col_ItemParameter, aRow] <> nil);
  FieldName := TObjField(Grid.Objects[Col_ItemParameter, aRow]).Name;
  try
    Grid.Cells[Col_ItemComputedValue, aRow] := TFormCompany.SelectField(FieldName);
  except
    ErrorInParsing(aRow, TranslateMessage(ClassName, 'FieldNotFound', [FieldName]), 1);
  end;
end;

//------------------------------------------------------------------------------------
//  returns position of a char in a string, after a defined position
//------------------------------------------------------------------------------------
function FirstDelimiterPos(const aString: string; const aPos: integer;
  const aSet: TCharSet): integer;

var
  P: integer;

begin
  Result := 0;
  P := aPos;
  while P <= Length(aString) do
  begin
    if aString[P] in aSet then
    begin
      Result := P;
      exit;
    end;
    Inc(P);
  end;
end;

//------------------------------------------------------------------------------------
//  Extract characters from 1 position to another
//------------------------------------------------------------------------------------
function ExtractSubString(const aString: string;
  const StartPos, EndPos: integer): string;

begin
  if EndPos < StartPos then
    Result := ''
  else
    Result := copy(aString, StartPos, EndPos - StartPos + 1);
end;

//------------------------------------------------------------------------------------
//  When an ItemName, surrounded by brackets and computed previously is found
//  we replace it by it's computed value
//------------------------------------------------------------------------------------
procedure TFormBalanceSheet.ReplaceVariables(aRow: integer;
  var aExpression: string; out aErrorPos: integer);

var
  B, E, R: integer;
  ItemName, ItemValue: string;
  NewExpression: string;
  ClosingDelimiter: char;
  Amount: TAmount;
  DuplicateList: string;
begin
  aErrorPos := 0;
  NewExpression := '';
  DuplicateList := '';
  if aExpression <> '' then
  begin
    B := 1;
    E := 0;
    repeat
      B := FirstDelimiterPos(aExpression, B, ['[', '{']);
      NewExpression := NewExpression + ExtractSubString(aExpression, E + 1, B - 1);
      if B = 0 then
      begin
        break;
      end;
      if (aExpression[B] = '[') and (aRow = 1) then
      begin
        aExpression := TranslateMessage(ClassName, 'NoVariableOnFirstLine', []);
        aErrorPos := B;
        exit;
      end;
      if aExpression[B] = '[' then
        ClosingDelimiter := ']'
      else
        ClosingDelimiter := '}';
      E := FirstDelimiterPos(aExpression, B + 1, [ClosingDelimiter]);
      if E = 0 then
      begin
        aExpression := TranslateMessage(ClassName, 'MissingClosingDelimiter',
          [ClosingDelimiter]);
        aErrorPos := B + 1;
        exit;
      end;
      ItemName := Trimleft(TrimRight(Copy(aExpression, B + 1, E - B - 1)));
      ItemValue := '?';
      if ClosingDelimiter = ']' then
      begin
        // search itemvalue
        for R := 1 to aRow - 1 do
        begin
          if Grid.Cells[Col_ItemVariableName, R] = ItemName then
          begin
            ItemValue := Grid.Cells[Col_ItemComputedValue, R];
            break;
          end;
        end;
        if ItemValue = '?' then
        begin
          aExpression := TranslateMessage(ClassName, 'ItemNameNotFound', [ItemName]);
          aErrorPos := B + 1;
          exit;
        end;
      end
      else
      begin
        // compute amount from account list
        SumAccounts(Grid.Cells[Col_ItemVariableName, aRow], ItemName, Amount,
          Grid.Cells[Col_ItemDuplicate, aRow] <> '1', DuplicateList);
        ItemValue := FormatAmount(Amount);
      end;
      if ItemValue = '' then
        ItemValue := '0';
      NewExpression := NewExpression + ' (' + ItemValue + ') ';
      B := E + 1;
    until False;
    aExpression := NewExpression + ExtractSubString(aExpression, E +
      1, Length(aExpression));

    if (DuplicateList <> '') and (Grid.Cells[Col_ItemDuplicate, aRow] <> '1') then
    begin
      // remove last comma
      DuplicateList := Copy(DuplicateList, 1, Length(DuplicateList) - 1);
      aExpression := TranslateMessage(Self.ClassName, 'DuplicateAccounts',
        [DuplicateList]);
      aErrorPos := 1;
    end;
  end;
end;

//------------------------------------------------------------------------------------
//  Parsing and computing the final expression
//------------------------------------------------------------------------------------
procedure TFormBalanceSheet.ParseExpression(aRow: integer);
var
  Parser: TfrParser;
  Amount: currency;
  Expression: string;
  Pos: integer;
begin
  Expression := Grid.Cells[Col_ItemParameter, aRow];
  ReplaceVariables(aRow, Expression, Pos);
  if Pos > 0 then
  begin
    ErrorInParsing(aRow, Expression, Pos);
    exit;
  end;

  try
    Parser := TfrParser.Create;
    try
      // use the parser of LazReport
      Amount := Parser.Calc(Expression);
      if Amount = 0 then
        Grid.Cells[Col_ItemComputedValue, aRow] := ''
      else
        Grid.Cells[Col_ItemComputedValue, aRow] :=
          FormatAmount(Round(Amount * DecimalMultiplicator));
    except
      On E: Exception do
      begin
        ErrorInParsing(aRow, TranslateMessage('General',
          'InvalidExpression', ['']), 1);
      end;
    end;
  finally
    Parser.Free;
  end;
end;

//------------------------------------------------------------------------------
//  Compute the amount for one row
//------------------------------------------------------------------------------
procedure TFormBalanceSheet.ComputeRow(const I: integer);

var
  ErrorCalc: TErrorCalc;
begin
  // initialize error flag
  ErrorCalc := TErrorCalc(Grid.Objects[Col_ItemComputedValue, I]);
  if ErrorCalc <> nil then
    ErrorCalc.Free;
  Grid.Objects[Col_ItemComputedValue, I] := nil;
  if Grid.Cells[Col_ItemParameter, I] = '' then
    Grid.Cells[Col_ItemComputedValue, I] := ''
  else
  begin
    case Encode_ItemType(Grid.Cells[Col_ItemComputationType, I]) of
      ItemType_Constant: Grid.Cells[Col_ItemComputedValue, I] := Grid.Cells[Col_ItemParameter, I];
      ItemType_CompanyData: DisplayCompanyData(I);
      ItemType_PeriodData: DisplayPeriodData(I);
      ItemType_Computation: ParseExpression(I);
      else;
    end;
  end;
end;

//------------------------------------------------------------------------------
//  Compute the amount for all rows
//------------------------------------------------------------------------------
procedure TFormBalanceSheet.ComputeRows;
var
  I: integer;
begin
  GridUnusedAccounts.DeleteAllRows;
  for I := 1 to Grid.RowCount - 1 do
    ComputeRow(I);
  Grid.AutoSizeColumns;
end;

//------------------------------------------------------------------------------
//  Check every account is dispatched in a row
//------------------------------------------------------------------------------
procedure TFormBalanceSheet.CheckBalanceDispatch;
var
  I, W: integer;
begin
  GridUnusedAccounts.DeleteAllRows;
  if AccountList.Items.Count > 0 then
  begin
    for I := 0 to Length(Balance) - 1 do
    begin
      if (Balance[I].Amount < 0) and (Balance[I].Used = '') then
      begin
        GridUnusedAccounts.AddRow;
        GridUnusedAccounts.Cells[col_gridunused_account, GridUnusedAccounts.RowCount - 1] :=
          Balance[I].Account;
        if Balance[I].Amount > 0 then
          GridUnusedAccounts.Cells[Col_gridunused_debit, GridUnusedAccounts.RowCount - 1] :=
            FormatAmount(Balance[I].Amount)
        else
          GridUnusedAccounts.Cells[Col_gridunused_credit, GridUnusedAccounts.RowCount - 1] :=
            FormatAmount(Balance[I].Amount);
        GridUnusedAccounts.Cells[Col_gridunused_title, GridUnusedAccounts.RowCount - 1] :=
          DataModule1.Db.SelectSql('SELECT Name FROM Accounts WHERE Account=' +
          QuotedStr(Balance[I].Account));
      end;
    end;
  end;
  if GridUnusedAccounts.RowCount > 1 then
  begin
    GridUnusedAccounts.AutoSizeColumns;
    W := 0;
    for I := 0 to GridUnusedAccounts.ColCount - 1 do
      W += GridUnusedAccounts.ColWidths[I] + GridUnusedAccounts.GridLineWidth;
    PanelUnusedAccount.ClientWidth := W;
  end
  else
  begin
    PanelUnusedAccount.Width := 0;
  end;
end;

//------------------------------------------------------------------------------
//  Save Definition and Layout
//------------------------------------------------------------------------------
procedure TFormBalanceSheet.BtnSaveclick(Sender: TObject);

var
  DefinitionName: string;
  DefinitionId: TId;

begin
  try
    FrameReportCommon.ValidateLayout;
    ValidDefinition;
  except
    On e: exception do
      begin
      if ConfirmationMessage (  'ConfirmSavingWithError', [] ) <> mrYes then
        abort;
      end;
  end;

  DefinitionName := InputDefinitionName(FrameReportCommon.EditDefinition.Text);
  if DefinitionName = '' then
    exit;
  try
    // save the definition to database
    DefinitionId := WriteDefinition(DefinitionName);
    DataModule1.Db.Commit;
    // ok
    FrameReportCommon.EditDefinition.Id := DefinitionId;
    FrameReportCommon.EditDefinition.Text := DefinitionName;
    BtnSave.Enabled := False;
  except
    DataModule1.Db.Rollback;
    raise;
  end;
end;

//------------------------------------------------------------------------------
//   Parameters changed, recompute all
//------------------------------------------------------------------------------
procedure TFormBalanceSheet.ComputeAll(Sender: TObject);

begin
  ComputeBalance;
  ComputeRows;
  CheckBalanceDispatch;
end;

//------------------------------------------------------------------------------
//   Layout was changed
//------------------------------------------------------------------------------
procedure TFormBalanceSheet.EditLayoutChange(Sender: TObject);
begin
  ReadLayout;
end;

//------------------------------------------------------------------------------
//   Check the definition before saving or using
//------------------------------------------------------------------------------
procedure TFormBalanceSheet.ValidDefinition;

var
  R: integer;

begin
  if EditPeriod.StartDate = 0 then
    AbortMessage('StartDateRequired', []);
  if EditPeriod.EndDate = 0 then
    AbortMessage('EndDateRequired', []);
  EditPeriod.Validate;
  for R := 1 to Grid.RowCount - 1 do
    if Grid.Objects[Col_ItemComputedValue, R] <> nil then
      AbortMessage('PleaseCorrectErrors', [R], 'BalanceSheet');
end;

//----------------------------------------------------------------------------------
//   Load another definition
//----------------------------------------------------------------------------------
procedure TFormBalanceSheet.EditDefinitionButtonClick(Sender: TObject);

begin
  if not Modified or ConfirmCancelDefinitionChanges(Self) then
    FrameReportCommon.BtnSelectDefinitionClick(Sender);
end;

//----------------------------------------------------------------------------------
//   Display definition
//----------------------------------------------------------------------------------
procedure TFormBalanceSheet.EditDefinitionChange(Sender: TObject);
begin
  Display;
end;

//----------------------------------------------------------------------------------
//   Select account list
//----------------------------------------------------------------------------------
procedure TFormBalanceSheet.AccountListClick(Sender: TObject);
begin
  Accountlist.EditAccountsButtonClick(Sender);
end;

//----------------------------------------------------------------------------------
//   Something is changed in a parameter
//----------------------------------------------------------------------------------
procedure TFormBalanceSheet.EditParameterChange(Sender: TObject);

begin
  ComputeAll(Sender);
  BtnSave.Enabled := True;
end;

//----------------------------------------------------------------------------------
//   Definition or Layout is changed
//----------------------------------------------------------------------------------
procedure TFormBalanceSheet.EditFrameReportChange(Sender: TObject);

begin
  if FrameReportCommon.EditDefinition.Id <> ActiveDefinitionId then
  begin
    // Definition was changed
    Display;
    EditParameterChange(Sender);
  end
  else if FrameReportCommon.EditLayout.Id <> ActiveLayoutId then
  begin
    // Layout only was changed
    ReadLayout;
    EditParameterChange(Sender);
  end;
end;

// ---------------------------------------------------------------------------
// Select a layout
// ---------------------------------------------------------------------------
procedure TFormBalanceSheet.EditLayoutButtonClick(Sender: TObject);

var
  OldId: TId;

begin
  OldId := FrameReportCommon.EditLayout.Id;
  Framereportcommon.Btnselectlayoutclick(Sender);
  BtnSave.Enabled := OldId <> Framereportcommon.EditLayout.Id;
end;

// ---------------------------------------------------------------------------
// Make a list of report variables not present in the grid
// ---------------------------------------------------------------------------
//procedure TFormBalanceSheet.UpdateNotComputedVariables;
//var
//  V: integer;
//  VariablesInGrid: TStringList;
//  ItemName: string;
//begin
//  // read item names in the grid
//  Grid.Columns[0].PickList.Clear;
//  VariablesInGrid := TStringList.Create;
//  try
//    // toutes les variables calculées
//    for V := 1 to Grid.RowCount - 1 do
//      VariablesInGrid.Add(UpperCase(TrimRight(TrimLeft(Grid.Cells[Col_ItemVariableName, V]))));
//    // read all variables, skip the first one which is a title
//    for V := 1 to FrameReportCommon.Report.Variables.Count - 1 do
//    begin
//      ItemName := TrimRight(TrimLeft(FrameReportCommon.Report.Variables[V]));
//      if ItemName <> '' then
//        // is the variable already in the grid ?
//        Grid.Columns[0].PickList.Add(ItemName);
//    end;
//  finally
//    VariablesInGrid.Free;
//  end;
//end;

// ---------------------------------------------------------------------------
// Read variables from Report File
// ---------------------------------------------------------------------------
procedure TFormBalanceSheet.ReadLayout;

begin
  ComputeRows;
  Grid.SetColDefaultSize;
  ActiveLayoutId := FrameReportCommon.EditLayout.Id;
  LoadReport(FrameReportCommon.Report, ActiveLayoutId);
  //UpdateNotComputedVariables;
end;

//------------------------------------------------------------------------------------------------
//   Preview the report
//------------------------------------------------------------------------------------------------
procedure TFormBalanceSheet.BtnPreviewClick(Sender: TObject);

begin
  ValidDefinition;
  FrameReportCommon.Preview;
end;

//------------------------------------------------------------------------------------------------
//   Close form
//------------------------------------------------------------------------------------------------
procedure TFormBalanceSheet.FormClose(Sender: TObject; var CloseAction: TCloseAction);

begin
  InifileParam.WriteString(CurrentConfiguration, FrameReportCommon.ReportType +
    ' Definition',
    FrameReportCommon.EditDefinition.Text);
  // workaround for bug 34930
  Grid.Options := Grid.Options - [goAlwaysShowEditor];
end;

//------------------------------------------------------------------------------
// Before FormClose, check definitions are saved
//------------------------------------------------------------------------------
procedure TFormBalanceSheet.FormCloseQuery(Sender: TObject; var Canclose: boolean);

begin
  if BtnSave.Enabled and FrameReportCommon.SaveDefinitionConfirmation then
    BtnSaveclick(Self);
end;

//-------------------------------------------------------------------------------------
// Read customizable items for the current definition
//-------------------------------------------------------------------------------------
procedure TFormBalanceSheet.ReadDefinitionItems(const aReportId: TId);

var
  Query: TGQuery;
  I: integer;

begin
  Grid.DeleteAllRows;
  Query := TGQuery.Create(Datamodule1.Db,
    'SELECT RD.ItemType, RD.ItemName, RD.ItemValue, RD.Duplicate ' + //-
    'FROM ReportDefinitions RD                                   ' + //-
    'WHERE RD.ReportId = ' + IntToStr(aReportId) + '             ' + //-
    '  AND RD.ItemType > ' + IntToStr(ItemType_Header) + '       ' + //-
    ' ORDER BY RD.ItemOrder ');
  try
    while not Query.EOF do
      if Query.Fields[0].AsInteger in [ItemType_Unknown + 1..ItemType_Max] then
      begin
        I := Grid.RowCount;
        Grid.RowCount := Grid.RowCount + 1;
        Grid.Cells[Col_ItemComputationType, I] := Decode_ItemType(Query.Fields[0].AsInteger);
        Grid.Cells[Col_ItemVariableName, I] := Query.Fields[1].Value;
        Grid.Cells[Col_ItemDuplicate, I] := IntToStr(Query.Fields[3].AsInteger);
        if Query.Fields[0].AsInteger in [ItemType_CompanyData, ItemType_PeriodData] then
        begin
          Grid.Cells[Col_ItemParameter, I] :=
            TranslateFieldName(Query.Fields[0].AsInteger, Query.Fields[2].Value);
          Grid.Objects[Col_ItemParameter, I] := TObjField.Create(Query.Fields[2].Value);
        end
        else
          Grid.Cells[Col_ItemParameter, I] := Query.Fields[2].Value;
        Query.Next;
      end;
  finally
    Query.Free;
  end;
  // add an empty row
  if Grid.RowCount = Grid.FixedRows then
    Grid.AddRow;
end;

//-------------------------------------------------------------------------------------
// Data was modified
//-------------------------------------------------------------------------------------
procedure TFormBalanceSheet.SetModified(const aState: boolean);
begin
  BtnSave.Enabled := aState;
  Modified := aState;
end;

//-------------------------------------------------------------------------------------
// Read values for the current definition after it was changed
//-------------------------------------------------------------------------------------
procedure TFormBalanceSheet.Display;
var
  SavedDate: string;
begin
  FrameReportCommon.EditDefinition.OnButtonClick := nil;
  FrameReportCommon.EditLayout.OnButtonClick := nil;
  EditPeriod.OnChange := nil;
  AccountList.EditAccounts.OnChange := nil;
  Grid.OnValidateEntry := nil;
  try
    // read specific data from database
    Grid.DeleteAllRows;
    // StartDate
    SavedDate := FrameReportCommon.ReadDefinitionItem(
      FrameReportCommon.EditDefinition.Id, 'StartDate');
    if SavedDate <> '' then
      EditPeriod.StartDate := LangIndepStrToDate(SavedDate)
    else
      EditPeriod.StartDate := 0;
    // EndDate
    SavedDate := FrameReportCommon.ReadDefinitionItem(
      FrameReportCommon.EditDefinition.Id, 'EndDate');
    if SavedDate = '' then
      if EditPeriod.StartDate > 0 then
        // no EndDate SavedDate, set to EndDate of period starting with StartDate.
        EditPeriod.EndDate := Datamodule1.Db.SelectSqlDate( //-
          'SELECT EndDate FROM FiscalYears               ' + //-
          'WHERE StartDate = ' + DateSql(EditPeriod.StartDate))
      else
        EditPeriod.EndDate := 0
    else
      EditPeriod.EndDate := LangIndepStrToDate(SavedDate);
    // Required accounts
    AccountList.ReadCodes(FrameReportCommon.ReadDefinitionItem(
      FrameReportCommon.EditDefinition.Id, 'Accounts'));
    // report definition
    ReadDefinitionItems(FrameReportCommon.EditDefinition.Id);
    // Read the report layout
    FrameReportCommon.ReadLayoutFromDefinition;
    //ReadLayout;
    ActiveDefinitionId := FrameReportCommon.EditDefinition.Id;
    ComputeAll(nil);
    SetModified(False);
  finally
    FrameReportCommon.EditDefinition.OnButtonClick := @EditDefinitionButtonClick;
    FrameReportCommon.Editlayout.OnButtonClick :=
      @FrameReportCommon.BtnSelectLayoutClick;
    AccountList.EditAccounts.OnChange := @EditAccountsChange;
    EditPeriod.OnChange := @EditAccountsChange;
    Grid.OnValidateEntry := @GridValidateEntry;
  end;
end;

//-------------------------------------------------------------------------------------
// write the current definition to the database
//-------------------------------------------------------------------------------------
function TFormBalanceSheet.WriteDefinition(const DefinitionName: string): TId;

var
  I: integer;
  ItemType: integer;
  ItemValue: string;
begin
  Result := FrameReportCommon.WriteDefinition(DefinitionName);
  for I := 1 to Grid.RowCount - 1 do
  begin
    if Trim(Grid.Cells[Col_ItemVariableName, I]) <> '' then
    begin
      ItemType := Encode_ItemType(Grid.Cells[Col_ItemComputationType, I]);
      if ItemType in [ItemType_CompanyData, ItemType_PeriodData] then
        ItemValue := TObjField(Grid.Objects[Col_ItemParameter, I]).Name
      else
        ItemValue := Grid.Cells[Col_ItemParameter, I];
      FrameReportCommon.WriteDefinitionItem(Result,
        DefinitionName,
        I,
        ItemType,
        Grid.Cells[Col_ItemVariableName, I],
        ItemValue,
        Grid.Cells[Col_ItemDuplicate, I] = '1');
    end;
  end;
  FrameReportCommon.WriteDefinitionItem(Result, DefinitionName, 0,
    ItemType_Header, 'StartDate', LangIndepSymbolicDateToStr(
    DateToStr(EditPeriod.StartDate)));
  FrameReportCommon.WriteDefinitionItem(Result, DefinitionName, 0,
    ItemType_Header, 'EndDate', LangIndepSymbolicDateToStr(
    DateToStr(EditPeriod.EndDate)));
  FrameReportCommon.WriteDefinitionItem(Result, DefinitionName, 0,
    ItemType_Header, 'Accounts', AccountList.EditAccounts.Text);
end;

//------------------------------------------------------------------------------
//  Accounts list was changed
//------------------------------------------------------------------------------
procedure TFormBalanceSheet.EditAccountsChange(Sender: TObject);

begin
  AccountList.EditAccountsChange(Sender);
  EditParameterChange(Sender);
end;

//-------------------------------------------------------------------------------
//   Form is created
//-------------------------------------------------------------------------------
procedure TFormBalanceSheet.FormCreate(Sender: TObject);

begin
  SetLength(Balance, 0);

  // bug with frames in Lazarus 0.9.30 (these assignments are not read from dfm)
  FrameReportCommon.EditDefinition.OnButtonClick := @EditDefinitionButtonClick;
  FrameReportCommon.Editlayout.OnButtonClick := @FrameReportCommon.BtnSelectLayoutClick;
  AccountList.EditAccounts.OnChange := @EditAccountsChange;
end;

procedure TFormBalanceSheet.FormShow(Sender: TObject);
begin
  // workaround for bug 34930
  Grid.Options := Grid.Options + [goAlwaysShowEditor];
end;

procedure TFormBalanceSheet.GridColRowDeleted(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);
begin
  SetModified(True);
  BtnSave.Enabled := True;
  Raz_balance_usage;
  ComputeRows;
  CheckBalanceDispatch;
end;

//----------------------------------------------------------------------------
//  When the edit button is pressed
//----------------------------------------------------------------------------
procedure TFormBalanceSheet.GridEditButtonClick(Sender: TObject);

var
  AccountsList: TStringList;
  ItemType: integer;
  FieldName, TranslatedFieldName: string;

begin
  Assert(Grid.Col = Col_ItemParameter);

  ItemType := Encode_ItemType(Grid.Cells[Col_ItemComputationType, Grid.Row]);
  case ItemType of
    ItemType_CompanyData, ItemType_PeriodData:
    begin
      if Grid.Objects[Col_ItemParameter, Grid.Row] = nil then
        FieldName := ''
      else
        FieldName := TObjField(Grid.Objects[Col_ItemParameter, Grid.Row]).Name;
      TranslatedFieldName := Grid.Cells[Col_ItemParameter, Grid.Row];
      if SelectBalanceSheetField(ItemType, FieldName, TranslatedFieldName) then
      begin
        Grid.Cells[Col_ItemParameter, Grid.Row] := TranslatedFieldName;
        if Grid.Objects[Col_ItemParameter, Grid.Row] <> nil then
          TObjField(Grid.Objects[Col_ItemParameter, Grid.Row]).Free;
        Grid.Objects[Col_ItemParameter, Grid.Row] := TobjField.Create(FieldName);
        if ItemType = ItemType_CompanyData then
          DisplayCompanyData(Grid.Row)
        else
          DisplayPeriodData(Grid.Row);
      end;
    end;
    ItemType_Computation:
    begin
      AccountsList := TStringList.Create;
      try
        if TFormAccounts.Select(AccountsList) then
          Grid.Cells[Col_ItemParameter, Grid.Row] := '{' + AccountsList.CommaText + '}';
      finally
        AccountsList.Free;
      end;
    end;
    else;
  end;
end;

// -----------------------------------------------------------
// Edit only Duplicate column when Item_type is Computation
// Doesn't work for cbsCheckboxColumn
// -----------------------------------------------------------
procedure TFormBalanceSheet.GridGetCellEditable(Sender: TObject; ACol,
  ARow: integer; var Value: boolean);
begin
  Value := (aCol in [Col_ItemVariableName,Col_ItemComputationType,Col_ItemParameter]) or
           ((aCol = Col_ItemDuplicate) and (Encode_ItemType(Grid.Cells[aCol,aRow]) = ItemType_Computation));
end;

// -----------------------------------------------------------
// Allow or not row to be deleted
// -----------------------------------------------------------
procedure TFormBalanceSheet.GridGetRowDeletable(Sender: TObject;
  ARow: integer; var Value: boolean);

var
  R: integer;
  ItemName: string;

begin
  Value := False;
  ItemName := '[' + Grid.Cells[Col_ItemVariableName, aRow] + ']';
  // check this row is not referenced
  for R := aRow + 1 to Grid.RowCount - 1 do
  begin
    if Pos(ItemName, grid.cells[Col_ItemParameter, R]) > 0 then
    begin
      ErrorMessage('ItemNameReferenced', [R, grid.cells[Col_ItemVariableName, R]]);
      exit;
    end;
  end;

  // confirmation
  Value := ConfirmationMessage('ConfirmRowDeletion', []) = mrYes;
end;

{
//------------------------------------------------------------------------------------------------
// When a checkbox is checked or unchecked with the mouse
//------------------------------------------------------------------------------------------------
procedure TFormBalanceSheet.GridMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  Col, Row: integer;
begin
  Col := 0;
  Row := 0;
  Grid.MouseToCell(x, y, Col, Row);
  if (Row >= Grid.FixedRows) and
     (Row <= Grid.RowCount-1) and
     (Col >= Grid.FixedCols) and
     (Col <= Grid.ColCount-1) and
     (Grid.Columns[Col-1].ButtonStyle = cbsCheckboxColumn) and
     (Encode_ItemType(Grid.Cells[Col_ItemComputationType, Grid.Row]) = ItemType_Computation) then
  begin
    CheckOrUncheck(Col, Row);
  end;
end;
}

//----------------------------------------------------------------------------
//  To change the background and the font of cells depending on the column
//----------------------------------------------------------------------------
procedure TFormBalanceSheet.GridPrepareCanvas(Sender: TObject;
  Acol, Arow: integer; Astate: Tgriddrawstate);

var
  MyTextStyle: TTextStyle;

begin
  if (ARow < Grid.FixedRows) or (aCol < Grid.FixedCols) then
    exit;

  MyTextStyle := Grid.Canvas.TextStyle;
  if Grid.Columns[aCol - Grid.FixedRows].ReadOnly then
    Grid.Canvas.Brush.Color := clGradientActiveCaption
  else
    Grid.Canvas.Brush.Color := clWindow;

  // display errors in bold and red
  if (aCol = Col_ItemComputedValue) and (Grid.Objects[Col_ItemComputedValue, Arow] <> nil) then
  begin
    Grid.Canvas.Font.Color := clRed;
    Grid.Canvas.Font.Style := [fsBold];
  end
  else
  begin
    Grid.Canvas.Font.Color := clBlack;
    Grid.Canvas.Font.Style := [];
  end;

  // justify computed amounts when no error
  if (aCol = Col_ItemComputedValue) and (Encode_ItemType(Grid.Cells[Col_ItemComputationType, Arow]) =
    ItemType_Computation) and (Grid.Objects[Col_ItemComputedValue, Arow] = nil) then


    MyTextStyle.Alignment := taRightJustify
  else
    MyTextStyle.Alignment := taLeftJustify;

  Grid.Canvas.TextStyle := MyTextStyle;
end;

//----------------------------------------------------------------------------
//  No button for Constant fields
//----------------------------------------------------------------------------
procedure TFormBalanceSheet.GridSelectEditor(Sender: TObject;
  aCol, aRow: integer; var Editor: TWinControl);

var
  ItemType: integer;

begin
  if aCol = Col_ItemParameter then
  begin
    ItemType := Encode_ItemType(Grid.Cells[Col_ItemComputationType, aRow]);
    if ItemType = ItemType_Constant then
      Editor := Grid.EditorByStyle(cbsAuto)
    else
      Editor := Grid.EditorByStyle(cbsEllipsis);
  end;
end;

//----------------------------------------------------------------------------
//  Show 4th column as an hint
//----------------------------------------------------------------------------
procedure TFormBalanceSheet.GridUnusedAccountsMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: integer);
var
  R, C: integer;
begin
  R := 0;
  C := 0;
  GridUnusedAccounts.MouseToCell(X, Y, C, R);
  if (R > 0) and (R < GridUnusedAccounts.RowCount) then
  begin
    GridUnusedAccounts.Hint := GridUnusedAccounts.Cells[Col_gridunused_title, R];
    GridUnusedAccounts.ShowHint := True;
  end
  else
    GridUnusedAccounts.ShowHint := False;
end;

//----------------------------------------------------------------------------
//  Erase usage of a accounts, without recomputing the balance
//----------------------------------------------------------------------------
procedure TFormBalanceSheet.Raz_balance_usage;
var
  I: integer;
begin
  GridUnusedAccounts.DeleteAllRows;
  for I := 0 to Length(Balance) - 1 do
    Balance[I].Used := '';
end;

procedure TFormBalanceSheet.CheckOrUncheck(aCol,aRow: integer);
var
  OldValue, NewValue: string;
begin
  OldValue := Grid.Cells[aCol, aRow];
  if OldValue = '1' then
    NewValue := '0'
  else
    NewValue := '1';
  Grid.Cells[aCol, aRow] := NewValue;
  GridValidateEntry(Grid, aCol, aRow, OldValue, NewValue);
end;

//----------------------------------------------------------------------------
//  When a cell is changed
//  Not called with cbsCheckboxColumn
//----------------------------------------------------------------------------
procedure TFormBalanceSheet.GridValidateEntry(Sender: TObject;
  aCol, aRow: integer; const OldValue: string; var NewValue: string);
var
  I,ColP : Integer;
begin
  // detect data change
  if (aRow > 0) and (OldValue <> NewValue) then
  begin
    // column index is shifted by 1...
    ColP := aCol-Grid.FixedCols;
    Case aCol of
      Col_ItemVariableName :
      begin
        I := Grid.Columns[ColP].PickList.IndexOf(NewValue);
        if I < 0 then
        begin
          Grid.Cells[aCol,aRow] := OldValue;
          ErrorMessage('VariableNotFound', [NewValue] );
        end;
      end;
      Col_ItemComputationType :
      begin
        I := Encode_ItemType(NewValue);
        if I = ItemType_unknown then
        begin
          Grid.Cells[aCol,aRow] := OldValue;
          ErrorMessage('InvalidComputationType', [NewValue] );
        end;
      end;
      Col_ItemParameter :
      begin
        I := Encode_ItemType(NewValue);
        Case I of
          ItemType_Constant,ItemType_Unknown:;
          ItemType_CompanyData:; //TODO
          ItemType_PeriodData:;  //TODO
          ItemType_Computation:; //TODO
        end;
      end;
      Col_ItemDuplicate :
      begin
        // BUG : Not called currently !!   Replaced by row validation.
        if (NewValue = '1') and
           (Encode_ItemType(NewValue) <> ItemType_Computation) then
          begin
          Grid.Cells[aCol,aRow] := OldValue;
          ErrorMessage('DuplicateIsOnlyForComputation',[aRow]);
          end;
      end;
      else;
    end;
    SetModified(True);
    Raz_balance_usage;
    ComputeRows;
    CheckBalanceDispatch;
    //UpdateNotComputedVariables;
  end;
end;

//----------------------------------------------------------------------------
//   Check all fields of the row
//----------------------------------------------------------------------------
procedure TFormBalanceSheet.GridValidRow(Sender: TObject; ARow: integer);
begin
  if (Grid.Cells[Col_ItemDuplicate,aRow] = '1') and
     (Grid.Cells[Col_ItemDuplicate,aRow] <> Grid.Initialvalue(Col_ItemDuplicate) ) and
     (Encode_ItemType(Grid.Cells[Col_ItemComputationType,aRow]) <> ItemType_Computation) then
  begin
    ErrorMessage('DuplicateIsOnlyForComputation',[aRow]);
    Grid.Row := aRow;
  end;
end;

//----------------------------------------------------------------------------
//   Delete current row in the grid
//----------------------------------------------------------------------------
procedure TFormBalanceSheet.MenuItemDeleteRowClick(Sender: TObject);
begin
  // try to delete current row
  Grid.DeleteRow(Grid.Row);
end;

//----------------------------------------------------------------------------
//   Populates a variable in the report
//----------------------------------------------------------------------------
procedure TFormBalanceSheet.ReportGetValue(const ParName: string; var ParValue: variant);
var
  I: integer;
  Val: string;
  ItemType: integer;
begin
  ParValue := '';
  for I := 1 to Grid.RowCount - 1 do
  begin
    if Grid.Cells[Col_ItemVariableName, I] = ParName then
    begin
      Val := Grid.Cells[Col_ItemComputedValue, I];
      try
        ItemType := Encode_ItemType(Grid.Cells[Col_ItemComputationType, I]);
        if ItemType = ItemType_Computation then
        begin
          if Val = '' then
            ParValue := 0
          else
            ParValue := StrToCurr(Val);
        end
        else
          ParValue := Val;
      except
        AbortMessage('TypeNonMatching', [ParName, Val], 'BalanceSheet');
      end;
      exit;
    end;
  end;

  if ParName = 'Date' then
  begin
    ParValue := DateToStr(Now);
    exit;
  end;

  if ParName = 'DateTime' then
  begin
    ParValue := DateTimeToStr(Now);
    exit;
  end;

  AbortMessage('VariableNotFound', [ParName], 'BalanceSheet');
end;

//----------------------------------------------------------------------------
//   Define user functions
//----------------------------------------------------------------------------
procedure TFormBalanceSheet.ReportUserFunction(const aName: string;
  P1, P2, P3: variant; var Val: variant);

var
  v1: variant;

begin
  if aName = 'ABS' then
  begin
    v1 := frParser.Calc(P1);
    if v1 < 0 then
      v1 := -v1;
  end;
end;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure TFormBalanceSheet.Launch;

begin
  if FormBalanceSheet = nil then
  begin
    Application.CreateForm(TFormBalanceSheet, FormBalanceSheet);
    try
      // Get available definitions
      FormBalanceSheet.FrameReportCommon.Report.OnGetValue :=
        @FormBalanceSheet.ReportGetValue;
      FormBalanceSheet.FrameReportCommon.Report.Dataset :=
        FormBalanceSheet.ReportQueryGL;
      FormBalanceSheet.FrameReportCommon.Report.DataType := dtDataSet;
      FormBalanceSheet.FrameReportCommon.Report.OnUserFunction :=
        @FormBalanceSheet.Reportuserfunction;
    except
      FormBalanceSheet.Free;
      FormBalanceSheet := nil;
      raise;
    end;
  end;

  FormBalanceSheet.FrameReportCommon.InitDefinitionsAndLayouts('BalanceSheet');
  FormBalanceSheet.FrameReportCommon.OnChange := @FormBalanceSheet.EditFrameReportChange;
  FormBalanceSheet.ComputeBalance;
  FormBalanceSheet.Display;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormBalanceSheet)
  else
    FormBalanceSheet.ShowModal;
end;

end.
