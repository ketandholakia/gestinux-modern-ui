//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

unit UnitGeneralLedger;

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
  Buttons,
  StdCtrls,
  ExtCtrls,
  LR_Class,
  LR_DBSet,
  LR_Desgn,
  GCommon,
  GDbConnection,
  GDbConnectionBase,
  GEdit,
  GCheckBox,
  GButton,
  GPanel,
  GForm,
  GDateEdit,
  UnitFrameReport,
  UnitFrameAccountList,
  UnitFrameJournalList;

type
  { TFormGeneralLedger }

  TFormGeneralLedger = class(TGForm)
    BtnDesignLayout: TSpeedButton;
    BtnPreview: TGButton;
    BtnSave: TGButton;
    Datasource: TDatasource;
    FrameReportCommon: TFRameReport;
    AccountList: TFrameAccountList;
    EditPeriod: TGPeriodEdit;
    EditReconcilied: TGCheckBox;
    JournalList: TFrameJournalList;
    PanelBottom: TGPanel;
    Queryaccount: Tstringfield;
    Queryaccountname: Tstringfield;
    Queryamount: Tfloatfield;
    Queryjournal: Tstringfield;
    QueryMatched: TFloatField;
    Querymovedate: Tdatefield;
    QueryMoveDateFormatted: TStringField;
    Querymovetext: Tstringfield;
    Queryreconciliationstring: Tstringfield;
    ReportQueryGL: TfrDBDataSet;
    Query: TGQuery;
    procedure BtnJournalsClick(Sender: TObject);
    procedure BtnPreviewClick(Sender: TObject);
    procedure Btnsaveclick(Sender: TObject);
    procedure EditAccountsButtonClick(Sender: TObject);
    procedure Editaccountschange(Sender: TObject);
    procedure EditDefinitionButtonClick(Sender: TObject);
    procedure EditDefinitionChange(Sender: TObject);
    procedure EditJournalsButtonClick(Sender: TObject);
    procedure Editjournalschange(Sender: TObject);
    procedure EditLayoutButtonClick(Sender: TObject);
    procedure EditParameterChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure Formclosequery(Sender: TObject; var Canclose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure QueryCalcFields(Dataset: Tdataset);
    procedure ReportGetValue(const ParName: string; var ParValue: variant);
  private
    procedure Checkdefinitionsaved;
    procedure OpenQuery(const aWhereClause, aLimitClause: string);
    procedure ReadDefinition;
    procedure Writedefinition(const Definitionname, Layoutname: string);
    { private declarations }
  public
    class procedure Launch;
  end;

var
  FormGeneralLedger: TFormGeneralLedger;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  UnitDataModule,
  UnitCompany,
  UnitReportDefinitions,
  UnitAccountingReports,
  UnitReportDefinitionsBase;

///////////////////////////////////////////////////////////////////////////////////////////////////
//                                                                                               //
//    Prepare and get data for the report                                                        //
//                                                                                               //
///////////////////////////////////////////////////////////////////////////////////////////////////


//-------------------------------------------------------------------------------
//  Open the query either for actual report or for preview during design
//-------------------------------------------------------------------------------
procedure TFormGeneralLedger.OpenQuery(const aWhereClause, aLimitClause: string);

begin
  Query.Select(
    'SELECT AC.Account, AC.Name AS AccountName, M.MoveDate,            ' + //-
    '        J.Code as Journal, M.MoveText,ML.Amount/                  ' + //-
            IntToStr(DecimalMultiplicator) + ' as Amount,              ' + //-
    '       RE.ReconciliationString,BSML.Id/BSML.Id as Matched         ' + //-
    'FROM Moves M                                                      ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id                     ' + //-
    'INNER JOIN Journals J ON J.Id = M.JournalId                       ' + //-
    'INNER JOIN Accounts AC ON AC.Id=ML.AccountId                      ' + //-
    'LEFT JOIN Reconciliations RE ON RE.MoveLineId=ML.Id               ' + //-
    'LEFT JOIN BankStatementsMoveLines BSML ON BSML.MoveLineId=ML.Id   ' + //-
    aWhereClause + '                                                   ' + //-
    ' ORDER BY AC.Account, M.MoveDate, ML.MoveNumber ' + aLimitClause);
end;

//-------------------------------------------------------------------------------
//  Build the SQL query and preview the report
//-------------------------------------------------------------------------------
procedure TFormGeneralLedger.BtnPreviewClick(Sender: TObject);

var
  Sql, WhereClause: string;
  AccountRoot: string;
  I: integer;
  StartDate, EndDate: TDateTime;

begin
  EditPeriod.Validate;
  TFormCompany.OpenQuery;

  WhereClause := '';
  FrameReportCommon.SelectionValue := '';

  // start date
  if EditPeriod.StartText <> '' then
  begin
    StartDate := EditPeriod.StartDate;
    WhereClause := AddWhereClause(WhereClause, 'M.MoveDate >= ' + DateSql(StartDate));
    FrameReportCommon.SelectionValue :=
      TranslateText('TFrameStartEndDates', 'From') + ' ' + DateToStr(StartDate);
  end;

  // end date
  if EditPeriod.EndText <> '' then
  begin
    EndDate := EditPeriod.EndDate;
    WhereClause := AddWhereClause(WhereClause, 'M.MoveDate <= ' + DateSql(EndDate));
    FrameReportCommon.SelectionValue :=
      FrameReportCommon.SelectionValue + ' ' +
      TranslateText('TFrameStartEndDates', 'To') + ' ' + DateToStr(EndDate);
  end;

  // accounts
  Sql := '';
  for I := 0 to AccountList.Items.Count - 1 do
  begin
    AccountRoot := AccountList.Items[I];
    if Sql <> '' then
      Sql := Sql + ' OR ';
    Sql := Sql + 'AC.Account LIKE ' + QuotedStr(AccountRoot + '%') + ' ';
  end;

  if Sql <> '' then
  begin
    WhereClause := AddWhereClause(WhereClause, '( ' + Sql + ' ) ');
    FrameReportCommon.SelectionValue :=
      FrameReportCommon.SelectionValue + ' ' +
      TranslateText('TFrameAccountList', 'EditAccounts.Caption', 'Accounts') +
      ' ' + AccountList.EditAccounts.Text;
  end;

  // journals
  Sql := '';
  for I := 0 to JournalList.Items.Count - 1 do
  begin
    if Sql <> '' then
      Sql := Sql + ' OR ';
    Sql := Sql + 'J.Code = ' + QuotedStr(JournalList.Items[I]) + ' ';
  end;
  if Sql <> '' then
  begin
    WhereClause := AddWhereClause(WhereClause, '( ' + Sql + ' ) ');
    FrameReportCommon.SelectionValue :=
      FrameReportCommon.SelectionValue + ' ' +
      TranslateText('TFrameJournalList', 'EditJournals.Caption', 'Journals') +
      ' ' + JournalList.EditJournals.Text;
  end;

  // reconcilied
  if EditReconcilied.State = cbChecked then
  begin
    WhereClause := AddWhereClause(WhereClause,
      'RE.ReconciliationString is not NULL AND AC.Reconciliation=1');
    FrameReportCommon.SelectionValue :=
      FrameReportCommon.SelectionValue + ' ' +
      TranslateText('TFormGeneralLedger', 'ReconciliedOnly', 'ReconciliedOnly');
  end;

  // unreconcilied
  if EditReconcilied.State = cbUnchecked then
  begin
    WhereClause := AddWhereClause(WhereClause,
      'RE.ReconciliationString is NULL AND AC.Reconciliation=1');
    FrameReportCommon.SelectionValue :=
      FrameReportCommon.SelectionValue + ' ' +
      TranslateText('TFormGeneralLedger', 'UnReconciliedOnly', 'UnReconciliedOnly');
  end;

  WhereClause += GetANouveauToExclude(EditPeriod.StartDate, EditPeriod.EndDate);

  if FrameReportCommon.SelectionValue <> '' then
    FrameReportCommon.SelectionValue :=
      TranslateText('TFrameReport', 'Selection') + ' ' +
      FrameReportCommon.SelectionValue;

  OpenQuery(WhereClause, '');

  if Query.EOF then
  begin
    ErrorMessage('NoDataFound', [], '');
    exit;
  end;

  FrameReportCommon.Preview;
end;

//----------------------------------------------------------------------------------------
//  Get variables, used here for translations
//----------------------------------------------------------------------------------------
procedure TFormGeneralLedger.ReportGetValue(const ParName: string;
  var ParValue: variant);

begin
  FrameReportCommon.GetCommonVariableReport(ParName, ParValue);
  if ParName = 'Title' then
    ParValue := TranslateText(ClassName, 'Caption')
  else if ParName = 'DateHeader' then
    ParValue := TranslateText(ClassName, 'Date')
  else if ParName = 'JournalHeader' then
    ParValue := TranslateText(ClassName, 'Journal.Header', 'Journal')
  else if ParName = 'TextHeader' then
    ParValue := TranslateText(ClassName, 'Text.Header', 'Text')
  else if ParName = 'DebitHeader' then
    ParValue := TranslateText(ClassName, 'Debit.Header', 'Debit')
  else if ParName = 'CreditHeader' then
    ParValue := TranslateText(ClassName, 'Credit.Header', 'Credit')
  else if ParName = 'ReconciliationHeader' then
    ParValue := TranslateText(ClassName, 'Reconciliation.Header', 'Rec.');
end;

///////////////////////////////////////////////////////////////////////////////////////////////////
//                                                                                               //
//    Methods to read and write parameters and/or controls specific to this form and/or report   //
//                                                                                               //
///////////////////////////////////////////////////////////////////////////////////////////////////

//-----------------------------------------------------------------------------
//  Save Definition and Layout
//-----------------------------------------------------------------------------
procedure TFormGeneralLedger.BtnSaveClick(Sender: TObject);

var
  DefinitionName: string;

begin
  FrameReportCommon.ValidateLayout;
  EditPeriod.Validate;
  DefinitionName := InputDefinitionName(FrameReportCommon.EditDefinition.Text);
  if DefinitionName = '' then
    exit;

  try
    // save the definition to database
    WriteDefinition(DefinitionName, FrameReportCommon.EditLayout.Text);
    DataModule1.Db.Commit;
    BtnSave.Enabled := False;
  except
    DataModule1.Db.Rollback;
    raise;
  end;
end;

//------------------------------------------------------------------------------
//  Clicked button to select an account list
//------------------------------------------------------------------------------
procedure TFormGeneralLedger.EditAccountsButtonClick(Sender: TObject);
begin
  AccountList.EditAccountsButtonClick(Sender);
end;

//------------------------------------------------------------------------------
//  Accounts list was changed
//------------------------------------------------------------------------------
procedure TFormGeneralLedger.EditAccountsChange(Sender: TObject);

begin
  AccountList.EditAccountsChange(Sender);
  EditParameterChange(Sender);
end;

//----------------------------------------------------------------------------
//  Select a definition and display values
//----------------------------------------------------------------------------
procedure TFormGeneralLedger.EditDefinitionButtonClick(Sender: TObject);

begin
  // Check if changes are saved
  if BtnSave.Enabled and FrameReportCommon.SaveDefinitionConfirmation then
    exit;
  FrameReportCommon.BtnSelectDefinitionClick(Sender);
  ReadDefinition;
end;

//----------------------------------------------------------------------------------
//   A new definition is typed in the edit
//----------------------------------------------------------------------------------
procedure TFormGeneralLedger.Editdefinitionchange(Sender: TObject);

begin
  EditParameterChange(Sender);
end;

procedure TFormGeneralLedger.EditJournalsButtonClick(Sender: TObject);
begin
  JournalList.EditJournalsButtonClick(Sender);
end;

procedure TFormGeneralLedger.Editjournalschange(Sender: TObject);
begin
  EditParameterChange(Sender);
end;

//----------------------------------------------------------------------------------------
//  Select an other layout
//----------------------------------------------------------------------------------------
procedure TFormGeneralLedger.EditLayoutButtonClick(Sender: TObject);

var
  OldId: TId;

begin
  // to allow preview
  TFormCompany.OpenQuery;
  OpenQuery('', ' LIMIT 100');

  // Select a layout
  OldId := Framereportcommon.EditLayout.Id;
  Framereportcommon.Btnselectlayoutclick(Sender);
  BtnSave.Enabled := OldId <> Framereportcommon.EditLayout.Id;
end;


//----------------------------------------------------------------------------------
//   Something is changed in a parameter
//----------------------------------------------------------------------------------
procedure TFormGeneralLedger.EditParameterChange(Sender: TObject);

begin
  if Assigned(BtnSave) then
    BtnSave.Enabled := True;
end;

//----------------------------------------------------------------------------------------------------
// Create form
//----------------------------------------------------------------------------------------------------
procedure TFormGeneralLedger.FormCreate(Sender: TObject);

begin
  AccountList.EditAccounts.OnChange := @EditAccountsChange;
  JournalList.EditJournals.OnChange := @EditJournalsChange;
end;

//----------------------------------------------------------------------------------------------------
// This computed field is defined because LazReport can't display dates formatted in current format
//----------------------------------------------------------------------------------------------------
procedure TFormGeneralLedger.Querycalcfields(Dataset: Tdataset);

begin
  Dataset.FieldByName('MoveDateFormatted').AsString :=
    DateToStr(Dataset.FieldByName('MoveDate').Value);
end;

//-------------------------------------------------------------------------------------
// Read values for the current definition
//-------------------------------------------------------------------------------------

procedure TFormGeneralLedger.ReadDefinition;

begin
  // read specific data from database
  EditPeriod.StartText := LangIndepStrToSymbolicDate(
    FrameReportCommon.ReadDefinitionItem(FrameReportCommon.EditDefinition.Id,
    'StartDate'));
  EditPeriod.EndText := LangIndepStrToSymbolicDate(
    FrameReportCommon.ReadDefinitionItem(FrameReportCommon.EditDefinition.Id,
    'EndDate'));
  AccountList.ReadCodes(FrameReportCommon.ReadDefinitionItem(
    FrameReportCommon.EditDefinition.Id, 'Accounts'));
  JournalList.ReadCodes(FrameReportCommon.ReadDefinitionItem(
    FrameReportCommon.EditDefinition.Id, 'Journals'));
  EditReconcilied.State := StrToCheckBoxState(
    FrameReportCommon.ReadDefinitionItem(FrameReportCommon.EditDefinition.Id,
    'Reconcilied'));
  FrameReportCommon.ReadLayoutFromDefinition;
  BtnSave.Enabled := False;
end;

//-------------------------------------------------------------------------------------
// write the current definition to the database
//-------------------------------------------------------------------------------------
procedure TFormGeneralLedger.WriteDefinition(const DefinitionName, LayoutName: string);

var
  Id: TId;

begin
  Id := FrameReportCommon.WriteDefinition(DefinitionName);
  FrameReportCommon.WriteDefinitionItem(Id, DefinitionName, 0,
    ItemType_Header, 'StartDate', LangIndepSymbolicDateToStr(EditPeriod.StartText));
  FrameReportCommon.WriteDefinitionItem(Id, DefinitionName, 0,
    ItemType_Header, 'EndDate', LangIndepSymbolicDateToStr(EditPeriod.EndText));
  FrameReportCommon.WriteDefinitionItem(Id, DefinitionName, 0,
    ItemType_Header, 'Accounts', AccountList.EditAccounts.Text);
  FrameReportCommon.WriteDefinitionItem(Id, DefinitionName, 0,
    ItemType_Header, 'Journals', JournalList.CodesAsString);
  FrameReportCommon.WriteDefinitionItem(Id, DefinitionName, 0,
    ItemType_Header, 'Reconcilied', IntToStr(Ord(EditReconcilied.State)));
  FrameReportCommon.EditDefinition.Id := Id;
  FrameReportCommon.EditDefinition.Text := DefinitionName;
  BtnSave.Enabled := False;
end;

//------------------------------------------------------------------------------------------------
//   Check changes to save before closing or loading or reading new parameters
//------------------------------------------------------------------------------------------------
procedure TFormGeneralLedger.CheckDefinitionSaved;

begin
  if BtnSave.Enabled and FrameReportCommon.SaveDefinitionConfirmation then
    BtnSaveClick(nil);
end;

//------------------------------------------------------------------------------------------------
//   Select journals
//------------------------------------------------------------------------------------------------
procedure TFormGeneralLedger.Btnjournalsclick(Sender: TObject);

begin
  JournalList.EditJournalsButtonClick(Sender);
end;

//------------------------------------------------------------------------------------------------
//   Close the form and save position
//------------------------------------------------------------------------------------------------
procedure TFormGeneralLedger.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  InifileParam.WriteString(CurrentConfiguration,
    FrameReportCommon.ReportType + ' Definition', FrameReportCommon.EditDefinition.Text);
end;

//------------------------------------------------------------------------------------------------
//   Request a confirmation to close the form
//------------------------------------------------------------------------------------------------
procedure TFormGeneralLedger.Formclosequery(Sender: TObject; var Canclose: boolean);

begin
  CheckDefinitionSaved;
end;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure TFormGeneralLedger.Launch;

begin
  if FormGeneralLedger = nil then
  begin
    Application.CreateForm(TFormGeneralLedger, FormGeneralLedger);
    try
      // init frame and report
      FormGeneralLedger.FrameReportCommon.Report.OnGetValue :=
        @FormGeneralLedger.ReportGetValue;
      FormGeneralLedger.FrameReportCommon.Report.Dataset :=
        FormGeneralLedger.ReportQueryGL;
      FormGeneralLedger.FrameReportCommon.Report.DataType := dtDataSet;
    except
      FormGeneralLedger.Free;
      FormGeneralLedger := nil;
      raise;
    end;
  end;

  FormGeneralLedger.FrameReportCommon.InitDefinitionsAndLayouts('GeneralLedger');
  FormGeneralLedger.FrameReportCommon.OnChange :=
    @FormGeneralLedger.EditParameterChange;
  FormGeneralLedger.ReadDefinition;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormGeneralLedger)
  else
    FormGeneralLedger.ShowModal;
end;

end.
