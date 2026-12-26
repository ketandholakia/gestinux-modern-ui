unit UnitReportDefinitionsBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  GCommon;

const
  ItemType_Unknown = 0;
  ItemType_Header = 1;

function Import(const aFileName: TFileName; const aReportType, aDefinitionName: string;
  const aDistribution: word): TId;

implementation

uses
  DB,
  GDbConnection,
  GDbConnectionBase,
  GTranslations,
  UnitDataModule;

//----------------------------------------------------------------------------------------------
//  Write a definition item in the database
//----------------------------------------------------------------------------------------------
procedure WriteDefinitionItem(const aReportId: TId;
  const aReportType, aDefinitionName: string; const aItemOrder, aItemType: integer;
  const aItemName, aItemValue: string); overload;

var
  Id: TId;

begin
  assert(aItemType <> ItemType_Unknown);
  Id := DataModule1.Db.SelectSqlInteger( //-
    'SELECT Id FROM ReportDefinitions        ' + 'WHERE ReportId=' +
    IdSql(aReportId) + ' ' + //-
    'AND ItemName=' + StringSql(aItemName));
  if Id = 0 then
    DataModule1.Db.InsertSql('ReportDefinitions',
      'ReportId,ReportType,ItemOrder,ItemType,ItemName,ItemValue,Duplicate',
      IdSql(aReportId) + ',       ' + //-
      StringSql(aReportType) + ', ' + //-
      IntToStr(aItemOrder) + ',   ' + //-
      IntToStr(aItemType) + ',    ' + //-
      StringSql(aItemName) + ',   ' + //-
      StringSql(aItemValue) + ', 0',
      'Id')
  else
    DataModule1.Db.ExecSql('UPDATE ReportDefinitions SET ' +
      '     ItemOrder = ' + IntToStr(aItemOrder) + ', ' + //-
      '     ItemType  = ' + IntToStr(aItemType) + ',  ' + //-
      '     ItemValue = ' + StringSql(aItemValue) + ' ' + //-
      'WHERE Id = ' + IdSql(Id) + '                   ' + //-
      '  AND ( ItemOrder <> ' + IntToStr(aItemOrder) + //-
      '        OR ItemType  <> ' + IntToStr(aItemType) + //-
      '        OR ItemValue <> ' + StringSql(aItemValue) + ')');
end;

//----------------------------------------------------------------------------------------------
//  Import a definition from a file into the database
//----------------------------------------------------------------------------------------------
function Import(const aFileName: TFileName; const aReportType, aDefinitionName: string;
  const aDistribution: word): TId;

var
  ReportId: TId;
  F: TextFile;
  Line, ItemValue: string;
  List: TStringList;
  ItemType: integer;
  ItemCount: integer;
  ItemName: string;
  Query2: TGQuery;

begin
  Query2 := TGQuery.Create(DataModule1.Db, //-
    'SELECT Id,Distribution FROM Reports       ' + //-
    'WHERE ReportType=' + StringSql(aReportType) + //-
    '  AND DefinitionName =' + StringSql(aDefinitionName));
  try
    // Create the definition header if not exists
    ReportId := Query2.Fields[0].AsInteger;
    if ReportId = 0 then
      ReportId := Datamodule1.Db.InsertSql('Reports',
        'ReportType,DefinitionName,Distribution', //-
        StringSql(aReportType) + ',    ' + //-
        StringSql(aDefinitionName) + ',' + //-
        IntToStr(aDistribution), 'Id')
    else
    begin
      if aDistribution <> Query2.Fields[1].AsInteger then
        // existing user definition having same name as the distribution : do not replace
        exit;
      Datamodule1.Db.ExecSql('UPDATE Reports SET UpdateDate = Now() WHERE Id = ' +
        IdSql(ReportId));
    end;

    // delete existing definition items
    Datamodule1.Db.ExecSql( //-
      'DELETE FROM ReportDefinitions WHERE ReportId=' + IdSql(ReportId));

    // insert items
    AssignFile(F, aFileName);
    Reset(F);
    ItemCount := 0;
    while not EOF(F) do
    begin
      Readln(F, Line);
      List := TStringList.Create;
      ItemCount += 1;
      try
        List.CommaText := Line;
        if List.Count < 3 then
          continue;
        ItemName := List[0];
        ItemType := StrtoIntDef(List[1], 1);
        ItemValue := List[2];
        WriteDefinitionItem(ReportId, aReportType, aDefinitionName,
          ItemCount, ItemType, ItemName, ItemValue);
      finally
        List.Free;
      end;
    end;
    CloseFile(F);
    Datamodule1.Db.Commit;
    Result := ReportId;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;


end.


