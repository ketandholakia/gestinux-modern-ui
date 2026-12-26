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

unit UnitBalance;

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
  ExtCtrls,
  LR_Class,
  LR_DBSet,
  LR_Desgn,
  GDbConnection,
  GDbConnectionBase,
  GEdit,
  GCheckBox,
  GSpinEdit,
  GButton,
  GForm,
  GDateEdit,
  GCommon,
  GPanel,
  UnitFrameReport,
  UnitFrameAccountList;

type
  { TFormBalance }

  TFormBalance = class(TGForm)
    BtnPreview: TGButton;
    BtnSave: TGButton;
    DataSource: TDataSource;
    EditPeriod: TGPeriodEdit;
    AccountList: TFrameAccountList;
    EditRootLength: TGSpinEdit;
    EditUnbalancedOnly: TGCheckBox;
    PanelEntry: TGPanel;
    PanelBottom: TGPanel;
    Queryaccount: Tstringfield;
    Queryaccountname: Tstringfield;
    Queryamount: Tfloatfield;
    QueryAmountCredit: TCurrencyField;
    QueryAmountDebit: TCurrencyField;
    FrameReportCommon: TFrameReport;
    ReportQuery: TfrDBDataSet;
    Query: TGQuery;
    procedure BtnPreviewClick(Sender: TObject);
    procedure Btnsaveclick(Sender: TObject);
    procedure Btnselectdefinitionclick(Sender: TObject);
    procedure Btnselectlayoutclick(Sender: TObject);
    procedure EditAccountsButtonClick(Sender: TObject);
    procedure Editaccountschange(Sender: TObject);
    procedure EditDefinitionButtonClick(Sender: TObject);
    procedure EditLayoutButtonClick(Sender: TObject);
    procedure EditParameterChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormClosequery(Sender: TObject; var Canclose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure Formkeydown(Sender: TObject; var Key: word; Shift: Tshiftstate);
    procedure Querycalcfields(Dataset: Tdataset);
    procedure ReportGetValue(const ParName: string; var ParValue: variant);
  private
    procedure Checkdefinitionsaved;
    procedure Displayspecificdefinitionitem(const Itemname: string;
      const Itemtype: integer; const Itemvalue: string);
    procedure Exportdefinitionitems(var F: Textfile);
    function Getmaxaccountlength: integer;
    procedure OpenQuery(const aWhereClause: string; const aAccountField: string;
      const aUnbalanced: boolean);
    procedure ReadDefinition;
    procedure Writedefinition(const Definitionname, Layoutname: string);
  public
    class procedure Launch;
  end;

var
  FormBalance: TFormBalance;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  UnitDataModule,
  UnitCompany,
  UnitReportDefinitionsBase,
  UnitReportDefinitions,
  UnitAccountingReports;

///////////////////////////////////////////////////////////////////////////////////////////////////
//                                                                                               //
//    Prepare and get data for the report                                                        //
//                                                                                               //
///////////////////////////////////////////////////////////////////////////////////////////////////

//-------------------------------------------------------------------------------
//  Open the query either for actual report or for preview during design
//-------------------------------------------------------------------------------
procedure TFormBalance.OpenQuery(const aWhereClause: string;
  const aAccountField: string; const aUnbalanced: boolean);

var
  Sql: string;

begin
  Sql := 'SELECT ' + aAccountField + 'AS Account,                      ' + //-
         'COALESCE(AC2.Name,' + QuotedStr(StringOfChar('.', 100)) + ') ' + //-
         '                                              AS AccountName,' + //-
         'SUM(ML.Amount/' + IntToStr(DecimalMultiplicator) + ')        ' + //-
         '                                                   AS Amount ' + //-
         'FROM Moves M                                                 ' + //-
         'INNER JOIN MoveLines ML ON ML.MoveNumber=M.Id                ' + //-
         'INNER JOIN Accounts AC1 ON AC1.Id=ML.AccountId               ' + //-
         'LEFT JOIN Accounts AC2 ON AC2.Account=' + aAccountField + '  ' + //-
         aWhereClause + '                                              ' + //-
         'GROUP BY ' + aAccountField + ', AC2.Name ';
  if aUnbalanced then
    Sql += 'HAVING SUM(ML.Amount) <> 0 ';
  Sql += 'ORDER BY ' + aAccountField ;
  Query.Select(Sql);
end;

//-------------------------------------------------------------------------------
//  Build the SQL query and preview the report
//-------------------------------------------------------------------------------
procedure TFormBalance.BtnPreviewClick(Sender: TObject);

var
  Sql, WhereClause: string;
  List: TStringList;
  AccountRoot: string;
  I: integer;
  AccountField: string;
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
      FrameReportCommon.SelectionValue + ' ' + TranslateText('TFrameStartEndDates', 'To') +
      ' ' + DateToStr(EndDate);
  end;
  // accounts
  if AccountList.EditAccounts.Text <> '' then
  begin
    Sql := '';
    List := TStringList.Create;
    try
      List.CommaText := AccountList.EditAccounts.Text;
      for I := 0 to List.Count - 1 do
      begin
        AccountRoot := List[I];
        if Sql <> '' then
          Sql := Sql + ' OR ';
        Sql := Sql + 'AC1.Account LIKE ''' + AccountRoot + '%'' ';
      end;
    finally
      List.Free;
    end;
    WhereClause := AddWhereClause(WhereClause, '( ' + Sql + ' ) ');
    FrameReportCommon.SelectionValue :=
      FrameReportCommon.SelectionValue + ' ' +
      TranslateText('TFrameAccountList', 'EditAccounts.Caption', 'Accounts') +
      ' ' + AccountList.EditAccounts.Text;
  end;

  WhereClause += GetANouveauToExclude(EditPeriod.StartDate, EditPeriod.EndDate);

  if FrameReportCommon.SelectionValue <> '' then
    FrameReportCommon.SelectionValue :=
      TranslateText('TFrameReport', 'Selection') + ' ' + FrameReportCommon.SelectionValue;

  AccountField := 'substring(AC1.Account,1,' + IntToStr(EditRootLength.Value) + ')';

  OpenQuery(WhereClause, AccountField, EditUnbalancedOnly.Checked);
  if Query.EOF then
  begin
    ErrorMessage('NoDataFound', []);
    exit;
  end;

  FrameReportCommon.Preview;
end;

//----------------------------------------------------------------------------------------
//  Get variables, used here for translations
//----------------------------------------------------------------------------------------
procedure TFormBalance.ReportGetValue(const ParName: string; var ParValue: variant);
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
procedure TFormBalance.BtnSaveclick(Sender: TObject);

var
  DefinitionName: string;

begin
  FrameReportCommon.ValidateLayout;
  EditPeriod.Validate;
  DefinitionName := InputDefinitionName(FrameReportCommon.EditDefinition.Text);
  if DefinitionName = '' then
    exit;
  try
    // save the new definition
    WriteDefinition(DefinitionName, FrameReportCommon.EditLayout.Text);
    DataModule1.Db.Commit;
    BtnSave.Enabled := False;
  except
    DataModule1.Db.Rollback;
    raise;
  end;
end;

procedure TFormBalance.Btnselectdefinitionclick(Sender: TObject);

begin
  // Check if changes are saved
  if BtnSave.Enabled then
    if ConfirmationMessage('CancelDefinitionChanges', [], HelpPage) <> mrYes then
      exit;
  Framereportcommon.BtnSelectDefinitionClick(Sender);
end;

procedure TFormBalance.Btnselectlayoutclick(Sender: TObject);
begin
  Framereportcommon.Btnselectlayoutclick(Sender);
  BtnSave.Enabled := False;
end;

procedure TFormBalance.EditAccountsButtonClick(Sender: TObject);
begin
  AccountList.EditAccountsButtonClick(Sender);
end;

procedure TFormBalance.Editaccountschange(Sender: TObject);

begin
  Accountlist.EditAccountsChange(Sender);
  EditParameterChange(Sender);
end;

procedure TFormBalance.EditDefinitionButtonClick(Sender: TObject);

begin
  FrameReportCommon.BtnSelectDefinitionClick(Sender);
  ReadDefinition;
end;

procedure TFormBalance.EditLayoutButtonClick(Sender: TObject);

var
  OldId: TId;

begin
  // to allow preview
  TFormCompany.OpenQuery;
  OpenQuery('', 'substring(AC2.Account,1,2)', False);

  // Select a layout
  OldId := Framereportcommon.EditLayout.Id;
  Framereportcommon.Btnselectlayoutclick(Sender);
  BtnSave.Enabled := OldId <> Framereportcommon.EditLayout.Id;
end;

//----------------------------------------------------------------------------------
//   Something is changed in EditLayout.text
//----------------------------------------------------------------------------------
procedure TFormBalance.EditParameterChange(Sender: TObject);

begin
  BtnSave.Enabled := True;
end;

//------------------------------------------------------------------------------------------------
//   Exports the specific part of the definition
//------------------------------------------------------------------------------------------------
procedure TFormBalance.ExportDefinitionItems(var F: TextFile);

var
  HeaderCode: string;

begin
  // specific data
  HeaderCode := AnsiQuotedStr(IntToStr(Ord(ItemType_Header)), DoubleQuote);

  Writeln(F, AnsiQuotedStr('StartDate', DoubleQuote) + ',' + HeaderCode + ',' +
    AnsiQuotedStr(LangIndepSymbolicDateToStr(EditPeriod.StartText),
    DoubleQuote));

  Writeln(F, AnsiQuotedStr('EndDate', DoubleQuote) + ',' +
    HeaderCode + ',' + AnsiQuotedStr(
    LangIndepSymbolicDateToStr(EditPeriod.EndText), DoubleQuote));

  Writeln(F, AnsiQuotedStr('Accounts', DoubleQuote) + ',' +
    HeaderCode + ',' + AnsiQuotedStr(AccountList.EditAccounts.Text,
    DoubleQuote));

  Writeln(F, AnsiQuotedStr('UnbalancedOnly', DoubleQuote) + ',' +
    HeaderCode + ',' + AnsiQuotedStr(IntToStr(Ord(EditUnbalancedOnly.State)), DoubleQuote));

  Writeln(F, AnsiQuotedStr('RootLength', DoubleQuote) + ',' + HeaderCode + ',' +
    AnsiQuotedStr(IntToStr(EditRootLength.Value), DoubleQuote));
end;

//-----------------------------------------------------------------------------------------------------------
//   Find the maximum length of accounts in the account chart, to provide a default and a max for RootLength
//-----------------------------------------------------------------------------------------------------------
function TFormBalance.GetMaxAccountLength: integer;

begin
  Result := Datamodule1.Db.SelectSqlInteger(
    'SELECT MAX(LENGTH(Account)) FROM Accounts');
end;

procedure TFormBalance.FormCreate(Sender: TObject);

begin
  AccountList.EditAccounts.OnChange := @EditAccountsChange;

  // Find the max length of acounts
  EditRootLength.MaxValue := GetMaxAccountLength;
  EditRootLength.Value := EditRootLength.MaxValue;
end;

procedure Tformbalance.Formkeydown(Sender: TObject; var Key: word; Shift: Tshiftstate);
begin
end;

//----------------------------------------------------------------------------------------------------
// This computed field is defined because LazReport can't display dates formatted in current format
//----------------------------------------------------------------------------------------------------
procedure TFormBalance.Querycalcfields(Dataset: Tdataset);

begin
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

procedure TFormBalance.ReadDefinition;

begin
  // read specific data from database
  EditPeriod.StartText := LangIndepStrToSymbolicDate(
    FrameReportCommon.ReadDefinitionItem(FrameReportCommon.EditDefinition.Id, 'StartDate'));
  EditPeriod.EndText := LangIndepStrToSymbolicDate(
    FrameReportCommon.ReadDefinitionItem(FrameReportCommon.EditDefinition.Id, 'EndDate'));
  AccountList.EditAccounts.Text :=
    FrameReportCommon.ReadDefinitionItem(FrameReportCommon.EditDefinition.Id, 'Accounts');
  EditUnbalancedOnly.State := StrToCheckBoxState(
    FrameReportCommon.ReadDefinitionItem(FrameReportCommon.EditDefinition.Id,
    'UnbalancedOnly'));
  EditRootLength.Value := StrToIntDef(
    FrameReportCommon.ReadDefinitionItem(FrameReportCommon.EditDefinition.Id, 'RootLength'),
    EditRootLength.MaxValue);
  FrameReportCommon.ReadLayoutFromDefinition;
  BtnSave.Enabled := False;
end;

//-------------------------------------------------------------------------------------
// write the current definition to the database
//-------------------------------------------------------------------------------------
procedure TFormBalance.WriteDefinition(const DefinitionName, LayoutName: string);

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
    ItemType_Header, 'UnbalancedOnly', IntToStr(Ord(EditUnbalancedOnly.State)));
  FrameReportCommon.WriteDefinitionItem(Id, DefinitionName, 0,
    ItemType_Header, 'RootLength', IntToStr(EditRootLength.Value));
  FrameReportCommon.EditDefinition.Id := Id;
  FrameReportCommon.EditDefinition.Text := DefinitionName;
  BtnSave.Enabled := False;
end;

//------------------------------------------------------------------------------------------------
//   Check changes to save before closing or loading or reading new parameters
//------------------------------------------------------------------------------------------------
procedure TFormBalance.CheckDefinitionSaved;

begin
  if BtnSave.Enabled and FrameReportCommon.SaveDefinitionConfirmation then
    BtnSaveClick(nil);
end;

//------------------------------------------------------------------------------------------------
//  display a definition item for specific items
//------------------------------------------------------------------------------------------------
procedure TFormBalance.DisplaySpecificDefinitionItem(const ItemName: string;
  const ItemType: integer; const ItemValue: string);

begin
  if ItemType = ItemType_Header then
  begin
    if ItemName = 'StartDate' then
      EditPeriod.StartText := LangIndepStrToSymbolicDate(ItemValue)
    else if ItemName = 'EndDate' then
      EditPeriod.EndText := LangIndepStrToSymbolicDate(ItemValue)
    else if ItemName = 'Accounts' then
      AccountList.EditAccounts.Text := ItemValue
    else if ItemName = 'UnbalancedOnly' then
      EditUnbalancedOnly.State := StrToCheckBoxState(ItemValue)
    else if ItemName = 'RootLength' then
      EditRootLength.Value := StrToIntDef(ItemValue, EditRootLength.MaxValue);
  end;
end;

//------------------------------------------------------------------------------------------------
//   Close the form and save position
//------------------------------------------------------------------------------------------------
procedure TFormBalance.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  InifileParam.WriteString(CurrentConfiguration,
    FrameReportCommon.ReportType + ' Definition',
    FrameReportCommon.EditDefinition.Text);
end;

//------------------------------------------------------------------------------------------------
//   Request a confirmation to close the form
//------------------------------------------------------------------------------------------------
procedure TFormBalance.Formclosequery(Sender: TObject; var Canclose: boolean);

begin
  CheckDefinitionSaved;
end;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure TFormBalance.Launch;

begin
  if FormBalance = nil then
  begin
    Application.CreateForm(TFormBalance, FormBalance);
    try
      // init frame and report
      FormBalance.FrameReportCommon.Report.OnGetValue := @FormBalance.ReportGetValue;
      FormBalance.FrameReportCommon.Report.Dataset := FormBalance.ReportQuery;
      FormBalance.FrameReportCommon.Report.DataType := dtDataSet;
    except
      FormBalance.Free;
      FormBalance := nil;
      raise;
    end;
  end;

  FormBalance.FrameReportCommon.InitDefinitionsAndLayouts('Balance');
  FormBalance.FrameReportCommon.OnChange := @FormBalance.EditParameterChange;
  FormBalance.ReadDefinition;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormBalance)
  else
    FormBalance.ShowModal;
end;

end.
