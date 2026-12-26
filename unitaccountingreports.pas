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

//----------------------------------------------------------//
// Common procedures for accounting reports                 //
//----------------------------------------------------------//

unit UnitAccountingReports;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils;

function GetANouveauToExclude
   ( const aStartDate,aEndDate : TDateTime) : string ;

implementation

uses
  GDbConnection,
  GDbConnectionBase,
  UnitDatamodule ;

// --------------------------------------------------------------------------
// Get ANouveau RecordId to skip (in case of several fiscal years some closed)
// --------------------------------------------------------------------------
function GetANouveauToExclude
   ( const aStartDate,aEndDate : TDateTime) : string ;

var
  QueryN : TGQuery ;
  x:string ;

begin
  result := '';
  x := '';
  QueryN := TGQuery.Create( Datamodule1.Db,
      'SELECT FY.ANouveauMoveId, FY.EndDate                                '+
      'FROM FiscalYears FY                                                  '+
      'WHERE FY.ANouveauMoveId <> 0                                         '+
      '  AND FY.EndDate BETWEEN '+DateSql(aStartDate)+' AND '+DateSql(aEndDate));
  try
    While not QueryN.Eof do
    begin
       result += ','+QueryN.Fields[0].AsString ;
       x +=  QueryN.Fields[1].AsString ;
       QueryN.Next ;
    end ;
  finally
    QueryN.Free ;
  end ;
  if result <> '' then
    result := ' AND M.Id NOT IN ('+copy(result,2,length(result)-1)+')';
end ;


end.

