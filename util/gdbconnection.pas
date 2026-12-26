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

// As part of Gestinux_base package, this unit must not
// contain any references to GUI objects or units

unit GDbConnection;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  LResources,
  Forms,
  Controls,
  DB,
  ZConnection,
  ZDataset,
  ZAbstractTable,
  ZDatasetParam,
  GCommon,
  GDbConnectionBase;

type
  TWithLock = (WITH_LOCK, WITHOUT_LOCK);

type
  // to reduce dependances to Zeos
  TGSqlParam = TZParam;

function SqlPostCreateDatabase(aDbmsType: TDbmsType): string;
function SqlPostDropDatabase(aDbmsType: TDbmsType): string;

procedure StringsToParam(const aStrings: TStrings; const aParam: TGSqlParam);

type

  { TGDbConnection }
  TGDbConnection = class(TGDbConnectionBase)
  private
    procedure Change_Password_mysql(const aNewPassword: string);
    procedure Change_Password_pgsql(const aNewPassword: string);
    procedure Check_pgsql;
    procedure CreateDatabase_MySql(const aDatabaseName: string);
    procedure CreateDatabase_PgSql(const aDatabaseName: string);
  public
    procedure CreateDatabase(const aName: string);
    procedure DropTable(const aTableName: string);
    function LastInsertedId(const aTableName: string;
      const aReturnedFieldName: string = 'Id'): integer;
    function InsertSql(const aTableName, aFieldList, aValueList: string;
      const aReturnedFieldName: string = ''): integer;
    function NoDatabase: string;
    function SelectSql(const Sql: string): string;
    function SelectSqlDate(const Sql: string): Tdatetime;
    function SelectSqlInteger(const Sql: string): integer;
    function GetDatabasesList: TStringList;
    procedure WriteLastVersion(const aTableName: string;
      const aCurrentVersion, aMinDbVersion: string);
    procedure Rollback; override;
    function SqlConnectionId: string;
    function SqlProcessesTable: string;
    function SqlProcessesTableId(const aAlias: string): string;
    function IsAdmin: boolean;
    procedure Change_Password(const aNewPassword: string);
    procedure Check;
  end;

  { TGQuery }

  TGQuery = class(TGQueryBase)
  public
    constructor Create(const aDbConnection: TGDbConnectionBase; const aSql: string;
      const aWithLock: TWithLock = WITHOUT_LOCK); overload;
    procedure Select(const aDbConnection: TGDbConnection; const aSql: string); overload;
    procedure Select(const aSql: string); overload;
    procedure ExecSql; override;
  end;

procedure Register;

implementation

uses
  ZdbcIntFs,
  ZClasses,
  LCLType,
  GTranslations,
  GTranslationsBase,
  GTable;

{============================= General Functions ===============================}

procedure Register;
begin
  RegisterComponents('Gestinux', [TGDbConnection, TGQuery, TGTable]);
end;

//---------------------------------------------------------------------------
//  Copy Memo Lines To a TParam
//---------------------------------------------------------------------------
procedure StringsToParam(const aStrings: TStrings; const aParam: TGSqlParam);

var
  Stream: TStream;

begin
  Stream := TMemoryStream.Create;
  try
    aStrings.SaveToStream(Stream);
    Stream.Position := 0;
    aParam.LoadFromStream(Stream, ftMemo);
  finally
    Stream.Free;
  end;
end;

{============================= TGQuery ========================================}

constructor TGQuery.Create(const aDbConnection: TGDbConnectionBase;
  const aSql: string; const aWithLock: TWithLock );
begin
  inherited Create ( aDbConnection, aSql, aWithLock = WITH_LOCK );
end;

//-----------------------------------------------------------------------------
// Execute a query after selecting a database
// Cursor is modified during the query
//-----------------------------------------------------------------------------
procedure TGQuery.Select(const aDbConnection: TGDbConnection; const aSql: string);

var
  OldCursor: TCursor;
begin
  OldCursor := Screen.Cursor;
  Screen.Cursor := crHourGlass;
  Application.ProcessMessages;
  try
    inherited Select ( aDbConnection, aSql );
  finally
    Screen.Cursor := OldCursor;
  end;
end;

//-----------------------------------------------------------------------------
// Execute another query on the same database
//-----------------------------------------------------------------------------
procedure TGQuery.Select(const aSql: string);

begin
  Select(TGDbConnection(Connection), aSql);
end;

// -----------------------------------------------------------------------------
// Check database still alive before executing a Query
// if not the transaction has been rollbacked
// -----------------------------------------------------------------------------
procedure TGQuery.ExecSql;
begin
  if not Connection.Ping then
    raise EGDbError.Create ( 'ServerHasGone', '', Sql.Text, Connection.HostName );
  inherited ExecSql;
end;

{============================= TGDbConnection =================================}
function TGDbConnection.SqlConnectionId: string;

begin
  case GetDBMSType of
    DBMS_MySql: Result := 'CONNECTION_ID()';
    DBMS_PgSql: Result := 'CAST(pg_backend_pid() AS VARCHAR)';
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;

function TGDbConnection.SqlProcessesTable: string;

begin
  case GetDBMSType of
    DBMS_MySql: Result := 'INFORMATION_SCHEMA.PROCESSLIST';
    DBMS_PgSql: Result := 'pg_stat_activity';
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;

function TGDbConnection.SqlProcessesTableId(const aAlias: string): string;

begin
  case GetDBMSType of
    DBMS_MySql: Result := aAlias + '.Id';
    DBMS_PgSql: Result := 'CAST(' + aAlias + '.datid AS VARCHAR)';
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;

//-----------------------------------------------------------------------------
// Returns the name of database to specify for a mere server connection
//-----------------------------------------------------------------------------
function TGDbConnection.NoDatabase: string;

begin
  case GetDbmsType of
    DBMS_PgSql: Result := 'postgres';
    else
      Result := '';
  end;
end;

//------------------------------------------------------------------------------------
//  Drops a table if exists, no error if it doesn't exist
//------------------------------------------------------------------------------------
procedure TGDbConnection.DropTable(const aTableName: string);

var
  TableList: TStringList;

begin
  TableList := TStringList.Create;
  try
    CheckConnected;
    GetTableNames(aTableName, TableList);
    TableList.CaseSensitive := False;
    if TableList.IndexOf(aTableName) >= 0 then
      ExecSql('DROP TABLE ' + aTableName);
  finally
    TableList.Free;
  end;
end;

//-----------------------------------------------------------------------------
// For MySql : List of available databases in the server
//-----------------------------------------------------------------------------
function SqlDatabasesList_mysql: string;

begin
  Result := 'SELECT Schema_name                                    ' + //-
    'FROM Information_schema.SCHEMATA                      ' + //-
    'WHERE Schema_name <> ' + StringSql('information_schema') + //-
    '  AND Schema_name <> ' + StringSql('performance_schema');
end;

//-----------------------------------------------------------------------------
// For PgSql : List of available databases in the server
//-----------------------------------------------------------------------------
function SqlDatabasesList_pgsql: string;

begin
  Result := 'SELECT datname                                        ' + //-
    'FROM pg_database                                      ' + //-
    'WHERE datname <> ' + StringSql('postgres') + '        ' + //-
    '  AND datname NOT LIKE ' + StringSql('template%');
end;

//-----------------------------------------------------------------------------
// List of available databases in the server, excluded system specific databases
//-----------------------------------------------------------------------------
function TGDbConnection.GetDatabasesList: TStringList;

var
  Sql: string;
  Query: TZQuery;

begin
  Result := TStringList.Create;
  case GetDbmsType of
    Dbms_mysql: Sql := SqlDatabasesList_mysql;
    Dbms_pgSql: Sql := SqlDatabasesList_pgsql;
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;

  Query := TGQuery.Create(Self, Sql);
  try
    while not Query.EOF do
    begin
      Result.Add(Query.Fields[0].Value);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

//-----------------------------------------------------------------------------
// For PostgreSQL : Create a language on the server
//-----------------------------------------------------------------------------
function SqlCreateLanguage_PgSql: string;

begin
  Result := 'CREATE LANGUAGE ''plpgsql'';' + CRLF;
end;

//-----------------------------------------------------------------------------
// For PostgreSQL : create a function used in the trigger
//-----------------------------------------------------------------------------
function SqlCreateFunction_Upd_row_PgSql: string;

begin
  Result :=
    'CREATE OR REPLACE FUNCTION upd_row() RETURNS trigger AS ' + CRLF + //-
    '$BODY$ ' + CRLF + //-
    'BEGIN ' + CRLF + //-
    '  NEW.UpdateDate=NOW(); ' + CRLF + //-
    '  NEW.UpdateUser=CURRENT_USER; ' + CRLF + //-
    '  RETURN NEW; ' + CRLF + //-
    'END; ' + CRLF + //-
    '$BODY$ ' + CRLF + //-
    'LANGUAGE ''plpgsql'';';
end;

//------------------------------------------------------------------------------
// To be executed after every new database creation
//------------------------------------------------------------------------------
function SqlPostCreateDatabase_PgSql: string;

begin
  Result := SqlCreateLanguage_PgSql + CRLF + SqlCreateFunction_Upd_row_PgSql;
end;

function SqlPostCreateDatabase(aDbmsType: TDbmsType): string;

begin
  case aDbmsType of
    Dbms_MySql: Result := '';
    Dbms_PgSql: Result := SqlPostCreateDatabase_PgSql;
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;

//------------------------------------------------------------------------------
// To be executed after every new database drop
//------------------------------------------------------------------------------
function SqlPostDropDatabase_PgSql: string;

begin
  Result :=
    'DROP FUNCTION IF EXISTS upd_row();' + CRLF + CRLF + //-
    'DROP LANGUAGE IF EXISTS ''plpgsql'';' + CRLF;  //-
end;



function SqlPostDropDatabase(aDbmsType: TDbmsType): string;

begin
  case aDbmsType of
    Dbms_MySql: Result := '';
    Dbms_PgSql: Result := SqlPostDropDatabase_PgSql;
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;

//-----------------------------------------------------------------------------
// For MySQL or MariaDb : CreateDatabase

// MySQL objects are NOT case sensitive when accessed by ZEOS.
// We must surround them with double quotes to make them case sensitive in SQL
//-----------------------------------------------------------------------------
procedure TGDbConnection.CreateDatabase_MySql(const aDatabaseName: string);

begin
  ExecSqlDataDefinition('CREATE DATABASE `' + aDatabaseName +
    '` CHARACTER SET UTF8 COLLATE utf8_general_ci', aDatabaseName, 'ErrorCreatingDatabase' );
end;

//-----------------------------------------------------------------------------
// For PostgreSQL : CreateDatabase

// PostgreSQL objects are case sensitive when accessed by ZEOS.
// We must surround them with double quotes to make them case sensitive in SQL

// We create a trigger function used to assign system date to fields UpdateDate
// This trigger will be added to each table after table creation
//-----------------------------------------------------------------------------
procedure TGDbConnection.CreateDatabase_PgSql(const aDatabaseName: string);

var
  OldTransactIsolationLevel: TZTransactIsolationLevel;

begin
  try
    OldTransactIsolationLevel := TransactIsolationLevel;
    TransactIsolationLevel := tiNone;
    // create database, connected to server
    ExecSqlDataDefinition('CREATE DATABASE "' + aDatabaseName +
      '" WITH ENCODING=''UTF8'' CONNECTION LIMIT=-1', aDatabaseName, 'ErrorCreatingDatabase');
    // must connect to the created database, not to the server
    Connected := False;
    Database := aDatabaseName;
    Connected := True;
    // create language if not existing
    if not ExistingQuery('SELECT 1 FROM pg_language WHERE lanname = ' +
      StringSql('plpgsql')) then
      ExecSqlRaise(SqlCreateLanguage_PgSql);
    // create a function to Update field UpdateDate
    ExecSqlDataDefinition(SqlCreateFunction_Upd_row_PgSql, 'upd_row',
      'ErrorCreatingFunction');
  finally
    TransactIsolationLevel := OldTransactIsolationLevel;
  end;
end;

//-----------------------------------------------------------------------------
// CreateDatabase + additional trigger when required by gestinux, depending on DBMS
//-----------------------------------------------------------------------------
procedure TGDbConnection.CreateDatabase(const aName: string);

begin
  Database := '';
  case GetDbmsType of
    Dbms_mysql: CreateDatabase_MySql(aName);
    Dbms_pgSql: CreateDatabase_pgSql(aName);
    else raise Exception.Create(UnsupportedDBMSProtocol);
  end;
  Database := aName;
  Catalog := aName;
end;

//----------------------------------------------------------------------------------------------
//  Should be used by the application in after connect event, to mark the last version checked
//----------------------------------------------------------------------------------------------
procedure TGDbConnection.WriteLastVersion(const aTableName: string;
  const aCurrentVersion, aMinDbVersion: string);

begin
  if not ExistingQuery('SELECT 1 FROM ' + aTableName) then
    InsertSql(aTableName, 'LastDbVersion,MinDbVersion',
      StringSql(aCurrentVersion) + ',' + StringSql(aMinDbVersion))
  else
  begin
    ExecSql('UPDATE ' + aTableName + ' SET LastDbVersion=' +
      StringSql(aCurrentVersion));
    ExecSql('UPDATE ' + aTableName + ' SET MinDbVersion=' +
      StringSql(aMinDbVersion) + 'WHERE COALESCE(MinDbVersion,'''') < ' +
      StringSql(aMinDbVersion));
  end;
end;

//-----------------------------------------------------------------------------------------
//  Rollback if transaction was started, and without error when no transaction was started
//-----------------------------------------------------------------------------------------
procedure TGDbConnection.Rollback;

begin
  if InTransaction and Ping then
    inherited Rollback;
end;

//------------------------------------------------------------------------------
// returns True if user is DbAdministrator
//------------------------------------------------------------------------------
function TGDbConnection.IsAdmin: boolean;

var
  Query: TGQuery;

begin
  Result := False;
  case GetDBMSType of
    DBMS_MySql:
    begin
      Query := TGQuery.Create(Self, //-
        'SELECT MIN(Super_priv)  ' + //-
        'FROM mysql.user         ' + //-
        'WHERE user = ' + StringSql(User));
      try
        Result := Query.Fields[0].AsString = 'Y';
      finally
        Query.Free;
      end;
    end;
    DBMS_PgSql:
    begin
      Query := TGQuery.Create(Self, //-
        'SELECT rolsuper         ' + //-
        'FROM pg_authid          ' + //-
        'WHERE rolname = ' + StringSql(User));
      try
        Result := Query.Fields[0].AsBoolean;
      finally
        Query.Free;
      end;
    end
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;


//------------------------------------------------------------------------------------
//  Select query returning only one field.
//  Returns an empty string or zero when not found
//------------------------------------------------------------------------------------
function TGDbConnection.SelectSql(const Sql: string): string;

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(Self, Sql);
  try
    if Query.EOF or Query.Fields[0].IsNull then
      Result := EmptyString
    else
      Result := Query.Fields[0].AsString;
  finally
    Query.Free;
  end;
end;

//------------------------------------------------------------------------------------
//  Select query returning only one date field.
//  Returns date zero when not found
//------------------------------------------------------------------------------------
function TGDbConnection.SelectSqlDate(const Sql: string): Tdatetime;

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(Self, Sql);
  try
    Result := Query.Fields[0].AsDateTime;
  finally
    Query.Free;
  end;
end;

//------------------------------------------------------------------------------------
//  Select query returning only one numeric field.
//  Returns zero when not found
//------------------------------------------------------------------------------------
function TGDbConnection.SelectSqlInteger(const Sql: string): integer;

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(Self, Sql);
  try
    if Query.EOF or Query.Fields[0].IsNull then
      Result := 0
    else
      Result := Query.Fields[0].AsInteger;
  finally
    Query.Free;
  end;
end;

function TGDbConnection.LastInsertedId(const aTableName: string;
  const aReturnedFieldName: string): integer;

begin
  // returns inserted id
  case GetDbmsType of
    Dbms_MySql: Result := SelectSqlInteger('SELECT LAST_INSERT_ID() FROM ' + aTableName);
    Dbms_PgSql: Result := SelectSqlInteger('SELECT MAX(' + aReturnedFieldName +
        ') FROM ' + aTableName);
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;// case
end;

//--------------------------------------------------------------------------------------------------
//  Insert a row and returns an Id, depending on Dbms
//  UpdateDate and UpdateUser are added since non required fields are actually required in INSERT and with default configuration
//--------------------------------------------------------------------------------------------------
function TGDbConnection.InsertSql(const aTableName, aFieldList, aValueList: string;
  const aReturnedFieldName: string = ''): integer;

var
  Sql: string;
  FieldList, ValueList : string;

begin
  FieldList += ', UpdateDate, UpdateUser';
  ValueList += ', NOW(), CURRENT_USER()';
  Sql := 'INSERT INTO ' + aTableName + ' (' + aFieldList + ') VALUES (' +
    aValueList + ')';
  ExecSqlRaise(Sql);
  if aReturnedFieldName = '' then
    Result := 0
  else
    Result := LastInsertedId(aTableName, aReturnedFieldName);
end;

//------------------------------------------------------------------------------
// change password for MySql
//------------------------------------------------------------------------------
procedure TGDbConnection.Change_Password_mysql(const aNewPassword: string);

begin
  ExecSql('SET PASSWORD = PASSWORD(' + StringSql(aNewPassword) + ');');
end;

//------------------------------------------------------------------------------
// change password for PgSql :
//     - user must not be surrounded by quotes !
//     - password is sent non hashed, unless SSL connection is setup
//------------------------------------------------------------------------------
procedure TGDbConnection.Change_Password_pgsql(const aNewPassword: string);

begin
  ExecSql('ALTER USER ' + User + ' PASSWORD ' + StringSql(aNewPassword));
end;

//------------------------------------------------------------------------------
// Change password depending on DBMS
//------------------------------------------------------------------------------
procedure TGDbConnection.Change_Password(const aNewPassword: string);

begin
  case GetDBMSType of
    DBMS_MySql: Change_password_mysql(aNewPassword);
    DBMS_PgSql: Change_password_pgsql(aNewPassword);
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;

//------------------------------------------------------------------------------
// Check some database objects
// possibly missing if the database was not created by Gestinux
//------------------------------------------------------------------------------
procedure TGDbConnection.Check_pgsql;

begin
  // language
  if not ExistingQuery('SELECT 1 FROM pg_language WHERE lanname = ' +
    StringSql('plpgsql')) then
    ExecSql(SqlCreateLanguage_PgSql);

  // function upd_row for triggers
  if not ExistingQuery('SELECT 1 FROM pg_proc WHERE proname = ' +
    StringSql('upd_row')) then
    ExecSql(SqlCreateFunction_Upd_row_PgSql);
end;

procedure TGDbConnection.Check;

begin
  case GetDBMSType of
    DBMS_MySql: ; // nothing todo
    DBMS_PgSql: Check_pgsql;
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;

//------------------------------------------------------------------------------
// Initialization
//------------------------------------------------------------------------------
initialization
  // NOT created by :  lazres gdbconnection.lrs tgdbconnection.xpm tgquery.xpm tgtable.xpm (TODO)
  {$I lrs/gdbconnection.lrs}

end.
