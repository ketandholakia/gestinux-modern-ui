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
unit UnitFiscalPeriodsBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  GCommon,
  UnitImportCommon;

procedure ImportDefinition(var aImportData: TImportData);
procedure PostProc(const aImportdata: Timportdata);
function CheckStartDate( const aStr: string): variant;
function CheckEndDate( const aStr: string): variant;

implementation

uses
  Db,
  GDbConnection,
  GDbConnectionBase,
  GTranslationsBase,
  UnitAccountsBase,
  UnitDatamodule;

procedure ImportDefinition(var aImportData: TImportData);

begin
  // Conversion functions
  ClearImportData(aImportData, '', '');
  aImportData.ItemName := 'FiscalPeriods';
  aImportData.HelpPage := 'ImportFiscalPeriods';
  aImportData.ImportPostProc:= @UnitFiscalPeriodsBase.PostProc;
  aImportData.ImportEndProc:= nil;
  aImportData.AddImportField('StartDate', ftDate, @CheckStartDate );
  aImportData.AddImportField('EndDate', ftDate, @CheckEndDate );
  aImportData.AddImportField('Active', ftInteger, @BooleanConversion );
  aImportData.AddImportField('ResultMoveId', ftInteger, @UnitAccountsBase.GetId );
  aImportData.AddImportField('ANouveauMoveId', ftInteger, @UnitAccountsBase.GetId );
end;

//--------------------------------------------------------------------------------------------------
//  Check start or end date of fiscal period
//--------------------------------------------------------------------------------------------------
function CheckDate( const aStr: string): TDateTime;

begin
  try
    Result := GStrToDate(aStr);
  except
    raise Exception.Create(TranslateMessage('General', 'InvalidDate', [aStr,DefaultFormatSettings.ShortDateFormat]) );
  end;

  // check if not already in an active fiscal year
  if Datamodule1.Db.ExistingQuery(
    'SELECT 1 FROM FiscalYears WHERE '+DateSql(Result) + ' >= StartDate AND ' + DateSql(Result) + ' <= EndDate') then
      raise Exception.Create(TranslateMessage('TFormFiscalPeriod', 'OverlappingPeriods', [ DateToStr(Result) ]));
end;

//--------------------------------------------------------------------------------------------------
//  Check start date of fiscal period
//--------------------------------------------------------------------------------------------------
function CheckStartDate( const aStr: string): variant;

var
  PreviousEndDate : TDateTime;

begin
  // decode date and check not in existing fiscal period
  Result := CheckDate(aStr);

  // check startdate following end date of another period (if any)
  PreviousEndDate := Datamodule1.Db.SelectSqlDate(
    'SELECT MAX(EndDate) FROM FiscalYears WHERE EndDate < ' + DateSql(Result) );

  if (PreviousEndDate > 0) and (PreviousEndDate <> Result-1) then
      raise Exception.Create(
         TranslateMessage('TFormFiscalPeriod', 'GapBeforeStartDate', [] ));
end;

//--------------------------------------------------------------------------------------------------
//  Check end date of fiscal period
//--------------------------------------------------------------------------------------------------
function CheckEndDate( const aStr: string): variant;

begin
  // decode date and check not in existing fiscal period
  Result := CheckDate(aStr);
end;

//------------------------------------------------------------------------
//  Specific procedure to import fiscal periods
//------------------------------------------------------------------------
procedure PostProc(const aImportdata: Timportdata);

var
  StartDate, EndDate : TDateTime;
  Active : Boolean;

begin
  StartDate := aImportData.GetValue('StartDate');
  EndDate := aImportData.GetValue('EndDate');
  Active := aImportData.GetValue('Active');

  // check date
  If StartDate > EndDate then
    raise Exception.Create(
      TranslateMessage('TFormFiscalPeriod', 'EndDateBeforeStartDate', []));

  // insert row
  DataModule1.Db.InsertSql(
    'FiscalYears',
    'StartDate,EndDate,Active',
    DateSql(StartDate) + ',' + //-
    DateSql(EndDate) + ',' + //-
    BoolSql(Active) );

  Inc(aImportData.LinesWritten);
end;

end.

