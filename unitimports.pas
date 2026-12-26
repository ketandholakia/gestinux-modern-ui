//**********************************************************//
//    Copyright (c) 2010-2024 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitImports;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes, SysUtils, DB, Fileutil, Lresources, Forms, Controls, Graphics,
  Dialogs, ExtCtrls, Buttons, Menus, CheckLst, ComCtrls, ZSqlProcessor,
  ZScriptParser, ZTokenizer,
  GCommon,
  GEdit,
  GButton,
  GForm,
  GPagecontrol,
  GCheckbox,
  GPanel,
  GCombobox,
  GLabel,
  GFileedit,
  GMemo,
  GEditbutton,
  GRadiogroup,
  GDbConnection,
  UnitAboutBase;

type

  { TFormImports }

  TFormImports = class(TGForm)
    BtnAdd: TGButton;
    BtnDelete: TGButton;
    BtnEdit: TGButton;
    BtnExport: TGButton;
    BtnImport: TBitBtn;
    BtnSQLExec: TGButton;
    BtnRestore: TGButton;
    EditCreateTables: TGCheckBox;
    EditDataToImport: TCheckListBox;
    EditDropTables: TGCheckBox;
    EditExportFileName: TGFileEdit;
    EditNewDbName: TGEdit;
    EditParamsFileName: TGFileEdit;
    EditSqlFile: TGFileEdit;
    EditProtocol: TGComboBox;
    EditSqlScript: TGMemo;
    EditQuery: TGEditButton;
    EditQueryOrigin: TGRadioGroup;
    CheckBoxCommit: TGCheckBox;
    EditBackupFileName: TGFileEdit;
    LabelRestoreInfo: TGLabel;
    PanelSQL: TGPanel;
    PanelSqlBottom: TGPanel;
    LabelExport: TGLabel;
    PanelBottom: TGPanel;
    PageControl: TGPageControl;
    PanelExportEntry: TGPanel;
    PanelSqlBottom1: TGPanel;
    PanelTop: TGPanel;
    TabSheetRestore: TTabSheet;
    TabSheetSQL: TTabSheet;
    TabSheetImport: TTabSheet;
    TabSheetExport: TTabSheet;
    ZSQLProcessor: TZSQLProcessor;
    procedure BtnAddClick(Sender: TObject);
    procedure BtnDeleteClick(Sender: TObject);
    procedure BtnEditClick(Sender: TObject);
    procedure BtnExportClick(Sender: TObject);
    procedure Btnimportclick(Sender: TObject);
    procedure BtnRestoreClick(Sender: TObject);
    procedure BtnSQLExecClick(Sender: TObject);
    procedure EditDataToImportClick(Sender: TObject);
    procedure EditDataToImportClickCheck(Sender: TObject);
    procedure EditDataToImportDblClick(Sender: TObject);
    procedure EditDropTablesChange(Sender: TObject);
    procedure EditExportFileNameChange(Sender: TObject);
    procedure EditNewDbNameChange(Sender: TObject);
    procedure EditQueryButtonClick(Sender: TObject);
    procedure EditQueryOriginChange(Sender: TObject);
    procedure EditParamsFilenameChange(Sender: TObject);
    procedure EditParamsFileNameExit(Sender: TObject);
    procedure EditSqlFileChange(Sender: TObject);
    procedure EditSqlScriptChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure TabSheetExportShow(Sender: TObject);
    procedure TabSheetImportShow(Sender: TObject);
    procedure TabSheetRestoreShow(Sender: TObject);
    procedure TabSheetSQLShow(Sender: TObject);
    procedure ZSQLProcessorError(Processor: TZSQLProcessor;
      StatementIndex: integer; E: Exception;
      var ErrorHandleAction: TZErrorHandleAction);
  private
    InitialQueryOrigin: integer;
    procedure CheckBackup;
    procedure CreateNewDatabase;
    procedure LoadQueryFile(aFileName: TFileName);
    procedure LoadQuery(const aId: TId);
    procedure Init;
    procedure ParseScript(const aSql: string; out HasCommit: boolean);
    procedure RunImport(const aFileName: TFileName; const ImportNumber: word;
      const aChained: boolean);
    procedure SaveNewDatabaseConfiguration;
  public
    { public Declarations }
    class procedure Launch;
    procedure Translate; override;
  end;

var
  FormImports: TFormImports;

const
  Sql_origin_file = 0;
  Sql_origin_query = 1;
  Sql_origin_edit = 2;

const
  FiscalPeriods_Import = 0;
  Accounts_Import = 1;
  Journals_Import = 2;
  AccountingRecords_Import = 3;
  BankStatements_Import = 4;
  ContactTitles_Import = 5;
  CustomerGroups_Import = 6;
  Taxes_Import = 7;
  Tariffs_Import = 8;
  SalesCategories_Import = 9;
  PaymentModes_Import = 10;
  Areas_Import = 11;
  Customers_Import = 12;
  ProductGroups_Import = 13;
  Units_Import = 14;
  Products_Import = 15;
  Warehouses_Import = 16;

  ImportsAvailable: array[0..16] of string =
    ('FiscalPeriods',
    'Accounts',
    'Journals',
    'AccountingEntries',
    'BankStatements',
    'ContactTitles',
    'CustomerGroups',
    'Taxes',
    'Tariffs',
    'SalesCategories',
    'PaymentModes',
    'Areas',
    'Customers',
    'ProductGroups',
    'Units',
    'Products',
    'Warehouses');

implementation

{$R *.lfm}

{ TFormImports }

uses
  Inifiles,
  GTranslationsBase,
  GTable,
  GSplash,
  GDatabase,
  GDbConnectionBase,
  UnitImportSelect,
  UnitImportCommon,
  UnitImport,
  UnitDatamodule,
  UnitFiscalPeriods,
  UnitJournals,
  UnitAccounts,
  unitAccountingEntry,
  UnitBankStatements,
  UnitContactTitles,
  UnitCustomerGroups,
  UnitTariffs,
  UnitPaymentModes,
  UnitAreas,
  UnitSalesCategories,
  UnitTaxes,
  UnitCustomers,
  UnitProductGroups,
  UnitUnits,
  UnitProducts,
  UnitWarehouses,
  UnitQueries,
  UnitCheckDatabase;

const
  RW_SqlQueries = 'RW_SqlQueries';

type
  TItemInfo = class
    ImportIndex: integer;
  end;

procedure TFormImports.Init;
begin
  EditParamsFileName.FileName :=
    InifileParam.ReadString('FormImports', 'ImportParams', '');
  TabSheetSQL.TabVisible := Datamodule1.Db.IsAdmin;
end;

class procedure TFormImports.Launch;
begin
  if FormImports = nil then
    Application.CreateForm(TFormImports, FormImports);
  FormImports.Init;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormImports)
  else
    FormImports.ShowModal;
end;

procedure TFormImports.Translate;
begin
  inherited Translate;
  EditParamsFileName.Filter := TranslateText('General', 'InifilesFilter');
  EditExportFileName.Filter := TranslateText(ClassName, 'ExportFilter');
  EditSqlFile.Filter := EditExportFileName.Filter;
end;

procedure TFormImports.RunImport(const aFileName: TFileName;
  const ImportNumber: word; const aChained: boolean);
begin
  case ImportNumber of
    FiscalPeriods_Import: TFormFiscalPeriods.Import(aChained, aFileName);
    Accounts_Import: TFormAccounts.Import(aChained, aFileName);
    Journals_Import: TFormJournals.Import(aChained, aFileName);
    AccountingRecords_Import: TFormAccountingEntries.Import(aChained, aFileName);
    BankStatements_Import: TFormBankStatements.Import(aChained, aFileName);
    ContactTitles_Import: TFormContactTitles.Import(aChained, aFileName);
    CustomerGroups_Import: TFormCustomerGroups.Import(
        aChained, aFileName);
    Tariffs_Import: TFormTariffs.Import(aChained, aFileName);
    PaymentModes_Import: TFormPaymentModes.Import(aChained, aFileName);
    Areas_Import: TFormAreas.Import(aChained, aFileName);
    SalesCategories_Import: TFormSalesCategories.Import(
        aChained, aFileName);
    Taxes_Import: TFormTaxes.Import(aChained, aFileName);
    Customers_Import: TFormCustomers.Import(aChained, aFileName);
    ProductGroups_Import: TFormProductGroups.Import(aChained,
        aFileName);
    Units_Import: TFormUnits.Import(aChained, aFileName);
    Products_Import: TFormProducts.Import(aChained, aFileName);
    Warehouses_Import: TFormWareHouses.Import(aChained, aFileName);
    else
      ShowMessage('Import not available from here');
  end;
end;

procedure Tformimports.BtnImportclick(Sender: TObject);
var
  I: integer;
begin
  for I := 0 to EditDataToImport.Items.Count - 1 do
    if EditDataToImport.Checked[I] then
      RunImport(EditParamsFileName.FileName,
        TItemInfo(EditDataToImport.Items.Objects[I]).ImportIndex, ChainedImport);
end;

//------------------------------------------------------------------------------
//  Restore a backup
//------------------------------------------------------------------------------
procedure TFormImports.BtnRestoreClick(Sender: TObject);
var
  HasCommit: boolean;
begin
  EditQuery.Clear;
  LoadQueryFile(EditBackupFileName.FileName);
  CheckBackup;

  // check the script
  ParseScript(EditSqlScript.Lines.Text, HasCommit);

  CreateNewDatabase;

  // execute the script
  SplashShow(Self, ClassName, 'ScriptExecutionInProgress', []);
  try
    ZSQLProcessor.Connection := DataModule1.Db;
    ZSQLProcessor.Script.Clear;
    ZSQLProcessor.Script.Assign(EditSqlScript.Lines);
    ZSQLProcessor.Execute;
  finally
    SplashClose;
  end;

  Datamodule1.Db.Commit;
  InformationMessage('RestoreCompleted', []);
  // back to menu with Caption change
  Close;

  // if OK, save and activate
  SaveNewDatabaseConfiguration;
end;

//------------------------------------------------------------------------------
function ImplicitCommit(const aStatement: string): boolean;
var
  LowercaseStatement: string;
begin
  LowercaseStatement := Trim(lowercase(aStatement));
  Result := //-
    (pos('drop ', LowercaseStatement) = 1) or //-
    (pos('create ', LowercaseStatement) = 1) or  //-
    (pos('alter ', LowercaseStatement) = 1) or //-
    (pos('commit', LowercaseStatement) = 1);
end;

//------------------------------------------------------------------------------
procedure TFormImports.ParseScript(const aSql: string; out HasCommit: boolean);
var
  ScriptParser: TZSQLScriptParser;
  I, IncompletedStatementCount: integer;
begin
  SplashShow(Self, ClassName, 'ScriptVerificationInProgress', []);
  try
    HasCommit := False;
    ScriptParser := TZSQLScriptParser.Create;
    try
      ScriptParser.Tokenizer := TZTokenizer.Create;
      ScriptParser.ParseText(aSql);
      if trim(ScriptParser.UncompletedStatement) <> '' then
        IncompletedStatementCount := 1
      else
        IncompletedStatementCount := 0;
      if ScriptParser.StatementCount + IncompletedStatementCount = 0 then
      begin
        SplashClose;
        AbortMessage('ScriptHasNoInstruction', []);
      end;
      for i := 0 to ScriptParser.StatementCount - 1 do
      begin
        if ImplicitCommit(ScriptParser.Statements[i]) then
        begin
          HasCommit := True;
          exit;
        end;
      end;
      if ImplicitCommit(ScriptParser.UncompletedStatement) then
        HasCommit := True;
    finally
      ScriptParser.Free;
    end;
  finally
    SplashClose;
  end;

end;

procedure TFormImports.BtnSQLExecClick(Sender: TObject);
var
  HasCommit: boolean;
begin
  // check the script
  ParseScript(EditSqlScript.Lines.Text, HasCommit);

  if (Datamodule1.Db.GetDBMSType = DBMS_MySql) and //-
    not CheckBoxCommit.Checked //-
    and HasCommit then
    if ConfirmationMessage('SQLScriptWithCommit', []) = mrNo then
      exit;

  // execute the script
  SplashShow(Self, ClassName, 'ScriptExecutionInProgress', []);
  try
    ZSQLProcessor.Connection := DataModule1.Db;
    ZSQLProcessor.Script.Clear;
    ZSQLProcessor.Script.Assign(EditSqlScript.Lines);
    ZSQLProcessor.Execute;
  finally
    SplashClose;
  end;

  if CheckBoxCommit.Checked then
  begin
    Datamodule1.Db.Commit;
    InformationMessage('SQLScriptExecuted', []);
    // check version of the imported database
    UnitCheckDatabase.CheckDatabaseInteractive(Self, VersionCheck);
  end
  else
  begin
    Datamodule1.Db.Rollback;
    if HasCommit then
    begin
      InformationMessage('SQLScriptWithCommitExecuted', []);
      // check version of the imported database
      UnitCheckDatabase.CheckDatabaseInteractive(Self, VersionCheck);
    end
    else
      InformationMessage('SQLScriptRollbacked', []);
  end;
end;

procedure TFormImports.BtnEditClick(Sender: TObject);
begin
  RunImport(EditParamsFileName.FileName,
    TItemInfo(EditDataToImport.Items.Objects[EditDataToImport.ItemIndex]).ImportIndex,
    InteractiveImport);
end;

procedure IdentifyQuery(var aExportFile: TextFile; var aNumber, aLineNumber: integer);
begin
  Inc(aNumber);
  Writeln(aExportFile, '/* ' + TranslateMessage('TFormImports',
    'QueryIdentification', [aNumber]) + ' */');
  aLineNumber := 0;
end;

procedure WriteLine(var aExportFile: TextFile; const aText: string;
  var aLineNumber: integer);
begin
  Inc(aLineNumber);
  Write(aExportFile, aText);
  if (aLineNumber > 0) and (aLineNumber mod 10 = 0) then
    Write(aExportFile, ' /* ' + IntToStr(aLineNumber) + ' */');
  Writeln(aExportFile);
end;

procedure ExportDropTable(const aTable: TGTable; var aExportFile: TextFile;
  var aNumber, aLineNumber: integer);
begin
  IdentifyQuery(aExportFile, aNumber, aLineNumber);
  WriteLine(aExportFile, 'DROP TABLE IF EXISTS ' + aTable.TableName +
    ' ;', aLineNumber);
end;

// Output Create Table
procedure ExportCreateTable(const aTable: TGTable; const aDbmsType: TDBMSType;
  var aExportFile: TextFile; var aNumber, aLineNumber: integer);
begin
  IdentifyQuery(aExportFile, aNumber, aLineNumber);
  WriteLine(aExportFile, aTable.SqlCreateTable(aDbmsType) + ';', aLineNumber);
  WriteLine(aExportFile, aTable.SqlCreateIndexes(aDbmsType), aLineNumber);
  IdentifyQuery(aExportFile, aNumber, aLineNumber);
  WriteLine(aExportFile, aTable.SqlCreateTableTrigger(aDbmsType, 'INSERT'), aLineNumber);
  IdentifyQuery(aExportFile, aNumber, aLineNumber);
  WriteLine(aExportFile, aTable.SqlCreateTableTrigger(aDbmsType, 'UPDATE'), aLineNumber);
end;

//-------------------------------------------------------
//  Protect Quotes : add \ before quotes, except inside comments where they must be duplicated
//  Add \n for SQL compatibility
//-------------------------------------------------------
function MemoSql(const aChaine: string): string;
var
  I, J: integer;
  S: TStringList;
  L: string;
  Comment: boolean;
begin
  Result := '';
  Comment := False;
  S := TStringList.Create;
  try
    S.Text := aChaine;
    for i := 0 to S.Count - 1 do
    begin
      L := S[I];
      for J := 1 to Length(L) do
      begin
        if copy(L, J, 2) = '/*' then
          Comment := True
        else if copy(L, J, 2) = '*/' then
          Comment := False;
        if L[J] = '''' then
          if Comment then
            Result += ''''''
          else
            Result += '\'''
        else
        if (L[J] = '"') and not Comment then
          Result += '\"'
        else
          Result += L[J];
      end;
      Result += '\n';
    end;
  finally
    S.Free;
  end;
end;

// Output Inserts
procedure ExportDataTable(const aTable: TGTable; const aProtocol: TDBMSType;
  var aExportFile: TextFile; var aNumber, aLineNumber: integer);
var
  I, N: integer;
  FieldsList, ValuesList: string;
  Query: TGQuery;
  IdFieldName: string;
  MaxId: TId;
begin
  MaxId := 0;
  // Field list unhandled datatypes
  FieldsList := '';
  for I := 0 to aTable.Fields.Count - 1 do
  begin
    if (aTable.Fields[I].FieldKind = fkData) then
    begin
      if not ((aTable.Fields[I].DataType in [ftString, ftFixedChar,
        ftWideString, ftMemo, ftBoolean, ftAutoInc, ftInteger,
        ftSmallInt, ftLargeInt, ftDateTime, ftDate])) then
        raise Exception.Create('Unsupported field type');
      if FieldsList <> '' then
        FieldsList += ', ';
      FieldsList += aTable.Fields[I].FieldName;
      // Id field name
      if aTable.Fields[I].DataType = ftAutoInc then
        IdFieldName := aTable.Fields[I].FieldName;
    end;
  end;
  // Create Query
  Query := TGQuery.Create(Datamodule1.Db, 'SELECT ' + FieldsList +
    ' FROM ' + aTable.TableName);
  try
    if not Query.EOF then
    begin
      N := 0;

      //if aProtocol = DBMS_MySql then
      //begin
      //  IdentifyQuery(aExportFile, aNumber, aLineNumber);
      //  WriteLine(aExportFile, '/*!40000 ALTER TABLE `'+aTable.TableName+'` DISABLE KEYS */;', aLineNumber );
      //end;

      IdentifyQuery(aExportFile, aNumber, aLineNumber);
      WriteLine(aExportFile, 'INSERT INTO `' + aTable.TableName +
        '` VALUES', aLineNumber);
      while not Query.EOF do
      begin
        Inc(N);
        // Field values
        ValuesList := '';
        for I := 0 to Query.Fields.Count - 1 do
        begin
          if ValuesList <> '' then
            ValuesList += ', ';

          // Id incrementation
          if (Query.Fields[I].FieldName = IdFieldName) and
            (Query.Fields[I].AsInteger > MaxId) then
            MaxId := Query.Fields[I].AsInteger;

          if Query.Fields[I].IsNull then
            ValuesList += 'NULL'
          else
            case Query.Fields[I].DataType of
              ftMemo: ValuesList += CRLF + '''' +
                  MemoSql(Query.Fields[I].AsString) + '''';
              ftString, ftFixedChar: ValuesList += StringSql(Query.Fields[I].AsString);
              ftBoolean, ftAutoInc, ftInteger, ftSmallInt, ftLargeInt: ValuesList +=
                  Query.Fields[I].AsString;
              ftDateTime, ftDate: ValuesList += DateSql(Query.Fields[I].AsDateTime);
              else
                raise Exception.Create('Unsupported field type');
            end;
        end;
        Query.Next;
        if Query.EOF then
        begin
          WriteLine(aExportFile, '  (' + ValuesList + ');', aLineNumber);
          WriteLine(aExportFile, '', aLineNumber);
        end
        else
        begin
          if (N > 100) or (aTable.TableName = 'ReportLayouts') or (aTable.TableName = 'Queries') then
          begin
            // break the inserts in several blocks
            // to avoid issues with TZSqlProcessor and some SQL clients (SquirrelSQL)
            WriteLine(aExportFile, '  (' + ValuesList + ');', aLineNumber);
            WriteLine(aExportFile, '', aLineNumber);
            IdentifyQuery(aExportFile, aNumber, aLineNumber);
            WriteLine(aExportFile, 'INSERT INTO `' + aTable.TableName +
              '`  VALUES', aLineNumber);
            N := 0;
          end
          else
            WriteLine(aExportFile, '  (' + ValuesList + '),', aLineNumber);
        end;
      end;
    end;
  finally
    Query.Free;
  end;

  //if aProtocol = DBMS_MySql then
  //begin
  //  IdentifyQuery(aExportFile, aNumber, aLineNumber);
  //  WriteLine(aExportFile, '/*!40000 ALTER TABLE `'+aTable.TableName+'` ENABLE KEYS */;', aLineNumber );
  //end;

  if (aProtocol = Dbms_pgsql) and (MaxId > 0) then
  begin
    // set serial counter
    WriteLine(aExportFile, 'SELECT SETVAL((SELECT pg_get_serial_sequence(''' +
      aTable.TableName + ''',''' + lowercase(IdFieldName) + ''')), ' +
      IntToStr(MaxId + 1) + ', false); ', aLineNumber);
    WriteLine(aExportFile, '', aLineNumber);
  end;

end;

function SortByTableOrder(Item1, Item2: Pointer): integer;
begin
  if TGTable(Item1).TableOrder > TGTable(Item2).TableOrder then
    Result := 1
  else if TGTable(Item1).TableOrder < TGTable(Item2).TableOrder then
    Result := -1
  else
    Result := 0;
end;

function SortedTables: TList;
var
  I: integer;
begin
  Result := TList.Create;
  for i := 0 to Datamodule1.ComponentCount - 1 do
    if DataModule1.Components[I] is TGTable then
      Result.Add(TGTable(Datamodule1.Components[I]));
  Result.Sort(@SortByTableOrder);
end;

procedure TFormImports.BtnExportClick(Sender: TObject);
var
  ExportFile: TextFile;
  Protocol: TDBMSType;
  TableList: TList;
  I, QueryNumber, LineNumber: integer;
  FormatSettings: TFormatSettings;
begin
  ModalResult := mrNone;
  if trim(EditExportFileName.FileName) = '' then
    AbortMessage('FileNameRequired', []);
  if not EditCreateTables.Checked and (ConfirmationMessage(
    'ConfirmDontCreateTable', []) <> mrYes) then
    exit;
  if FileExists(EditExportFileName.FileName) and
    (ConfirmationMessage('ReplaceExportFile', []) = mrNo) then
    exit;
  InifileParam.WriteString(CurrentConfiguration, 'ExportFileName',
    EditExportFileName.FileName);
  InifileParam.WriteBool(CurrentConfiguration, 'ExportDropTables',
    EditDropTables.Checked);
  InifileParam.WriteBool(CurrentConfiguration, 'ExportCreateTables',
    EditCreateTables.Checked);

  SplashShow(Self, ClassName, 'ScriptCreationInProgress', []);
  try
    AssignFile(ExportFile, EditExportFileName.FileName);
    Rewrite(ExportFile);
    LineNumber := 0;
    Protocol := EncodeProtocolFromZeos(EditProtocol.ItemCode(EditProtocol.ItemIndex));
    Assert(Protocol <> DBMS_Unsupported);
    WriteLine(ExportFile, '/* Export of database ' + Datamodule1.Db.Database +
      ' on ' + Datamodule1.Db.HostName + '  ' + DateTimeToStr(Now) + '*/', LineNumber);
    WriteLine(ExportFile, '/* With Gestinux ' + Version + ' */', LineNumber);
    WriteLine(ExportFile, '/* For ' + DecodeProtocol(Protocol) + '   */', LineNumber);
    WriteLine(ExportFile, '', LineNumber);
    QueryNumber := 0;

    if Protocol = DBMS_MySql then
    begin
      IdentifyQuery(ExportFile, QueryNumber, LineNumber);
      WriteLine(ExportFile, 'SET NAMES Utf8;', LineNumber);
    end;
    TableList := SortedTables;
    try
      if EditDropTables.Checked then
      begin
        // drop tables using descending dependency order because of foreign integrity constraints
        for I := TableList.Count - 1 downto 0 do
          ExportDropTable(TGTable(TableList[I]), ExportFile, QueryNumber, LineNumber);
        WriteLine(ExportFile, '', LineNumber);
        WriteLine(ExportFile, SqlPostDropDatabase(Protocol), LineNumber);
      end;

      if EditCreateTables.Checked then
      begin
        // create tables using descending dependency order because of foreign integrity constraints
        WriteLine(ExportFile, SqlPostCreateDatabase(Protocol), LineNumber);
        for I := 0 to TableList.Count - 1 do
          ExportCreateTable(TGTable(TableList[I]), Protocol, ExportFile,
            QueryNumber, LineNumber);
      end;

      // export data into tables in the same order as creation
      for I := 0 to TableList.Count - 1 do
        ExportDataTable(TGTable(TableList[I]), Protocol, ExportFile,
          QueryNumber, LineNumber);

    finally
      TableList.Free;
      CloseFile(ExportFile);
    end;

    if EditCreateTables.Checked then
    begin
      // to check the backup on restauration
      FormatSettings := DefaultFormatSettings;
      FormatSettings.ShortDateFormat := 'yyyy-mm-dd';
      FormatSettings.DateSeparator := '-';
      FormatSettings.ShortTimeFormat := 'hh:nn:ss';
      FormatSettings.TimeSeparator := ':';
      InifileParam.WriteString(CurrentConfiguration, 'BackupFileName',
        EditExportFileName.FileName);
      InifileParam.WriteString(CurrentConfiguration, 'BackupFileDate',
        DateTimeToStr(FileDateToDateTime(FileAge(EditExportFileName.FileName)),
        FormatSettings));
      InifileParam.UpdateFile;
    end;

    SplashClose;
    InformationMessage('DatabaseExported', []);
  except
    SplashClose;
    raise;
  end;
end;

//------------------------------------------------------------------------------
//  Add a new import definition in the current parameters file
//------------------------------------------------------------------------------
procedure TFormImports.BtnAddClick(Sender: TObject);
begin
  if FormImportSelect = nil then
    FormImportSelect := TFormImportSelect.Create(Self);
  FormImportSelect.EditImportData.ItemIndex := 0;
  if FormImportSelect.ShowModal <> mrOk then
    exit;
  if FormImportSelect.EditImportData.ItemIndex >= 0 then
  begin
    RunImport(EditParamsFileName.FileName, FormImportSelect.EditImportData.ItemIndex,
      InteractiveImport);
    EditParamsFileName.Filename := FormImport.EditParamsFileName.FileName;
  end;
end;

//------------------------------------------------------------------------------
//  Delete import definition in the current parameters file
//------------------------------------------------------------------------------
procedure TFormImports.BtnDeleteClick(Sender: TObject);
var
  IniFile: TIniFile;
  Section: string;
begin
  Assert(EditDataToImport.ItemIndex >= 0);
  if ConfirmationMessage('ConfirmDeleteImport',
    [EditDataToImport.Items[EditDataToImport.ItemIndex]]) <> mrYes then
    exit;
  Inifile := TIniFile.Create(Editparamsfilename.FileName);
  try
    Section := ImportsAvailable[TItemInfo(
      EditDataToImport.Items.Objects[EditDataToImport.ItemIndex]).ImportIndex];
    IniFile.EraseSection(Section);
  finally
    IniFile.Free;
  end;
  EditParamsFilenameChange(Sender);
end;
//------------------------------------------------------------------------------
//  Select an import
//------------------------------------------------------------------------------
procedure TFormImports.EditDataToImportClick(Sender: TObject);
begin
  BtnEdit.Enabled := (Editparamsfilename.FileName <> '') and
    (EditDataToImport.ItemIndex >= 0) and
    (EditDataToImport.Selected[EditDataToImport.ItemIndex]);
  BtnDelete.Enabled := BtnEdit.Enabled;
  EditDataToImportClickCheck(Sender);
end;
//------------------------------------------------------------------------------
procedure TFormImports.EditDataToImportClickCheck(Sender: TObject);
var
  i: integer;
begin
  BtnImport.Enabled := False;
  for i := 0 to EditDataToImport.Count - 1 do
    BtnImport.Enabled := BtnImport.Enabled or EditDataToImport.Checked[i];
end;
//------------------------------------------------------------------------------
procedure TFormImports.EditDataToImportDblClick(Sender: TObject);
begin
  BtnEditClick(Sender);
end;

procedure TFormImports.EditDropTablesChange(Sender: TObject);
begin
  if EditDropTables.Checked then
    EditCreateTables.Checked := True;
  EditCreateTables.Enabled := not EditDropTables.Checked;
end;
//------------------------------------------------------------------------------

procedure TFormImports.EditExportFileNameChange(Sender: TObject);
begin
  BtnExport.Enabled := EditExportFileName.FileName <> '';
end;

procedure TFormImports.EditNewDbNameChange(Sender: TObject);
begin
  BtnRestore.Enabled := EditNewDbName.Text <> '';
end;

//------------------------------------------------------------------------------

procedure TFormImports.EditQueryButtonClick(Sender: TObject);
begin
  if TFormQueries.Select(RW_SqlQueries, EditQuery) then
    LoadQuery(EditQuery.Id);
end;

//------------------------------------------------------------------------------
//  Check correct version and options in the backup file
//------------------------------------------------------------------------------
procedure TFormImports.CheckBackup;
var
  L: integer;
  FormatSettings: TFormatSettings;
  BackupDateStr: string;
  FileDate, BackupDate: TDateTime;
begin
  BackupDateStr := IniFileParam.ReadString(CurrentConfiguration, 'BackupFileDate', '');
  if BackupDateStr = '' then
    BackupDate := 0
  else
  try
    FormatSettings := DefaultFormatSettings;
    FormatSettings.ShortDateFormat := 'yyyy-mm-dd';
    FormatSettings.DateSeparator := '-';
    FormatSettings.ShortTimeFormat := 'hh:nn:ss';
    FormatSettings.TimeSeparator := ':';
    BackupDate := StrToDateTime(BackupDateStr, FormatSettings);
  except
    BackupDate := 0;
  end;
  FileDate := FileDateToDateTime(FileAge(EditBackupFileName.FileName));
  if (BackupDate > 0) and (FileDate <> BackupDate) then
  begin
    if ConfirmationMessage('BackupUnsafe', [Version], 'DatabaseRestauration') <>
      mrYes then
      abort;
  end
  else
  begin
    L := EditSqlScript.Lines.IndexOf('/* For ' +
      DecodeProtocol(EncodeProtocolFromZeos(Datamodule1.Db.Protocol)) + '   */');
    if L <> 2 then
    begin
      if ConfirmationMessage('BackupNotCreatedForDBMS', [Datamodule1.Db.Protocol],
        'DatabaseRestauration') <> mrYes then
        abort;
    end
    else
    begin
      L := EditSqlScript.Lines.IndexOf('/* With Gestinux ' + Version + ' */');
      if L <> 1 then
      begin
        if ConfirmationMessage('BackupNotCreatedWithSameVersion',
          [Version], 'DatabaseRestauration') <> mrYes then
          abort;
      end;
    end;
  end;
end;

//------------------------------------------------------------------------------
//  Save configuration of the newly restored database,
//  and select it by default in general configuration
//------------------------------------------------------------------------------
procedure TFormImports.SaveNewDatabaseConfiguration;
var
  Section: TStringList;
  I: integer;
  NewConfigurationName, NewConfigurationSection, SectionName: string;
begin
  // save configuration of new database
  Section := TStringList.Create;
  try
    NewConfigurationName := TFormDatabase.ConfigurationLabel(
      EditNewDbName.Text, DataModule1.Db.HostName);
    NewConfigurationSection := ConfigurationSection(NewConfigurationName);
    IniFileParam.ReadSectionValues(CurrentConfiguration, Section, []);
    // copy all parameters, changing only databasename to new one,
    // excepted BackupFileName and BackupFileDate
    for I := 0 to Section.Count - 1 do
    begin
      SectionName := Section.Names[I];
      if Copy(SectionName, 1, 10) <> 'BackupFile' then
      begin
        if SectionName = 'Database' then
          IniFileParam.WriteString(NewConfigurationSection,
            SectionName, EditNewDbName.Text)
        else
          IniFileParam.WriteString(NewConfigurationSection,
            SectionName, Section.Values[SectionName]);
      end;
    end;
  finally
    Section.Free;
  end;
  // save default current database
  SetCurrentConfiguration(NewConfigurationName);
end;

//------------------------------------------------------------------------------
//  Create a new database for backup restauration
//------------------------------------------------------------------------------
procedure TFormImports.CreateNewDatabase;
var
  Databases_list: TStringList;
begin
  if EditNewDbName.Text = '' then
  begin
    EditNewDbName.SetFocus;
    AbortMessage('EnterANewDatabaseName', []);
  end;

  // check the database doesn't exist
  Databases_list := DataModule1.Db.GetDatabasesList;
  try
    Databases_list.CaseSensitive := False;
    if Databases_list.IndexOf(EditNewDbName.Text) >= 0 then
      AbortMessage('NewDatabaseMustNotExist', [EditNewDbName.Text],
        'DatabaseRestauration');
  finally
    Databases_list.Free;
  end;

  // create the new database, same host and other parameters as previous one
  try
    DataModule1.Db.CreateDatabase(EditNewDbName.Text);
  except
    On e: Exception do
      AbortMessage('UnableToCreateNewDatabase', [EditNewDbName.Text, e.message],
        'DatabaseRestauration');
  end;

  // connect the new database
  DataModule1.Db.Connected := False;
  try
    DataModule1.Db.Database := EditNewDbName.Text;
    DataModule1.Db.Connected := True;
  except
    On e: Exception do
    begin
      AbortMessage('UnableToConnectNewDatabase', [EditNewDbName.Text, e.message],
        'DatabaseRestauration');
    end;
  end;
end;

//------------------------------------------------------------------------------
// Select sql script origin
//------------------------------------------------------------------------------
procedure TFormImports.EditQueryOriginChange(Sender: TObject);
begin
  if (InitialQueryOrigin = Sql_origin_edit) and (EditSqlScript.Tag = 1) then
  begin
    if ConfirmationMessage('ExportScriptChanged', []) <> mrYes then
    begin
      EditQueryOrigin.ItemIndex := InitialQueryOrigin;
      abort;
    end;
    EditSqlFile.Clear;
    EditSqlScript.Clear;
    EditSqlScript.Tag := 0;
  end;
  EditSqlFile.Visible := EditQueryOrigin.ItemIndex = Sql_origin_file;
  EditQuery.Visible := EditQueryOrigin.ItemIndex = Sql_origin_query;
  EditSqlScript.Visible := EditSqlScript.Visible or
    (EditQueryOrigin.ItemIndex = Sql_origin_edit);

  InitialQueryOrigin := EditQueryOrigin.ItemIndex;
  EditSqlScript.ReadOnly := EditQueryOrigin.ItemIndex <> Sql_origin_edit;
  BtnSQLExec.Enabled := trim(EditSqlScript.Text) <> '';
  if EditQueryOrigin.ItemIndex = Sql_origin_edit then
    EditSqlScript.SetFocus;
end;

//------------------------------------------------------------------------------
procedure TFormImports.LoadQuery(const aId: TId);
var
  Query2: TGQuery;
begin
  // load query sqlcode
  Query2 := TGQuery.Create(Datamodule1.Db, //-
    'SELECT Id, SqlCode        ' + //-
    'FROM Queries              ' + //-
    'WHERE Id = ' + IdSql(aId));
  try
    if Query2.EOF then
      AbortMessage('QueryNotFound', [RW_SqlQueries, IntToStr(aId)]);
    FieldToStrings(Query2.Fields[1], EditSqlScript.Lines);
    EditSqlScript.Visible := True;
    BtnSQLExec.Enabled := True;
    InifileParam.WriteInteger(CurrentConfiguration, 'SqlQueryId', EditQuery.Id);
  finally
    Query2.Free;
  end;
end;

//------------------------------------------------------------------------------
//  Read Sql in a file and display in Memo
//-----------------------------------------------------------------------------
procedure TFormImports.LoadQueryFile(aFileName: TFileName);
begin
  SplashShow(Self, ClassName, 'ScriptLoadingInProgress', []);
  try
    EditSqlScript.Lines.LoadFromFile(aFileName);
    EditSqlScript.Visible := True;
    EditSqlScript.Tag := 0;
  finally
    SplashClose;
  end;
end;

//------------------------------------------------------------------------------
//  Param filename was changed, read the different sections
//  One section is an object to import
//------------------------------------------------------------------------------
procedure TFormimports.EditParamsFilenameChange(Sender: TObject);
var
  IniFile: TInifile;
  ItemInfo: TItemInfo;
  I, K: integer;
begin
  EditDataToImport.Items.Clear;
  BtnImport.Enabled := False;

  if (Editparamsfilename.FileName = '') or not
    FileExists(Editparamsfilename.FileName) then
  begin
    Editparamsfilename.Clear;
    exit;
  end;

  EditDataToImport.OnClickCheck := nil;
  IniFile := TIniFile.Create(Editparamsfilename.FileName);
  try
    for I := 0 to High(ImportsAvailable) do
    begin
      if IniFile.ReadInteger(ImportsAvailable[I], 'Import type', -1) >= 0 then
      begin
        ItemInfo := TItemInfo.Create;
        ItemInfo.ImportIndex := I;
        K := EditDataToImport.Items.AddObject(
          TranslateText('TForm' + ImportsAvailable[I], 'ItemNamePlural',
          ImportsAvailable[I]), ItemInfo);
        EditDataToImport.Checked[K] := True;
        BtnImport.Enabled := True;
      end;
    end;
    // Delete and Edit are enabled when there is one selected item
    BtnDelete.Enabled := EditDataToImport.ItemIndex >= 0;
    BtnEdit.Enabled := BtnDelete.Enabled;
  finally
    Inifile.Free;
    EditDataToImport.OnClickCheck := @EditDataToImportClickCheck;
  end;
end;

procedure TFormImports.EditParamsFileNameExit(Sender: TObject);
begin
  InifileParam.WriteString('FormImports', 'ImportParams', EditParamsFileName.FileName);
end;

procedure TFormImports.EditSqlFileChange(Sender: TObject);
begin
  if FileExists(EditSqlFile.FileName) then
  begin
    LoadQueryFile(EditSqlFile.FileName);
    EditSqlScriptChange(nil);  // not called by LoadFromFile ?
    InifileParam.WriteString(CurrentConfiguration, 'SqlQueryFile',
      EditSqlFile.FileName);
  end
  else
  begin
    EditSqlFile.Clear;
    EditSqlScript.Clear;
  end;
  EditSqlScript.Tag := 0;
end;

procedure TFormImports.EditSqlScriptChange(Sender: TObject);
begin
  BtnSQLExec.Enabled := EditSqlScript.Lines.Count > 0;
  EditSqlScript.Tag := 1;
end;

procedure TFormImports.FormCreate(Sender: TObject);
var
  P: TDBMSType;
begin
  EditExportFileName.FileName :=
    InifileParam.ReadString(CurrentConfiguration, 'ExportFileName', '');
  // fill Protocol combo
  EditProtocol.ClearItems;
  for P := Low(TDBMSType) to High(TDBMSType) do
  begin
    if P <> DBMS_Unsupported then
      EditProtocol.AddItem(DecodeProtocol(P), DecodeProtocolToZeos(P));
  end;
  EditDropTables.Checked := InifileParam.ReadBool(CurrentConfiguration,
    'ExportDropTables', False);
  EditCreateTables.Checked := InifileParam.ReadBool(CurrentConfiguration,
    'ExportCreateTables', False);
  EditParamsFileName.InitialDir := DIR_IMPORTS;
  LabelExport.Alignment := taCenter;
end;

procedure TFormImports.FormShow(Sender: TObject);
begin
  InitialQueryOrigin := -1;
  EditQueryOrigin.ItemIndex := InitialQueryOrigin;
end;

procedure TFormImports.TabSheetExportShow(Sender: TObject);
begin
  HelpKeyword := 'Export';
  EditProtocol.ItemIndex := EditProtocol.Items.IndexOf(
    DecodeProtocol(DataModule1.Db.GetDBMSType));
end;

procedure TFormImports.TabSheetImportShow(Sender: TObject);
begin
  HelpKeyword := 'Import';
end;

procedure TFormImports.TabSheetRestoreShow(Sender: TObject);
begin
  HelpKeyword := 'RestoreDatabase';
  EditBackupFileName.FileName :=
    InifileParam.ReadString(CurrentConfiguration, 'BackupFileName', '');
  if (EditBackupFileName.FileName <> '') and not
    FileExists(EditBackupFileName.FileName) then
  begin
    EditQueryOrigin.ItemIndex := InitialQueryOrigin;
    AbortMessage('LastBackupNotFound', [EditBackupFileName.FileName], 'RestoreDatabase');
  end;
end;

procedure TFormImports.TabSheetSQLShow(Sender: TObject);
begin
  HelpKeyword := 'Sql';
  EditQueryOriginChange(Sender);
  case EditQueryOrigin.ItemIndex of
    0: if EditSqlFile.FileName = '' then
      begin
        EditQuery.Clear;
        EditSqlFile.FileName :=
          InifileParam.ReadString(CurrentConfiguration, 'SqlQueryFile', '');
      end;
    1: if EditQuery.Id = 0 then
      begin
        EditSqlFile.Clear;
        EditQuery.Id := InifileParam.ReadInteger(
          CurrentConfiguration, 'SqlQueryId', 0);
        LoadQuery(EditQuery.Id);
      end;
    else
    begin
      EditSqlFile.Clear;
      EditQuery.Clear;
    end;
  end;
end;

procedure TFormImports.ZSQLProcessorError(Processor: TZSQLProcessor;
  StatementIndex: integer; E: Exception; var ErrorHandleAction: TZErrorHandleAction);
begin
  ErrorHandleAction := eaFail;
  AbortMessage('ErrorProcessingScript', [E.Message, StatementIndex + 1]);
end;

end.
