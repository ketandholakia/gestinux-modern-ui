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
unit UnitReportLayoutsBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  GCommon,
  UnitImportCommon;

const
  ItemType_Unknown = 0;
  ItemType_Header = 1;
  ItemType_Constant = 2;
  ItemType_CompanyData = 3;
  ItemType_PeriodData = 4;
  ItemType_ComputedAmount = 5;
  ItemType_Max = 5;

  DEFAULT_LAYOUT = '_default';

function GetId(const aValue: string): variant;
function Import(const aFileName: TFileName; const aReportType, aLayoutName: string;
  const aDistribution: word): TId;
function InsertLayout ( const aFileName: TFileName; const aReportType, aLayoutName: string;
  const aDistribution: word) : TId ;

implementation

uses
  DB,
  GDbConnection,
  GDbConnectionBase,
  GTranslations,
  UnitDatamodule;

//------------------------------------------------------------------------
//  Convert InvoiceLayoutName to InvoiceLayoutId
//------------------------------------------------------------------------
function GetId(const aValue: string): variant;

begin
  Result := Datamodule1.Db.SelectSqlInteger(
    'SELECT Id FROM ReportLayouts WHERE LayoutName = ' + StringSql(aValue));
end;

//----------------------------------------------------------------------------------------------
function InsertLayout ( const aFileName: TFileName; const aReportType, aLayoutName: string;
  const aDistribution: word) : TId ;

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(nil);
  Query.Connection := Datamodule1.Db;
  Query.Sql.Add(
    'INSERT INTO ReportLayouts (Lrf_xml,ReportType,LayoutName,      ' +//-
    '                           Distribution,UpdateDate,UpdateUser) ' +//-
    'VALUES (:Lrf_xml, :ReportType, :LayoutName, :Distribution,     ' +//-
    '        NOW(), CURRENT_USER() )                                ');
  Query.Params[0].LoadFromFile(aFileName, TEncoding.UTF8 );
  Query.Params[1].AsString := aReportType;
  Query.Params[2].AsString := aLayoutName;
  Query.Params[3].AsInteger := aDistribution;
  Query.ExecSql;
  Result := Datamodule1.Db.LastInsertedId('ReportLayouts');
end;

//-----------------------------------------------------------------------------------------------------
//   Imports a layout file to the database
//   Can be used without a Form
//-----------------------------------------------------------------------------------------------------
function Import(const aFileName: TFileName; const aReportType, aLayoutName: string;
  const aDistribution: word): TId;

var
  Query2: TGQuery;
  Distribution: word;
  Id: TId;
  Lrf_xml: string;
  Sl: TStringList;

begin
  try
    Query2 := TGQuery.Create(Datamodule1.Db,
      'SELECT Id, Distribution, Lrf_xml          ' + //-
      'FROM ReportLayouts                        ' + //-
      'WHERE ReportType=' + StringSql(aReportType) + //-
      '  AND LayoutName =' + StringSql(aLayoutName));
    try
      Id := Query2.Fields[0].AsInteger;
      Distribution := Query2.Fields[1].AsInteger;
      Lrf_xml := Query2.Fields[2].AsString;
    finally
      Query2.Free;
    end;

    if Id = 0 then
      Id := InsertLayout ( aFileName, aReportType, aLayoutName, aDistribution )
    else
      begin
        if aDistribution = Distribution then
        begin
          Sl := TStringList.Create;
          try
            Sl.LoadFromFile(aFileName);
            if Sl.Text <> Lrf_Xml then
            begin
              Query2 := TGQuery.Create(nil);
              Query2.Connection := Datamodule1.Db;
              try
                Query2.Sql.Add('UPDATE ReportLayouts SET Lrf_xml=:Lrf_xml WHERE Id = :Id');
                Query2.Params[0].LoadFromFile(aFileName, TEncoding.UTF8 );
                Query2.Params[1].AsInteger := Id;
                Query2.ExecSql;
              finally
                Query2.Free;
              end;
            end;
          finally
            Sl.Free;
          end;
        end;
      end;

    Datamodule1.Db.Commit;
    Result := Id;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;


end.

