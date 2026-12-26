//**********************************************************//
//    Copyright (c) 2010-2021 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitCheckDatabase;

// group all interactive checks to make the database ready
// must be assigned as a callback method before connecting the database in the menu

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  Controls,
  Dialogs,
  ZSqlProcessor,
  GCommon,
  GForm,
  GDatabase,
  GDbConnection;

procedure ConnectAndCheckDatabase(const aParent: TGForm);
procedure CheckDatabaseInteractive(const aParent: TGForm;
  const aCheckAfterConnect: TCheckAfterConnect);
procedure InitCountries(const aParent: TGForm);

implementation

uses
  SdfData,
  GTable,
  GSplash,
  GMessage,
  GTranslationsBase,
  GDbConnectionBase,
  UnitDataModule,
  UnitAboutBase,
  UnitQueriesBase,
  UnitReportDefinitionsBase,
  UnitReportLayoutsBase;

var
  CountriesToInit: boolean = False;

//----------------------------------------------------------------------------
//  check the table and refresh Splash form
//----------------------------------------------------------------------------
procedure CheckTable(const aParent: TGForm; const aTable: TGTable);

begin
  if aTable.Exists then
    SplashShow(aParent, 'TFormDatabase', 'CheckingTable', [aTable.TableName])
  else
    SplashShow(aParent, 'TFormDatabase', 'CreatingTable', [aTable.TableName]);
  aTable.Check;
end;

//----------------------------------------------------------------------------
//  Loading and executing the downgrade query
//----------------------------------------------------------------------------
procedure LoadDowngradeQuery(const aParent: TGForm; const aLastVersionRead: string);

var
  Query2: TGQuery;
  MajorMinor: string;
  P: integer;
  SqlProcessor: TZSqlProcessor;

begin
  // get only major and minor version (e.g : 1.5)
  P := Pos('-', Database_version_expected);
  Assert(P > 3);
  MajorMinor := Copy(Database_version_expected, 1, P - 1);

  Query2 := TGQuery.Create(Datamodule1.Db, //-
    'SELECT SqlCode                     ' + //-
    'FROM Queries                       ' + //-
    'WHERE ReportType=''RW_SqlQueries'' ' + //-
    '  AND Name = ' + StringSql('_downgrade_db_' + MajorMinor));
  try
    if not Query2.EOF and (DisplayMessage(aParent, 'TFormDatabase',
      'RunDowngradeScript', [aLastVersionRead, Database_version_expected],
      mtConfirmation, '') = mrYes) then
    begin
      SqlProcessor := TZSQLProcessor.Create(nil);
      try
        SQLProcessor.Connection := Datamodule1.Db;
        SQLProcessor.Script.Clear;
        FieldToStrings(Query2.Fields[0], SQLProcessor.Script);
        try
          SplashShow(aParent, 'TFormDatabase', 'CheckingDatabase',
            [Datamodule1.Db.Database]);
          SQLProcessor.Execute;
          // no error
          Datamodule1.Db.Commit;
          SplashClose;
        except
          Datamodule1.Db.Rollback;
          SplashClose;
          raise;
        end;
      finally
        SQLProcessor.Free;
      end;
    end;
  finally
    Query2.Free;
  end;
end;

//----------------------------------------------------------------------------
//  Drop constraints, indexes and fields not referenced in version N-1
//  and kept only for descending compatibility
//----------------------------------------------------------------------------
procedure DropOld;
begin
  // This field name is no more valid in a SQL statement with MySql >= 8
  // If it exists, it is better to drop it
  // If it doesn't exist, nothing will be done, and no issue is expected
  // The only drawback is that using MySql >= 8 it is impossible to migrate a database previously created with Gestinux 1.5 and MySql 5
  DataModule1.TableContacts.DropField('Function');
end;

//-------------------------------------------------------------------------
// To change fields names from old SalesInvoice reports
//-------------------------------------------------------------------------
function ReportLayoutLrfReplace(const aLrf: string): string;

begin
  Result := StringReplace(aLrf, 'InvoiceDate', 'DocDate',
    [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, 'DocNumber', 'Code', [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, 'InvoiceNumber', 'Code',
    [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, 'DocCode', 'Code', [rfReplaceAll, rfIgnoreCase]);
end;

//----------------------------------------------------------------------------
// Import in temporary table for one language
//----------------------------------------------------------------------------
procedure ImportCountriesFile(const aLanguageCode: string);

var
  SdfDataSet: TSdfDataSet;
  ImportFileName: TFileName;

begin
  ImportFileName := DIR_LANGUAGES + aLanguageCode + '_countries.txt';
  if not FileExists(ImportFileName) then
    exit;
  SdfDataSet := TSdfDataSet.Create(nil);
  try
    SdfDataSet.FileName := ImportFileName;
    SdfDataSet.Delimiter := ';';
    SdfDataSet.FirstLineAsSchema := True;
    SdfDataSet.FileMustExist := True;
    SdfDataSet.Active := True;
    SdfDataSet.RemoveBlankRecords;
    SdfDataSet.First;
    try
      while not SdfDataSet.EOF do
      begin
        Datamodule1.Db.InsertSql('CountriesImport',
          'CountryName,CountryCode,UserLanguage',
          StringSql(SdfDataSet.Fields[0].AsString) + ',' +
          Trim(StringSql(SdfDataSet.Fields[1].AsString)) + ',' +
          StringSql(aLanguageCode));
        SdfDataSet.Next;
      end;
      Datamodule1.Db.Commit;
    except
      Datamodule1.Db.Rollback;
      raise;
    end;
  finally
    SplashClose;
    SdfDataSet.Free;
  end;
end;
//----------------------------------------------------------------------------
// Import in tables from file
//----------------------------------------------------------------------------
procedure InitCountries(const aParent: TGForm);
begin
  if not Datamodule1.Db.Connected then
  begin
    CountriesToInit := True;
    exit;
  end;

  // Remove rows with CountryCodes.Code too long possibly inserted in previous versions
  Datamodule1.Db.ExecSql('DELETE FROM CountryCodes WHERE LENGTH(Code) > 2');
  Datamodule1.Db.ExecSql('DELETE FROM Countries WHERE LENGTH(CountryCode) > 2');
  // Remove rows with NULL codes possibly inserted in previous versions
  Datamodule1.Db.ExecSql('DELETE FROM Countries WHERE CountryCode IS NULL');

  // in 1.5 field Countries.CountryCode was NOT NULL (Required)
  // in 1.6 it is not used anymore, but we have to keep it in the TTable, only to be able to modify it to not required
  // in the following version only, it will be possible to remove it from the TTable, and possibly to drop it

  SplashShow(aParent, 'TFormCountries', 'CreatingCountries', []);

  // we don't use a temporary table to enforce compatibility
  Datamodule1.Db.ExecSql('DELETE FROM CountriesImport WHERE 1=1');

  // import in english
  ImportCountriesFile('en_US');
  if GetCurrentLanguage <> 'en_US' then
    // import in current language
    ImportCountriesFile(GetCurrentLanguage);

  // Add missing CountryCodes, creating Id
  SplashShow(aParent, 'TFormCountries', 'AddMissingCountryCodes', []);
  Datamodule1.Db.ExecSql(
    'INSERT INTO CountryCodes (Code, UpdateDate, UpdateUser) ' + //-
    '  SELECT DISTINCT CI.CountryCode, NOW(), CURRENT_USER() ' + //-
    '  FROM CountriesImport CI                               ' + //-
    '  LEFT JOIN CountryCodes CC ON CC.Code = CI.CountryCode ' + //-
    '  WHERE CC.Id IS NULL                                   ');

  // Add Codes for imported languages using CountryCodeId generated above
  SplashShow(aParent, 'TFormCountries', 'AddMissingCountryNames', []);
  Datamodule1.Db.ExecSql(
    'INSERT INTO Countries                                    ' + //-
    '   (CountryCodeId,CountryName,UserLanguage,CountryCode,  ' + //
    '    UpdateDate,UpdateUser )                              ' + //-
    '  SELECT DISTINCT CC.Id, CI.CountryName,CI.UserLanguage, ' + //-
    '                  CC.Code, NOW(), CURRENT_USER()         ' + //-
    '  FROM CountriesImport CI                                ' + //-
    '  JOIN CountryCodes CC                                   ' + //-
    '     ON CC.Code = CI.CountryCode                         ' + //-
    '  LEFT JOIN Countries  CN                                ' + //-
    '     ON CN.CountryCodeId = CC.Id                         ' + //-
    '    AND CN.UserLanguage = CI.UserLanguage                ' + //-
    '  WHERE CN.Id IS NULL                                    ');

  Datamodule1.Db.ExecSql('DELETE FROM CountriesImport WHERE 1=1');
  CountriesToInit := False;
end;

//----------------------------------------------------------------------------
//  Create only one record in this table
//----------------------------------------------------------------------------
procedure InitCompany;

begin
  if not Datamodule1.Db.ExistingQuery('SELECT 1 FROM Company ') then
    Datamodule1.Db.InsertSql( //-
      'Company', //-
      'LastDbVersion,MinDbVersion',
      StringSql(Database_version_expected) + ',' + //-
      StringSql(Database_version_expected));
end;

//----------------------------------------------------------------------------
//  Load Queries from distribution files
//----------------------------------------------------------------------------
procedure LoadQueries(const aCountryCode: string; const aExtension: string;
  const aReportType: string);

var
  Dir: string;
  S: TSearchRec;

begin
  Dir := IncludeTrailingPathDelimiter(DIR_REPORTS + aReportType);
  if FindFirst(Dir + aCountryCode + '_*' + aExtension, faAnyFile, S) = 0 then
    repeat
      UnitQueriesBase.Import(Dir + S.Name, aReportType, ChangeFileExt(S.Name, ''), 1);
    until FindNext(S) <> 0;
  FindClose(S);
end;

//----------------------------------------------------------------------------
//  Load ReportDefinitions from distribution files
//----------------------------------------------------------------------------
procedure LoadReportDefinitions(const aCountryCode: string; const aReportType: string);

var
  Dir: string;
  S: TSearchRec;
  Query: TGQuery;
  FileName: TFileName;

begin
  Dir := DIR_REPORTS + aReportType + DirectorySeparator;

  // 1) Create or replace distribution definitions
  if FindFirst(Dir + aCountryCode + '_*.ini', faAnyFile, S) = 0 then
    repeat
      UnitReportDefinitionsBase.Import(Dir + S.Name,
        aReportType, ChangeFileExt(S.Name, ''), 1);
    until FindNext(S) <> 0;
  FindClose(S);

  // 2) Remove distribution flag if file no more in distribution
  Datamodule1.Db.Rollback;
  try
    Query := TGQuery.Create(Datamodule1.db, //-
      'SELECT Id, DefinitionName                                     ' + //-
      'FROM Reports                                                  ' + //-
      'WHERE Distribution = 1 AND ReportType=' + StringSql(aReportType));
    try
      while not Query.EOF do
      begin
        FileName := Dir + ChangeFileExt(Query.Fields[1].AsString, '.ini');
        if not FileExists(FileName) then
          Datamodule1.Db.ExecSql('UPDATE Reports SET Distribution=0 Where Id=' +
            IdSql(Query.Fields[0].AsInteger));
        Query.Next;
      end;
      Datamodule1.Db.Commit;
    finally
      Query.Free;
    end;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;

//----------------------------------------------------------------------------
//  Load ReportLayouts from distribution files
//----------------------------------------------------------------------------
procedure LoadReportLayouts(const aCountryCode: string; const aReportType: string);

var
  Dir: string;
  S: TSearchRec;
  Query: TGQuery;
  FileName: TFileName;

begin
  Dir := DIR_REPORTS + aReportType + DirectorySeparator;

  // 1) Create or replace distribution reports
  if FindFirst(Dir + aCountryCode + '_*.lrf', faAnyFile, S) = 0 then
    repeat
      UnitReportLayoutsBase.Import(Dir + S.Name, aReportType,
        ChangeFileExt(S.Name, ''), 1);
    until FindNext(S) <> 0;
  FindClose(S);

  // 2) Remove distribution flag if file is no more in distribution
  try
    Query := TGQuery.Create(Datamodule1.db, //-
      'SELECT Id, LayoutName            ' + //-
      'FROM ReportLayouts               ' + //-
      'WHERE Distribution = 1           ' + //-
      '  AND ReportType=' + StringSql(aReportType));
    try
      while not Query.EOF do
      begin
        FileName := Dir + ChangeFileExt(Query.Fields[1].AsString, '.lrf');
        if not FileExists(FileName) then
          Datamodule1.Db.ExecSql( //-
            'UPDATE ReportLayouts ' + //-
            'SET Distribution=0   ' + //-
            'WHERE Id= ' + IdSql(Query.Fields[0].AsInteger));
        Query.Next;
      end;
      Datamodule1.Db.Commit;
    finally
      Query.Free;
    end;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;

end;

//----------------------------------------------------------------------------
//  Load Queries from distribution files
//----------------------------------------------------------------------------
procedure LoadAllQueries(const aCountryCode, aQueryType: string);

var
  Extension: string;
  Query: TGQuery;
  FileName_sql, FileName_dbms: TFileName;
  Dir: TFileName;

begin
  case Datamodule1.Db.GetDBMSType of
    DBMS_MySql: Extension := '.mysql';
    DBMS_PgSql: Extension := '.pgsql';
    else
      Extension := '.sql';
  end;

  // 1) Create or replace distribution queries
  if Extension <> '.sql' then
    // queries specific to the current dbms
    LoadQueries(aCountryCode, Extension, aQueryType);
  // queries valid for any dbms
  LoadQueries(aCountryCode, '.sql', aQueryType);

  // 2) Remove distribution flag if file no more in distribution
  Dir := IncludeTrailingPathDelimiter(DIR_REPORTS + aQueryType);
  try
    Query := TGQuery.Create(Datamodule1.db, //-
      'SELECT Id, Name                      ' + //-
      'FROM Queries                         ' + //-
      'WHERE Distribution = 1               ' + //-
      '  AND ReportType=' + StringSql(aQueryType));
    try
      while not Query.EOF do
      begin
        FileName_dbms := Dir + ChangeFileExt(Query.Fields[1].AsString,
          Extension);
        FileName_sql := ChangeFileExt(FileName_dbms, '.sql');
        if not FileExists(FileName_dbms) and not FileExists(FileName_sql) then
          Datamodule1.Db.ExecSql('UPDATE Queries SET Distribution=0 Where Id=' +
            IdSql(Query.Fields[0].AsInteger));
        Query.Next;
      end;
      Datamodule1.Db.Commit;
    finally
      Query.Free;
    end;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;

//----------------------------------------------------------------------------
//  Load ReportDefinitions from distribution files
//----------------------------------------------------------------------------
procedure LoadAllReportDefinitions(const aCountryCode: string);

begin
  LoadReportDefinitions(aCountryCode, 'GeneralLedger');
  LoadReportDefinitions(aCountryCode, 'Journal');
  LoadReportDefinitions(aCountryCode, 'Balance');
  LoadReportDefinitions(aCountryCode, 'BalanceSheet');
  LoadReportDefinitions(aCountryCode, 'AccountingExport');
end;

//----------------------------------------------------------------------------
//  Load ReportLayouts from distribution files
//----------------------------------------------------------------------------
procedure LoadAllReportLayouts(const aCountryCode: string);

begin
  LoadReportLayouts(aCountryCode, 'GeneralLedger');
  LoadReportLayouts(aCountryCode, 'Journal');
  LoadReportLayouts(aCountryCode, 'Balance');
  LoadReportLayouts(aCountryCode, 'BalanceSheet');
  LoadReportLayouts(aCountryCode, 'SalesDoc');
end;

//----------------------------------------------------------------------------
//  Load and update distributed Queries
//----------------------------------------------------------------------------
procedure InitQueries;

begin
  // Load national queries
  LoadAllQueries(GetCountryCode, 'AccountingExport');
  LoadAllQueries(GetCountryCode, 'RW_SqlQueries');
  // Load international queries
  LoadAllQueries('', 'AccountingExport');
  LoadAllQueries('', 'RW_SqlQueries');
end;

//----------------------------------------------------------------------------
//  Load and update distributed ReportDefinitions and Layouts
//----------------------------------------------------------------------------
procedure InitReports;

begin
  // Load international layouts
  LoadAllReportLayouts(GetCountryCode);
  // Load national layouts
  LoadAllReportLayouts('');
  // Load international definitions
  LoadAllReportDefinitions(GetCountryCode);
  // Load national definitions
  LoadAllReportDefinitions('');
end;

//------------------------------------------------------------------------------------
//  Read the last version stored in a field 'LastDbVersion' of the table by Version >= 1.0
//  And the minimal compatible version stored in a field 'MinDbVersion' of Table Company by Version >= 1.1 (or the default value by Version < 1.1)
//------------------------------------------------------------------------------------
procedure ReadDbVersions(const aTable: TGTable;
  out aCurrentVersion, aMinDbVersion: string; const aDefaultMinDbVersion: string);
var
  Query: TGQuery;
begin
  try
    if aTable.FieldExists('MinDbVersion') then
      Query := TGQuery.Create(Datamodule1.Db,
        'SELECT LastDbVersion, MinDbVersion FROM ' + aTable.TableName)
    else
      Query := TGQuery.Create(Datamodule1.Db, 'SELECT LastDbVersion, ' +
        StringSql(aDefaultMinDbVersion) + ' FROM ' + aTable.TableName);
    try
      aCurrentVersion := Query.Fields[0].AsString;
      aMinDbVersion := Query.Fields[1].AsString;
    finally
      Query.Free;
    end;
  except
    aCurrentVersion := '';
    aMinDbVersion := '';
  end;
end;

//----------------------------------------------------------------------------
//  After connect, check and create missing tables, fields, indexes
//  Perform some updates due to schema changes

//  Must be explicitely called before any interactive database usage
//----------------------------------------------------------------------------
procedure CheckDatabaseInteractive(const aParent: TGForm;
  const aCheckAfterConnect: TCheckAfterConnect);
var
  LastVersionRead, MinDbVersionRead: string;
begin
  // nothing todo if connected only to server
  if (Datamodule1.Db.Database = Datamodule1.Db.NoDatabase) or
    (aCheckAfterConnect = NeverCheck) then
    exit;

  if aCheckAfterConnect <> AlwaysCheck then
  begin
    // Get the last version used, and the minimal version possible
    ReadDbVersions(Datamodule1.Tablecompany, LastVersionRead, MinDbVersionRead, '0.5');

    if LastVersionRead = '' then
    begin
      // Database version is blank.
      // This can occur after a script producing an empty Company Table
      // The Company table might have been deleted and created, and the insert not commited.
      DisplayMessage(aParent, 'TFormDatabase', 'DataBaseVersionNotFound',
        [], mtError, '');
      Datamodule1.Db.Connected := False;
      Abort;
    end;

    // Check compatibility
    if Version < MinDbVersionRead then
    begin
      // Database was already used or reorganized with a too high version
      DisplayMessage(aParent, 'TFormDatabase', 'DataBaseVersionTooHigh',
        [Version, MinDbVersionRead], mtError, '');
      Datamodule1.Db.Connected := False;
      Abort;
    end;

    if LastVersionRead < MinDbVersionRequired then
    begin
      // Database version is too old for this software release
      DisplayMessage(aParent, 'TFormDatabase', 'DataBaseVersionTooLow',
        [Version, MinDbVersionRequired], mtError, '');
      Datamodule1.Db.Connected := False;
      Abort;
    end;

    if aCheckAfterConnect = VersionCheck then
    begin
      if LastVersionRead = Database_version_expected then
        // no reorganization to do
        exit
      else if LastVersionRead > Database_version_expected then
      begin
        // Database was used by an higher version
        LoadDowngradeQuery(aParent, LastVersionRead);

        // we store the expected version in Company.LastVersion
        // to trigger a reorganization if we use later an higher version
        // in this situation the MinDbVersion remains the same as defined and read previously
        Datamodule1.Db.WriteLastVersion(Datamodule1.TableCompany.TableName,
          {LastVersion=}Database_version_expected,
          {MinDbVersion=}MinDbVersionRead);

        // go on with reorganisation
      end
      else
      if DisplayMessage(aParent, 'TFormDatabase', 'DatabaseOlderThanCurrentVersion',
        [LastVersionRead, Version], mtConfirmation, '') = mrNo then
      begin
        // no reorg wanted : get a confirmation
        if DisplayMessage(aParent, 'TFormDatabase', 'ConfirmNoCheck',
          [], mtConfirmation, '') = mrYes then
          exit;
        // disconnect and abort
        Datamodule1.Db.Connected := False;
        abort;
      end;

    end;
  end;

  // Check, Init, Reorganize all tables
  SplashShow(aParent, 'TFormDatabase', 'CheckingDatabase', [Datamodule1.Db.Database]);
  try
    Datamodule1.Db.Check;
    DropOld;
    //000
    CheckTable(aParent, Datamodule1.TableCountriesImport);
    CheckTable(aParent, Datamodule1.TableCountryCodes);
    CheckTable(aParent, Datamodule1.TableCountries);
    InitCountries(aParent);
    CheckTable(aParent, Datamodule1.TableCompany);
    InitCompany;
    CheckTable(aParent, Datamodule1.TableQueries);
    InitQueries;
    CheckTable(aParent, Datamodule1.TableReports);
    CheckTable(aParent, Datamodule1.TableReportDefinitions);
    CheckTable(aParent, Datamodule1.TableReportLayouts);
    InitReports;
    //100
    CheckTable(aParent, Datamodule1.TableAccounts);
    CheckTable(aParent, Datamodule1.TableJournals);
    CheckTable(aParent, Datamodule1.TableJournalsLocks);
    // 200
    CheckTable(aParent, Datamodule1.TableMoves);
    CheckTable(aParent, Datamodule1.TableMoveLines);
    CheckTable(aParent, Datamodule1.TableFiscalYears);
    CheckTable(aParent, Datamodule1.TableReconciliations);
    CheckTable(aParent, Datamodule1.TableMoveTemplates);
    CheckTable(aParent, Datamodule1.TableMoveLinesTemplates);
    // 300
    CheckTable(aParent, Datamodule1.TableBankStatements);
    CheckTable(aParent, Datamodule1.TableBankStatementsMoveLines);
    // 400
    CheckTable(aParent, Datamodule1.TableCustomerGroups);
    CheckTable(aParent, Datamodule1.TableAreas);
    CheckTable(aParent, Datamodule1.TableSalesCategories);
    CheckTable(aParent, Datamodule1.TableSalesCategoriesTaxes);
    CheckTable(aParent, Datamodule1.TableContactTitles);
    CheckTable(aParent, Datamodule1.TableTariffs);
    CheckTable(aParent, Datamodule1.TablePaymentModes);
    CheckTable(aParent, Datamodule1.TablePaymentModesDues);
    // 500
    CheckTable(aParent, Datamodule1.TableContacts);
    CheckTable(aParent, Datamodule1.TableCustomers);
    CheckTable(aParent, Datamodule1.TableCustomerAddresses);
    CheckTable(aParent, Datamodule1.TableCustomerContacts);
    // 600
    CheckTable(aParent, Datamodule1.TableUnits);
    CheckTable(aParent, Datamodule1.TableTaxes);
    CheckTable(aParent, Datamodule1.TableProductGroups);
    CheckTable(aParent, Datamodule1.TableProducts);
    CheckTable(aParent, Datamodule1.TableWarehouses);
    CheckTable(aParent, Datamodule1.TableProductsStocks);
    // 700
    CheckTable(aParent, Datamodule1.TableSalesDocs);
    CheckTable(aParent, Datamodule1.TableSalesDocsLines);
    CheckTable(aParent, Datamodule1.TableSalesDocsDues);
    CheckTable(aParent, Datamodule1.TableCustomerDuesPayments);
    CheckTable(aParent, Datamodule1.TableSalesInvoicesTaxesPayments);
    CheckTable(aParent, Datamodule1.TableProductSalesAccounts);
    CheckTable(aParent, Datamodule1.TableProductTaxes);
    CheckTable(aParent, Datamodule1.TableProductTariffs);
    CheckTable(aParent, Datamodule1.TableSalesDocsLinesTaxes);
    CheckTable(aParent, Datamodule1.TableQuotesLines);
    CheckTable(aParent, Datamodule1.TableOrdersLines);
    CheckTable(aParent, Datamodule1.TableSalesInvoicesMoves);
    CheckTable(aParent, Datamodule1.TableSalesInvoiceLines);
    // Store last expected version in table Company
    Datamodule1.Db.WriteLastVersion(Datamodule1.TableCompany.TableName,
      Database_version_expected,
      MinDbVersionRequired);
    Datamodule1.Db.Commit;
    SplashClose;
  finally
    SplashClose;
  end;
end;

procedure ConnectAndCheckDatabase(const aParent: TGForm);

begin
  while not (Datamodule1.Db.Connected and Datamodule1.Db.Ping) do
  begin
    if not Assigned(FormDatabase) then
      // create form, not visible, just to load parameters
      FormDatabase := TFormDatabase.Create(aParent);
    // try to connect to last used or, if none, to first registered database
    FormDatabase.TryConnectDatabase(Datamodule1.Db, FormDatabase.EditDatabase.Text,
      VersionCheck);
    if Datamodule1.Db.Connected then
      // ok
      exit;
    // still not connected, show form to select the database
    if not FormDatabase.ShowModal = mrOk then
      Abort;
    if Assigned(FormDatabase.ProcCheckDatabase) then
      FormDatabase.ProcCheckDatabase(aParent, VersionCheck);
    if CountriesToInit then
      InitCountries(aParent);
  end;
end;

end.
