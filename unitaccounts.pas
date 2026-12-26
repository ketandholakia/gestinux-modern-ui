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
unit UnitAccounts;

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
  GCommon,
  GNavButtons,
  GDbGrid,
  GEdit,
  GDbConnection,
  GEditButton,
  GForm,
  UnitImportCommon,
  Grids,
  GPanel;

type
  TFormAccounts = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    PanelTop: TGPanel;
    QueryAccount: TStringField;
    QueryANouveau: TSmallintField;
    QueryHeader: TSmallintField;
    QueryId: TLongintField;
    QueryName: TStringField;
    QueryReconciliation: TSmallintField;
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure QueryHeaderGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
    procedure ReturnKey; override;
  public
    SelectMode: boolean;
    class function Launch: boolean;
    class function Select(const aEdit: TGEditButton; const aFilter: string = '';
      const aAllAllowed: boolean = True): boolean; overload;
    class function Select(var aId: integer; const aFilter: string = '';
      const aAllAllowed: boolean = True): boolean; overload;
    class function Select(const aCodes: TStringList): boolean;
    class function Import(const aChained: boolean; const aParamFileName: TFileName): boolean;
    end;

procedure DisplayAccount(const aEdit: TGeditButton; const aId: TId);

var
  FormAccounts: TFormAccounts;

implementation

{$R *.lfm}

uses
  LCLType,
  GTranslations,
  UnitImport,
  UnitDataModule,
    UnitAccount,
  UnitAccountsBase;

procedure InitQuery;

begin
  FormAccounts.Query.Active := False;
  FormAccounts.Query.Sql.Text :=
    'SELECT Id, Account, Name, Reconciliation, Header, ANouveau ' + //-
    'FROM Accounts                                              ' + //-
    'ORDER BY Account ';
end;

// -----------------------------------------------------------------------------------------
//   Starting procedure to show the form
// -----------------------------------------------------------------------------------------
class function TFormAccounts.Launch: boolean;

begin
  if FormAccounts = nil then
    Application.CreateForm(TFormAccounts, FormAccounts);
  InitQuery;
  FormAccounts.SelectMode := False;
  FormAccounts.NavButtons.BtnSelect := False;
  FormAccounts.NavButtons.BtnNone := False;
  FormAccounts.Grid.OpenQuery;
  FormAccounts.ModalResult := mrCancel;
  Result := FormAccounts.ShowModal = mrOk;
end;

//-------------------------------------------------------------------------------------------
//  Select one record
//-------------------------------------------------------------------------------------------
class function TFormAccounts.Select(var aId: integer; const aFilter: string;
  const aAllAllowed: boolean): boolean;

var
  ret: word;

begin
  if FormAccounts = nil then
    Application.CreateForm(TFormAccounts, FormAccounts);
  InitQuery;
  ReplaceWhereClause(FormAccounts.Query, aFilter);
  FormAccounts.SelectMode := True;
  FormAccounts.NavButtons.BtnSelect := True;
  FormAccounts.NavButtons.BtnNone := aAllAllowed;
  FormAccounts.Grid.OpenQuery;
  if aId > 0 then
    FormAccounts.Query.Locate('Id', aId, []);
  FormAccounts.ModalResult := mrCancel;
  ret := FormAccounts.ShowModal;
  case ret of
    mrOk: aId := FormAccounts.QueryId.AsInteger;
    mrAll: aId := 0;
  end;
  Result := ret in [mrOk, mrAll];
end;

//-------------------------------------------------------------------------------------------
//  Select Id and Name into a TGEditButton
//-------------------------------------------------------------------------------------------
class function TFormAccounts.Select(const aEdit: TGEditButton;
  const aFilter: string; const aAllAllowed: boolean): boolean;

var
  Id: integer;

begin
  Id := aEdit.Id;
  Result := Select(Id, aFilter, aAllAllowed);
  if Result then
  begin
    if Id = 0 then
      aEdit.Clear
    else
    begin
      aEdit.Text := FormAccounts.QueryAccount.AsString + ' ' +
        FormAccounts.QueryName.AsString;
      aEdit.Id := Id;
    end;
  end;
end;

//-------------------------------------------------------------------------------------------
//  Select one or several records into a StringList
//-------------------------------------------------------------------------------------------
class function TFormAccounts.Select(const aCodes: TStringList): boolean;

var
  I: integer;
  R: word;

begin
  result := False;
  // The string list must be at least created
  // and when possible filled with values
  assert(aCodes <> nil);

  if FormAccounts = nil then
    Application.CreateForm(TFormAccounts, FormAccounts);
  InitQuery;
  FormAccounts.ModalResult := mrCancel;
  FormAccounts.Grid.MultiSelect := True;
  FormAccounts.SelectMode := True;
  FormAccounts.NavButtons.BtnSelect := True;
  FormAccounts.NavButtons.BtnNone := True;
  FormAccounts.Grid.OpenQuery;

  FormAccounts.Grid.SelectedRows.CurrentRowSelected := False;
  for i := aCodes.Count - 1 downto 0 do
    if FormAccounts.Query.Locate('Account', aCodes[I], []) then
      FormAccounts.Grid.SelectedRows.CurrentRowSelected := True;

  R := FormAccounts.ShowModal;
  if R in [mrOk, mrAll] then
  begin
    aCodes.Clear;
    Result := True;
  end;

  if R = mrOk then
  begin
    if FormAccounts.Grid.SelectedRows.Count = 0 then
    begin
      if not FormAccounts.Query.EOF then
        aCodes.Add(FormAccounts.QueryAccount.AsString);
    end
    else
    begin
      for I := 0 to FormAccounts.Grid.SelectedRows.Count - 1 do
      begin
        FormAccounts.Query.GotoBookmark(FormAccounts.Grid.SelectedRows.Items[I]);
        aCodes.Add(FormAccounts.QueryAccount.AsString);
      end;
    end;
  end;
end;

//-------------------------------------------------------------------------------------------
//  Display Account code and Name in a TGEditButton
//-------------------------------------------------------------------------------------------
procedure DisplayAccount(const aEdit: TGeditButton; const aId: TId);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db, //-
    'SELECT Id, Account, Name  ' + //-
    'FROM Accounts             ' + //-
    'WHERE Id = ' + IntToStr(aId));
  try
    aEdit.Id := Query.Fields[0].AsInteger;
    aEdit.Text := Query.Fields[1].AsString + ' ' + Query.Fields[2].AsString;
  finally
    Query.Free;
  end;
end;

//-------------------------------------------------------------------------------------------
//  Give focus to Grid to start browsing
//-------------------------------------------------------------------------------------------
procedure TFormAccounts.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Add a record
//-------------------------------------------------------------------------------------------
procedure TFormAccounts.NavButtonsClickAdd(Sender: TObject);

begin
  Grid.OpenQuery(TFormAccount.Launch(0));
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormAccounts.NavButtonsClickDelete(Sender: TObject);

begin
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM MoveLines WHERE AccountId = ' +
    Query.Fields[0].AsString) then
    AbortMessage('AccountUsedInAccountingLine', [], HelpKeyword);
  if DataModule1.Db.ExistingQuery(
    'SELECT 1 FROM Journals WHERE LinkedAccountId = ' + Query.Fields[0].AsString) then
    AbortMessage('AccountUsedInJournal', [], HelpKeyword);
  if DataModule1.Db.ExistingQuery(
    'SELECT 1 FROM MoveLinesTemplates WHERE AccountId = ' +
    Query.Fields[0].AsString) then
    AbortMessage('AccountUsedInTemplate', [], HelpKeyword);
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM Customers WHERE AccountId = ' +
    Query.Fields[0].AsString) then
    AbortMessage('AccountAssignedToCustomer', [], HelpKeyword);
  if ConfirmationMessage('ConfirmDeleteAccount', []) <> mrYes then
    Abort;
  DataModule1.Db.ExecSql('DELETE From Accounts WHERE Id = ' + Query.Fields[0].AsString);
  DataModule1.Db.Commit;
  Grid.OpenQuery;
end;

//-------------------------------------------------------------------------------------------
//  Edit the record
//-------------------------------------------------------------------------------------------
procedure TFormAccounts.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormAccount.Launch(Query.Fields[0].AsInteger));
end;

//-------------------------------------------------------------------------------------------
//  DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormAccounts.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//-------------------------------------------------------------------------------------------
//  Return Key or DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormAccounts.ReturnKey;
begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

//-------------------------------------------------------------------------------------------
//  Display account header in the grid
//-------------------------------------------------------------------------------------------
procedure TFormAccounts.QueryHeaderGetText(Sender: TField; var aText: string;
  DisplayText: boolean);
begin
  aText := LibAccountHeader(QueryHeader.AsInteger);
end;

//------------------------------------------------------------------------
//  Import
//------------------------------------------------------------------------


//------------------------------------------------------------------------
//  Call to import accounts
//------------------------------------------------------------------------
class function TFormAccounts.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;
begin
  Result := TFormImport.Launch( aChained, @UnitAccountsBase.ImportDefinition, aParamFileName);
end;

end.
