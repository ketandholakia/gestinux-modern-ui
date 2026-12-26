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

unit UnitJournalReport;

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
  LR_Class,
  LR_DBSet,
  LR_Desgn,
  GCommon,
  GDbConnection,
  GDbConnectionBase,
  GEdit,
  GButton,
  GForm,
  GDateEdit,
  GPanel,
  UnitFrameReport,
  UnitFrameAccountList,
  UnitFrameJournalList;

type
  { TFormJournalReport }

  TFormJournalReport = class(TGForm)
    BtnPreview: TGButton;
    BtnSave: TGButton;
    Datasource: TDatasource;
    EditPeriod: TGPeriodEdit;
    AccountList: TFrameAccountList;
    JournalList: TFrameJournalList;
    PanelEntry: TGPanel;
    PanelBottom: TGPanel;
    Queryaccount: Tstringfield;
    Queryaccountname: Tstringfield;
    Queryamount: Tfloatfield;
    QueryAmountCredit: TCurrencyField;
    QueryAmountDebit: TCurrencyField;
    Queryjournal: Tstringfield;
    Queryjournalname: Tstringfield;
    Querymovedate: Tdatefield;
    Querymovedateformatted1: Tstringfield;
    Querymovetext: Tstringfield;
    Queryreconciliationstring: Tstringfield;
    FrameReportCommon: TFrameReport;
    ReportQuery: TfrDBDataSet;
    Query: TGQuery;
    procedure BtnJournalsClick(Sender: TObject);
    procedure BtnPreviewClick(Sender: TObject);
    procedure Btnsaveclick(Sender: TObject);
    procedure Btnselectdefinitionclick(Sender: TObject);
    procedure EditAccountsButtonClick(Sender: TObject);
    procedure Editaccountschange(Sender: TObject);
    procedure EditDefinitionButtonClick(Sender: TObject);
    procedure EditJournalsButtonClick(Sender: TObject);
    procedure Editjournalschange(Sender: TObject);
    procedure EditLayoutButtonClick(Sender: TObject);
    procedure EditParameterChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var Canclose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure QueryCalcFields(Dataset: Tdataset);
    procedure ReportGetValue(const ParName: string; var ParValue: variant);
  private
    procedure Checkdefinitionsaved;
    procedure Displayspecificdefinitionitem(const Itemname: string;
      const Itemtype: integer; const Itemvalue: string);
    procedure ExportDefinitionItems(var F: Textfile);
    procedure OpenQuery(const aWhereClause, aLimitClause: string);
    procedure ReadDefinition;
    procedure Writedefinition(const Definitionname, Layoutname: string);
    { private declarations }
  public
    { public declarations }
    class procedure Launch;
  end;

var
  FormJournalReport: TFormJournalReport;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  UnitDataModule,
  UnitCompany,
  UnitReportDefinitions,
  UnitReportDefinitionsBase;

///////////////////////////////////////////////////////////////////////////////////////////////////
//                                                                                               //
//    Prepare and get data for the report                                                        //
//                                                                                               //
///////////////////////////////////////////////////////////////////////////////////////////////////

//-------------------------------------------------------------------------------
//  Open the query either for actual report or for preview during design
//-------------------------------------------------------------------------------
procedure TFormJournalReport.OpenQuery(const aWhereClause, aLimitClause: string);

begin
  Query.Select(
    'SELECT J.Code as Journal, J.Name AS JournalName, AC.Account,    ' + //-
    '       AC.Name AS AccountName, M.MoveDate, M.MoveText,          ' + //-
    'ML.Amount/' + IntToStr(DecimalMultiplicator) + '                ' + //-
    ' as Amount, RE.ReconciliationString                             ' + //-
    'FROM Moves M ' + 'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id ' + //-
    'INNER JOIN Accounts AC ON AC.Id=ML.AccountId                    ' + //-
    'INNER JOIN Journals J ON J.Id = M.JournalId                     ' + //-
    'LEFT JOIN Reconciliations RE ON RE.MoveLineId=ML.Id             ' + //-
    aWhereClause + '                                                 ' + //-
    'ORDER BY J.Code, M.MoveDate, M.Id ' + aLimitClause);
end;
//-------------------------------------------------------------------------------
//  Build the SQL query and preview the report
//-------------------------------------------------------------------------------
procedure TFormJournalReport.BtnPreviewClick(Sender: TObject);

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
    Sql := Sql + 'AC.Account LIKE ''' + AccountRoot + '%'' ';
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
      ' ' + JournalList.Editjournals.Text;
  end;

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
procedure TFormJournalReport.ReportGetValue(const ParName: string;
  var ParValue: variant);

begin
  FrameReportCommon.GetCommonVariableReport(ParName, ParValue);
  if ParName = 'Title' then
    ParValue := TranslateText(ClassName, 'Caption')
  else if ParName = 'DateHeader' then
    ParValue := TranslateText(ClassName, 'Date.Header', 'Date')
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

//-------------------------------------------------------------------------------
//  Save Definition and Layout
//-------------------------------------------------------------------------------
procedure TFormJournalReport.Btnsaveclick(Sender: TObject);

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

procedure TFormJournalReport.Btnselectdefinitionclick(Sender: TObject);

begin
  // Check if changes are saved
  if BtnSave.Enabled then
    if ConfirmationMessage('CancelDefinitionChanges', [], HelpPage) <> mrYes then
      exit;
  Framereportcommon.BtnSelectDefinitionClick(Sender);
end;

procedure TFormJournalReport.EditAccountsButtonClick(Sender: TObject);
begin
  AccountList.EditAccountsButtonClick(Sender);
end;

procedure TFormJournalReport.Editaccountschange(Sender: TObject);

begin
  Accountlist.Editaccountschange(Sender);
  EditParameterChange(Sender);
end;

procedure TFormJournalReport.EditDefinitionButtonClick(Sender: TObject);

begin
  FrameReportCommon.BtnSelectDefinitionClick(Sender);
  ReadDefinition;
end;

procedure TFormJournalReport.EditJournalsButtonClick(Sender: TObject);
begin
  JournalList.EditJournalsButtonClick(Sender);
end;

procedure TFormJournalReport.Editjournalschange(Sender: TObject);
begin
  EditParameterChange(Sender);
end;

procedure TFormJournalReport.EditLayoutButtonClick(Sender: TObject);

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
procedure TFormJournalReport.EditParameterChange(Sender: TObject);

begin
  BtnSave.Enabled := True;
end;

//------------------------------------------------------------------------------------------------
//   Exports the specific part of the definition
//------------------------------------------------------------------------------------------------
procedure TFormJournalReport.ExportDefinitionItems(var F: Textfile);

var
  HeaderCode: string;

begin
  // specific data
  HeaderCode := AnsiQuotedStr(IntToStr(Ord(ItemType_Header)), DoubleQuote);

  Writeln(F, AnsiQuotedStr('StartDate', DoubleQuote) + ',' + HeaderCode +
    ',' + AnsiQuotedStr(LangIndepSymbolicDateToStr(EditPeriod.StartText), DoubleQuote));

  Writeln(F, AnsiQuotedStr('EndDate', DoubleQuote) + ',' + HeaderCode +
    ',' + AnsiQuotedStr(LangIndepSymbolicDateToStr(EditPeriod.EndText), DoubleQuote));

  Writeln(F, AnsiQuotedStr('Accounts', DoubleQuote) + ',' + HeaderCode +
    ',' + AnsiQuotedStr(AccountList.CodesAsString, DoubleQuote));

  Writeln(F, AnsiQuotedStr('Journals', DoubleQuote) + ',' + HeaderCode +
    ',' + AnsiQuotedStr(JournalList.CodesAsString, DoubleQuote));

end;

procedure TFormJournalReport.FormCreate(Sender: TObject);

begin
  // bug with frames  in Lazarus 0.9.30 (assignments are not read from dfm)
  AccountList.EditAccounts.OnChange := @EditAccountsChange;
  JournalList.EditJournals.OnChange := @EditJournalsChange;
end;

//----------------------------------------------------------------------------------------------------
// This computed field is defined because LazReport can't display dates formatted in current format
//----------------------------------------------------------------------------------------------------
procedure TFormJournalReport.QueryCalcFields(Dataset: Tdataset);

begin
  Dataset.FieldByName('MoveDateFormatted').AsString :=
    DateToStr(Dataset.FieldByName('MoveDate').Value);
  if Dataset.FieldByName('Amount').Value > 0 then
  begin
    Dataset.FieldByName('AmountDebit').Value := Dataset.FieldByName('Amount').Value;
    Dataset.FieldByName('AmountCredit').Value := 0;
  end
  else
  begin
    Dataset.FieldByName('AmountDebit').Value := 0;
    Dataset.FieldByName('AmountCredit').Value := -Dataset.FieldByName('Amount').Value;
  end;
end;

//-------------------------------------------------------------------------------------
// Read values for the current definition
//-------------------------------------------------------------------------------------

procedure TFormJournalReport.ReadDefinition;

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
  FrameReportCommon.ReadLayoutFromDefinition;
  BtnSave.Enabled := False;
end;

//-------------------------------------------------------------------------------------
// write the current definition to the database
//-------------------------------------------------------------------------------------
procedure TFormJournalReport.Writedefinition(const Definitionname,
  Layoutname: string);

var
  Id: TId;

begin
  Id := FrameReportCommon.WriteDefinition(DefinitionName);
  FrameReportCommon.WriteDefinitionItem(Id, DefinitionName, 0,
    ItemType_Header, 'StartDate', LangIndepSymbolicDateToStr(EditPeriod.StartText));
  FrameReportCommon.WriteDefinitionItem(Id, DefinitionName, 0,
    ItemType_Header, 'EndDate', LangIndepSymbolicDateToStr(EditPeriod.EndText));
  FrameReportCommon.WriteDefinitionItem(Id, DefinitionName, 0,
    ItemType_Header, 'Accounts', AccountList.CodesAsString);
  FrameReportCommon.WriteDefinitionItem(Id, DefinitionName, 0,
    ItemType_Header, 'Journals', JournalList.CodesAsString);
  FrameReportCommon.EditDefinition.Id := Id;
  FrameReportCommon.EditDefinition.Text := DefinitionName;
  BtnSave.Enabled := False;
end;

//------------------------------------------------------------------------------------------------
//   Check changes to save before closing or loading or reading new parameters
//------------------------------------------------------------------------------------------------
procedure TFormJournalReport.Checkdefinitionsaved;

begin
  if BtnSave.Enabled and FrameReportCommon.SaveDefinitionConfirmation then
    BtnSaveClick(nil);
end;

//------------------------------------------------------------------------------------------------
//  display a definition item for specific items
//------------------------------------------------------------------------------------------------
procedure TFormJournalReport.Displayspecificdefinitionitem(
  const Itemname: string; const Itemtype: integer; const Itemvalue: string);

begin
  if ItemType = ItemType_Header then
  begin
    if ItemName = 'StartDate' then
      EditPeriod.StartText := LangIndepStrToSymbolicDate(ItemValue)
    else if ItemName = 'EndDate' then
      EditPeriod.EndText := LangIndepStrToSymbolicDate(ItemValue)
    else if ItemName = 'Accounts' then
      AccountList.ReadCodes(ItemValue)
    else if ItemName = 'Journals' then
      JournalList.ReadCodes(ItemValue);
  end;
end;

procedure TFormJournalReport.BtnJournalsClick(Sender: TObject);
begin
  JournalList.EditJournalsButtonClick(Sender);
end;

//------------------------------------------------------------------------------------------------
//   Close the form and save position
//------------------------------------------------------------------------------------------------
procedure TFormJournalReport.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  InifileParam.WriteString(CurrentConfiguration,
    FrameReportCommon.ReportType + ' Definition', FrameReportCommon.EditDefinition.Text);
end;

//------------------------------------------------------------------------------------------------
//   Request a confirmation to close the form
//------------------------------------------------------------------------------------------------
procedure TFormJournalReport.FormCloseQuery(Sender: TObject; var Canclose: boolean);

begin
  CheckDefinitionSaved;
end;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure TFormJournalReport.Launch;

begin
  if FormJournalReport = nil then
  begin
    Application.CreateForm(TFormJournalReport, FormJournalReport);
    try
      // init frame and report
      FormJournalReport.FrameReportCommon.Report.OnGetValue :=
        @FormJournalReport.ReportGetValue;
      FormJournalReport.FrameReportCommon.Report.Dataset :=
        FormJournalReport.ReportQuery;
      FormJournalReport.FrameReportCommon.Report.DataType := dtDataSet;
    except
      FormJournalReport.Free;
      FormJournalReport := nil;
      raise;
    end;
  end;

  FormJournalReport.FrameReportCommon.InitDefinitionsAndLayouts('Journal');
  FormJournalReport.ReadDefinition;

  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormJournalReport)
  else
    FormJournalReport.ShowModal;
end;

end.
