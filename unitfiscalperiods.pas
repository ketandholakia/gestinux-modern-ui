
//    Copyright (c) 2010-2022 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

unit UnitFiscalPeriods;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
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
  Buttons,
  DBCtrls,
  GNavbuttons,
  GDbConnection,
  GDbgrid,
  GEdit,
  GEditButton,
  GForm,
  GButton,
  GCommon,
  GPanel;

type

  { TFormFiscalPeriods }
  TFormFiscalPeriods = class(TGForm)
    BtnCloseOpen: TGButton;
    Datasource: TDatasource;
    Query: TGQuery;
    NavButtons: TGNavButtons;
    Grid: TGDBGrid;
    Panel1: TGPanel;
    QueryActive: TSmallintField;
    QueryANouveauMoveId: TLongintField;
    QueryEndDate: TDateField;
    QueryId: TLongintField;
    QueryJournalCloseDate1: TDateField;
    QueryNumberOfMonths: TLongintField;
    QueryResultMoveId: TLongintField;
    QueryStartDate: TDateField;
    procedure ReturnKey; override;
    procedure BtnCloseOpenClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure QueryCalcFields(DataSet: TDataSet);
  private
    procedure CloseFiscalYear;
    procedure ReopenFiscalYear;
  public
    SelectMode: boolean;
    class procedure Launch;
    class function Select(const aEdit: TGEditButton): boolean;
    class function SelectField(const aId: TId; const aFieldName: string): string;
    class function Import(const aChained : boolean; const aParamFileName: TFileName): boolean;
  end;

var
  FormFiscalPeriods: TFormFiscalPeriods;

implementation

{$R *.lfm}

uses
  GTranslations,
  GDbConnectionBase,
  UnitDatamodule,
  UnitFiscalPeriodsBase,
  UnitFiscalPeriod,
  UnitCloseFiscalPeriod,
  UnitImport;

// -----------------------------------------------------------------------------------------
//  When ESC or F1 is pressed
// -----------------------------------------------------------------------------------------
procedure TFormFiscalPeriods.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

// -----------------------------------------------------------------------------------------
//  Close or Reopen the current fiscal period
// ----------------------------------------------------------------------------------------
procedure TFormFiscalPeriods.BtnCloseOpenClick(Sender: TObject);

begin
  if QueryActive.AsBoolean then
    CloseFiscalYear
  else
    ReopenFiscalYear;
end;

procedure TFormFiscalPeriods.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

// -----------------------------------------------------------------------------------------
//  checks some conditions and open the form to end the fiscal year
// -----------------------------------------------------------------------------------------
procedure TFormFiscalPeriods.CloseFiscalYear;

var
  StartDate, EndDate, NextStartDate: TDateTime;

begin
  // Search for the first opened period
  EndDate := Datamodule1.Db.SelectSqlDate(
    'SELECT MIN(EndDate)                          ' + //-
    ' FROM FiscalYears                            ' + //-
    ' WHERE Active = 1 and ANouveauMoveId IS NULL '); //-
  Assert(EndDate > 0);
  if QueryEndDate.AsDateTime > EndDate then
    AbortMessage('MustCloseFirstOpenedYearBefore', [DateToStr(EndDate)]);

  StartDate := Datamodule1.Db.SelectSqlDate(
    'SELECT StartDate                          ' + //-
    ' FROM FiscalYears                         ' + //-
    ' WHERE EndDate = ' + DateSql(EndDate) + ' ' + //-
    '   AND ANouveauMoveId IS NULL             '); //-
  Assert((StartDate > 0) and (StartDate < EndDate));

  // Check if next period is opened
  NextStartDate := EndDate + 1;
  if not Datamodule1.Db.ExistingQuery(
    'SELECT 1 FROM FiscalYears                  ' + //-
    'WHERE StartDate = ' + DateSql(NextStartDate) + //-
    '  AND ANouveauMoveId IS NULL') then
    AbortMessage('NextFiscalPeriodNotOpened', [DateToStr(NextStartDate)]);

  // Show form to display result amount, journals and accounts and get confirmation
  TFormEndFiscalPeriod.Launch(QueryId.AsInteger);

  // Refresh
  Grid.OpenQuery;
end;

// -----------------------------------------------------------------------------------------
//  Reopen fiscal year, delete Result and A Nouveau
// -----------------------------------------------------------------------------------------
procedure TFormFiscalPeriods.ReopenFiscalYear;

var
  EndDate: TDateTime;
  ResultAccountingRecordId: TId;
  ANouveauAccountingRecordId: TId;

begin
  // Search for the last closed year
  EndDate := Datamodule1.Db.SelectSqlDate(
    'SELECT MAX(EndDate)                       ' + //-
    ' FROM FiscalYears                         ' + //-
    ' WHERE ANouveauMoveId IS NOT NULL         '); //-
  if (EndDate = 0) or (QueryEndDate.AsDateTime > EndDate) then
    AbortMessage('FiscalYearNeverClosed', [DateToStr(EndDate)]);
  if QueryEndDate.AsDateTime < EndDate then
    if ConfirmationMessage('MustReopenLastClosedYearBefore', [DateToStr(EndDate)]) <>
      mrYes then
      exit;

  ANouveauAccountingRecordId :=
    Datamodule1.Db.SelectSqlInteger(
    'SELECT ANouveauMoveId                     ' + //-
    ' FROM FiscalYears                         ' + //-
    ' WHERE EndDate = ' + DateSql(EndDate));
  Assert(ANouveauAccountingRecordId > 0);

  // check no reconcilied line in the a nouveau
  if Datamodule1.Db.ExistingQuery(  //-
    'SELECT 1 FROM MoveLines ML                ' + //-
    'INNER JOIN Reconciliations RE             ' + //-
    '        ON RE.MoveLineId = ML.Id          ' + //-
    'WHERE ML.MoveNumber = ' + IdSql(ANouveauAccountingRecordId)) then
    AbortMessage('ReconciliedLinesInANouveau', []);

  ResultAccountingRecordId :=
    Datamodule1.Db.SelectSqlInteger(
    'SELECT ResultMoveId                       ' + //-
    ' FROM FiscalYears                         ' + //-
    ' WHERE EndDate = ' + DateSql(EndDate));

  if ConfirmationMessage('ReOpenFiscalYear', [DateToStr(EndDate)]) <> mrYes then
    abort;

  // Reopen
  try
    Datamodule1.Db.ExecSql(
      'UPDATE FiscalYears                      ' + //-
      'SET ANouveauMoveId=NULL,                ' + //-
      '    ResultMoveId=NULL,                  ' + //-
      '    Active=1                            ' + //-
      ' WHERE EndDate = ' + DateSql(EndDate));

    // Delete ANouveau
    Datamodule1.Db.ExecSql('DELETE FROM Moves WHERE Id=' +
      IdSql(ANouveauAccountingRecordId));

    // Delete Result recording
    Datamodule1.Db.ExecSql('DELETE FROM Moves WHERE Id=' +
      IdSql(ResultAccountingRecordId));

    InformationMessage('FiscalPeriodReopened', [DateToStr(EndDate)]);
    Datamodule1.Db.Commit;
  except
    Datamodule1.Db.Rollback;
  end;

  // Refresh
  Grid.OpenQuery;
end;


procedure TFormFiscalPeriods.GridDblClick(Sender: TObject);
begin
  ReturnKey;
end;

procedure TFormFiscalPeriods.NavButtonsClickAdd(Sender: TObject);
begin
  Grid.OpenQuery(TFormFiscalPeriod.Launch(0, True));
end;

procedure TFormFiscalPeriods.NavButtonsClickDelete(Sender: TObject);

begin
  if Datamodule1.Db.ExistingQuery('SELECT 1 FROM Moves' +
    ' WHERE MoveDate >= ' + DateSql(QueryStartDate.Value) +
    '  AND MoveDate <= ' + DateSql(QueryEndDate.Value)) then
    AbortMessage('AccountingRecordsInThisPeriod', []);

  if ConfirmationMessage('ConfirmFiscalYearDelete',
    [QueryStartDate.AsString, QueryEndDate.AsString]) <> mrYes then
    Abort;

  Datamodule1.Db.ExecSql('DELETE FROM FiscalYears WHERE Id = ' + QueryId.AsString);
  Datamodule1.Db.Commit;
  Grid.OpenQuery;
end;

//------------------------------------------------------------------------------
//  Show FiscalYear details
//------------------------------------------------------------------------------
procedure TFormFiscalPeriods.NavButtonsClickEdit(Sender: TObject);
begin
  if QueryResultMoveId.IsNull and QueryANouveauMoveId.IsNull and
    (QueryActive.AsInteger = 1) and not Datamodule1.Db.ExistingQuery(
    'SELECT 1 FROM FiscalYears                            ' + //-
    'WHERE StartDate > ' + DateSql(QueryEndDate.AsDateTime)) then
    // with lock to modify
    Grid.OpenQuery(TFormFiscalPeriod.Launch(QueryId.AsInteger, True))
  else
    // with lock and read only
    Grid.OpenQuery(TFormFiscalPeriod.Launch(QueryId.AsInteger, False));
end;

//------------------------------------------------------------------------------
//  Compute fields
//------------------------------------------------------------------------------
procedure TFormFiscalPeriods.QueryCalcFields(DataSet: TDataSet);

var
  StartDate, EndDate, CloseDate: TDateTime;
  StartYear, StartMonth, EndYear, EndMonth, Day: word;

begin
  StartDate := QueryStartDate.Value;
  EndDate := QueryEndDate.Value;
  if EndDate < StartDate then
  begin
    // result means nothing if start date is > than last date
    DataSet.FieldByName('NumberOfMonths').Value := 0;
    exit;
  end;
  DecodeDate(StartDate, StartYear, StartMonth, Day);
  if Day <> 1 then
  begin
    // result means nothing if start date is not the 1st day of the month
    DataSet.FieldByName('NumberOfMonths').Value := 0;
    exit;
  end;
  DecodeDate(EndDate + 1, EndYear, EndMonth, Day);
  if Day <> 1 then
  begin
    // Result means nothing if end date is not the last day of the month
    // i.e the following day not the 1st day of the month
    DataSet.FieldByName('NumberOfMonths').Value := 0;
    exit;
  end;
  DecodeDate(EndDate, EndYear, EndMonth, Day);
  DataSet.FieldByName('NumberOfMonths').Value :=
    (EndMonth - StartMonth + 1) + 12 * (EndYear - StartYear);

  if DataSet.FieldByName('Active').AsBoolean then
  begin
    // Compute date of closed journals
    CloseDate := DataModule1.Db.SelectSqlDate('SELECT MIN(CloseDate) From Journals');
    if CloseDate > EndDate then
      CloseDate := EndDate;
    if CloseDate < StartDate then
      CloseDate := 0;
    if CloseDate > 0 then
      DataSet.FieldByName('JournalCloseDate').AsDateTime := CloseDate;
  end;
end;

procedure InitQuery;

begin
  FormFiscalPeriods.Query.Active := False;
  FormFiscalPeriods.Query.Sql.Text :=
    'SELECT Id,StartDate,EndDate,Active,ResultMoveId,ANouveauMoveId ' + //-
    'FROM FiscalYears                                               ' + //-
    'ORDER BY StartDate';
end;

//-------------------------------------------------------------------------------------------
//  To show the form
//-------------------------------------------------------------------------------------------
class procedure TFormFiscalPeriods.Launch;

begin
  if FormFiscalPeriods = nil then
    Application.CreateForm(TFormFiscalPeriods, FormFiscalPeriods);
  InitQuery;
  FormFiscalPeriods.SelectMode := False;
  FormFiscalPeriods.NavButtons.BtnSelect := False;
  FormFiscalPeriods.Grid.OpenQuery;
  FormFiscalPeriods.ModalResult := mrCancel;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormFiscalPeriods)
  else
    FormFiscalPeriods.ShowModal;
end;

//-------------------------------------------------------------------------------------------
//  To select a period in an EditButton
//-------------------------------------------------------------------------------------------
class function TFormFiscalPeriods.Select(const aEdit: TGEditButton): boolean;

begin
  if FormFiscalPeriods = nil then
    Application.CreateForm(TFormFiscalPeriods, FormFiscalPeriods);
  InitQuery;
  FormFiscalPeriods.Grid.MultiSelect := False;
  FormFiscalPeriods.SelectMode := True;
  FormFiscalPeriods.NavButtons.BtnSelect := True;
  FormFiscalPeriods.NavButtons.BtnNone := False;
  FormFiscalPeriods.Grid.OpenQuery;
  if aEdit.Id > 0 then
    FormFiscalPeriods.Query.Locate('Id', aEdit.Id, []);
  FormFiscalPeriods.ModalResult := mrCancel;
  Result := FormFiscalPeriods.ShowModal = mrOk;
  if Result then
  begin
    aEdit.Id := FormFiscalPeriods.QueryId.AsInteger;
    aEdit.Text := FormFiscalPeriods.QueryStartDate.AsString + ' - ' +
      FormFiscalPeriods.QueryEndDate.AsString;
  end;
end;

//-------------------------------------------------------------------------------
//  Read data from table fiscal period
//-------------------------------------------------------------------------------
class function TFormFiscalPeriods.SelectField(const aId: TId;
  const aFieldName: string): string;

begin
  if FormFiscalPeriods = nil then
    Application.CreateForm(TFormFiscalPeriods, FormFiscalPeriods);
  if not FormFiscalPeriods.Query.Active then
    FormFiscalPeriods.Query.Open;
  FormFiscalPeriods.Query.Locate('Id', aId, []);
  Result := FormFiscalPeriods.Query.FieldByName(aFieldName).AsString;
end;

//------------------------------------------------------------------------
//  Call to import
//------------------------------------------------------------------------
class function TFormFiscalPeriods.Import(const aChained : boolean; const aParamFileName: TFileName): boolean;
begin
  Result := TFormImport.Launch( aChained, @UnitFiscalPeriodsBase.ImportDefinition, aParamFileName );
end;

end.
