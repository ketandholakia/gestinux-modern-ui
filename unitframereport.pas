//**********************************************************//
//    Copyright (c) 2010-2024 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitFrameReport;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  Fileutil,
  Lresources,
  Forms,
  ExtCtrls,
  StdCtrls,
  Buttons,
  Dialogs,
  LR_Class,
  lr_e_pdf,
  GEdit,
  GEditButton,
  GDbConnection,
  GCommon,
  GFrame,
  GForm;

const
  HelpPage = '';
  DEFAULT_LAYOUT = '_default';
  DEFAULT_DEFINITION = '_default';
  SectionName = 'TFrameReport';

type
  // callback procedures for processing specific parameters
  TDisplaySpecificDefinitionItem = procedure(const ItemName: string;
    const ItemType: integer; const ItemValue: string) of object;
  TDisplaySpecificDefinition = procedure of object;
  TExportDefinitionItems = procedure(var F: TextFile) of object;
  // this is to allow changes in the lrf code (useful for compatibility)
  TReportStringReplace = function(const aLrf: string): string of object;

  { TFrameReport }

  TFrameReport = class(TGFrame)
    EditDefinition: TGEditButton;
    EditLayout: TGEditButton;
    frTNPDFExport1: TfrTNPDFExport;
    Report: Tfrreport;
    procedure BtnSelectDefinitionclick(Sender: TObject);
    procedure BtnSelectLayoutClick(Sender: TObject);
  private
    FOnChange: TNotifyEvent;
    function GetDefaultInfo(const aTableName, aNameFieldName,
      aDefaultName: string): TId;
    procedure GetDefaultLayout;
    procedure GetDefaultDefinition;
  public
    ReportType: string;
    SelectionValue: string;
    LayoutRequired: boolean;
    procedure Translate; override;
    procedure SetLayoutId(const aId: TId);
    function SaveDefinitionConfirmation: boolean;
    procedure DeleteDefinitionItems(const ReportId: TId);
    function WriteDefinition(const aDefinitionName: string): TId;
    procedure WriteDefinitionItem(const ReportId: TId; const Definitionname: string;
      const ItemOrder, Itemtype: integer; const Itemname, Itemvalue: string;
      const Duplicate: boolean = False);
    procedure InitDefinitionsAndLayouts(const aReporttype: string;
      const aLayoutRequired: boolean = True);
    procedure DesignerCloseQuery(Sender: TObject; var Canclose: boolean);
    procedure ReadLayoutFromDefinition;
    procedure ValidateLayout;
    procedure GetCommonVariableReport(const ParName: string; var ParValue: variant);
    procedure DoStringReplace(aReportStringReplace: TReportStringReplace);
    procedure Preview(aReportStringReplace: TReportStringReplace = nil);
    function ReadDefinitionItem(const ReportId: TId; const ItemName: string): string;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

function StrToCheckBoxState(const Text: string): TCheckBoxState;
procedure LoadReport(const aReport: TFrReport; const aId: TId);
function ConfirmCancelDefinitionChanges(const aParentForm: TGForm): boolean;


implementation

{$R *.lfm}

uses
  Variants,
  Controls,
  LR_Desgn,
  LR_View,
  GTranslationsBase,
  GDbConnectionBase,
  GMessage,
  UnitReportLayouts,
  UnitReportDefinitions,
  UnitReportDefinitionsBase,
  UnitDataModule;

// ---------------------------------------------------------------------------
// Utility function used in Reports
// Define a checkbox state from a string value
// ---------------------------------------------------------------------------
function StrToCheckBoxState(const Text: string): TCheckBoxState;

begin
  if Text = '' then
    Result := cbGrayed
  else
    try
      Result := TCheckBoxState(StrToInt(Text));
    except
      Result := cbGrayed;
    end;
end;

{ TFrameReport }


// ---------------------------------------------------------------------------
// Common confirmation message
// ---------------------------------------------------------------------------
function ConfirmCancelDefinitionChanges(const aParentForm: TGForm): boolean;

begin
  Result := DisplayMessage(aParentForm, SectionName, 'CancelDefinitionChanges',
    [], mtConfirmation, HelpPage) = mrYes;
end;

// ---------------------------------------------------------------------------
// Load a Layout into an existing report, or clear when aId=0
// ---------------------------------------------------------------------------
procedure LoadReport(const aReport: TFrReport; const aId: TId);

var
  Query: TGQuery;
  Stream: TMemoryStream;

begin
  aReport.Clear;
  aReport.Variables.Clear; // bug imho
  if aId <> 0 then
  begin
    Query := TGQuery.Create(Datamodule1.Db,
      'SELECT Lrf_xml FROM ReportLayouts WHERE Id =' + IdSql(aId));
    try

      if not Query.EOF then
      begin
        Stream := TMemoryStream.Create;
        try
          TMemoField(Query.Fields[0]).SaveToStream(Stream);
          Stream.Position := 0;
          aReport.LoadFromXMLStream(Stream);
          aReport.Options := [roIgnoreFieldNotFound, roIgnoreSymbolNotFound,
            roHideDefaultFilter];
        finally
          Stream.Free;
        end;
      end;
    finally
      Query.Free;
    end;
  end;
end;

//--------------------------------------------------------------------------------------
//  Check layout is valid
//--------------------------------------------------------------------------------------
procedure TFrameReport.ValidateLayout;

begin
  if (EditLayout.Text = '') or (EditLayout.Id = 0) then
  begin
    DisplayMessage(Self, 'TFormReportLayouts', 'EnterALayout', [], mtWarning, '');
    Abort;
  end;
end;

//--------------------------------------------------------------------------------------
//  Delete all definition items in the database
//--------------------------------------------------------------------------------------
procedure TFrameReport.DeleteDefinitionItems(const ReportId: TId);

begin
  assert(ReportId <> 0);
  DataModule1.Db.ExecSql('DELETE FROM ReportDefinitions WHERE ReportId = ' +
    IdSql(ReportId));
end;

//----------------------------------------------------------------------------------------
//  EditLayout button is clicked
//  Create and show a form to select a layout in the database
//---------------------------------------------------------------------------------------
procedure TFrameReport.BtnSelectLayoutclick(Sender: TObject);

begin
  if TFormReportLayouts.Select(ReportType, EditLayout, not LayoutRequired, Self) then
    if Assigned(FOnChange) then
      FOnChange(Sender);
end;

//----------------------------------------------------------------------------------------
//  EditDefinition button is clicked
//----------------------------------------------------------------------------------------
procedure TFrameReport.BtnSelectDefinitionClick(Sender: TObject);

var
  IsDistribution: boolean;

begin
  if SelectReportDefinition(ReportType, EditDefinition, IsDistribution) then
  begin
    if Assigned(FOnChange) then
      FOnChange(Sender);
  end;
end;

//----------------------------------------------------------------------------------------
//  Replaces CloseQuery in Report Designer to suppress question to save to file when modified
//----------------------------------------------------------------------------------------
procedure TFrameReport.DesignerCloseQuery(Sender: TObject; var Canclose: boolean);

begin
  CanClose := True;
end;

//----------------------------------------------------------------------------------------
//  Dynamic translation
//----------------------------------------------------------------------------------------
procedure TFrameReport.Translate;

begin
  inherited Translate;
  EditDefinition.Caption := TranslateText(SectionName, 'EditDefinition.Caption');
  EditDefinition.Hint := TranslateText(SectionName, 'EditDefinition.Hint');
  EditLayout.Caption := TranslateText(SectionName, 'EditLayout.Caption');
  EditLayout.Hint := TranslateText(SectionName, 'EditLayout.Hint');
end;

//----------------------------------------------------------------------------------------------
//  Assign a LayoutId and display the name
//----------------------------------------------------------------------------------------------
procedure TFrameReport.SetLayoutId(const aId: TId);

var
  LayoutName: string;

begin
  EditLayout.Id := aId;
  LayoutName := DataModule1.Db.SelectSql(
    'SELECT LayoutName FROM ReportLayouts WHERE Id =' + IdSql(aId));
  EditLayout.Text := LayoutNameDisplayed(LayoutName);
end;

//----------------------------------------------------------------------------------------------
//  Write a definition item in the database
//----------------------------------------------------------------------------------------------
procedure TFrameReport.WritedefinitionItem(const ReportId: TId;
  const DefinitionName: string; const ItemOrder, ItemType: integer;
  const ItemName, ItemValue: string; const Duplicate: boolean);

begin
  assert(ItemType <> ItemType_Unknown);
  assert(length(ItemName) <= 25);
  DataModule1.Db.InsertSql(
    'ReportDefinitions',
    'ReportId,ReportType,ItemOrder,ItemType,ItemName,ItemValue,Duplicate',
    IdSql(ReportId) + ',' + StringSql(ReportType) + ',' + IntToStr(ItemOrder) +
    ',' + IntToStr(ItemType) + ',' + StringSql(ItemName) + ',' +
    StringSql(ItemValue) + ',' + BoolSql(Duplicate));
end;

// -----------------------------------------------------------------------------------------
// Common procedure for GetDefaultLayout and GetDefaultDefinition
// -----------------------------------------------------------------------------------------
function TFrameReport.GetDefaultInfo(
  const aTableName, aNameFieldName, aDefaultName: string): TId;

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(Datamodule1.Db,
    'SELECT Id                                                ' + //-
    'FROM ' + aTableName + '                                  ' + //-
    'WHERE ReportType = ' + StringSql(ReportType) + '         ' + //-
    '  AND ' + aNameFieldName + ' = ' + StringSql(aDefaultName));
  try
    if Query.EOF then
      Result := 0
    else
      Result := Query.Fields[0].AsInteger;
  finally
    Query.Free;
  end;
end;

// -----------------------------------------------------------------------------------------
// Try to find a default Layout
//    1) Specific to the country
//    2) Generic if not found for the country
// -----------------------------------------------------------------------------------------
procedure TFrameReport.GetDefaultLayout;

var
  Id: TId;

begin
  Id := GetDefaultInfo('ReportLayouts', 'LayoutName', GetCountryCode + DEFAULT_LAYOUT);
  if Id = 0 then
    Id := GetDefaultInfo('ReportLayouts', 'LayoutName', DEFAULT_LAYOUT);
  EditLayout.Id := Id;
  EditLayout.Text := TranslateDefaultLayoutName;
end;

// -----------------------------------------------------------------------------------------
// Try to find a default definition
//    1) Specific to the country
//    2) Generic if not found for the country
// -----------------------------------------------------------------------------------------
procedure TFrameReport.GetDefaultDefinition;

var
  Id: TId;

begin
  Id := GetDefaultInfo('Reports', 'DefinitionName', GetCountryCode +
    DEFAULT_DEFINITION);
  if Id = 0 then
    Id := GetDefaultInfo('Reports', 'DefinitionName', DEFAULT_DEFINITION);
  EditDefinition.Id := Id;
  EditDefinition.Text := TranslateDefaultDefinitionName;
end;


// -----------------------------------------------------------------------------------------
// Init frame
// With ReportType and Address of specific procedures
// -----------------------------------------------------------------------------------------
procedure TFrameReport.InitDefinitionsAndLayouts
  (const aReportType: string; const aLayoutRequired: boolean = True);

var
  DefinitionName: string;
  Query: TGQuery;

begin
  // Realign (in case one Edit  is made invisible)
  EditDefinition.Align := alTop;
  EditLayout.Align := alTop;

  ReportType := aReportType;
  LayoutRequired := aLayoutRequired;

  EditDefinition.Id := 0;
  EditLayout.Id := 0;

  // Get last used definition
  DefinitionName := InifileParam.ReadString(CurrentConfiguration,
    ReportType + ' Definition', '');
  if DefinitionName <> '' then
  begin
    Query := TGQuery.Create(DataModule1.Db,
      'SELECT Id,Distribution                             ' + // -
      'FROM Reports                                       ' + // -
      'WHERE ReportType = ' + StringSql(ReportType) + '   ' + //-
      '  AND DefinitionName = ' + StringSql(DefinitionName));
    try
      if not Query.EOF then
      begin
        EditDefinition.Id := Query.Fields[0].AsInteger;
        EditDefinition.Text := DefinitionName;
      end;
    finally
      Query.Free;
    end;
  end;

  // first time or last used definition not found
  if EditDefinition.Id = 0 then
    GetDefaultDefinition;

  // last used definition or default definition found
  if EditDefinition.Id <> 0 then
    ReadLayoutFromDefinition;

  // found no definition at all
  if EditLayout.Id = 0 then
    GetDefaultLayout;

end;

//-------------------------------------------------------------------------------------
// check the definition is not a distribution
// if not and if it doesn't exists, write the current definition to the database
// associate with the current layout
// delete all other items
//-------------------------------------------------------------------------------------
function TFrameReport.WriteDefinition(const aDefinitionName: string): TId;

var
  Query: TGQuery;
  OriginalDefinitionName: string;

begin
  Assert(DataModule1.Db.InTransaction);
  // to avoid default definition to be replaced
  if TranslateDefaultDefinitionName = aDefinitionName then
    OriginalDefinitionName := DEFAULT_DEFINITION
  else
    OriginalDefinitionName := aDefinitionName;

  Query := TGQuery.Create(DataModule1.Db,
    'SELECT Id, Distribution                              ' + //-
    'FROM Reports                                         ' + //-
    'WHERE ReportType = ' + StringSql(ReportType) + '     ' + //-
    '  AND DefinitionName = ' + StringSql(OriginalDefinitionName));
  try
    if Query.EOF then
      // New definition
      Result := DataModule1.Db.InsertSql('Reports',
        'ReportType,DefinitionName,Distribution', StringSql(ReportType) +
        ',' + StringSql(OriginalDefinitionName) + ',0', 'Id')
    else if Query.Fields[1].AsInteger = 1 then
    begin
      DisplayMessage(Self, 'TFormReportDefinitions', 'CantReplaceDistributionDefinition',
        [aDefinitionName], mtWarning, '');
      Abort;
    end
    else
      Result := Query.Fields[0].AsInteger;
  finally
    Query.Free;
  end;

  // ok, write standard items and delete all others
  DeleteDefinitionItems(Result);
  WriteDefinitionItem(Result, aDefinitionName, 0, ItemType_Header,
    'Layout', EditLayout.Text);
end;
//-------------------------------------------------------------------------------------
//  Read the layout for the current definition and display
//-------------------------------------------------------------------------------------
procedure TFrameReport.ReadLayoutFromDefinition;
var
  LayoutName: string;
  Query: TGQuery;
begin
  LayoutName := ReadDefinitionItem(EditDefinition.Id, 'Layout');
  if LayoutName = '' then
  begin
    // layout not specified
    Report.Clear;
    Report.Variables.Clear;
    EditLayout.Clear;
  end
  else
  begin
    Query := TGQuery.Create(Datamodule1.Db, //-
      'SELECT Id, Lrf_xml                       ' + //-
      'FROM ReportLayouts                       ' + //-
      'WHERE ReportType=' + StringSql(ReportType) + //-
      '  AND LayoutName=' + StringSql(LayoutName));
    try
      if Query.EOF then
      begin
        // layout not found
        Report.Clear;
        Report.Variables.Clear;
      end
      else
      begin
        LoadReport(Report, Query.Fields[0].AsInteger);
        EditLayout.Id := Query.Fields[0].AsInteger;
        EditLayout.Text := LayoutNameDisplayed(LayoutName);
      end;
    finally
      Query.Free;
    end;
  end;
end;
//------------------------------------------------------------------------------------------------
//   Check changes to save before closing
//------------------------------------------------------------------------------------------------
function TFrameReport.SaveDefinitionConfirmation: boolean;

begin
  Result := DisplayMessage(Self, 'TFormReportDefinitions', 'SaveDefinition',
    [], mtConfirmation, 'Customized_Reports') = mrYes;
end;

//---------------------------------------------------------------------------------------------------
//   Replace strings in the report definition, depending on a function given in the parameters
//   to allow usage of old lrf definition and descending compatibility

//   Note : for unknown reason we must use 2 Streams.
//---------------------------------------------------------------------------------------------------
procedure TFrameReport.DoStringReplace(aReportStringReplace: TReportStringReplace);

var
  Stream, Stream2: TStringStream;
  lrf_xml: string;

begin
  LoadReport(Report, EditLayout.Id);
  Stream := TStringStream.Create('');
  try
    Report.SaveToXMLStream(Stream);
    Stream.Position := 0;
    lrf_xml := aReportStringReplace(Stream.DataString);
  finally
    Stream.Free;
  end;

  Stream2 := TStringStream.Create(lrf_xml);
  try
    Stream2.Position := 0;
    Report.LoadFromXMLStream(Stream2);
  finally
    Stream2.Free;
  end;
end;

//-------------------------------------------------------------------------------
//  Preview the report
//-------------------------------------------------------------------------------
procedure TFrameReport.Preview(aReportStringReplace: TReportStringReplace = nil);

begin
  ValidateLayout;
  LoadReport(Report, EditLayout.Id);
  Report.ModalPreview := True;//False; // trying to avoid freezing on Linux
  Report.PreviewButtons := [pbZoom, pbSave, pbPrint, pbFind, pbExit];
  if assigned(aReportStringReplace) then
    DoStringReplace(aReportStringReplace);
  Report.ShowReport;
end;

//----------------------------------------------------------------------------------------------
//  Read a definition item in database
//----------------------------------------------------------------------------------------------
function TFrameReport.ReadDefinitionItem(const ReportId: TId;
  const ItemName: string): string;

begin
  Result := DataModule1.Db.SelectSql(
    'SELECT ItemValue                             ' + //-
    'FROM ReportDefinitions                       ' + //-
    'WHERE ReportId = ' + IdSql(ReportId) + '     ' + //-
    '  AND ItemType = ' + IntToStr(ItemType_Header) + //-
    '  AND ItemName = ' + StringSql(ItemName));
end;

//----------------------------------------------------------------------------------------------
//  Get value of variables used in every Report
//----------------------------------------------------------------------------------------------
procedure TFrameReport.GetCommonVariableReport(const ParName: string;
  var ParValue: variant);

begin
  if ParName = 'PrintedDate' then
    ParValue := DateTimeToStr(now)
  else if ParName = 'SelectionValue' then
    ParValue := SelectionValue
  else if ParName = 'Page' then
    ParValue := TranslateText(SectionName, 'Page')
  else if ParName = 'SubTotal' then
    ParValue := TranslateText(SectionName, 'SubTotal')
  else if ParName = 'GrandTotal' then
    ParValue := TranslateText(SectionName, 'GrandTotal');
end;

end.
