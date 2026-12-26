//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

// To be used by console or web applications,
// this unit must not contain any references to GUI objects or units

unit UnitAccountingEntriesBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  GCommon,
  UnitImportCommon;

  procedure ImportDefinition(var aImportData: TImportData);
  procedure PostImport(const aImportdata: Timportdata);
  procedure EndImport(const aImportdata: Timportdata);

implementation

uses
  Db,
  GDbConnection,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDatamodule,
  UnitAccountsBase,
  UnitJournalsBase;

  //------------------------------------------------------------------------
//  Specific procedure to finish importing accounting records, checking balance
//------------------------------------------------------------------------
procedure EndImport(const aImportdata: Timportdata);

var
  ImportBalanceQuery: TGQuery;

begin
  ImportBalanceQuery := TGQuery.Create(Datamodule1.Db,
    'SELECT SUM(Amount), Count(*)           ' + //-
    'FROM MoveLines M                       ' + //-
    'WHERE MoveNumber = ' + IdSql(aImportData.LastNumber));
  try
    if ImportBalanceQuery.Fields[0].AsInteger = 0 then
    begin
      aImportData.LinesWritten += ImportBalanceQuery.Fields[1].Value;
      DataModule1.Db.Commit;
    end
    else
    begin
      DataModule1.Db.RollBack;
      raise Exception.Create(TranslateMessage(
        'TFormAccountingEntries', 'ImportedAccountingRecordUnbalanced',
        [aImportData.LastExternalId]));
    end;
  finally
    ImportBalanceQuery.Free;
  end;
end;


//------------------------------------------------------------------------
//  Specific procedure to import accounting records in 2 tables
//------------------------------------------------------------------------
procedure PostImport(const aImportdata: Timportdata);

var
  Amount: TAmount;
  JournalId: TId;
  AccountId: TId;
  AccountingDate: TDateTime;

begin
  if aImportData.GetValue('MoveId') <> aImportData.LastExternalId then
  begin
    // Header data changes
    if aImportData.LastExternalId <> '' then
      // if a move was previously inserted, check and commit previous record
      EndImport(aImportData);

    // Get JournalId
    JournalId := aImportData.GetValue('Journal');
    AccountingDate := aImportData.GetValue('MoveDate');

    CheckAccountingDate(JournalId, AccountingDate);

    // Insert new record header
    aImportData.LastNumber := InsertAccountingRecord(AccountingDate,
      JournalId, aImportData.GetValue('MoveText'));
    aImportData.LastExternalId := aImportData.GetValue('MoveId');
    aImportData.LastLineNumber := 0;
  end;

  // Get AccountId
  AccountId := aImportData.GetValue('Account');

  // Compute Amount
  Amount := aImportData.GetValue('Amount');
  if uppercase(copy(aImportData.GetValue('CIsCredit'), 1, 1)) = 'C' then
    Amount := -Amount
  else
  begin
    Amount := Amount * aImportData.GetValue('ImportedSign');
    Amount := Amount - aImportData.GetValue('NegativeAmount');
  end;

  // insert new line
  aImportData.LastLineNumber += 1;
  InsertAccountingLine(aImportData.LastNumber,
    aImportData.LastLineNumber, AccountId, Amount);
end;

procedure ImportDefinition(var aImportData: TImportData);

begin
  // Conversion functions
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'AccountingEntries';
  aImportData.HelpPage := 'ImportAccountingEntries';
  aImportData.ImportPostProc :=  @UnitAccountingEntriesBase.PostImport;
  aImportData.ImportEndProc := @UnitAccountingEntriesBase.EndImport;
  aImportData.AddImportField('MoveId');
  aImportData.AddImportField('Account', ftInteger, @UnitAccountsBase.GetId);
  aImportData.AddImportField('Journal', ftInteger, @UnitJournalsBase.GetId);
  aImportData.AddImportField('MoveText');
  aImportData.AddImportField('Amount', ftInteger, @AmountConversion);
  aImportData.AddImportField('MoveDate', ftDateTime, @DateConversion);
  aImportData.AddImportField('ImportedSign', ftInteger, @SignConversion);
  aImportData.AddImportField('CIsCredit', ftString); // C ou D
  aImportData.AddImportField('NegativeAmount', ftInteger, @AmountConversion);
  aImportData.AddImportField('EntryDate', ftDateTime, @DateConversion);
end;

end.

