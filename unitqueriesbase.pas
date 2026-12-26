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
unit UnitQueriesBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  GCommon;

const
  DEFAULT_QUERY = '_default';

function TranslateDefaultQueryName: string;
function QueryNameDisplayed(const aQueryName: string): string;
function Import(const aFileName: TFileName;
  const aReportType, aQueryName: string; const aDistribution: word): TId;

implementation

uses
  Db,
  GTranslationsBase,
  GDbConnection,
  GDbConnectionBase,
  UnitDataModule;

//----------------------------------------------------------------------------------------------
//  Display layout name
//---------------------------------------------------------------------------------------------
function TranslateDefaultQueryName: string;

begin
  Result := TranslateText('TFormQueries', 'DefaultQuery');
end;

function QueryNameDisplayed(const aQueryName: string): string;

begin
  if aQueryName = DEFAULT_QUERY then
    Result := TranslateDefaultQueryName
  else
    Result := aQueryName;
end;

//-----------------------------------------------------------------------------------------------------
//   Imports a query file to the database
//-----------------------------------------------------------------------------------------------------
function Import(const aFileName: TFileName;
  const aReportType, aQueryName: string; const aDistribution: word): TId;

var
  Query1: TGQuery;
  Id: TId;
  Distribution: word;

  QuerySelect: TGQuery;

begin
  try
    QuerySelect := TGQuery.Create(DataModule1.Db, //-
      'SELECT Id,Distribution                       ' + //-
      'FROM Queries                                 ' + //-
      'WHERE ReportType =' + StringSql(aReportType) + //-
      '  AND Name =' + StringSql(aQueryName));
    try
      Id := QuerySelect.Fields[0].AsInteger;
      Distribution := QuerySelect.Fields[1].AsInteger;
    finally
      QuerySelect.Free;
    end;

    Query1 := TGQuery.Create(nil);
    try
      Query1.Connection := Datamodule1.Db;
      if Id = 0 then
      begin
        Query1.Sql.Add(
          'INSERT INTO Queries ( ReportType, Name, SqlCode, Distribution, ' + //-
          '                      UpdateDate, UpdateUser )                 ' + //-
          'VALUES ( :ReportType, :Name, :SqlCode, :Distribution,          ' +
          '         NOW(), CURRENT_USER()                                )');
        Query1.Params[0].AsString := aReportType;
        Query1.Params[1].AsString := aQueryName;
        Query1.Params[2].LoadFromFile(aFileName, TEncoding.UTF8 );
        Query1.Params[3].AsInteger := aDistribution;
        Query1.ExecSql;
        Id := Datamodule1.Db.LastInsertedId('Queries');
      end
      else
      begin
        if aDistribution = Distribution then
        begin
          Query1.Sql.Add('UPDATE Queries SET SqlCode = :SqlCode WHERE Id = :Id');
          Query1.Params[0].LoadFromFile(aFileName, TEncoding.UTF8 );
          Query1.Params[1].AsInteger := Id;
          Query1.ExecSql;
        end;
      end;
    finally
      Query1.Free;
    end;
    Datamodule1.Db.Commit;
    Result := Id;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;


end.

