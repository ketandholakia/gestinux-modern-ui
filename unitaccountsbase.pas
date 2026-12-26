//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitAccountsBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  GCommon,
  UnitImportCommon;

const
  // Values for Account headers
  Header_regular = 0;
  Header_unknown = 1;
  Header_dontuse = 2;
  Header_banks = 3;
  Header_customers = 4;
  Header_suppliers = 5;
  Header_taxes = 6;

function GetId(const aValue: string): variant;
procedure ImportDefinition(var aImportData: TImportData);
function LibAccountHeader(Code: byte): string;
function CheckAccountingDate(const aJournalId: TId; const aDate: TDateTime): boolean;
function InsertAccountingRecord(const aDate: TDateTime; const aJournalId: TId;
  const aText: string): TId; overload;
function InsertAccountingLine(const aAccountingRecordId: TId;
  const aAccountingLineNumber: integer; aAccountId: TId; const aAmount: TAmount): TId;
  overload;
function SignConversion(const Value: string): variant;
procedure DeleteJournalLocks;
function CheckConcurrentJournals(const aJournalList: TStrings;
  const aStartModDate, aEndModDate: TDateTime): boolean;

implementation

uses
  Db,
  GDbConnection,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDatamodule;

// ---------------------------------------------------------------------
// Get Account Header name from code
// ---------------------------------------------------------------------
function LibAccountHeader(Code: byte): string;

begin
  case Code of
    Header_regular: Result := TranslateText('TFormAccount', 'EditHeader.0', 'Regular');
    Header_unknown: Result := TranslateText('TFormAccount', 'EditHeader.1', 'Header');
    Header_dontuse: Result := TranslateText('TFormAccount', 'EditHeader.2',
        'Don''t use');
    Header_banks: Result := TranslateText('TFormAccount', 'EditHeader.3', 'Banks');
    Header_customers: Result :=
        TranslateText('TFormAccount', 'EditHeader.4', 'Customers');
    Header_suppliers: Result :=
        TranslateText('TFormAccount', 'EditHeader.5', 'Suppliers');
    Header_taxes: Result := TranslateText('TFormAccount', 'EditHeader.6', 'Taxes');
    else
      Result := EmptyString;
  end;
end;

function GetId(const aValue: string): variant;

begin
  if aValue = '' then
    Result := Null
  else
  begin
    Result := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM Accounts WHERE Account = ' + StringSql(aValue));
    if Result = 0 then
      raise Exception.Create(TranslateMessage('TFormAccounts',
        'AccountNotFound', [aValue]));
  end;
end;

//------------------------------------------------------------------------
//  Check Account is valid for gestinux
//------------------------------------------------------------------------
function CheckAccount(const Value: string): variant;

const
  NbDigits = 1;

begin
  // Account must start with digit
  if (Length(Value) < NbDigits) or (Length(Value) > 9) or
    (StrToIntDef(Copy(Value, 1, NbDigits), 0) = 0) then
    raise Exception.Create(TranslateMessage('TFormAccount',
      'AccountMustStartWithDigit', []));
  Result := Value;
end;

procedure ImportDefinition(var aImportData: TImportData);

begin
  // Conversion functions
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'Accounts';
  aImportData.HelpPage := 'ImportAccounts';
  aImportData.AddImportField('Account', ftString, @CheckAccount);
  aImportData.AddImportField('Name');
  aImportData.AddImportField('Reconciliation', ftInteger, @BooleanConversion);
  aImportData.AddImportField('ANouveau', ftInteger, @BooleanConversion);
  aImportData.AddImportField('Header', ftinteger);
end;
//--------------------------------------------------------------------------------------------------
//  Check date of accounting record is in an active period and not before journal close date
//--------------------------------------------------------------------------------------------------
function CheckAccountingDate(const aJournalId: TId; const aDate: TDateTime): boolean;

var
  Query: TGQuery;

begin
  Result := False;

  // check if in an active fiscal year
  if not Datamodule1.Db.ExistingQuery(
    'SELECT 1 FROM FiscalYears WHERE ANouveauMoveId IS NULL AND ' +
    DateSql(aDate) + ' >= StartDate AND ' + DateSql(aDate) + ' <= EndDate') then
    raise Exception.Create(TranslateMessage('AccountingCommon',
      'FiscalYearNotOpened', []));

  // check if date not < journal close date
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT Name,CloseDate FROM Journals WHERE Id = ' + IntToStr(aJournalId));
  try
    if not Query.Fields[1].IsNull and (aDate <= Query.Fields[1].Value) then
      raise Exception.Create(TranslateMessage('AccountingCommon',
        'JournalClosed', [Query.Fields[0].AsString, Query.Fields[1].AsString]));
  finally
    Query.Free;
  end;

  // ok
  Result := True;
end;

//--------------------------------------------------------------------------------------------------
//  Insert a new accounting record header
//--------------------------------------------------------------------------------------------------
function InsertAccountingRecord(const aDate: TDateTime; const aJournalId: TId;
  const aText: string): TId;

begin
  Result := DataModule1.Db.InsertSql('Moves', 'MoveDate,JournalId,MoveText',
    DateSql(aDate) + ',' + IntToStr(aJournalId) + ',' +
    StringSql(Trim(Copy(aText, 1, Datamodule1.TableMovesMoveText.DataSize - 2))),
    'Id');
end;

//--------------------------------------------------------------------------------------------------
//  Insert an accounting Line
//--------------------------------------------------------------------------------------------------
function InsertAccountingLine(const aAccountingRecordId: TId;
  const aAccountingLineNumber: integer; aAccountId: TId;
  const aAmount: integer): TId; overload;

var
  Query: TGQuery;
  LineIdToRenumber: array of string;
  N: integer;

begin
  Assert(DataModule1.Db.InTransaction);

  // search for higher existing line(s) starting with the last one
  N := 0;
  Query := TGQuery.Create(DataModule1.Db, //
    'SELECT Id FROM MoveLines ' + //-
    'WHERE MoveNumber=' + IntToStr(aAccountingRecordId) + //-
    '  AND LineNumber >= ' + IntToStr(aAccountingLineNumber) + ' ORDER BY LineNumber DESC');
  try
    while not Query.EOF do
    begin
      Inc(N);
      SetLength(LineIdToRenumber, N);
      LineIdToRenumber[N - 1] := Query.Fields[0].AsString;
      Query.Next;
    end;
  finally
    Query.Free;
  end;

  // renumber higher lines
  // unable to do this in a single update, pgsql do not accept ORDER BY in UPDATE.
  for N := 1 to Length(LineIdToRenumber) do
    DataModule1.Db.ExecSql(
      'UPDATE MoveLines SET LineNumber=LineNumber+1 ' + //-
      'WHERE Id=' + LineIdToRenumber[N - 1]);

  // insert new line
  Result := DataModule1.Db.InsertSql(
    'MoveLines', 'MoveNumber,LineNumber,AccountId,Amount,MoveLineId',
    IdSql(aAccountingRecordId) + ',' + //-
    IntToStr(aAccountingLineNumber) + //'
    ',' + IdSql(aAccountId) + ',   ' + //-
    IntToStr(aAmount)+ ',          ' + //-
    'NULL                          ', //-
    'Id');

 // update MoveLineId for descending compatibility
 DataModule1.Db.ExecSql(
   'UPDATE MoveLines SET MoveLineId = Id ' + //-
   'WHERE Id=' + IdSql(Result)            );


end;

function SignConversion(const Value: string): variant;

begin
  if Value = '' then
    Result := 1
  else
    Result := StrToInt(Value);
end;


//-------------------------------------------------------------------------
// search for a lock on the journal matching the period
// selecting journallocks for the same period and with active threads
//-------------------------------------------------------------------------
function CheckConcurrentJournal(const aConnectionId: string;
  const aJournalId: TId; const aStartDate, aEndDate: TDateTime): boolean;

var
  Between: string;
  Query: TGQuery;

begin
  Between := 'BETWEEN ' + DateSql(aStartDate) + ' AND ' + DateSql(aEndDate);
  Query := TGQuery.Create(Datamodule1.Db, //-
    'SELECT JL.ConnectionId, JL.UserName,JL.Id,J.Name,JL.UpdateDate ' + //-
    'FROM JournalsLocks JL                                          ' + //-
    'INNER JOIN ' + Datamodule1.Db.SqlProcessesTable + ' PL             ' + //-
    '        ON ' + Datamodule1.Db.SqlProcessesTableId('PL') +
    '=ConnectionId                                  ' + //-
    'INNER JOIN Journals J ON J.Id = JL.JournalId                   ' + //-
    'WHERE JL.JournalId = ' + IntToStr(aJournalId) + '                 ' + //-
    '  AND (StartDate ' + Between + ' OR EndDate ' + Between + ')');
  try
    while not Query.EOF do
    begin
      if Query.Fields[0].AsString = aConnectionId then
      begin
        // delete existing lock
        Datamodule1.Db.ExecSql( //-
          'DELETE FROM JournalsLocks WHERE Id = ' + Query.Fields[2].AsString);
      end
      else
      begin
        // lock found on another thread
        raise Exception.Create(
          TranslateMessage('TFormAccountingEntries', 'JournalLocked',
          [Query.Fields[3].AsString, Query.Fields[1].AsString,
          Query.Fields[4].AsString]));
      end;
      Query.Next;
    end;

    // insert new lock
    Datamodule1.Db.InsertSql('JournalsLocks',
      'JournalId,StartDate,EndDate,ConnectionId,UserName',
      IntToStr(aJournalId) + ',' + DateSql(aStartDate) + ',' +
      DateSql(aEndDate) + ',' + StringSql(aConnectionId) + ',' +
      StringSql(Datamodule1.Db.User));

    Datamodule1.Db.Commit;
    Query.Free;
  except
    Datamodule1.Db.Rollback;
    Query.Free;
    raise;
  end;
  Result := True;
end;

//-------------------------------------------------------------------------
// search for a lock on any active selected journal
//-------------------------------------------------------------------------
function CheckConcurrentJournals(const aJournalList: TStrings;
  const aStartModDate, aEndModDate: TDateTime): boolean;

var
  Query: TGQuery;
  Id: TId;
  I: integer;
  ConnectionId: string;

begin
  Result := False;

  // Get current connection id  (mysql only)
  ConnectionId := Datamodule1.Db.SelectSql('SELECT ' + DataModule1.Db.SqlConnectionId);

  if aJournalList.Count = 0 then
  begin
    // every active journal
    Query := TGQuery.Create(Datamodule1.Db,
      'SELECT Id FROM Journals                    ' + //-
      'WHERE ManualEntry=1                        ' + //-
      '  AND (CloseDate IS NULL                   ' + //-
      '       OR CloseDate <= ' + DateSql(aEndModDate) + ')');
    try
      while not Query.EOF do
      begin
        Result := CheckConcurrentJournal(ConnectionId,
          Query.Fields[0].AsInteger, aStartModDate, aEndModDate);
        if not Result then
          exit;
        Query.Next;
      end;
    finally
      Query.Free;
    end;
  end
  else
  begin
    // every selected journal
    for i := 0 to aJournalList.Count - 1 do
    begin
      Id := Datamodule1.Db.SelectSqlInteger('          ' + //-
        'SELECT Id FROM Journals                       ' + //-
        'WHERE Code =' + StringSql(aJournalList[I]) + //-
        '  AND ManualEntry=1                           ' + //-
        '  AND (CloseDate IS NULL                      ' + //-
        '       OR CloseDate <= ' + DateSql(aEndModDate) + ')');
      if Id > 0 then
      begin
        Result := CheckConcurrentJournal(ConnectionId, Id, aStartModDate,
          aEndModDate);
        if not Result then
          exit;
      end;
    end;
  end;
end;

//-------------------------------------------------------------------------
// delete locks
//-------------------------------------------------------------------------
procedure DeleteJournalLocks;

begin
  try
    // The locks of current user
    Datamodule1.Db.ExecSql('DELETE FROM JournalsLocks ' + //-
      'WHERE ConnectionId = ' + Datamodule1.Db.SqlConnectionId);

    // Other inactive locks
    Datamodule1.Db.ExecSql( //-
      'DELETE FROM JournalsLocks                             ' + //-
      'WHERE ConnectionId NOT IN                             ' + //-
      '   (SELECT ' + Datamodule1.Db.SqlProcessesTableId('PL') + //-
      '    FROM ' + Datamodule1.Db.SqlProcessesTable + ' PL) ');

    Datamodule1.Db.Commit;
  except
    // no error is raised here to allow exit when connection is lost
  end;

  if DataModule1.Db.InTransaction then
    // an error has occured above
    try
      Datamodule1.Db.Rollback;
    except
      // no error is raised here for the same reason
    end;



end;



end.

