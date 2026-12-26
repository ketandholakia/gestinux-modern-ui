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
unit UnitAccountingTemplate;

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
  Grids,
  Buttons,
  LR_Pars,
  GCommon,
  GGrid,
  GEdit,
  GDbConnection,
  GEditButton,
  GComboBox,
  GButton,
  GForm,
  GPanel;

type

  { TFormAccountingTemplate }

  TFormAccountingTemplate = class(TGForm)
    BtnCancel: TGButton;
    BtnSave: TGButton;
    EditJournal: TGEditButton;
    EditJournalClass: TGComboBox;
    EditLanguage: TGComboBox;
    EditTemplateName: TGEdit;
    EditMoveText: TGEdit;
    Grid: TGGrid;
    PanelBottom: TGPanel;
    PanelHeader: TGEntryPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnSelectJournalClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure EditJournalClassChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure Formclosequery(Sender: TObject; var Canclose: boolean);
    procedure FormShow(Sender: TObject);
    procedure GridClick(Sender: TObject);
    procedure GridColRowDeleted(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure GridColRowInserted(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure GridColRowMoved(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure GridGetCellEditable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
    procedure GridGetCellSelectable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
    procedure GridGetRowEmpty(Sender: TObject; ARow: integer; var Value: boolean);
    procedure GridValidRow(Sender: TObject; ARow: integer);
    procedure RenumberRows(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure Grideditbuttonclick(Sender: TObject);
    procedure GridValidateEntry(Sender: TObject; aCol, aRow: integer;
      const OldValue: string; var NewValue: string);
  private
    procedure DisplayLines;
    procedure Display(const aId: TId; const aWithLock: TWithLock);
    procedure SaveTemplateLines;
    procedure ValidateAccount(aRow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidateComputation(aRow: integer; const OldValue: string;
      var NewValue: string);
  public
    Modified: boolean;
    procedure ShowAccountingTemplatesLines(const aAccountId: TId;
      const aAccountCodeAndName: string; aAmount: TAmount);
    procedure SetModified(const aState: boolean);
    procedure Translate; override;
    class function Launch(const aId: TId): word;
    class procedure LaunchHeader(const aJournalId: TId; aJournalName: string;
      const aJournalClass: integer; const aText: string);
  end;

var
  FormAccountingTemplate: TFormAccountingTemplate;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  GDbConnectionBase,
  UnitDataModule,
  UnitAccounts,
  UnitJournals,
  UnitAccount;

const
  Col_NumLine = 0;
  Col_Account = 1;
  Col_NoDebit = 2;
  Col_NoCredit = 3;
  Col_Computation = 4;

// -----------------------------------------------------------------------------------------
//  When a checkbox is clicked
// -----------------------------------------------------------------------------------------
procedure TFormAccountingTemplate.GridClick(Sender: TObject);
begin
  if Grid.Col in [Col_NoDebit, Col_NoCredit] then
    SetModified(True);
end;

procedure TFormAccountingTemplate.GridColRowDeleted(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);
begin
  RenumberRows(Sender, False, sIndex, tindex);
  SetModified(True);
end;

procedure TFormAccountingTemplate.GridColRowInserted(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);
begin
  Assert(not IsColumn);
  Grid.Objects[Col_Account, sIndex] := TObjId.Create(0);
  Grid.Cells[Col_NoCredit, tindex] := '0';
  Grid.Cells[Col_NoDebit, tindex] := '0';
end;

procedure TFormAccountingTemplate.GridColRowMoved(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);

var
  NewValue: string;

begin
  // test the source line valid in target line
  NewValue := Grid.Cells[Col_Computation, tindex];
  try
    ValidateComputation(tindex, Grid.Cells[Col_Computation, sindex], NewValue);
    SetModified(True);
    RenumberRows(Sender, False, sindex, tindex);
  except
    // undo
    Grid.ExchangeColRow(False, sindex, tindex);
  end;
end;

procedure TFormAccountingTemplate.GridGetCellEditable(Sender: TObject;
  ACol, ARow: integer; var Value: boolean);
begin
  Value := ACol > Col_NumLine;
end;

procedure TFormAccountingTemplate.GridGetCellSelectable(Sender: TObject;
  ACol, ARow: integer; var Value: boolean);
begin
  Value := ACol > Col_NumLine;
end;

procedure TFormAccountingTemplate.GridGetRowEmpty(Sender: TObject;
  ARow: integer; var Value: boolean);

begin
  Value := Grid.Cells[Col_Account, aRow] = '';
end;

//----------------------------------------------------------------------------
//   Validate a row, in addition to cells validations
//----------------------------------------------------------------------------
procedure TFormAccountingTemplate.GridValidRow(Sender: TObject; ARow: integer);
begin
  Grid.Cells[Col_NumLine, aRow] := IntToStr(aRow);
end;

procedure TFormAccountingTemplate.RenumberRows(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);

var
  R: integer;

begin
  for R := 1 to Grid.RowCount - 1 do
    if Grid.IsRowEmpty(R) then
      Grid.Cells[Col_NumLine, R] := EmptyString
    else
      Grid.Cells[Col_NumLine, R] := IntToStr(R);
end;

//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormAccountingTemplate.Formclosequery(Sender: TObject; var Canclose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormAccountingTemplate.FormShow(Sender: TObject);
begin
  // workaround for bug 34930
  Grid.Options := Grid.Options + [goAlwaysShowEditor];
end;

function JournalClassFromIndex(const aIndex: integer): integer;

begin
  if aIndex <= 0 then
    Result := 0
  else
    Result := JournalClass[aIndex - 1];
end;

//----------------------------------------------------------------------------
//   Select a journal
//----------------------------------------------------------------------------
procedure TFormAccountingTemplate.BtnSelectJournalClick(Sender: TObject);

begin
  if EditJournalClass.ItemIndexCode = '' then
    TFormJournals.Select(EditJournal, 'ManualEntry=1')
  else
    TFormJournals.Select(EditJournal, 'ManualEntry=1 AND JournalClass = ' + EditJournalClass.ItemIndexCode);
end;

procedure TFormAccountingTemplate.SaveTemplateLines;

var
  R: integer;
  TemplateId, LineNumber: string;

begin
  TemplateId := IdSql(PanelHeader.Id);
  Datamodule1.Db.ExecSql( //-
    'DELETE FROM MoveLinesTemplates WHERE TemplateNumber = ' + TemplateId);
  for R := 1 to Grid.RowCount - 1 do
  begin
    LineNumber := Grid.Cells[Col_NumLine, R];
    if LineNumber <> EmptyString then
      Datamodule1.Db.InsertSql('MoveLinesTemplates',
        'TemplateNumber,LineNumber,Computation,NoDebit,NoCredit,AccountId',
        IdSql(PanelHeader.Id) + ',                     ' + //-
        LineNumber + ',                                ' + //-
        StringSql(Grid.Cells[Col_Computation, R]) + ', ' + //-
        BoolSql(Grid.Cells[Col_NoDebit, R] = '1') + ', ' + //-
        BoolSql(Grid.Cells[Col_NoCredit, R] = '1') + ',' + //-
        IdSql(TObjId(Grid.Objects[Col_Account, R]).Id)
        );
  end;
end;

procedure TFormAccountingTemplate.BtnSaveClick(Sender: TObject);

begin
  ModalResult := mrNone;
  // Check
  if EditTemplateName.Text = EmptyString then
  begin
    ActiveControl := EditTemplateName;
    AbortMessage('EnterATemplateName', [], 'AccountingTemplates');
  end;
  if (Grid.RowCount < 2) or ((Grid.RowCount = 2) and Grid.IsRowEmpty(Grid.Row)) then
    AbortMessage('NoLine', []);
  Grid.ValidateGrid;
  PanelHeader.SaveToTable;
  SaveTemplateLines;
  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormAccountingTemplate.EditChange(Sender: TObject);

begin
  SetModified(True);
end;

//----------------------------------------------------------------------------
//   Changing the class : clear the Journal
//----------------------------------------------------------------------------
procedure TFormAccountingTemplate.EditJournalClassChange(Sender: TObject);
begin
  if EditJournalClass.ItemIndexCode <> '' then
    EditJournal.Clear;
  EditChange(Sender);
end;

procedure TFormAccountingTemplate.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  // workaround for bug 34930
  Grid.Options := Grid.Options - [goAlwaysShowEditor];
end;

//----------------------------------------------------------------------------
//   Select an account
//----------------------------------------------------------------------------
procedure TFormAccountingTemplate.Grideditbuttonclick(Sender: TObject);

var
  AccountId: TId;

begin
  AccountId := TObjId(Grid.Objects[Grid.Col, Grid.Row]).Id;
  if TFormAccounts.Select(AccountId) then
  begin
    SetModified(True);
    Grid.Cells[Grid.Col, Grid.Row] :=
      FormAccounts.QueryAccount.AsString + ' ' + FormAccounts.QueryName.AsString;
    TObjId(Grid.Objects[Grid.Col, Grid.Row]).Id := AccountId;
  end;
end;

//----------------------------------------------------------------------------
//   Validate an account
//----------------------------------------------------------------------------
procedure TFormAccountingTemplate.ValidateAccount(aRow: integer;
  const OldValue: string; var NewValue: string);

var
  Account, Code: string;
  Query: TGQuery;

begin
  Account := trim(NewValue);
  if (Account = EmptyString) or (NewValue = OldValue) then
    // Ok
    exit;

  Code := AccountCode(Account);
  try
    Query := TGQuery.Create(Self);
    if Code <> EmptyString then
    begin
      Query := TGQuery.Create(DataModule1.Db, //-
        'SELECT  Account, Name, Id ' + //-
        'FROM Accounts             ' + //-
        'WHERE Account Like ' + StringSql(Code + '%'));
      if Query.EOF then
        AbortMessage('NoAccountNumberStartsWith', [Code], HelpKeyWord);
    end
    else
    begin
      Query := TGQuery.Create(DataModule1.Db, //-
        'SELECT Account, Name, Id ' + //-
        'FROM Accounts            ' + //-
        'WHERE Name Like ' + StringSql('%' + Account + '%'));
      if Query.EOF then
      begin
        AbortMessage('NoAccountNameStartsWith', [Account], HelpKeyWord);
        exit;
      end;
    end;
    // reformat
    Grid.Cells[Col_Account, aRow] :=
      Query.Fields[0].AsString + ' ' + Query.Fields[1].AsString;
    Assert(Assigned(Grid.Objects[Col_Account, aRow]));
    TObjId(Grid.Objects[Col_Account, aRow]).Id := Query.Fields[2].AsInteger;
  finally
    Query.Free;
  end;
end;

//----------------------------------------------------------------------------
//   Validate a computation or a mere amount
//----------------------------------------------------------------------------
procedure TFormAccountingTemplate.ValidateComputation(aRow: integer;
  const OldValue: string; var NewValue: string);

var
  B, E, N, L: integer;
  NewComp: string;
  Parser: TfrParser;

begin
  L := aRow;
  NewComp := StringReplace(NewValue, ' ', '', [rfReplaceAll]);
  if NewComp <> '' then
    if (pos('[', NewComp) = 0) then
    begin
      // no line number in expression, check a simple numeric expression and reformat
      NewValue := FormatAmount(DecodeAmount(NewComp));
      exit;
    end
    else
    begin
      // replace line numbers by 100 to test the expression
      B := 1;
      repeat
        B := pos('[', NewComp);
        if B = 0 then
          break;
        if L = 1 then
          AbortMessage('NoLineNumberOnFirstLine', [], 'AccountingTemplates');
        E := pos(']', NewComp);
        if E = 0 then
          AbortMessage('MissingClosingBrackets', [NewValue], 'AccountingTemplates');
        N := StrToIntDef(Copy(NewComp, B + 1, E - B - 1), 0);
        if N <= 0 then
          AbortMessage('InvalidLineNumberInExpression',
            [Copy(NewComp, B + 1, E - B - 1)], 'AccountingTemplates');
        if N >= L then
          AbortMessage('LineNumberTooHigh', ['[' + IntToStr(N) + ']'],
            'AccountingTemplates');
        NewComp := copy(NewComp, 1, B - 1) + ' ' + FormatAmount(100) +
          ' ' + copy(NewComp, E + 1, length(NewComp) - E);
      until False;
      try
        Parser := TfrParser.Create;
        try
          // the parser of LazReport do not find all possible errors.
          Parser.Calc(newcomp);
        except
          On E: Exception do
            AbortMessage('InvalidExpression', [NewLine + E.Message],
              'AccountingTemplates');
        end;
      finally
        Parser.Free;
      end;
    end;
end;

procedure TFormAccountingTemplate.Translate;

var
  I: word;
  P: integer;

begin
  inherited Translate;
  // fill EditLanguage PickList and insert an empty item for "any langage"
  GetLanguageList(EditLanguage.Items);
  EditLanguage.InsertItem(0, '', '');

  // fill EditJournalClass PickList with a blank item to select all
  P := EditJournalClass.ItemIndex;
  EditJournalClass.ClearItems;
  EditJournalClass.AddItem('', '');
  for I := Low(JournalClass) to High(JournalClass) do
    EditJournalClass.AddItem(LibClassJournal(JournalClass[I]),
      IntToStr(JournalClass[I]));
  EditJournalClass.ItemIndex := P;
end;

//----------------------------------------------------------------------------
//   Validate a cell
//----------------------------------------------------------------------------
procedure TFormAccountingTemplate.GridValidateEntry(Sender: TObject;
  aCol, aRow: integer; const OldValue: string; var NewValue: string);

begin
  if Grid.IsRowEmpty(aRow) then
    exit;
  if ActiveControl = BtnCancel then
  begin
    Grid.CancelRow(aRow);
    exit;
  end;
  case aCol of
    Col_Account: ValidateAccount(aRow, OldValue, NewValue);
    Col_Computation: ValidateComputation(aRow, OldValue, NewValue);
  end;
  SetModified(Modified or (OldValue <> NewValue));
end;

//----------------------------------------------------------------------------
//   Displays AccountingTemplateLines in grid
//----------------------------------------------------------------------------
procedure TFormAccountingTemplate.DisplayLines;

var
  Query: TGQuery;
  L: integer;

begin
  L := 0;
  Query := TGQuery.Create(Datamodule1.Db,
    'SELECT MLT.LineNumber,ACC.Account,ACC.Name,ACC.Id, MLT.Computation, ' + //-
    '       MLT.NoDebit, MLT.NoCredit                                    ' + //-
    'FROM MoveLinesTemplates MLT                                         ' + //-
    'LEFT OUTER JOIN Accounts ACC ON ACC.Id = MLT.AccountId              ' + //-
    'WHERE MLT.TemplateNumber=' + IdSql(PanelHeader.Id) + '              ' + //-
    'ORDER BY MLT.LineNumber');
  try
    while not Query.EOF do
    begin
      Inc(L);
      Grid.AddRow;
      Grid.Cells[Col_NumLine, L] := Query.Fields[0].AsString;
      Grid.Cells[Col_Account, L] :=
        Query.Fields[1].AsString + ' ' + Query.Fields[2].AsString;
      TObjId(Grid.Objects[Col_Account, L]).Id := Query.Fields[3].AsInteger;
      Grid.Cells[Col_Computation, L] := Query.Fields[4].AsString;
      Grid.Cells[Col_NoDebit, L] := Query.Fields[5].AsString;
      Grid.Cells[Col_NoCredit, L] := Query.Fields[6].AsString;
      Query.Next;
    end;
  finally
    Query.Free;
  end;
  Grid.SetColDefaultSize;
end;

procedure TFormAccountingTemplate.Display(const aId: TId; const aWithLock: TWithLock);

begin
  Grid.DeleteAllRows;
  PanelHeader.ReadFromQuery(aId,
    'SELECT MT.TemplateName,MT.JournalClass,                       ' + //-
    '   MT.JournalId,J.Name as JournalText,MT.MoveText,MT.Language ' + //-
    'FROM MoveTemplates MT                                         ' + //-
    'LEFT OUTER JOIN Journals J ON J.Id = MT.JournalId             ' + //-
    'WHERE MT.Id = ' + IdSql(aId));
  DisplayLines;
  Grid.AddRow;
  SetModified(False);
end;


procedure TFormAccountingTemplate.SetModified(const aState: boolean);
begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

//-----------------------------------------------------------------------------
//   Create the form and showH
//-----------------------------------------------------------------------------
class function TFormAccountingTemplate.Launch(const aId: TId): word;

begin
  if FormAccountingTemplate = nil then
    Application.CreateForm(TFormAccountingTemplate, FormAccountingTemplate);
  FormAccountingTemplate.Translate;
  FormAccountingTemplate.Display(aId, WITH_LOCK);
  if FormAccountingTemplate.ShowModal = mrOk then
    Result := FormAccountingTemplate.PanelHeader.Id
  else
    Result := 0;
end;

//-----------------------------------------------------------------------------
//   Create the form and fill header
//-----------------------------------------------------------------------------
class procedure TFormAccountingTemplate.LaunchHeader(const aJournalId: TId;
  aJournalName: string; const aJournalClass: integer; const aText: string);

begin
  if FormAccountingTemplate = nil then
    Application.CreateForm(TFormAccountingTemplate, FormAccountingTemplate);

  FormAccountingTemplate.Translate;
  FormAccountingTemplate.EditTemplateName.Text := '';
  FormAccountingTemplate.EditJournal.Text := aJournalName;
  FormAccountingTemplate.EditJournal.Id := aJournalId;
  FormAccountingTemplate.EditJournalClass.ItemIndex := aJournalClass;
  FormAccountingTemplate.EditMoveText.Text := aText;
  FormAccountingTemplate.EditLanguage.ItemIndex := 0;
  FormAccountingTemplate.ActiveControl := FormAccountingTemplate.EditTemplateName;
  FormAccountingTemplate.Grid.DeleteAllRows;
end;

procedure TFormAccountingTemplate.ShowAccountingTemplatesLines(
  const aAccountId: TId; const aAccountCodeAndName: string; aAmount: TAmount);

var
  L: integer;

begin
  Grid.AddRow;
  L := Grid.RowCount - 1;
  Grid.Cells[Col_NumLine, L] := IntToStr(L);
  Grid.Cells[Col_Account, L] := aAccountCodeAndName;
  TObjId(Grid.Objects[Col_Account, L]).Id := aAccountId;
  Grid.Cells[Col_Computation, L] := FormatAmount(aAmount);
  Grid.Cells[Col_NoDebit, L] := BoolToStr(aAmount < 0, '1', '0');
  Grid.Cells[Col_NoCredit, L] := BoolToStr(aAmount > 0, '1', '0');
end;

end.
