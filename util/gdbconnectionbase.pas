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
unit GDbConnectionBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  Db,
  ZConnection,
  ZDataset,
  ZDbcIntFs,
  ZExceptions,
  GCommon;

type
  TDBMSType = (DBMS_MySql, DBMS_PgSql, DBMS_Unsupported);

type
  EGDbError = class(Exception)
    FMessageId : string;
    FObjectName : string;
    FSql : string;
    public
      constructor Create(const aMessageId: string; const aErrorMessage : string; const aSql: string = ''; const aObjectName: string = ''); reintroduce;
      property Sql : string read FSql;
      property MessageId : string read FMessageId;
      property ObjectName : string read FObjectName;
  end;

  EGDbConnectionError = class(Exception)
    FUser : string;
    FHost : string;
    FDatabase : string;
    public
      constructor Create(const aMessageId: string; const aErrorMessage,aUser, aHost : string; const aDatabase : string = ''); reintroduce;
      property User : string read FUser;
      property Host : string read FHost;
      property Database : string read FDatabase;
  end;

  EGDbTableLocked = class(Exception)
    end;

  EGDbMetadataError = class(EGDbError)

  end;

type
  TFieldInfo = record
    FieldName: string;
    Column_type: string;
    DataType: TFieldType;
    Size: word;
    Column_default: string;
    Required: boolean;
    Auto_inc: boolean;
  end;

  TFieldsInfo = array of TFieldInfo;

type

  { TGDbConnectionBase }

  TGDbConnectionBase = class(TZConnection)
  public
      constructor Create(AOwner: TComponent);
      function SelectSql(const Sql: string): string;
      function SelectSqlDate(const Sql: string): Tdatetime;
      function SelectSqlInteger(const Sql: string): integer;
      function GetDBMSType: TDBMSType;
      procedure ExecSqlDataDefinition(const aSql, aObjectName, aMessage: string);
      procedure ExecSqlRaise(const aSql: string);
      procedure ExecSql(const aSql: string);
      function ExistingQuery(const Sql: string): boolean;
      {$IFDEF SQLDEBUG}
      // set this directive in options to have a log
      procedure LogSql(const aSql: string);
      {$ENDIF}
  end;

  TGQueryBase = class(TZQuery)
  public
    procedure Select(const aDbConnection: TGDbConnectionBase; const aSql: string); overload;
    procedure Select(const aSql: string); overload;
    constructor Create(const aDbConnection: TGDbConnectionBase; const aSql: string;
      const aWithLock: boolean = false); overload;
  end;

function StringSql(const aString: string): string;
function DateSql(const aDate: TDateTime): string;
function DateTimeSql(const aDateTime: TDateTime): string;
function BoolSql(const aBool: boolean): string;
function IdSql(const aId: TId): string;
function EmptyStringSql: string;
function AddWhereClause(const aWhereClause, aNewClause: string): string;
function ExtractQuotes(aString: string): string;

function DecodeProtocol(const aProtocol: TDBMSType): string;
function EncodeProtocol(const aProtocolName: string): TDBMSType;
function DecodeProtocolToZeos(const aProtocol: TDBMSType): string;
function EncodeProtocolFromZeos(const aProtocolName: string): TDBMSType;

const
  UnsupportedDBMSProtocol = 'Unsupported DBMS protocol';
  PRIMARY_KEY = 'PRIMARY KEY';

implementation

uses
  ZClasses;

//--------------------------------------------------------------------------------
//  Duplicates quotes in the source string and returns a string surrounded by quotes
//--------------------------------------------------------------------------------
function StringSql(const aString: string): string;
begin
  Result := QuotedStr(aString);
end;
// --------------------------------------------------------------------------
// Returns a date formatted for MySql, and surrounded with simple quotes
// Date 0 is converted to NULL
// --------------------------------------------------------------------------
function DateSql(const aDate: TDateTime): string;
begin
  if aDate = 0 then
    Result := 'NULL'
  else
    Result := QuotedStr(FormatDateTime('yyyy-mm-dd', aDate));
end;
// --------------------------------------------------------------------------
// Returns a date and time formatted for MySql, and surrounded with simple quotes
// Date 0 is converted to NULL
// --------------------------------------------------------------------------
function DateTimeSql(const aDateTime: TDateTime): string;
begin
  if aDateTime = 0 then
    Result := 'NULL'
  else
    Result := QuotedStr(FormatDateTime('yyyy-mm-dd hh:nn:ss', aDateTime));
end;
//----------------------------------------------------------------------------
//  Returns a boolean value as a MySql string : true=>'1'  false=> '0'
//----------------------------------------------------------------------------
function BoolSql(const aBool: boolean): string;
begin
  if aBool then
    Result := '1'
  else
    Result := '0';
end;
//----------------------------------------------------------------------------
//  Returns Id converted to text or NULL when Id is 0
//----------------------------------------------------------------------------
function IdSql(const aId: TId): string;
begin
  if aId = 0 then
    Result := 'NULL'
  else
    Result := IntToStr(aId);
end;

// --------------------------------------------------------------------------
// Returns an empty string for SQL Syntax, surrounded with simple quotes
// --------------------------------------------------------------------------
function EmptyStringSql: string;
begin
  Result := QuotedStr(EmptyString);
end;

//-------------------------------------------------------------------------------
//  Add a clause with AND
//-------------------------------------------------------------------------------
function AddWhereClause(const aWhereClause, aNewClause: string): string;
begin
  if aWhereClause = EmptyString then
    Result := ' WHERE '
  else
    Result := aWhereClause + ' AND ';
  Result := Result + aNewClause;
end;

//-------------------------------------------------------------------------------
//  Remove Quotes  (to be moved to GdbConnectionBase)
//-------------------------------------------------------------------------------
function ExtractQuotes(aString: string): string;

var
  TmpChar: PChar;

begin
  TmpChar := StrAlloc(length(aString) + 1);
  StrPCopy(TmpChar, aString);
  Result := AnsiExtractQuotedStr(TmpChar, '''');
end;

//-----------------------------------------------------------------------------
// Returns the Enumerated Type form the displayed string
// Must be in accordance to the DecodeProtocol function below
//-----------------------------------------------------------------------------
function EncodeProtocol(const aProtocolName: string): TDBMSType;

begin
if copy(aProtocolName,1,6) = 'MySql ' then
  Result := Dbms_MySql
else if aProtocolName = 'PostgreSql' then
  Result := Dbms_PgSql
else
  Result := Dbms_unsupported;
end;

//-----------------------------------------------------------------------------
// Returns a string for display.
//-----------------------------------------------------------------------------
function DecodeProtocol(const aProtocol: TDBMSType): string;

begin
case aProtocol of
  Dbms_MySql: Result := 'MySql 5-8 & MariaDb 5-10';
  Dbms_PgSql: Result := 'PostgreSql 9';
  else
    Result := UnsupportedDBMSProtocol;
end;
end;

//-----------------------------------------------------------------------------
// Returns the Enumerated Type form the string assigned to Zeos TZDbConnection
// Must be in accordance to the DecodeProtocol function below
//-----------------------------------------------------------------------------
function EncodeProtocolFromZeos(const aProtocolName: string): TDBMSType;
begin
  if Copy(aProtocolName,1,5) = 'mysql' then
    Result := Dbms_MySql
  else if aProtocolName = 'PostgreSql' then
    Result := Dbms_PgSql
  else
    Result := Dbms_unsupported;
end;

//-----------------------------------------------------------------------------
// Returns the string required by Zeos TZDbConnection
//-----------------------------------------------------------------------------
function DecodeProtocolToZeos(const aProtocol: TDBMSType): string;

begin
  case aProtocol of
    Dbms_MySql: Result := 'mysql';  // working for higher versions up to 8 at least
    Dbms_PgSql: Result := 'PostgreSql';
    else
      Result := UnsupportedDBMSProtocol;
  end;
end;

//-----------------------------------------------------------------------------------
// Return first table name from sql query
//-----------------------------------------------------------------------------------
function TableNameFromQuery(Query: string): string;
var
  TempStr: string;
  offset, i: integer;
  KeyWords: array[0..6] of string = ('FROM', 'LEFT', 'RIGHT', 'INNER',
    'WHERE', ',', ' ');
  Direction: array [0..6] of integer = (0, 1, 1, 1, 1, 1, 0);
  // 0 - Right Part , 1 - Left Part
begin
  TempStr := UpperCase(Query);
  for i := 0 to 6 do
  begin
    offset := Pos(KeyWords[i], TempStr);
    if offset > 0 then
      case Direction[i] of
        0: TempStr := Trim(RightStr(TempStr, Length(TempStr) - offset -
            (Length(KeyWords[i]) - 1)));
        1: TempStr := Trim(LeftStr(TempStr, offset - 1));
        else
          Assert(False, 'Invalid direction');
      end;
  end;
  Result := TempStr;
end;

{ EGDbConnectionError }

constructor EGDbConnectionError.Create(const aMessageId: string;
  const aErrorMessage, aUser, aHost: string; const aDatabase: string);
begin
  inherited Create(aErrorMessage);
  FUser := aUser;
  FHost := aHost;
  FDatabase := aDatabase;
end;

{ EGDbError }

constructor EGDbError.Create(const aMessageId: string;
  const aErrorMessage: string; const aSql: string; const aObjectName: string);
begin
  inherited Create(aErrorMessage);
  FMessageId := aMessageId;
  FObjectName := aObjectName;
  {$IFDEF SQLDEBUG}
  FSql := aSql;
  {$ELSE}
  FSql := '';
  {$ENDIF}
end;

procedure TGQueryBase.Select(const aDbConnection: TGDbConnectionBase;
  const aSql: string);

var
  SqlClean: string;
  ChangeSql : boolean;
  SavedParams : array of variant;
  I : integer;

begin
  ChangeSql := Sql.Text <> aSql;
  if Active then
    Close;
  Connection := aDbConnection;
  if ChangeSql then
    begin
    // save parameters
    SetLength( SavedParams, Params.count);
    for I := 0 to Params.count-1 do
      SavedParams[I] := Params[I].Value;
    end;
  Sql.Clear;
  SqlClean := aSql;
  // For debug
  repeat
    SqlClean := StringReplace(SqlClean, '  ', ' ', [rfReplaceAll]);
  until pos('  ', SqlClean) = 0;
  Sql.Text := SqlClean;
  if ChangeSql then
    // restore parameters
    for I := 0 to Params.count-1 do
      Params[I].Value := SavedParams[I];
  try
    Open;
  except
    on e : exception do
      begin
        Connection.Rollback;
        if e is EZSqlException then
          case EZSqlException(e).ErrorCode of
            // Only for MySql !!
            1205: raise EGDbError.Create('TableLocked', aSql );
            else raise EGDbError.Create('SqlError', e.Message, aSql );
          end
        else
          raise EGDbError.Create('SqlError', e.Message, aSql );
      end;
  end;
end;

procedure TGQueryBase.Select(const aSql: string);
begin
  Select(TGDbConnectionBase(Connection), aSql);
end;

//-----------------------------------------------------------------------------------
// Create a query, select a database if needed and open it, with lock when requested
//-----------------------------------------------------------------------------------
constructor TGQueryBase.Create(const aDbConnection: TGDbConnectionBase;
  const aSql: string; const aWithLock: boolean);
begin
  if aWithLock then
  begin
    aDbConnection.transactIsolationLevel := tiReadCommitted;
    inherited Create(nil);
    if aDbConnection.GetDBMSType = DBMS_PgSql then
      Select(aDbConnection, aSql + ' FOR UPDATE OF ' + TableNameFromQuery(aSql))
    else
      Select(aDbConnection, aSql + ' FOR UPDATE');
  end
  else
  begin
    inherited Create(nil);
    Select(aDbConnection, aSql);
  end;
end;

//------------------------------------------------------------------------------------
//  Initialize the connection
//------------------------------------------------------------------------------------
constructor TGDbConnectionBase.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);
  if not (csDesigning in ComponentState) then
  begin
    Connected := False;
  end;
end;

//------------------------------------------------------------------------------------
//  Select query returning only one field.
//  Returns an empty string or zero when not found
//------------------------------------------------------------------------------------
function TGDbConnectionBase.SelectSql(const Sql: string): string;

var
  Query: TGQueryBase;

begin
  Query := TGQueryBase.Create(Self, Sql);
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
function TGDbConnectionBase.SelectSqlDate(const Sql: string): Tdatetime;

var
  Query: TGQueryBase;

begin
  Query := TGQueryBase.Create(Self, Sql);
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
function TGDbConnectionBase.SelectSqlInteger(const Sql: string): integer;

var
  Query: TGQueryBase;

begin
  Query := TGQueryBase.Create(Self, Sql);
  try
    if Query.EOF or Query.Fields[0].IsNull then
      Result := 0
    else
      Result := Query.Fields[0].AsInteger;
  finally
    Query.Free;
  end;
end;

//------------------------------------------------------------------------------------
// Returns server type
//------------------------------------------------------------------------------------
function TGDbConnectionBase.GetDBMSType: TDBMSType;

begin
  Result := EncodeProtocolFromZeos(Protocol);
end;

//------------------------------------------------------------------------------------
//  Execute a query and returns nothing if no error (for INSERT, UPDATE, DELETE)
//------------------------------------------------------------------------------------
procedure TGDbConnectionBase.ExecSql(const aSql: string);

begin
  try
    ExecSqlRaise(aSql);
  except
    on e: Exception do
      raise EGDbError.Create('SqlError', e.message, aSql);
  end;
end;

//------------------------------------------------------------------------------------
//  Executes a query and raises an exception in case of an error
//------------------------------------------------------------------------------------
procedure TGDbConnectionBase.ExecSqlRaise(const aSql: string);
var
  Query: TGQueryBase;
begin
  Query := TGQueryBase.Create(nil);
  Query.Connection := Self;
  Query.Sql.Add(aSql);
  try
    try
    {$IFDEF SQLDEBUG}
      LogSql(aSql);
    {$ENDIF}
      Query.ExecSql;
    except
      on e: Exception do
      begin
        {$IFDEF SQLDEBUG}
        LogSql(e.message);
        {$ENDIF}
        raise;
      end;
    end;
  finally
    Query.Free;
  end;
end;

//------------------------------------------------------------------------------------
//  Execute a data definition query, display a message when error and abort
//------------------------------------------------------------------------------------
procedure TGDbConnectionBase.ExecSqlDataDefinition(const aSql, aObjectName,
  aMessage: string);

begin
  try
    ExecSqlRaise(aSql);
  except
    on e: Exception do
      raise EGDbMetadataError.Create ( aMessage, aSql, aObjectName );
  end;
end;

//-----------------------------------------------------------------------
//  Returns true if a SQL query returns a row
//-----------------------------------------------------------------------
function TGDbConnectionBase.ExistingQuery(const Sql: string): boolean;

var
  Query: TGQueryBase;

begin
  Query := TGQueryBase.Create(Self, Sql);
  try
    Result := not Query.EOF;
  finally
    Query.Free;
  end;
end;

{$IFDEF SQLDEBUG}
procedure TGDbConnectionBase.LogSql(const aSql: string);

var
  Flog_name : TFilename;
  FLog: TextFile;

begin
  Flog_name := IncludeTrailingPathDelimiter(GetUserDir) + 'SqlDebug.log';
  AssignFile(FLog, Flog_name);
  if FileExists(Flog_name) then
    Append(FLog)
  else
    Rewrite(FLog);
  writeln(FLog, aSql);
  Close(FLog);
end;

{$ENDIF}


end.

