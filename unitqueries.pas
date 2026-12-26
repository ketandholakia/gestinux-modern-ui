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

unit UnitQueries;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  FileUtil,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  Buttons,
  DBCtrls,
  LR_Class,
  Variants,
  Grids,
  GNavbuttons,
  GDbgrid,
  GDbconnection,
  GDbconnectionBase,
  GEdit,
  GEditButton,
  GForm,
  GButton,
  GCommon;

type

  { TFormQueries }

  TFormQueries = class(TGForm)
    Datasource: TDatasource;
    DialogExport: TSaveDialog;
    DialogImport: TOpenDialog;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    QueryDistribution: TSmallintField;
    QueryId: TLongintField;
    QueryName: TStringField;
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure NavButtonsClickExport(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure ReturnKey; override;
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure QueryNameGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
  private
    procedure InitQuery;
  public
    SelectMode: boolean;
    ReportType: string;
    DefaultQueryName: string;
    procedure Translate; override;
    class function Select(const aReportType: string; const aEdit: TGEditButton;
      const aAllAllowed: boolean = False): boolean;
  end;

var
  FormQueries: TFormQueries;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  UnitDatamodule,
  UnitQueriesBase,
  UnitQuery;

//-------------------------------------------------------------------------------------------
//  Initialize main query
//-------------------------------------------------------------------------------------------
procedure TFormQueries.InitQuery;

begin
  FormQueries.Query.Active := False;
  FormQueries.Query.Sql.Text :=
    'SELECT Id,Name,Distribution ' + //-
    'FROM Queries                ' + //-
    'ORDER BY Name               ';
end;

//-------------------------------------------------------------------------------------------
//  Return Key in the grid
//-------------------------------------------------------------------------------------------
procedure TFormQueries.ReturnKey;

begin
  ModalResult := mrOk;
end;

// -----------------------------------------------------------------------------------------
//  Create a new query
// -----------------------------------------------------------------------------------------
procedure TFormQueries.NavButtonsClickAdd(Sender: TObject);

begin
  Grid.OpenQuery(TFormQuery.Launch(ReportType, 0));
end;

// -----------------------------------------------------------------------------------------
//  Translate default QueryName
// -----------------------------------------------------------------------------------------
procedure TFormQueries.QueryNameGetText(Sender: TField; var aText: string;
  DisplayText: boolean);

begin
  aText := UnitQueriesBase.QueryNameDisplayed(Sender.AsString);
end;

// -----------------------------------------------------------------------------------------
//  Exports to a sql file the currently selected query
// -----------------------------------------------------------------------------------------
procedure TFormQueries.NavButtonsClickExport(Sender: TObject);

var
  Query2: TGQuery;

begin
  DialogExport.Title := TranslateText(ClassName, 'SaveExportFile');
  DialogExport.Filter := TranslateText(ClassName, 'ExportFilter', DialogExport.Filter);
  if not DialogExport.Execute then
    exit;
  if FileExists(DialogExport.FileName) and not
    (ConfirmationMessage('ReplaceQueryFile', [DialogExport.FileName]) = mrYes) then
    exit;
  // Load current query
  Query2 := TGQuery.Create(DataModule1.Db,
    'SELECT SqlCode                               ' + //-
    'FROM Queries                                 ' + //-
    'WHERE Id = ' + IdSql(Query.FieldByName('Id').AsInteger), WITHOUT_LOCK);
  try
    TMemoField(Query2.Fields[0]).SaveToFile(DialogExport.FileName);
  finally
    Query2.Free;
  end;
end;

// -----------------------------------------------------------------------------------------
//  Translate default query name
// -----------------------------------------------------------------------------------------
procedure TFormQueries.Translate;
begin
  inherited Translate;
  DefaultQueryName := TranslateDefaultQueryName;
  Grid.Refresh;
end;

procedure TFormQueries.FormShow(Sender: TObject);

begin
  Grid.SetFocus;
end;

procedure TFormQueries.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormQuery.Launch(ReportType, Query.Fields[0].AsInteger));
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormQueries.NavButtonsClickDelete(Sender: TObject);

begin
  // Not from distribution ?
  if Query.FieldByName('Distribution').AsInteger = 1 then
    AbortMessage('CantDeleteDistributionQuery', []);

  // Check if not used in a definition
  if DataModule1.Db.ExistingQuery( //-
    'SELECT 1 FROM ReportDefinitions                    ' + //-
    'WHERE ItemName= ' + StringSql('Query') + '         ' + //-
    '  AND ReportType = ' + StringSql(ReportType) + '   ' + //-
    '  AND ItemValue = ' + StringSql(Query.Fields[1].AsString)) then
    AbortMessage('QueryReferencedByDefinition', []);

  if ConfirmationMessage('ConfirmDeleteQuery', []) = mrYes then
  begin
    try
      DataModule1.Db.ExecSql(//-
        'DELETE From Queries ' + //-
        'WHERE Id = ' + Query.Fields[0].AsString);
      DataModule1.Db.Commit;
      Grid.OpenQuery;
    except
      DataModule1.Db.Rollback;
      raise;
    end;
  end;
end;

//-------------------------------------------------------------------------------------------
//  DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormQueries.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormQueries.Select(const aReportType: string;
  const aEdit: TGEditButton; const aAllAllowed: boolean = False): boolean;

var
  M: word;

begin
  Result := False;
  if FormQueries = nil then
    Application.CreateForm(TFormQueries, FormQueries);
  FormQueries.InitQuery;
  FormQueries.ReportType := aReportType;
  FormQueries.NavButtons.BtnSelect := True;
  FormQueries.NavButtons.BtnNone := aAllAllowed;
  FormQueries.SelectMode := True;
  FormQueries.Query.Select( //-
    'SELECT Id,Name,Distribution                       ' + //-
    'FROM Queries                                      ' + //-
    'WHERE ReportType = ' + StringSql(aReportType) + ' ' +
    'ORDER BY Name                     ');
  FormQueries.Grid.OpenQuery;
  if aEdit.Id > 0 then
    FormQueries.Query.Locate('Id', aEdit.Id, []);
  FormQueries.ModalResult := mrCancel;
  M := FormQueries.ShowModal;
  Result := M in [mrOk, mrAll];
  if M = mrOk then
  begin
    aEdit.Id := FormQueries.QueryId.AsInteger;
    aEdit.Text := QueryNameDisplayed(FormQueries.QueryName.AsString);
  end;
  if M = mrAll then
    aEdit.Clear;
end;


end.
