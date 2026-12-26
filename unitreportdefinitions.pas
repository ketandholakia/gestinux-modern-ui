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

unit UnitReportDefinitions;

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
  GNavbuttons,
  GDbGrid,
  GDbConnection,
  GEdit,
  GEditButton,
  GForm,
  GButton,
  GCommon,
  UnitReportLayouts;

type
  { TFormReportDefinitions }

  TFormReportDefinitions = class(TGForm)
    Datasource: TDatasource;
    DialogExport: TSaveDialog;
    DialogImport: TOpenDialog;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    QueryDefinitionName: TStringField;
    QueryDistribution: TSmallintField;
    QueryId: TLongintField;
    procedure ExportBtnClick(Sender: TObject);
    procedure BtnImporterClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure QueryDefinitionNameGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
    procedure ReturnKey; override;
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure GridDblClick(Sender: TObject);

  public
    SelectMode: boolean;
    ReportType: string;
    DefaultDefinitionName: string;
    procedure Translate; override;
  end;

function SelectReportDefinition(const aReportType: string;
  const aEdit: TGEditButton; out aDistribution: boolean): boolean;
function InputDefinitionName(const aDefinitionName: string): string;
function TranslateDefaultDefinitionName: string;

var
  FormReportDefinitions: TFormReportDefinitions;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  GDbConnectionBase,
  GName,
  Unitdatamodule,
  UnitFrameReport,
  UnitReportDefinitionsBase;

//----------------------------------------------------------------------------------------------
//  Definition name entry for a new definition (Imported or Created from nil)
//----------------------------------------------------------------------------------------------
function InputDefinitionName(const aDefinitionName: string): string;

var
  DefaultName: string;

begin
  if TranslateDefaultDefinitionName = aDefinitionName then
    DefaultName := ''
  else
    DefaultName := aDefinitionName;
  Result := TFormName.InputName('TFormReportDefinitions', 'DefinitionNameRequired',
    'DefinitionName', DefaultName);
end;

//----------------------------------------------------------------------------------------------
//  Returns the default definition name (_default) translated into current language
//----------------------------------------------------------------------------------------------
function TranslateDefaultDefinitionName: string;

begin
  Result := TranslateText('TFormReportDefinitions', 'Default');
end;

//----------------------------------------------------------------------------------------------
//  Select a file, enter a definition name and import a definition file into the database
//----------------------------------------------------------------------------------------------
procedure TFormReportDefinitions.BtnImporterClick(Sender: TObject);

var
  DefinitionName: string;
  Query2: TGQuery;
  Ok: boolean;

begin
  if not DialogImport.Execute then
    exit;

  Ok := False;
  while not Ok do
  begin
    // enter a new name
    DefinitionName := InputDefinitionName(
      ChangeFileExt(ExtractFileName(DialogImport.FileName), ''));
    if DefinitionName = '' then
      exit;

    // Confirm replacement
    Query2 := TGQuery.Create(Datamodule1.Db, 'SELECT Distribution FROM Reports ' +
      'WHERE ReportType=' + StringSql(ReportType) + '  AND DefinitionName =' +
      StringSql(DefinitionName));
    try
      if Query2.EOF then
        Ok := True
      else
      if Query2.Fields[0].AsInteger = 0 then
        Ok := ConfirmationMessage('ReplaceDefinition', [DefinitionName]) = mrYes
      else
        ErrorMessage('CantReplaceDistributionDefinition', [DefinitionName])
    finally
      Query2.Free;
    end;
  end;

  // Import file into database, refresh and locate
  Grid.OpenQuery(UnitReportDefinitionsBase.Import(DialogImport.FileName,
    ReportType, DefinitionName, 0));
end;

procedure TFormReportDefinitions.FormCreate(Sender: TObject);
begin
  Translate; // why not called automatically ??
end;

// -----------------------------------------------------------------------------------------
//  Add a new empty definition
// -----------------------------------------------------------------------------------------
procedure TFormReportDefinitions.NavButtonsClickAdd(Sender: TObject);
var
  DefinitionName: string;
  Id: TId;
begin
  // enter a new name
  DefinitionName := InputDefinitionName('');
  if DefinitionName = '' then
    exit;
  // check new definition doesn't exists
  if DataModule1.Db.ExistingQuery(
    'SELECT 1 FROM Reports                                                 ' + //-
    'WHERE ReportType=' + StringSql(ReportType) + '                        ' + //-
    '  AND UPPER(DefinitionName) = UPPER(' + StringSql(DefinitionName) + ')') then
    AbortMessage('DefinitionAlreadyExists', [DefinitionName]);
  // save empty definition
  Id := DataModule1.db.InsertSql('Reports', 'ReportType,DefinitionName',
    StringSql(ReportType) + ',' + StringSql(DefinitionName), 'Id');
  Grid.OpenQuery(Id);
  DataModule1.db.Commit;
  // close to show editing form
  ModalResult := mrOk;
end;

// -----------------------------------------------------------------------------------------
//  Get the name of a definition to display
// -----------------------------------------------------------------------------------------
procedure TFormReportDefinitions.QueryDefinitionNameGetText(Sender: TField;
  var aText: string; DisplayText: boolean);

begin
  if Sender.AsString = DEFAULT_DEFINITION then
    aText := DefaultDefinitionName
  else
    aText := Sender.AsString;
end;

// -----------------------------------------------------------------------------------------
//  Exports Definition items from database to file
// -----------------------------------------------------------------------------------------
procedure TFormReportDefinitions.ExportBtnClick(Sender: TObject);

var
  QueryTemp: TGQuery;
  F: TextFile;

begin
  if DialogExport.FileName = '' then
    DialogExport.FileName := ChangeFileExt(QueryDefinitionName.AsString, '.ini');

  if not DialogExport.Execute then
    exit;

  if FileExists(DialogExport.FileName) then
    if not ConfirmationMessage('ReplaceDefinitionFile', [DialogExport.FileName],
      '') = mrNo then
      exit;

  AssignFile(F, DialogExport.FileName);
  Rewrite(F);

  QueryTemp := TGQuery.Create(Datamodule1.Db, //-
    'SELECT ItemName,ItemType,ItemValue        ' + //-
    'FROM ReportDefinitions                    ' + //-
    'WHERE ReportId = ' + QueryId.AsString + ' ' + //-
    'ORDER BY ItemOrder                        ');
  try
    while not QueryTemp.EOF do
    begin
      Writeln(F, AnsiQuotedStr(QueryTemp.Fields[0].AsString, DoubleQuote) +
        ',' + QueryTemp.Fields[1].AsString + ',' +
        AnsiQuotedStr(QueryTemp.Fields[2].AsString, DoubleQuote));
      QueryTemp.Next;
    end;
    DialogImport.FileName := DialogExport.FileName;
    DialogImport.InitialDir := ExtractFileDir(DialogExport.FileName);
  finally
    QueryTemp.Free;
    CloseFile(F);
  end;
end;

// -----------------------------------------------------------------------------------------
//  When a Key is pressed
// -----------------------------------------------------------------------------------------
procedure TFormReportDefinitions.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk;
end;

procedure TFormReportDefinitions.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormReportDefinitions.NavButtonsClickDelete(Sender: TObject);

var
  Query2: TGQuery;

begin
  Query2 := TGQuery.Create(Datamodule1.Db, 'SELECT Distribution FROM Reports ' +
    'WHERE Id =' + QueryId.AsString);
  if Query2.Fields[0].AsInteger = 1 then
    AbortMessage('CantDeleteDistributionDefinition',
      [QueryDefinitionName.AsString], '');

  if ConfirmationMessage('ConfirmDeleteDefinition', []) = mrYes then
  begin
    try
      DataModule1.Db.ExecSql('DELETE From ReportDefinitions WHERE ReportId = ' +
        QueryId.AsString);
      DataModule1.Db.ExecSql('DELETE From Reports WHERE Id = ' + QueryId.AsString);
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
procedure TFormReportDefinitions.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

procedure TFormReportDefinitions.Translate;
begin
  inherited Translate;
  DefaultDefinitionName := TranslateDefaultDefinitionName;
  Grid.Refresh;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
function SelectReportDefinition(const aReportType: string;
  const aEdit: TGEditButton; out aDistribution: boolean): boolean;

begin
  if FormReportDefinitions = nil then
    Application.CreateForm(TFormReportDefinitions, FormReportDefinitions);
  FormReportDefinitions.ReportType := aReportType;
  FormReportDefinitions.SelectMode := True;
  FormReportDefinitions.Query.Select(
    'SELECT Id,DefinitionName,Distribution FROM Reports' +
    ' WHERE ReportType = ' + StringSql(aReportType) + ' ORDER BY DefinitionName');

  FormReportDefinitions.Grid.OpenQuery;
  if aEdit.Id > 0 then
    FormReportDefinitions.Query.Locate('Id', aEdit.Id, []);
  FormReportDefinitions.ModalResult := mrCancel;
  Result := FormReportDefinitions.ShowModal = mrOk;
  if Result then
  begin
    aEdit.Id := FormReportDefinitions.QueryId.AsInteger;
    if FormReportDefinitions.QueryDefinitionName.AsString = DEFAULT_DEFINITION then
      aEdit.Text := TranslateDefaultDefinitionName
    else
      aEdit.Text := FormReportDefinitions.QueryDefinitionName.AsString;
    aDistribution := FormReportDefinitions.QueryDistribution.AsInteger = 1;
  end;
end;

end.
