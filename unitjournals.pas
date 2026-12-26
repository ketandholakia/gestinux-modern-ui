//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitJournals;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  FileUtil,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  DBCtrls,
  Buttons,
  Grids,
  GDbgrid,
  GNavbuttons,
  GDbconnection,
  GEdit,
  GEditButton,
  GForm,
  GPanel,
  UnitImportCommon;

const
  // Values for Journal classes
  Journal_cash = 5;
  Journal_purchases = 6;
  Journal_sales = 7;
  Journal_general = 9;
  JournalClass: array[0..3] of byte =
    (Journal_cash, Journal_purchases, Journal_sales, Journal_general);

type
  TFormJournals = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    PanelTop: TGPanel;
    QueryAccount: TStringField;
    QueryAccountId: TLongintField;
    QueryCloseDate: TDateTimeField;
    QueryCode: TStringField;
    QueryId: TLongintField;
    QueryJournalClass: TSmallintField;
    QueryManualEntry: TSmallintField;
    QueryName: TStringField;
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure QueryJournalClassGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
  public
    SelectMode: boolean;
    procedure ReturnKey; override;
    class function Launch: boolean;
    class function Select(var aId: integer; const aFilter: string = '';
      const aAllAllowed: boolean = True): boolean; overload;
    class function Select(const aEdit: TGEditButton; const aFilter: string = '';
      const aAllAllowed: boolean = True): boolean; overload;
    class function Select(const aCodes: TStringList;
      const aFilter: string = ''): boolean; overload;
    class function Import(const aChained : boolean;
      const aParamFileName: TFileName): boolean;
  end;

function ShowJournals: boolean; deprecated;

function LibClassJournal(Classe: smallint): string;

function SelectJournal(var aId: integer; const aFilter: string = '';
  const aAllAllowed: boolean = True): boolean; overload; deprecated;

function SelectJournal(const aEdit: TGEditButton; const aFilter: string = '';
  const aAllAllowed: boolean = True): boolean; overload; deprecated;

function SelectJournals(const aCodes: TStringList; const aFilter: string = ''): boolean;
  deprecated;

var
  FormJournals: TFormJournals;

implementation

{$R *.lfm}

uses
  LCLType,
  GCommon,
  GTranslationsBase,
  GDbConnectionBase,
  UnitJournal,
  UnitDataModule,
  UnitImport,
  UnitJournalsBase;

  // ---------------------------------------------------------------------
// Get journal class name from code
// ---------------------------------------------------------------------
function LibClassJournal(Classe: smallint): string;

begin
  case Classe of
    Journal_cash: Result := TranslateText('TFormJournal', 'EditJournalClass.0', 'Cash');
    Journal_purchases: Result :=
        TranslateText('TFormJournal', 'EditJournalClass.1', 'Purchases');
    Journal_sales: Result := TranslateText('TFormJournal',
        'EditJournalClass.2', 'Sales');
    Journal_general: Result :=
        TranslateText('TFormJournal', 'EditJournalClass.3', 'General journal');
    else
      Result := EmptyString;
  end;
end;

procedure InitQuery;

begin
  FormJournals.Query.Active := False;
  FormJournals.Query.Sql.Text :=
    'SELECT J.Id, J.Code, J.Name, J.ManualEntry,                ' + //-
    'J.JournalClass, AC.Id as AccountId, AC.Account,J.CloseDate ' + //-
    'FROM Journals J                                            ' + //-
    'LEFT JOIN Accounts AC ON AC.Id=J.LinkedAccountId           ' + //-
    'ORDER BY Code';
end;

//-------------------------------------------------------------------------------------------
// Manage table
//-------------------------------------------------------------------------------------------
class function TFormJournals.Launch: boolean;

begin
  if FormJournals = nil then
    Application.CreateForm(TFormJournals, FormJournals);
  FormJournals.SelectMode := False;
  InitQuery;
  FormJournals.Grid.OpenQuery;
  FormJournals.ModalResult := mrCancel;
  Result := FormJournals.ShowModal = mrOk;
end;

//-------------------------------------------------------------------------------------------
// Manage table
//-------------------------------------------------------------------------------------------
function ShowJournals: boolean;

begin
  Result := TFormJournals.Launch;
end;


//-------------------------------------------------------------------------------------------
//  Select Id of one journal
//-------------------------------------------------------------------------------------------
class function TFormJournals.Select(var aId: integer; const aFilter: string = '';
  const aAllAllowed: boolean = True): boolean; overload;

var
  ret: word;

begin
  if FormJournals = nil then
    Application.CreateForm(TFormJournals, FormJournals);
  FormJournals.Grid.MultiSelect := False;
  FormJournals.SelectMode := True;
  InitQuery;
  ReplaceWhereClause(FormJournals.Query, aFilter);
  FormJournals.Grid.OpenQuery;
  if aId > 0 then
    FormJournals.Query.Locate('Id', aId, []);
  FormJournals.ModalResult := mrCancel;
  FormJournals.NavButtons.BtnSelect := True;
  FormJournals.NavButtons.BtnNone := aAllAllowed;

  ret := FormJournals.ShowModal;
  case ret of
    mrOk:
    begin
      aId := FormJournals.QueryId.AsInteger;
    end;
    mrAll:
    begin
      aId := 0;
    end;
  end;
  Result := ret in [mrOk, mrAll];
end;

function SelectJournal(var aId: integer; const aFilter: string = '';
  const aAllAllowed: boolean = True): boolean; overload;

begin
  Result := TFormJournals.Select(aId, aFilter, aAllAllowed);
end;

//-------------------------------------------------------------------------------------------
//  Select one record into a TGEditButton
//------------------------------------------------------------------------------------------
class function TFormJournals.Select(const aEdit: TGEditButton;
  const aFilter: string = ''; const aAllAllowed: boolean = True): boolean; overload;

var
  Id: integer;

begin
  Id := aEdit.Id;
  Result := TFormJournals.Select(Id, aFilter, aAllAllowed);
  if Result then
  begin
    aEdit.Id := Id;
    if Id = 0 then
      aEdit.Clear
    else
      aEdit.Text := FormJournals.QueryName.AsString;
  end;
end;

function SelectJournal(const aEdit: TGEditButton; const aFilter: string = '';
  const aAllAllowed: boolean = True): boolean; overload;

begin
  Result := TFormJournals.Select(aEdit, aFilter, aAllAllowed);
end;

//-------------------------------------------------------------------------------------------
//  Select one or several records into a StringList
//-------------------------------------------------------------------------------------------
class function TFormJournals.Select(const aCodes: TStringList;
  const aFilter: string = ''): boolean; overload;

var
  I: integer;
  R: word;

begin
  result := False;
  // The string list must be at least created
  // and when possible filled with values
  assert(aCodes <> nil);

  if FormJournals = nil then
    Application.CreateForm(TFormJournals, FormJournals);
  FormJournals.ModalResult := mrCancel;
  FormJournals.Grid.MultiSelect := True;
  InitQuery;
  ReplaceWhereClause(FormJournals.Query, aFilter);
  FormJournals.SelectMode := True;
  FormJournals.NavButtons.BtnSelect := True;
  FormJournals.NavButtons.BtnNone := True;
  FormJournals.Grid.OpenQuery;

  FormJournals.Grid.SelectedRows.CurrentRowSelected := False;
  for i := aCodes.Count - 1 downto 0 do
    if FormJournals.Query.Locate('Code', aCodes[I], []) then
      FormJournals.Grid.SelectedRows.CurrentRowSelected := True;

  R := FormJournals.ShowModal;
  if R in [mrOk, mrAll] then
  begin
    aCodes.Clear;
    Result := True;
  end;

  if R = mrOk then
  begin
    if FormJournals.Grid.SelectedRows.Count = 0 then
    begin
      if not FormJournals.Query.EOF then
        aCodes.Add(FormJournals.QueryCode.AsString);
    end
    else
    begin
      for I := 0 to FormJournals.Grid.SelectedRows.Count - 1 do
      begin
        FormJournals.Query.GotoBookmark(FormJournals.Grid.SelectedRows.Items[I]);
        aCodes.Add(FormJournals.QueryCode.AsString);
      end;
    end;
  end;

end;

function SelectJournals(const aCodes: TStringList; const aFilter: string = ''): boolean;

begin
  Result := TFormJournals.Select(aCodes, aFilter);
end;

//-------------------------------------------------------------------------------------------
//  Return Key or DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormJournals.ReturnKey;
begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(Self);
end;

//----------------------------------------------------------------
//  Close when a row is double-clicked
//----------------------------------------------------------------
procedure TFormJournals.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

procedure TFormJournals.QueryJournalClassGetText(Sender: TField;
  var aText: string; DisplayText: boolean);

begin
  aText := LibClassJournal(QueryJournalClass.AsInteger);
end;

procedure TFormJournals.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

procedure TFormJournals.NavButtonsClickAdd(Sender: TObject);
begin
  Grid.OpenQuery(TFormJournal.Launch(0));
end;

procedure TFormJournals.NavButtonsClickDelete(Sender: TObject);

begin
  if DataModule1.Db.ExistingQuery( //-
    'SELECT 1 FROM Moves WHERE JournalId = ' + StringSql(QueryId.AsString)) then
    AbortMessage('JournalUsedInAccountingRecord', [], 'Initial_setup');
  if DataModule1.Db.ExistingQuery( //-
    'SELECT 1 FROM MoveTemplates WHERE JournalId = ' + StringSql(QueryId.AsString)) then
    AbortMessage('JournalUsedInTemplate', [], 'Initial_setup');
  if DataModule1.Db.ExistingQuery( //-
    'SELECT 1 FROM BankStatements WHERE JournalId = ' + QueryId.AsString) then
    AbortMessage('JournalUsedInBankStatement', [], 'Initial_setup');
  if ConfirmationMessage('ConfirmDeleteJournal', []) = mrYes then
    Datamodule1.Db.ExecSql('DELETE FROM Journals WHERE Id = ' + QueryId.AsString);
  Datamodule1.Db.Commit;
  Grid.OpenQuery;
end;

//------------------------------------------------------------------------
//  Edit selected journal
//------------------------------------------------------------------------
procedure TFormJournals.NavButtonsClickEdit(Sender: TObject);
begin
  Grid.OpenQuery(TFormJournal.Launch(Query.Fields[0].AsInteger));
end;

//------------------------------------------------------------------------
//  Call to import
//------------------------------------------------------------------------
class function TFormJournals.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitJournalsBase.ImportDefinition, aParamFileName);
end;

end.
