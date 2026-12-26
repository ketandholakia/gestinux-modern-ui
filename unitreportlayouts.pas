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

unit UnitReportLayouts;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  LazFileUtils,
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
  GNavButtons,
  GDbGrid,
  GDbConnection,
  GEdit,
  GEditButton,
  GForm,
  GButton,
  GCommon,
  GName,
  UnitFrameReport;

type

  { TFormReportLayouts }

  TFormReportLayouts = class(TGForm)
    Datasource: TDatasource;
    DialogExportLayout: TSaveDialog;
    DialogImportLayout: TOpenDialog;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    QueryDistribution: TSmallintField;
    QueryId: TLongintField;
    QueryLayoutName: TStringField;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure NavButtonsClickExport(Sender: TObject);
    procedure NavButtonsClickImport(Sender: TObject);
    procedure ReturnKey; override;
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure QueryLayoutNameGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
  private
    function EnterNewName(const aDefaultLayoutName: string): string;
    procedure NavButtonsClickCopy(Sender: TObject);

  public
    SelectMode: boolean;
    ReportType: string;
    DefaultLayoutName: string;
    Frame: TFrameReport; // The calling FrameReport
    procedure Translate; override;
    class function Select(const aReportType: string; const aEdit: TGEditButton;
      const aAllAllowed: boolean; const aFrame: TFrameReport): boolean;
  end;

function SelectReportLayout(const aReportType: string; const aEdit: TGEditButton;
  const aFrame: TFrameReport; const aAllAllowed: boolean = False): boolean; deprecated;
procedure GetCommonVariableReport(const ParName: string; var ParValue: variant);
function InputLayoutName(const aDefault: string): string;
function TranslateDefaultLayoutName: string;
function LayoutNameDisplayed(const aLayoutName: string): string;

var
  FormReportLayouts: TFormReportLayouts;
  SelectionValue: string;
  TheFrame: TFrameReport;

implementation

{$R *.lfm}

uses
  LR_desgn,
  GTranslationsBase,
  GDbConnectionBase,
  Unitdatamodule,
  UnitReportLayoutsbase;

//----------------------------------------------------------------------------------------------
//  Display layout name
//----------------------------------------------------------------------------------------------
function LayoutNameDisplayed(const aLayoutName: string): string;

begin
  if aLayoutName = DEFAULT_LAYOUT then
    Result := TranslateDefaultLayoutName
  else
    Result := aLayoutName;
end;


//-------------------------------------------------------------------------------------------
//  Return Key or DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormReportLayouts.ReturnKey;
begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(Self);
end;

// -----------------------------------------------------------------------------------------
//  Ask for a new name
// -----------------------------------------------------------------------------------------
function TFormReportLayouts.EnterNewName(const aDefaultLayoutName: string): string;

var
  Query2: TGQuery;
  Ok: boolean;
begin
  Ok := False;
  while not Ok do
  begin
    // enter a new name
    Result := InputLayoutName(aDefaultLayoutName);
    if Result = '' then
    begin
      ErrorMessage('LayoutNameRequested', []);
      continue;
    end;
    // do not use translation of default name
    if uppercase(Result) = uppercase(TranslateDefaultLayoutName) then
    begin
      ErrorMessage('CantReplaceDistributionLayout', []);
      continue;
    end;
    // Confirm replacement
    Query2 := TGQuery.Create(Datamodule1.Db, 'SELECT Distribution FROM ReportLayouts ' +
      'WHERE ReportType=' + StringSql(ReportType) + '  AND LayoutName =' +
      StringSql(Result));
    try
      if Query2.EOF then
        Ok := True
      else
      if Query2.Fields[0].AsInteger = 0 then
        if aDefaultLayoutName = '' then
        begin
          Ok := False;
          ErrorMessage('ExistingLayout', [Result]);
        end
        else
          Ok := ConfirmationMessage('ReplaceLayout', [Result]) = mrYes
      else
        ErrorMessage('CantReplaceDistributionLayout', [])
    finally
      Query2.Free;
    end;
  end;
end;

// -----------------------------------------------------------------------------------------
//  Ask for a file and import it into database
// -----------------------------------------------------------------------------------------
procedure TFormReportLayouts.NavButtonsClickImport(Sender: TObject);

var
  LayoutName: string;

begin
  // select file
  DialogImportLayout.Title := TranslateMessage('General', 'NavBtnImport.Hint', [] );
  if not DialogImportLayout.Execute then
    exit;

  // ask for a name
  LayoutName := EnterNewName(ChangeFileExt(
    ExtractFileName(DialogImportLayout.FileName), ''));

  // refresh query and locate
  Grid.OpenQuery(UnitReportLayoutsBase.Import(DialogImportLayout.FileName,
    ReportType, LayoutName, 0));

end;

// -----------------------------------------------------------------------------------------
//  Translate default layout name
// -----------------------------------------------------------------------------------------
procedure TFormReportLayouts.QueryLayoutNameGetText(Sender: TField;
  var aText: string; DisplayText: boolean);

begin
  aText := LayoutNameDisplayed(Sender.AsString);
end;


// -----------------------------------------------------------------------------------------
//  Exports to a lrf file the currently selected report
// -----------------------------------------------------------------------------------------
procedure TFormReportLayouts.NavButtonsClickExport(Sender: TObject);

var
  Report: TfrReport;

begin
  // Load current report
  Report := TfrReport.Create(nil);
  try
    LoadReport(Report, QueryId.AsInteger);
    // Choose filename
    if DialogExportLayout.FileName = '' then
      DialogExportLayout.FileName := ChangeFileExt(QueryLayoutName.AsString, '.lrf');
    DialogExportLayout.Title:= TranslateMessage ('General', 'NavBtnExport.Hint', []);
    if not DialogExportLayout.Execute then
      exit;
    if FileExists(DialogExportLayout.FileName) and not
      (ConfirmationMessage('ReplaceLayoutFile', [DialogExportLayout.FileName]) =
      mrYes) then
      exit;
    // export to file
    Report.SaveToXMLFile(DialogExportLayout.FileName);
  finally
    Report.Free;
  end;
end;

//----------------------------------------------------------------------------------------
//  Executed when Designer is initialized
//  To suppress prompt to save to a file, since Reports are normaly stored to database
//----------------------------------------------------------------------------------------
procedure InitDesigner;

begin
  if frDesigner = nil then
  begin
    frDesigner := TfrDesignerForm.Create(nil);
    {$IFDEF LINUX}
    {$IFDEF CPUX86_64}
    // Workaround for bug 0023226 under Linux 64 bits in v >= 1.0.2
    // WindowsState := wsMaximized doesn't work
    frDesigner.Width := Screen.Width;
    frDesigner.Height := Screen.Height;
    {$ENDIF}
    {$ENDIF}
    frDesigner.OnCloseQuery := @TheFrame.DesignerCloseQuery;
  end;
end;

// -----------------------------------------------------------------------------------------
//  Copy the current layout to another name in database
// -----------------------------------------------------------------------------------------
procedure TFormReportLayouts.NavButtonsClickCopy(Sender: TObject);

var
  QueryIns: TGQuery;
  TempFileName: TFileName;
  LayoutName: string;
  Id: TId;

begin
  LayoutName := EnterNewName(QueryLayoutName.AsString);
  if LayoutName = '' then
    exit;
  try
    if DataModule1.Db.ExistingQuery( //-
      'SELECT 1 FROM ReportLayouts              ' + //-
      ' WHERE ReportType=' + StringSql(ReportType) + //-
      '  AND LayoutName =' + StringSql(LayoutName)) then
      AbortMessage('', [LayoutName]);

    QueryIns := TGQuery.Create(Self);
    try
      // Using a temporary file until SaveToXMLStream is available
      TempFileName := GetTempFileName(GetTempDir(False), '');
      Frame.Report.SaveToXmlFile(TempFileName);
      try
        Id := InsertLayout ( TempFileName, ReportType, LayoutName, 0 );
      finally
        DeleteFile(TempFileName);
      end;
    finally
      QueryIns.Free;
    end;
    Datamodule1.Db.Commit;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;

  // refresh query and locate
  Grid.OpenQuery(Id);
end;

// -----------------------------------------------------------------------------------------
//  Translate default layout name
// -----------------------------------------------------------------------------------------
procedure TFormReportLayouts.Translate;
begin
  inherited Translate;
  DefaultLayoutName := TranslateDefaultLayoutName;
  Grid.Refresh;
end;

class function TFormReportLayouts.Select(const aReportType: string;
  const aEdit: TGEditButton; const aAllAllowed: boolean;
  const aFrame: TFrameReport): boolean;

var
  M: word;

begin
  Result := False;
  if FormReportLayouts = nil then
    Application.CreateForm(TFormReportLayouts, FormReportLayouts);
  FormReportLayouts.ReportType := aReportType;
  FormReportLayouts.Frame := aFrame;
  if aFrame = nil then
    FormReportLayouts.NavButtons.OnClickEdit := nil;
  FormReportLayouts.NavButtons.BtnSelect := True;
  FormReportLayouts.NavButtons.BtnNone := aAllAllowed;
  FormReportLayouts.SelectMode := True;
  FormReportLayouts.Query.Select( //-
    'SELECT Id,LayoutName,Distribution ' + //-
    'FROM ReportLayouts                ' + //-
    'WHERE ReportType = ' + StringSql(aReportType) + ' ' +
    'ORDER BY LayoutName               ');
  FormReportLayouts.Grid.OpenQuery;
  if aEdit.Id > 0 then
    FormReportLayouts.Query.Locate('Id', aEdit.Id, []);
  FormReportLayouts.ModalResult := mrCancel;
  M := FormReportLayouts.ShowModal;
  Result := M in [mrOk, mrAll];
  if M = mrOk then
  begin
    aEdit.Id := FormReportLayouts.QueryId.AsInteger;
    aEdit.Text := LayoutNameDisplayed(FormReportLayouts.QueryLayoutName.AsString);
  end;
  if M = mrAll then
    aEdit.Clear;
end;


// -----------------------------------------------------------------------------------------
//  Edit the report with built in designer and, if modified and confirmed, save to database
// -----------------------------------------------------------------------------------------
procedure TFormReportLayouts.NavButtonsClickEdit(Sender: TObject);

var
  Query2: TGQuery;
  TempFileName: TFileName;
  LayoutName: string;
  Id: TId;

begin
  Assert(Assigned(Frame));

  // Load selected Layout
  LoadReport(Frame.Report, QueryId.AsInteger);

  // we must use a global...
  TheFrame := Frame;
  ProcedureInitDesigner := @InitDesigner;

  // run Designer
  Frame.Report.Title := QueryLayoutName.AsString;
  Frame.Report.DesignReport;

  if (frDesigner = nil) or not frDesigner.Modified then
    exit;

  // enter a new name
  LayoutName := EnterNewName(QueryLayoutName.AsString);
  try
    Id := DataModule1.Db.SelectSqlInteger(
      'SELECT Id FROM ReportLayouts              ' + //-
      'WHERE ReportType=' + StringSql(ReportType) + // -
      '  AND LayoutName =' + StringSql(LayoutName));

    // Insert or update into database
    // Using a temporary file until SaveToXMLStream is available
    TempFileName := GetTempFileName(GetTempDir(False), '');
    try
      Frame.Report.SaveToXmlFile(TempFileName);
      if Id = 0 then
      begin
        Query2 := TGQuery.Create(Self);
        try
          Query2.Connection := Datamodule1.Db;
          Query2.Sql.Add('INSERT INTO ReportLayouts                         ' + //-
                         '  (ReportType, LayoutName, Lrf_xml, Distribution, ' + //-
                         '   UpdateDate, UpdateUser  )                      ' + //-
                         'VALUES (:ReportType, :LayoutName, :Lrf_xml, 0,    ' + //-
                         '        NOW(),CURRENT_USER() )                    ');
          Query2.Params[0].AsString := ReportType;
          Query2.Params[1].AsString := LayoutName;
          Query2.Params[2].LoadFromFile(TempFileName, TEncoding.UTF8 );
          Query2.ExecSql;
        finally
          Query2.Free;
        end;
        Id := Datamodule1.Db.LastInsertedId('ReportLayouts')
      end
      else
        begin
        Query2 := TGQuery.Create(Self);
        try
          Query2.Connection := Datamodule1.Db;
          Query2.Sql.Add('UPDATE ReportLayouts SET Lrf_xml=:Lrf_xml WHERE Id = :Id');
          Query2.Params[1].AsInteger := QueryId.AsInteger;
          Query2.Params[0].LoadFromFile(TempFileName, TEncoding.UTF8);
          Query2.ExecSql;
        finally
          Query2.Free;
        end
      end;
    finally
      Deletefile(TempFileName);
    end;
    // Refresh and locate
    Datamodule1.Db.Commit;
    Grid.OpenQuery(Id);
  except
    Datamodule1.Db.Rollback;
    Grid.OpenQuery(Id);
    raise;
  end;
end;

procedure TFormReportLayouts.FormShow(Sender: TObject);

begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Create new empty report
//-------------------------------------------------------------------------------------------
procedure TFormReportLayouts.NavButtonsClickAdd(Sender: TObject);
var
  Id: TId;
  LayoutName: string;
  TempFileName: string;
begin
  Assert(Assigned(Frame));
  Frame.Report.Clear;
  Frame.Report.Variables.Clear;

  // we must use a global...
  TheFrame := Frame;
  ProcedureInitDesigner := @InitDesigner;

  // run Designer
  Frame.Report.Title := '';
  Frame.Report.DesignReport;

  if not Assigned(frDesigner) or not frDesigner.Modified then
    exit;

  // enter a new name
  LayoutName := EnterNewName('');
  if LayoutName = '' then
    exit;
  // insert into database, using a temporary file
  TempFileName := GetTempFileName(GetTempDir(False), '');
  try
    try
      Frame.Report.SaveToXmlFile(TempFileName);
      Id := InsertLayout ( TempFileName, ReportType, LayoutName, 0 );
    finally
      Deletefile(TempFileName);
    end;
    Datamodule1.Db.Commit;
    Grid.OpenQuery(Id);
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;

procedure TFormReportLayouts.FormCreate(Sender: TObject);
begin
  //Translate; // why not called automatically ??
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormReportLayouts.NavButtonsClickDelete(Sender: TObject);

begin
  // Not from distribution ?
  if Query.FieldByName('Distribution').AsInteger = 1 then
    AbortMessage('CantDeleteDistributionLayout', []);

  // Check if not used in a definition
  if DataModule1.Db.ExistingQuery(   //-
    'SELECT 1                                                 ' + //-
    'FROM ReportDefinitions                                   ' + //-
    'WHERE ItemName= ' + StringSql('Layout') + '              ' + //-
    '  AND ReportType = ' + StringSql(ReportType) + '         ' + //-
    '  AND ItemValue = ' + StringSql(Query.Fields[1].AsString)) then
    AbortMessage('LayoutIdReferencedByDefinition', []);

  // Check if not used in a sales doc
  if (ReportType = 'SalesDoc') and DataModule1.Db.ExistingQuery( //-
    'SELECT 1 FROM SalesDocs ' + //-
    'WHERE LayoutId = ' + Query.Fields[0].AsString) then
    AbortMessage('LayoutIdReferencedBySalesDoc', []);

  if ConfirmationMessage('ConfirmDeleteLayout', []) = mrYes then
  begin
    try
      DataModule1.Db.ExecSql('DELETE From ReportLayouts WHERE Id = ' +
        Query.Fields[0].AsString);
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
procedure TFormReportLayouts.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//----------------------------------------------------------------------------------------------
//  Get value of variables used in every Report
//----------------------------------------------------------------------------------------------
procedure GetCommonVariableReport(const ParName: string; var ParValue: variant);

begin
  if ParName = 'PrintedDate' then
    ParValue := DateTimeToStr(now)
  else if ParName = 'SelectionValue' then
    ParValue := SelectionValue
  else if ParName = 'Page' then
    ParValue := TranslateText('TFrameReport', 'Page')
  else if ParName = 'SubTotal' then
    ParValue := TranslateText('TFrameReport', 'SubTotal')
  else if ParName = 'GrandTotal' then
    ParValue := TranslateText('TFrameReport', 'GrandTotal');
end;

//----------------------------------------------------------------------------------------------
//  Definition name entry for a new imported layout
//----------------------------------------------------------------------------------------------
function InputLayoutName(const aDefault: string): string;

var
  DefaultName: string;

begin
  if aDefault = DEFAULT_LAYOUT then
    DefaultName := ''
  else
    DefaultName := aDefault;
  Result := TFormName.InputName('TFormReportLayouts', 'LayoutNameRequired',
    'LayoutName', DefaultName);
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
function SelectReportLayout(const aReportType: string; const aEdit: TGEditButton;
  const aFrame: TFrameReport; const aAllAllowed: boolean = False): boolean;

begin
  Result := TFormReportLayouts.Select(aReportType, aEdit, aAllAllowed, aFrame);
end;

function TranslateDefaultLayoutName: string;

begin
  Result := TranslateText('TFormReportLayouts', 'Default');
end;

end.
