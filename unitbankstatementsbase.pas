//**********************************************************//
//    Copyright (c) 2010-2022 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitBankStatementsBase;

{$mode objfpc}{$H+}

interface


uses
  Classes, SysUtils, UnitImportCommon;

procedure ImportDefinition(var aImportData: TImportData);
procedure BankImportPostProcess(const aImportData: Timportdata);

implementation

uses
  Db,
  GCommon,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDatamodule,
  UnitJournalsBase,
  UnitAccountsBase;

  //------------------------------------------------------------------------
//  Specific procedure to import bank statements
//------------------------------------------------------------------------
procedure ImportDefinition(var aImportData: TImportData);

begin
  ClearImportData(aImportData, 'BankStatements', 'ImportBankStatements');
  aImportData.ImportPostProc := @UnitBankStatementsBase.BankImportPostProcess;
  aImportData.AddImportField('Journal', ftInteger, @UnitJournalsBase.GetId);
  aImportData.AddImportField('Amount', ftInteger, @AmountConversion);
  aImportData.AddImportField('Date', ftFloat, @DateConversion);
  aImportData.AddImportField('Text');
  aImportData.AddImportField('ImportedSign', ftBoolean, @BooleanConversion);
  aImportData.AddImportField('NegativeAmount', ftInteger, @AmountConversion);
end;

//------------------------------------------------------------------------
//  Specific function to import bank statements
//------------------------------------------------------------------------
procedure BankImportPostProcess(const aImportData: Timportdata);

var
  Amount: TAmount;
  Negative: boolean;
  VarNegativeAmount: variant;

begin
  // Check
  CheckAccountingDate(aImportData.GetValue('Journal'), aImportData.GetValue('Date'));

  // Compute Amount from 3 possible ways
  Amount := aImportData.GetValue('Amount');

  VarNegativeAmount := aImportData.GetValue('NegativeAmount');
  if VarNegativeAmount <> Null then
    // negative=credit amount is provided in a field
    Amount := -DecodeAmount(VarNegativeAmount)
  else
  begin
    // a field is set to toggle Amount to negative=credit amount
    Negative := aImportData.GetValue('ImportedSign');
    if Negative then
      Amount := -Amount;
  end;

  if Amount = 0 then
    raise Exception.Create(TranslateText('TFormBankStatements', 'AmountIsNul'));

  DataModule1.Db.InsertSql( 'BankStatements',
    'JournalId,Date,Text,Amount',
    IdSql(aImportData.GetValue('Journal')) + ',' +
    DateSql(aImportData.GetValue('Date')) + ',' +
    StringSql(aImportData.GetValue('Text')) + ',' + IntToStr(Amount) + ')');

  aImportData.LinesWritten += 1;
end;


end.

