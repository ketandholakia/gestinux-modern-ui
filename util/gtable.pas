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
unit GTable;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  ZDataset,
  ZAbstractTable,
  GCommon,
  GDbConnectionBase
  ;

type
  TCheckEvent = procedure of object;

  { TGTable }

  TGTable = class(TZAbstractTable)
  private
    FieldsInfo: TFieldsInfo;
    IndexesAndConstraintsInfo: TStringList;
    FTableOrder: integer;
    FBeforeCheck: TCheckEvent;
    FAfterCheck: TCheckEvent;
    // MySql
    procedure CreateTriggers;
    function TriggerExists_MySql(const aName: string): boolean;
    function SqlCreateTableTrigger_MySql(const aTriggerTime: string): string;
    procedure GetIndexesAndConstraints_MySql(var IndexNames: TStringList);
    procedure DropForeignKey_MySQL(const aName: string);
    procedure DeleteTrigger_MySql(const aName: string);
    procedure DropPrimaryKey_mysql(const aIdFieldName: string);
    procedure DropIndex_MySql(const aName: string);
    procedure AddPrimaryKey_Mysql(const aMaxId: integer);
    // PgSql
    function TriggerExists_PgSql(const aName: string): boolean;
    function SqlCreateIndexes_PgSql: string;
    function SqlCreateTableTrigger_PgSql(const aTriggerTime: string): string;
    procedure GetIndexesAndConstraints_PgSql(var IndexNames: TStringList);
    procedure DropForeignKey_PgSql(const aName: string);
    procedure DeleteTrigger_PgSql(const aName: string);
    procedure DropPrimaryKey_PgSql(const aFieldName: string);
    procedure DropIndex_PgSql(const aName: string);
    procedure AddPrimaryKey_PgSql(const aMaxId: integer);
    // portable
    function TriggerExists(aName: string): boolean;
    function IndexExists(const aName: string): boolean;
    procedure AddOrAlterField(const Field: TField; const aProtocol: TDBMSType);
    function FieldTypeToSql(const aField: TField; const aProtocol: TDBMSType): string;
    procedure CreateIndexes;
    procedure CreateTable;
    function FieldDefaultToSql(const aField: TField; const aCreation: boolean;
      const aProtocol: TDbmsType): string;
    function FieldRequiredToSql(const Field: TField): string;
    function FormatProperty(const Line: string): string;
    function DbConnection: TGDbConnectionBase;
    procedure DeleteTrigger(aName: string);
    procedure GetFieldsInfo;
    function ConstraintExists(const aName: string): boolean;
    procedure CreateTrigger(aTriggerTime: string);
    procedure AddPrimaryKey(const aMaxId: TId);
    procedure DropPrimaryKey(const aFieldName: string);
    procedure GetIndexesAndConstraintsInfo;
  protected
    procedure SetActive(Value: boolean); override;
  public
    // from TZTable
    property Exists;
    property Active;
    // all must be portable
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Check;
    procedure DropIndex(const aName: string);
    procedure DropForeignKey(const aName: string);
    function SqlCreateTable(const aProtocol: TDBMSType): string;
    function SqlCreateTableTrigger(const aDBMSType: TDBMSType;
      const aTriggerTime: string): string;
    function FieldExists(aFieldName: string): boolean;
    procedure DropField(aFieldName: string);
    function SqlCreateIndexes(const aDBMSType: TDBMSType): string;
    function AutoIncFieldName: string;
    procedure ChangePrimaryKey(const aOldFieldName: string);
    procedure RefreshInfo;
  published
    // from TZTable
    property ReadOnly default False;
    property TableName;
    // used to define indexes and constraints
    property Properties;
    // Gestinux
    // dependency order in the datamodule
    property TableOrder: integer read FTableOrder write FTableOrder;
    // events before and after check
    property BeforeCheck: TCheckEvent read FBeforeCheck write FBeforeCheck;
    property AfterCheck: TCheckEvent read FAfterCheck write FAfterCheck;
  end;

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('Gestinux', [TGTable]);
end;

function TGTable.DbConnection: TGDbConnectionBase;

begin
  Result := TGDbConnectionBase(Connection);
end;

//-----------------------------------------------------------------------------------------------
//  Get field description from metadata depending on protocol
//  Make some change to have compatible informations, from various dbms
//  The result is not depending on the Dbms
//-----------------------------------------------------------------------------------------------
procedure TGTable.GetFieldsInfo;

var
  Query: TGQueryBase;
  SqlInstr: string;
  I: integer;

begin
  if Length(FieldsInfo) > 0 then
    // already requested
    exit;
  I := 0;
  Query := TGQueryBase.Create(Self);
  try
    SqlInstr :=
      'SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, COLUMN_DEFAULT, IS_NULLABLE,';
    case DbConnection.Getdbmstype of
      DBMS_MySql: SqlInstr +=
          'Extra FROM Information_schema.COLUMNS WHERE TABLE_NAME=' +
          QuotedStr(TableName) + ' AND TABLE_SCHEMA = ' +
          QuotedStr(DbConnection.Database);
      DBMS_PgSql: SqlInstr +=
          QuotedStr(EmptyString) +
          ' FROM Information_schema.COLUMNS WHERE UPPER(TABLE_NAME)=' +
          QuotedStr(UpperCase(TableName)) + ' AND TABLE_SCHEMA = ' + QuotedStr('public');
      else
        raise Exception.Create(UnsupportedDBMSProtocol);
    end;
    Query.Select(DbConnection, SqlInstr);
    while not Query.EOF do
    begin
      Inc(I);
      SetLength(FieldsInfo, I);
      FieldsInfo[I - 1].FieldName := Query.Fields[0].AsString;
      FieldsInfo[I - 1].Column_type :=
        Uppercase(Trim(Query.Fields[1].AsString + ' ' + Query.Fields[5].AsString));
      FieldsInfo[I - 1].Auto_inc := copy(Query.Fields[5].AsString, 1, 8) = 'auto_inc';
      FieldsInfo[I - 1].Size := 0;

      if Trim(copy(FieldsInfo[I - 1].Column_type, 1, 6)) = 'BIGINT' then
      begin
        FieldsInfo[I - 1].Column_type :=
          Trim('BIGINT ' + copy(FieldsInfo[I - 1].Column_type, 8,
          length(FieldsInfo[I - 1].Column_type) - 7));
        FieldsInfo[I - 1].DataType := ftLargeInt;
      end;

      if Trim(copy(FieldsInfo[I - 1].Column_type, 1, 3)) = 'INT' then
      begin
        FieldsInfo[I - 1].Column_type :=
          Trim('INTEGER ' + copy(FieldsInfo[I - 1].Column_type, 5,
          length(FieldsInfo[I - 1].Column_type) - 4));
        FieldsInfo[I - 1].DataType := ftInteger;
      end;

      if Trim(copy(FieldsInfo[I - 1].Column_type, 1, 8)) = 'SMALLINT' then
      begin
        FieldsInfo[I - 1].Column_type :=
          Trim('SMALLINT ' + copy(FieldsInfo[I - 1].Column_type, 10,
          length(FieldsInfo[I - 1].Column_type) - 9));
        FieldsInfo[I - 1].DataType := ftSmallint;
      end;

      if DbConnection.Getdbmstype = dbms_pgsql then
      begin
        // change non standardized PgSql types
        if FieldsInfo[I - 1].Column_type = 'CHARACTER VARYING' then
          FieldsInfo[I - 1].Column_type := 'VARCHAR';
        if FieldsInfo[I - 1].Column_type = 'TIMESTAMP WITHOUT TIME ZONE' then
          FieldsInfo[I - 1].Column_type := 'TIMESTAMP';
      end;

      if FieldsInfo[I - 1].Column_type = 'VARCHAR' then
      begin
        FieldsInfo[I - 1].Size := Query.Fields[2].AsInteger;
        FieldsInfo[I - 1].Column_type += '(' + IntToStr(FieldsInfo[I - 1].Size) + ')';
        FieldsInfo[I - 1].DataType := ftString;
      end;

      if FieldsInfo[I - 1].Column_type = 'TIMESTAMP' then
      begin
        FieldsInfo[I - 1].Column_type += '(' + Query.Fields[2].AsString + ')';
        FieldsInfo[I - 1].DataType := ftDateTime;
      end;

      if FieldsInfo[I - 1].Column_type = 'DATETIME' then
        FieldsInfo[I - 1].DataType := ftDateTime;

      if FieldsInfo[I - 1].Column_type = 'DATE' then
        FieldsInfo[I - 1].DataType := ftDate;

      if FieldsInfo[I - 1].Column_type = 'LONGTEXT' then
        FieldsInfo[I - 1].DataType := ftMemo;

      if (FieldsInfo[i - 1].DataType in [ftString, ftMemo]) and
        (Query.Fields[3].AsString <> '') then
        FieldsInfo[I - 1].Column_default := QuotedStr(Query.Fields[3].AsString)
      else
        FieldsInfo[I - 1].Column_default := Query.Fields[3].AsString;

      if FieldsInfo[I - 1].Column_default = 'NOW' then
        FieldsInfo[I - 1].Column_default := 'CURRENT_TIMESTAMP';

      if (DbConnection.Getdbmstype = dbms_pgsql) and
        (Pos('nextval(''' + lowercase(TableName),
        FieldsInfo[I - 1].Column_default) = 1) then
      begin
        FieldsInfo[I - 1].Column_type := 'INTEGER(10)';
        // TODO : get actual numeric precision
        FieldsInfo[I - 1].Column_default := '';
        FieldsInfo[I - 1].Required := True;
        FieldsInfo[I - 1].Auto_inc := True;
      end
      else
        FieldsInfo[I - 1].Required := Query.Fields[4].Value = 'NO';

      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

//-----------------------------------------------------------------------------------------------
//  Return true if a field actually exists in a table
//-----------------------------------------------------------------------------------------------
function TGTable.FieldExists(aFieldName: string): boolean;

var
  I: integer;

begin
  GetFieldsInfo;
  for i := 0 to Length(FieldsInfo) - 1 do
    if FieldsInfo[I].FieldName = aFieldName then
    begin
      Result := True;
      exit;
    end;
  Result := False;
end;

//-----------------------------------------------------------------------------------------------
//  Drop a field if it exists in the table
//-----------------------------------------------------------------------------------------------
procedure TGTable.DropField(aFieldName: string);

var
  I: integer;

begin
  if FieldExists(aFieldName) then
    TGDbConnectionBase(Connection).ExecSqlDataDefinition(
      'ALTER TABLE ' + TableName + ' DROP COLUMN ' + aFieldName,
      TableName+'.'+aFieldName,
      'ErrorDroppingField' );
end;

//-----------------------------------------------------------------------------------------------
//  Find the name of an existing auto_inc field  or '' if none exists
//-----------------------------------------------------------------------------------------------
function TGTable.AutoIncFieldName: string;

var
  I: integer;

begin
  Result := '';
  GetFieldsInfo;
  for I := 0 to Length(FieldsInfo) - 1 do
  begin
    if FieldsInfo[I].Auto_inc then
    begin
      Result := FieldsInfo[I].FieldName;
      exit;
    end;
  end;
end;

//-----------------------------------------------------------------------------------------------
//  Add a missing field, or alter definition if necessary
//-----------------------------------------------------------------------------------------------
procedure TGTable.AddOrAlterField(const Field: TField; const aProtocol: TDBMSType);

var
  F, I: integer;
  SqlInstr, DefaultSql: string;

begin
  GetFieldsInfo;
  if (Field.DataType = ftAutoInc) and (AutoIncFieldName <> '') then
    // Auto_inc fields are not created or changed here when there is already an auto_inc field
    // it is required to call specific procedures to perform this
    exit;

  // AutoInc field are always Required : correct datamodule if assert fails
  Assert((Field.DataType <> ftAutoInc) or Field.Required,
    'AutoIncField must be Required !');

  if aProtocol = dbms_pgsql then
    Field.FieldName := lowercase(Field.FieldName);

  // search if the field exist in database.table ?
  F := -1;
  for I := 0 to Length(FieldsInfo) - 1 do
  begin
    if FieldsInfo[I].FieldName = Field.FieldName then
      F := I;
  end;
  if F < 0 then
  begin
    // field not found in table : add
    SqlInstr := 'ALTER TABLE ' + TableName + ' ADD COLUMN ' +
      Field.FieldName + ' ' + FieldTypeToSql(Field, aProtocol) +
      FieldRequiredToSql(Field) + trimright(' ' +
      FieldDefaultToSql(Field, True, aProtocol));

    if (Field is TAutoIncField) and not IndexExists(Primary_key) then
      SqlInstr += ' ' + Primary_key;

    DbConnection.ExecSqlDataDefinition(SqlInstr, TableName + '.' +
      Field.FieldName, 'ErrorAlteringTable' );
  end
  else
  begin
    // Auto_inc fields are not changed here
    // it is required to run specific routine from the datamodule reorganization to handle this
    if not FieldsInfo[F].Auto_inc and (Field.DataType <> ftAutoinc) and
      ((Field.DataType <> FieldsInfo[F].DataType) or
      ((Field is TStringField) and (TStringField(Field).Size > FieldsInfo[F].Size))) then
    begin
      case aProtocol of
        dbms_mySql: SqlInstr :=
            'ALTER TABLE ' + TableName + ' MODIFY COLUMN ' +
            Field.FieldName + ' ' + FieldTypeToSql(Field, aProtocol);
        else
          SqlInstr := 'ALTER TABLE ' + TableName + ' ALTER COLUMN ' +
            Field.FieldName + ' TYPE ' + FieldTypeToSql(Field, aProtocol);
      end;
      DbConnection.ExecSqlDataDefinition(SqlInstr,
        TableName + '.' + Field.FieldName, 'ErrorAlteringTable' );
    end;

    if Field.Required <> FieldsInfo[F].Required then
    begin
      // modify NULL allowed or not
      SqlInstr := 'ALTER TABLE ' + TableName + ' ';
      case aProtocol of
        dbms_mySql:
        begin
          SqlInstr +=
            'MODIFY COLUMN ' + Field.FieldName + ' ' +
            FieldTypeToSql(Field, aProtocol) + ' ' + FieldRequiredToSql(Field);
          // WARNING :
          // When a field is set to <NULL allowed> the DEFAULT value can't remain unassigned and must be set to NULL
          // If the field was defined before by another program, NOT NULL and default value unassigned, it is currently
          // impossible to fix it here because there is no differences between NULL and <no value> in the metadata...
          if (Field.DataType in [ftDateTime, ftDate]) and
            (Field.DefaultExpression = '') and not Field.Required then
            SqlInstr += ' DEFAULT NULL';
        end;
        dbms_PgSql:
        begin
          SqlInstr += 'ALTER COLUMN ' + Field.FieldName;
          if Field.Required then
            SqlInstr += ' SET NOT NULL'
          else
            SqlInstr += ' DROP NOT NULL';
        end
        else
          raise Exception.Create(UnsupportedDBMSProtocol);
      end;
      DbConnection.ExecSqlDataDefinition(SqlInstr,
        TableName + '.' + Field.FieldName, 'ErrorAlteringTable' );
    end; // modify NULL allowed or not

    if Field.DefaultExpression = 'NOW' then
      Field.DefaultExpression := 'CURRENT_TIMESTAMP';

    if Field.DefaultExpression <> FieldsInfo[F].Column_default then
    begin
      DefaultSql := FieldDefaultToSql(Field, False, aProtocol);
      if (DefaultSql = ' SET DEFAULT CURRENT_TIMESTAMP') and
        (aProtocol = dbms_mySql) then
        // specific to this field type and MySql
        SqlInstr := 'ALTER TABLE ' + TableName + ' MODIFY COLUMN ' +
          Field.FieldName + ' TIMESTAMP DEFAULT CURRENT_TIMESTAMP'
      else
        // generic for others
        SqlInstr := 'ALTER TABLE ' + TableName + ' ALTER COLUMN ' +
          Field.FieldName + ' ' + DefaultSql;
      DbConnection.ExecSqlDataDefinition(SqlInstr, TableName + '.' +
        Field.FieldName, 'ErrorAlteringTable');
    end;
  end;
end;

//-----------------------------------------------------------------------------
// Works only for MySql 5
// Returns one item for each index and constraint
//-----------------------------------------------------------------------------
procedure TGTable.GetIndexesAndConstraints_MySql(var IndexNames: TStringList);

var
  QueryIndexes: TGQueryBase;

begin
  Assert(DbConnection.getDbmstype = DBMS_MySql);
  QueryIndexes := TGQueryBase.Create(DbConnection,
    'SELECT Constraint_Name, Constraint_Type   ' + //-
    'FROM Information_schema.TABLE_CONSTRAINTS ' + //-
    'WHERE TABLE_NAME=  ' + QuotedStr(TableName) + //-
    '  AND TABLE_SCHEMA = ' + QuotedStr(DbConnection.Database) +
    'UNION                                     ' +
    'SELECT Index_name, ''INDEX''              ' +
    'FROM information_schema.statistics        ' + //-
    'WHERE index_name != ''primary''           ' + //-
    '  AND Table_name=  ' + QuotedStr(TableName) + //-
    '  AND Table_Schema = ' + QuotedStr(DbConnection.Database));
  try
    while not QueryIndexes.EOF do
    begin
      if QueryIndexes.Fields[1].Value = Primary_key then
        IndexNames.Add(QueryIndexes.Fields[1].Value)
      else if QueryIndexes.Fields[1].Value = 'UNIQUE' then
        IndexNames.Add('KEY ' + QueryIndexes.Fields[0].Value)
      else if QueryIndexes.Fields[1].Value = 'INDEX' then
        IndexNames.Add('KEY ' + QueryIndexes.Fields[0].Value)
      else if QueryIndexes.Fields[1].Value = 'FOREIGN KEY' then
        IndexNames.Add('CONSTRAINT ' + QueryIndexes.Fields[0].Value)
      else
        raise Exception.Create('unsupported Index/Constraint : ' +
          QueryIndexes.Fields[0].Value + '/' + QueryIndexes.Fields[1].Value);
      QueryIndexes.Next;
    end;
  finally
    QueryIndexes.Free;
  end;
end;

//-----------------------------------------------------------------------------
// Works only for PostgreSQL
//-----------------------------------------------------------------------------
procedure TGTable.GetIndexesAndConstraints_PgSql(var IndexNames: TStringList);

var
  QueryIndexes: TGQueryBase;

begin
  Assert(DbConnection.getDbmstype = DBMS_PgSql);
  TableName := lowercase(TableName);
  // List of existing indices and constraints
  QueryIndexes := TGQueryBase.Create(DbConnection, //-
    'SELECT c2.relname,                            ' + //-
    'CASE i.indisprimary                           ' + //-
    '  WHEN true THEN ''' + PRIMARY_KEY + '''      ' + //-
    '  ELSE                                        ' + //-
    '    CASE i.indisunique                        ' + //-
    '      WHEN true THEN ''UNIQUE INDEX''         ' + //-
    '      ELSE ''INDEX''                          ' + //-
    '    END                                       ' + //-
    '  END                                         ' + //-
    'FROM pg_catalog.pg_class c,                   ' + //-
    '     pg_catalog.pg_class c2,                  ' + //-
    '     pg_catalog.pg_index i                    ' + //-
    'WHERE c.relname = ' + QuotedStr(TableName) + '' + //-
    '  AND c.oid = i.indrelid                      ' + //-
    '  AND i.indexrelid = c2.oid AND i.indisvalid  ' + //-
    'UNION                                         ' + //-
    'SELECT constraint_name, constraint_type       ' + //-
    'FROM information_schema.table_constraints     ' + //-
    'WHERE constraint_type = ''FOREIGN KEY''       ' + //-
    'AND table_name=' + QuotedStr(TableName) + '   ');
  try
    while not QueryIndexes.EOF do
    begin
      if QueryIndexes.Fields[1].Value = Primary_key then
        IndexNames.Add(QueryIndexes.Fields[1].Value)
      else if QueryIndexes.Fields[1].Value = 'UNIQUE INDEX' then
        IndexNames.Add('UNIQUE KEY ' + QueryIndexes.Fields[0].Value)
      else if QueryIndexes.Fields[1].Value = 'INDEX' then
        IndexNames.Add('KEY ' + QueryIndexes.Fields[0].Value)
      else if QueryIndexes.Fields[1].Value = 'FOREIGN KEY' then
        IndexNames.Add('CONSTRAINT ' + QueryIndexes.Fields[0].Value)
      else
        raise Exception.Create('unsupported Index/Constraint : ' +
          QueryIndexes.Fields[0].Value + '/' + QueryIndexes.Fields[1].Value);
      QueryIndexes.Next;
    end;
  finally
    QueryIndexes.Free;
  end;
end;

//-----------------------------------------------------------------------------
// Get portable indexes informations
//-----------------------------------------------------------------------------
procedure TGTable.GetIndexesAndConstraintsInfo;

begin
  if IndexesAndConstraintsInfo.Count > 0 then
    exit;

  // List of existing indices
  case DbConnection.getDbmstype of
    DBMS_MySql: GetIndexesAndConstraints_MySql(IndexesAndConstraintsInfo);
    DBMS_PgSql: GetIndexesAndConstraints_PgSql(IndexesAndConstraintsInfo);
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;

//-----------------------------------------------------------------------------
// When a table is re-opened in another database, we must re-read it's structure
//-----------------------------------------------------------------------------
procedure TGTable.SetActive(Value: boolean);
begin
  inherited SetActive(Value);
  RefreshInfo;
end;

//-----------------------------------------------------------------------------
// Check existing index
//-----------------------------------------------------------------------------
function TGTable.IndexExists(const aName: string): boolean;

begin
  GetIndexesAndConstraintsInfo;
  if aName = Primary_key then
    Result := IndexesAndConstraintsInfo.IndexOf(Primary_key) >= 0
  else
    Result := (IndexesAndConstraintsInfo.IndexOf('UNIQUE KEY ' + aName) >= 0) or
      (IndexesAndConstraintsInfo.IndexOf('KEY ' + aName) >= 0);
end;

//-----------------------------------------------------------------------------
// Check existing constraint
//-----------------------------------------------------------------------------
function TGTable.ConstraintExists(const aName: string): boolean;

begin
  GetIndexesAndConstraintsInfo;
  Result := IndexesAndConstraintsInfo.IndexOf('CONSTRAINT ' + aName) >= 0;
end;

//-----------------------------------------------------------------------------
// Table constructor and destructor
//-----------------------------------------------------------------------------
constructor TGTable.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  SetLength(FieldsInfo, 0);
  IndexesAndConstraintsInfo := TStringList.Create;
  IndexesAndConstraintsInfo.CaseSensitive := False;
end;

destructor TGTable.Destroy;
begin
  FreeAndNil(IndexesAndConstraintsInfo);
  inherited Destroy;
end;

//-----------------------------------------------------------------------------
// Create indexes as defined in Properties
//-----------------------------------------------------------------------------
function TGTable.SqlCreateIndexes(const aDBMSType: TDBMSType): string;

begin
  case aDbmsType of
    Dbms_PgSql: Result := SqlCreateIndexes_PgSql;
    else
      Result := '';
  end;
end;

//-----------------------------------------------------------------------------
// Drop an index when existing
//-----------------------------------------------------------------------------
procedure TGTable.DropIndex_MySql(const aName: string);

begin
  DbConnection.ExecSql('ALTER TABLE ' + TableName + ' DROP INDEX ' + aName);
end;

procedure TGTable.DropIndex_PgSql(const aName: string);

begin
  DbConnection.ExecSql('DROP INDEX ' + aName + ' CASCADE');
end;


procedure TGTable.DropIndex(const aName: string);

var
  P: integer;

begin
  GetIndexesAndConstraintsInfo;
  if IndexExists(aName) then
  begin
    case DbConnection.GetDbmsType of
      Dbms_MySql: DropIndex_MySql(aName);
      Dbms_PgSql: DropIndex_PgSql(aName);
      else
        raise Exception.Create(UnsupportedDBMSProtocol);
    end;
    P := IndexesAndConstraintsInfo.IndexOf('UNIQUE KEY ' + aName);
    if P < 0 then
      P := IndexesAndConstraintsInfo.IndexOf('KEY ' + aName);
    if P >= 0 then
      IndexesAndConstraintsInfo.Delete(P);
  end;
end;

//------------------------------------------------------------------------------
//  Adds a primary key and auto_increment for field 'Id'
//------------------------------------------------------------------------------
procedure TGTable.AddPrimaryKey_Mysql(const aMaxId: integer);

begin
  if not IndexExists(PRIMARY_KEY) then
    DbConnection.ExecSql('ALTER TABLE ' + TableName + ' ADD ' + PRIMARY_KEY + '(Id)');
  DbConnection.ExecSql('ALTER TABLE ' + TableName +
    ' MODIFY COLUMN Id INT(11) NOT NULL AUTO_INCREMENT');
  DbConnection.ExecSql('ALTER TABLE ' + TableName + ' AUTO_INCREMENT=' + IntToStr(aMaxId));
end;

procedure TGTable.AddPrimaryKey_PgSql(const aMaxId: integer);

var
  Seq_name: string;
  I: integer;

begin
  Assert(aMaxId > 0);
  Seq_name := TableName + '_id_seq';
  if not DbConnection.ExistingQuery('SELECT 1 FROM pg_class WHERE relname= ' +
    QuotedStr(Seq_name)) then
  begin
    // Only if sequence doesn't exist already
    DbConnection.ExecSql('CREATE SEQUENCE ' + Seq_name +
      ' INCREMENT 1 MINVALUE 1 MAXVALUE ' + IntToStr(Maxint) +
      ' START ' + IntToStr(aMaxId) + ' CACHE 1');
  end;
  I := IndexesAndConstraintsInfo.IndexOf(Primary_key);
  if I < 0 then
  begin
    DbConnection.ExecSql('ALTER TABLE ' + TableName + ' ADD CONSTRAINT ' +
      TableName + '_pkey ' + PRIMARY_KEY + '(id)');
    IndexesAndConstraintsInfo.Add(Primary_key);
  end;
  DbConnection.ExecSql('ALTER TABLE ' + TableName + ' ALTER COLUMN Id SET NOT NULL');
  DbConnection.ExecSql('ALTER TABLE ' + TableName + '_id_seq OWNER TO postgres');
  DbConnection.ExecSql('ALTER TABLE ' + TableName +
    ' ALTER COLUMN id SET DEFAULT nextval(' + StringSql(Seq_name) + ')');

  // this is requested otherwise old constraints aren't really dropped when the new one is created
  // only when constraint names are re-used
  // DbConnection.Commit ;
end;

procedure TGTable.AddPrimaryKey(const aMaxId: TId);

begin
  case DbConnection.getDbmstype of
    DBMS_MySql: AddPrimaryKey_Mysql(aMaxId);
    DBMS_PgSql: AddPrimaryKey_PgSql(aMaxId);
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
  IndexesAndConstraintsInfo.Add(Primary_key);
end;

//-----------------------------------------------------------------------------
// Drop a primary key
//-----------------------------------------------------------------------------
procedure TGTable.DropPrimaryKey_mysql(const aIdFieldName: string);

begin
  DbConnection.ExecSql('ALTER TABLE ' + TableName + ' MODIFY COLUMN ' +
    aIdFieldName + ' INT(11) NOT NULL');
  DbConnection.ExecSql('ALTER TABLE ' + TableName + ' DROP ' + Primary_key);
end;

procedure TGTable.DropPrimaryKey_PgSql(const aFieldName: string);

var
  Seq_name: string;

begin
  DbConnection.ExecSql('ALTER TABLE ' + TableName + ' DROP CONSTRAINT ' +
    TableName + '_pkey CASCADE');
  DbConnection.ExecSql('ALTER TABLE ' + TableName + ' ALTER COLUMN ' +
    aFieldName + ' DROP DEFAULT');

  Seq_name := TableName + '_' + aFieldName + '_seq';
  if DbConnection.ExistingQuery('SELECT 1 FROM pg_class WHERE relname= ' +
    StringSql(Seq_name)) then
    // Only if sequence exists
    DbConnection.ExecSql('DROP SEQUENCE ' + Seq_name);
end;

procedure TGTable.DropPrimaryKey(const aFieldName: string);

var
  I: integer;

begin
  case DbConnection.getDbmstype of
    DBMS_MySql: DropPrimaryKey_Mysql(aFieldName);
    DBMS_PgSql: DropPrimaryKey_PgSql(aFieldName);
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
  I := IndexesAndConstraintsInfo.IndexOf(Primary_key);
  if I >= 0 then
    IndexesAndConstraintsInfo.Delete(I);
end;

//-----------------------------------------------------------------------------
// Drop an existing primary key and remove auto_increment property of it's field
// Create a primary key on field 'Id' and set auto_increment property for it
//-----------------------------------------------------------------------------
procedure TGTable.ChangePrimaryKey(const aOldFieldName: string);

var
  IdFieldName: string;
  MaxId: TId;

begin
  if not Exists then
    // Table doesn't exist : nothing to do !
    exit;

  IdFieldName := AutoIncFieldName;
  if lowercase(IdFieldName) = 'id' then
    // Primary key was already moved to Id field : nothing to do
    exit;

  // get and check last autoinc field value
  MaxId := DbConnection.SelectSqlInteger('SELECT COALESCE(MAX(Id),1) FROM ' + TableName);
  if MaxId <> DbConnection.SelectSqlInteger('SELECT COALESCE(MAX(' +
    aOldFieldName + '),1) FROM ' + TableName) then
    raise Exception.Create('MAX(Id) <> MAX(' + aOldFieldName +
      ') in table ' + TableName);

  if lowercase(IdFieldName) = lowercase(aOldFieldName) then
    DropPrimaryKey(IdFieldName);

  AddPrimaryKey(MaxId);

  RefreshInfo;
end;


//-----------------------------------------------------------------------------
// To re-read metadata informations
//-----------------------------------------------------------------------------
procedure TGTable.RefreshInfo;

begin
  if Assigned(IndexesAndConstraintsInfo) then
    IndexesAndConstraintsInfo.Clear;
  SetLength(FieldsInfo, 0);
end;

//-----------------------------------------------------------------------------
// For MySql : Drop a foreign key when existing
//-----------------------------------------------------------------------------
procedure TGTable.DropForeignKey_MySQL(const aName: string);

begin
  DbConnection.ExecSql('ALTER TABLE ' + TableName + ' DROP FOREIGN KEY ' + aName);
end;

//-----------------------------------------------------------------------------
// For pgSQL : Drop a foreign key when existing
//-----------------------------------------------------------------------------
procedure TGTable.DropForeignKey_PgSql(const aName: string);

begin
  DbConnection.ExecSql('ALTER TABLE ' + TableName + ' DROP CONSTRAINT ' + aName);
end;

//-----------------------------------------------------------------------------
// Drop a foreign key when existing
//-----------------------------------------------------------------------------
procedure TGTable.DropForeignKey(const aName: string);

begin
  GetIndexesAndConstraintsInfo;
  if ConstraintExists(aName) then
  begin
    case DbConnection.getDbmstype of
      DBMS_MySql: DropForeignKey_MySql(aName);
      DBMS_PgSql: DropForeignKey_PgSql(aName);
      else
        raise Exception.Create(UnsupportedDBMSProtocol);
    end;
    IndexesAndConstraintsInfo.Delete(IndexesAndConstraintsInfo.IndexOf(
      'CONSTRAINT ' + aName));
  end;
end;

//---------------------------------------------------------------------------------------------
//   Returns SQL code to create a table
//----------------------------------------------------------------------------------------------
function TGTable.SqlCreateTable(const aProtocol: TDBMSType): string;

var
  Line: string;
  I: integer;

begin
  Result := EmptyString;
  for i := 0 to Fields.Count - 1 do
  begin
    if Fields[i].FieldKind = fkData then
    begin
      // AutoInc field are always required (not null) : correct datamodule if assert fails
      Assert((Fields[i].DataType <> ftAutoInc) or Fields[i].Required);
      if Result <> EmptyString then
        Result += ', ' + CRLF;
      Result += '  ' + Fields[i].FieldName + ' ' +
        FieldTypeToSql(Fields[i], aProtocol) + FieldRequiredToSql(Fields[i]) +
        trimright(' ' + FieldDefaultToSql(Fields[i], True, aProtocol));
    end;
  end;
  // Add constraints specified in Table.Properties and indexes (except KEY not supported here by Postgres)
  for i := 0 to Properties.Count - 1 do
  begin
    Line := Properties[i];
    Line := FormatProperty(Properties[i]);
    if (aProtocol <> Dbms_pgsql) or ((Pos('KEY ', Line) <> 1) and
      (Pos('UNIQUE KEY ', Line) <> 1)) then
      Result += ',' + chr(13) + chr(10) + '  ' + Line;
  end;
  Result := 'CREATE TABLE ' + TableName + '( ' + CRLF + Result + '  )';
  case aProtocol of
    Dbms_mysql: Result += CRLF + ' DEFAULT CHARSET=utf8 ENGINE=InnoDB';
    else;
  end;
end;

// ----------------------------------------------------------------------------
// Returns Sql code to create a trigger to update UpdateDate
// This is for Postgresql
// ----------------------------------------------------------------------------
function TGTable.SqlCreateTableTrigger_PgSql(const aTriggerTime: string): string;

begin
  Result := 'CREATE TRIGGER trg_' + TableName + '_' + aTriggerTime +
    ' BEFORE ' + aTriggerTime + ' ON ' + TableName +
    ' FOR EACH ROW EXECUTE PROCEDURE upd_row();';
end;
// ----------------------------------------------------------------------------
// Returns Sql code to create a trigger to update UpdateDate
// This is for MySql which must have different triggers for UPDATE and INSERT
// And can't call EXECUTE from a trigger
// ----------------------------------------------------------------------------
function TGTable.SqlCreateTableTrigger_MySql(const aTriggerTime: string): string;

begin
  Result :=
    'CREATE TRIGGER trg_' + TableName + '_' + aTriggerTime + CRLF +
    ' BEFORE ' + aTriggerTime + ' ON ' + TableName + ' FOR EACH ROW' +
    CRLF + '  SET new.UpdateDate=NOW(),' + CRLF +
    '      new.UpdateUser=CURRENT_USER();' + CRLF + CRLF;
end;
// ----------------------------------------------------------------------------
// Returns Sql code to create a trigger to update UpdateDate and UpdateUser
// ----------------------------------------------------------------------------
function TGTable.SqlCreateTableTrigger(const aDBMSType: TDBMSType;
  const aTriggerTime: string): string;

begin
  case aDBMSType of
    Dbms_MySql: Result := SqlCreateTableTrigger_MySql(aTriggerTime);
    Dbms_PgSql: Result := SqlCreateTableTrigger_PgSql(aTriggerTime);
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;

//------------------------------------------------------------------------
//   Extract next Name in the line and return remaining line
//------------------------------------------------------------------------
procedure ExtractName(const aProtocol: TDBMSType; var aLine: string; out aName: string);

var
  P: integer;
  Line: string;

begin
  Line := TrimLeft(aLine);
  P := Pos(' ', Line);
  if P = 0 then
    P := Pos('(', Line);
  if P = 0 then
  begin
    aLine := Line;
    aName := '';
  end
  else
  begin
    aLine := copy(Line, P, Length(Line) - P + 1);
    aName := LeftStr(Line, P - 1);
    if aProtocol = DBMS_PgSql then
      aName := lowercase(aName);
  end;
end;

//------------------------------------------------------------------------
// Generate Sql to create other indexes, excepted Primary and Constraints
// This is because Postgresql don't allow to create them in CreateTable
// And only for new tables (either genarating script or direct creation)
//------------------------------------------------------------------------
function TGTable.SqlCreateIndexes_PgSql: string;

var
  ObjectName, Line: string;
  P, I, N: integer;

begin
  N := 0;
  Result := '';
  for i := 0 to Properties.Count - 1 do
  begin
    // Read "properties" property describing required index and constraints
    Line := FormatProperty(Properties[i]);
    if (Pos('UNIQUE KEY ', Line) = 1) or (Pos('KEY ', Line) = 1) then
    begin
      Inc(N);
      Result += 'CREATE ';
      if Pos('UNIQUE KEY ', Line) = 1 then
      begin
        Result += 'UNIQUE ';
        Line := TrimLeft(Copy(Line, 12, length(Line) - 11));
      end
      else
        Line := TrimLeft(Copy(Line, 5, length(Line) - 4));

      // Extract index name
      ExtractName(DbConnection.GetDBMSType, Line, ObjectName);
      Assert(ObjectName <> '', 'Error in index description (TGTable.Properties) : ' +
        Properties[i]);

      // Check field list is present
      Line := trimLeft(Line);
      P := Pos('(', Line);
      Assert(P = 1, 'Error in index description (TGTable.Properties) : ' +
        Properties[i]);
      Result += 'INDEX ' + ObjectName + ' ON ' + TableName + Line + ';' + CRLF;
    end;
  end;
end;

//------------------------------------------------------------------------
//   Create a Table using properties of datamodule
//------------------------------------------------------------------------
procedure TGTable.CreateTable;

var
  SqlInstr: string;

begin
  // table creation with primary index and foreign keys
  // and secondary indexes for MySql only
  DbConnection.ExecSqlDataDefinition(SqlCreateTable(DbConnection.GetDbmsType),
    'ErrorCreatingTable', TableName );

  if DbConnection.GetDbmsType = Dbms_pgSql then
  begin
    // Create indexes other than primary and constraints For PgSql only
    SqlInstr := SqlCreateIndexes_PgSql;
    if SqlInstr <> '' then
      DbConnection.ExecSqlDataDefinition(SqlInstr, 'ErrorCreatingIndexes', TableName);
  end;

  // Create triggers to update UpdateDate and UpdateUser
  CreateTrigger('INSERT');
  CreateTrigger('UPDATE');

  // workaround for a strange issue with PostgreSql,
  // which don't create always a table if not commited right after
  if DbConnection.GetDbmsType = Dbms_pgSql then
    DbConnection.Commit;

end;

//----------------------------------------------------------
// Returns the Sql keywords corresponding to a DataType
//----------------------------------------------------------
function TGTable.FieldTypeToSql(const aField: TField;
  const aProtocol: TDBMSType): string;

begin
  case aField.DataType of
    ftString: Result := 'VARCHAR(' + IntToStr(aField.Size) + ')';
    ftFixedChar: Result := 'CHAR(' + IntToStr(aField.Size) + ')';
    ftBoolean: if aProtocol = Dbms_mysql then
        Result := 'TINYINT'
      else
        Result := 'BOOLEAN';
    ftAutoInc: if aProtocol = Dbms_pgsql then
        Result := 'SERIAL'
      else
        Result := 'INTEGER AUTO_INCREMENT';
    ftSmallint: Result := 'SMALLINT';
    ftInteger: Result := 'INTEGER';
    ftLargeint: Result := 'BIGINT';
    ftDateTime: if aProtocol = Dbms_pgsql then
        Result := 'TIMESTAMP'
      else
      if (aField is TDateTimeField) and ((aField.DefaultExpression = 'NOW') or
        (aField.DefaultExpression = 'CURRENT_TIMESTAMP')) then
        // for MySql < 5.6
        Result := 'TIMESTAMP'
      else
        Result := 'DATETIME';
    ftDate: Result := 'DATE';
    ftMemo: if aProtocol = Dbms_pgsql then
        Result := 'TEXT'
      else
        Result := 'LONGTEXT';
    else
      raise Exception.Create('Unsupported field type for ' + aField.Name +
        ' Type=' + IntToStr(Ord(aField.DataType)));
  end;
end;

//------------------------------------------------------------------------
//   Create missing Index other than primary and missing constraints
//------------------------------------------------------------------------
procedure TGTable.CreateIndexes;

var
  SqlInstr, ObjectName, Line: string;
  I, N: integer;

begin
  N := 0;
  for i := 0 to Properties.Count - 1 do
  begin
    // Read "properties" property describing required index and constraints
    Line := FormatProperty(Properties[i]);
    if (Pos('UNIQUE KEY ', Line) = 1) or (Pos('KEY ', Line) = 1) then
    begin
      // Key
      Inc(N);
      SqlInstr := 'CREATE ';
      if Pos('UNIQUE KEY ', Line) = 1 then
      begin
        SqlInstr += 'UNIQUE ';
        Line := TrimLeft(Copy(Line, 12, length(Line) - 11));
      end
      else
        Line := TrimLeft(Copy(Line, 5, length(Line) - 4));

      // Extract index name
      ExtractName(DbConnection.GetDBMSType, Line, ObjectName);
      Assert(ObjectName <> '', 'Error in index description (TGTable.Properties) : ' +
        Properties[i]);

      // Create only if index doesn't exist already
      if not IndexExists(ObjectName) then
      begin
        SqlInstr += 'INDEX ' + ObjectName + ' ON ' + TableName + Line;
        DbConnection.ExecSqlDataDefinition(SqlInstr, ObjectName, 'ErrorCreatingIndex');
        IndexesAndConstraintsInfo.Add('INDEX ' + ObjectName);
      end;
    end;

    if Pos('CONSTRAINT', Line) = 1 then
    begin
      // Table constraint
      Inc(N);
      SqlInstr := 'ALTER TABLE ' + TableName + ' ADD ' + Line;
      Line := TrimLeft(Copy(Line, 12, length(Line) - 11));
      // Extract constraint name
      ExtractName(DbConnection.GetDBMSType, Line, ObjectName);
      Assert(ObjectName <> '', 'Error in index description (TGTable.Properties) : ' +
        Properties[i]);
      // Create only if constraint doesn't exist already
      if not ConstraintExists(ObjectName) then
      begin
        DbConnection.ExecSqlDataDefinition(SqlInstr, ObjectName,
          'ErrorCreatingConstraint');
        IndexesAndConstraintsInfo.Add('CONSTRAINT ' + ObjectName);
      end;
    end;
  end;
end;

//------------------------------------------------------------------------
//   Create missing Index other than primary and missing constraints
//------------------------------------------------------------------------
procedure TGTable.CreateTriggers;

begin
  if not TriggerExists('trg_' + TableName + '_INSERT') then
    CreateTrigger('INSERT');
  if not TriggerExists('trg_' + TableName + '_UPDATE') then
    CreateTrigger('UPDATE');
end;


//------------------------------------------------------------------------
//   Check if trigger exists
//------------------------------------------------------------------------
function TGTable.TriggerExists_PgSql(const aName: string): boolean;

begin
  Result := DbConnection.ExistingQuery(
    'SELECT 1 FROM pg_trigger where tgname= ' + StringSql(lowercase(aName)));
end;

function TGTable.TriggerExists_MySql(const aName: string): boolean;

begin
  Result := DbConnection.ExistingQuery(
    'SELECT 1 FROM information_schema.triggers   ' + //-
    'WHERE trigger_name= ' + QuotedStr(aName) + '   ' + //-
    '  AND trigger_schema = ' + QuotedStr(DbConnection.Database));
end;

function TGTable.TriggerExists(aName: string): boolean;

begin
  case DbConnection.GetDBMSType of
    Dbms_PgSql: Result := TriggerExists_PgSql(aName);
    Dbms_MySql: Result := TriggerExists_MySql(aName);
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;


//------------------------------------------------------------------------
//   Delete an existing trigger
//------------------------------------------------------------------------
procedure TGTable.DeleteTrigger_PgSql(const aName: string);

begin
  DbConnection.ExecSqlDataDefinition('DROP TRIGGER IF EXISTS ' +
    aName + ' ON ' + TableName,
    aName, 'ErrorDroppingTrigger');
end;

procedure TGTable.DeleteTrigger_MySql(const aName: string);

begin
  DbConnection.ExecSqlDataDefinition('DROP TRIGGER IF EXISTS ' + aName,
    aName, 'ErrorDroppingTrigger');
end;

procedure TGTable.DeleteTrigger(aName: string);

begin
  case DbConnection.GetDBMSType of
    Dbms_PgSql: DeleteTrigger_PgSql(aName);
    Dbms_MySql: DeleteTrigger_MySql(aName);
    else
      raise Exception.Create(UnsupportedDBMSProtocol);
  end;
end;

//------------------------------------------------------------------------
//   Create a trigger FOR INSERT or UPDATE
//------------------------------------------------------------------------
procedure TGTable.CreateTrigger(aTriggerTime: string);

begin
  DbConnection.ExecSqlDataDefinition(SqlCreateTableTrigger(DbConnection.GetDbmsType,
    aTriggerTime), 'trg_' + TableName, 'ErrorCreatingTrigger');
end;

//------------------------------------------------------------------------------
// Returns the default clause for a field
//------------------------------------------------------------------------------
function TGTable.FieldDefaultToSql(const aField: TField; const aCreation: boolean;
  const aProtocol: TDbmsType): string;

var
  DefaultExpression: string;

begin
  DefaultExpression := aField.DefaultExpression;
  if DefaultExpression = EmptyString then
  begin
    if aCreation then
      // Add
      Result := ''
    else
    begin
      // Alter
      Result := ' DROP DEFAULT';
    end;
  end
  else
  begin
    // for MySql < 5.6
    if (aField is TDateTimeField) and (DefaultExpression = 'NOW') then
      DefaultExpression := 'CURRENT_TIMESTAMP';

    if aCreation then
      Result := ' DEFAULT ' + DefaultExpression
    else
      Result := ' SET DEFAULT ' + DefaultExpression;
  end;
end;

function TGTable.FieldRequiredToSql(const Field: TField): string;

begin
  if Field.Required then
    Result := ' NOT NULL'
  else
    Result := ' NULL';
end;

//------------------------------------------------------------------------
// Format the properties/index and constraint description
//------------------------------------------------------------------------
function TGTable.FormatProperty(const Line: string): string;

begin
  // suppress leading, trailing and double spaces
  Result := TrimLeft(TrimRight(Line));
  while Pos('  ', Result) > 0 do
    Result := StringReplace(Result, '  ', ' ', [rfReplaceAll]);

  // remove trailing comma if present
  if LastDelimiter(Result, ',') = Length(Result) then
    Result := copy(Result, 1, length(Result) - 1);

  Assert(Result <> '', 'Remove empty lines in ' + Name + '.Properties ');
end;

//------------------------------------------------------------------------
// Read table fields from datamodule
// If table does not exists, create the table using PropertyField to create index and constraints
// If table exists, compare with existing fields, alter existing fields and add new fields
// This never alter existing index and constraints (todo if possible) and never drop any field (not todo).
//------------------------------------------------------------------------
procedure TGTable.Check;

var
  I: integer;

begin
  case DbConnection.GetDbmsType of
    // Pgsql tables are always in lowercase, even when specified with uppercase
    Dbms_pgsql: TableName := lowercase(TableName);
    else;
  end;

  if Assigned(FBeforeCheck) then
    FBeforeCheck;

  if Exists then
  begin
    // for each definition stored in datamodule
    for I := 0 to Fields.Count - 1 do
      if Fields[I].FieldKind = fkData then
        AddOrAlterField(Fields[I], DbConnection.GetDBMSType);
    // create missing indexes and constraints
    CreateIndexes;
    // create missing triggers
    CreateTriggers;
  end
  else
    CreateTable;

  if Assigned(FAfterCheck) then
    FAfterCheck;

end;


end.
