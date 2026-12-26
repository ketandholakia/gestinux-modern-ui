//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitAccountingExport;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes,
  SysUtils,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  Buttons,
  Menus,
  GCommon,
  GEdit,
  GButton,
  GForm,
  GPagecontrol,
  GCheckbox,
  GPanel,
  GCombobox,
  GLabel,
  GDateedit,
  GEditbutton,
  GFileEdit,
  UnitFrameReport;

type

  { TFormAccountingExport }

  TFormAccountingExport = class(TGForm)
    BtnMoreParameters: TGSpeedButton;
    EditCharSet: TGComboBox;
    EditValidationQuery: TGEditButton;
    PanelMoreParameters: TGPanel;
    LabelInformations: TGLabel;
    PanelExportEntry: TGPanel;
    FrameDefinition: TFrameReport;
    EditQuery: TGEditButton;
    EditPeriod: TGPeriodEdit;
    EditFieldSeparator: TGComboBox;
    EditExportFileName: TGFileEdit;
    PanelTop: TGPanel;
    PanelBottom: TGPanel;
    BtnSave: TGButton;
    BtnOk: TGButton;
    procedure BtnOkClick(Sender: TObject);
    procedure BtnSaveClick(Sender: TObject);
    procedure EditDefinitionButtonClick(Sender: TObject);
    procedure EditDefinitionChange(Sender: TObject);
    procedure EditFieldSeparatorChange(Sender: TObject);
    procedure EditValidationQueryButtonClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure EditQueryButtonClick(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure BtnMoreParametersClick(Sender: TObject);
  private
    procedure CheckDefinitionSaved;
    procedure ReadDefinition;
    procedure ReadQuery(const aEdit: TGEditButton; const aSqlCode: TStrings);
    procedure ReadQueryDefinition(const aKeyword: string;
      const aEdit: TGEditButton; const aSqlCode: TStrings);
    procedure Validation;
    procedure WriteDefinition(const DefinitionName: string);
  public
    { public Declarations }
    ExtractionSqlCode: TStringList;
    ValidationSqlCode: TStringList;
    FieldDelimiter: char;
    class procedure Launch;
  end;

var
  FormAccountingExport: TFormAccountingExport;

implementation

{$R *.lfm}

{ TFormAccountingExport }

uses
  DB,
  LConvEncoding,
  GTranslations,
  GDbConnection,
  GDbConnectionBase,
  UnitDatamodule,
  UnitQueriesBase,
  UnitQueries,
  UnitReportDefinitions,
  UnitReportDefinitionsBase;

const
  ReportType = 'AccountingExport';

class procedure TFormAccountingExport.Launch;

begin
  if FormAccountingExport = nil then
    Application.CreateForm(TFormAccountingExport, FormAccountingExport);
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormAccountingExport)
  else
    FormAccountingExport.ShowModal;
end;

//------------------------------------------------------------------------------
// Execute a validation query and abort if any row returned
//------------------------------------------------------------------------------
procedure TFormAccountingExport.Validation ;

var
  Query: TGQuery;
  Errors: String ;
  I : integer;

begin
  Errors := '';
  Query := TGQuery.Create(nil);
  try
    Query.Connection := Datamodule1.Db;
    Query.Sql.AddStrings(ValidationSqlCode);
    try
      // no error if there is no StartDate parameter is the validation query
      Query.ParamByName('StartDate').AsDate := EditPeriod.StartDate;
    except
    end;
    try
      // no error if there is no EndDate parameter is the validation query
      Query.ParamByName('EndDate').AsDate := EditPeriod.EndDate;
    except
    end;
    // check all specified parameters have a value assigned
    for I := 0 to Query.Params.Count-1 do
      if Query.Params[I].IsNull then
        AbortMessage ('UnknownParameterInQuery', [Query.Params[I].Name] );
    Query.Open;
    While not Query.EOF do
      begin
      Errors += Query.Fields[0].AsString + #13#10;
      Query.Next ;
      end;
    Query.Close ;
    if Errors <> '' then
      AbortMessage('ValidationFailed', [Errors]);
  finally
    Query.Free;
  end;

end;

//------------------------------------------------------------------------------
//  Make the export file
//------------------------------------------------------------------------------
procedure TFormAccountingExport.BtnOkClick(Sender: TObject);

var
  FileOut: TextFile;
  Query: TGQuery;
  I: integer;
  Value: string;

begin
  EditPeriod.Validate;

  if (EditPeriod.StartDate = 0) or (EditPeriod.EndDate = 0) then
    AbortMessage('StartAndEndDateRequired', []);

  if EditExportFileName.FileName = '' then
    AbortMessage('FileNameRequired', []);

  if EditQuery.Id = 0 then
    AbortMessage('ExtractionQueryRequired', []);

  IniFileParam.WriteString(CurrentConfiguration, 'ExportFileName',
    EditExportFileName.FileName);

  if ValidationSqlCode.Text <> '' then
    Validation ;

  Query := TGQuery.Create(nil);
  try
    Query.Connection := Datamodule1.Db;
    Query.Sql.AddStrings(ExtractionSqlCode);
    Query.Params[0].AsDateTime := EditPeriod.StartDate;
    Query.Params[1].AsDateTime := EditPeriod.EndDate;
    Query.Open;
    if Query.EOF then
      AbortMessage('NoDataFound', [ExtractionSqlCode]);

    // open file
    AssignFile(FileOut, EditExportFileName.FileName);
    Rewrite(FileOut);

    // write 1st line
    for I := 0 to Query.FieldCount - 1 do
    begin
      Write(FileOut, Query.Fields[I].FieldName);
      if I < Query.FieldCount - 1 then
        Write(FileOut, FieldDelimiter);
    end;
    writeln(FileOut);

    // export
    while not Query.EOF do
    begin
      for I := 0 to Query.FieldCount - 1 do
      begin
        Value := Query.Fields[I].AsString;
        if (Query.Fields[I].DataType = ftString) and
          (EditCharSet.Text <> EncodingUTF8) then
          Value := ConvertEncoding(Value, EncodingUTF8, EditCharSet.Text);
        Write(FileOut, Value);
        if I < Query.FieldCount - 1 then
          Write(FileOut, FieldDelimiter);
      end;
      writeln(FileOut);
      Query.Next;
    end;
    CloseFile(FileOut);
    InformationMessage('ExportCompleted', [Query.RecordCount]);
  finally
    Query.Free;
  end;
end;


//-------------------------------------------------------------------------------------
// write the current definition to the database
//-------------------------------------------------------------------------------------
procedure TFormAccountingExport.WriteDefinition(const DefinitionName: string);

var
  Id: TId;

begin
  Id := FrameDefinition.WriteDefinition(DefinitionName);
  FrameDefinition.WriteDefinitionItem(Id, DefinitionName, 0, ItemType_Header,
    'ValidationQuery', EditValidationQuery.Text);
  FrameDefinition.WriteDefinitionItem(Id, DefinitionName, 0, ItemType_Header,
    'Query', EditQuery.Text);
  FrameDefinition.WriteDefinitionItem(Id, DefinitionName, 0, ItemType_Header,
    'StartDate', LangIndepSymbolicDateToStr(EditPeriod.StartText));
  FrameDefinition.WriteDefinitionItem(Id, DefinitionName, 0, ItemType_Header,
    'EndDate', LangIndepSymbolicDateToStr(EditPeriod.EndText));
  FrameDefinition.WriteDefinitionItem(Id, DefinitionName, 0, ItemType_Header,
    'FieldDelimiter', IntToStr(Ord(FieldDelimiter)));
  FrameDefinition.WriteDefinitionItem(Id, DefinitionName, 0, ItemType_Header,
    'CharSet', EditCharSet.Text);
  FrameDefinition.EditDefinition.Id := Id;
  FrameDefinition.EditDefinition.Text := DefinitionName;
  BtnSave.Enabled := False;
end;

//----------------------------------------------------------------------------------------
// Save the definition and the export filename
//----------------------------------------------------------------------------------------
procedure TFormAccountingExport.BtnSaveClick(Sender: TObject);

var
  DefinitionName: string;

begin
  EditPeriod.Validate;
  DefinitionName := InputDefinitionName(FrameDefinition.EditDefinition.Text);
  if DefinitionName = '' then
    exit;
  try
    // save the new definition
    WriteDefinition(DefinitionName);
    IniFileParam.WriteString(CurrentConfiguration, 'ExportFileName',
      EditExportFileName.FileName);
    DataModule1.Db.Commit;
    BtnSave.Enabled := False;
  except
    DataModule1.Db.Rollback;
    raise;
  end;
end;

//----------------------------------------------------------------------------------------
// read specific definition from database
//----------------------------------------------------------------------------------------
procedure TFormAccountingExport.ReadQuery(const aEdit : TGEditButton; const aSqlCode : TStrings );

var
  Query2: TGQuery;

begin
  Query2 := TGQuery.Create(Datamodule1.Db, //-
    'SELECT Id, Name, SqlCode ' + //-
    'FROM Queries             ' + //-
    'WHERE Id = ' + IdSql(aEdit.Id));
  try
    if Query2.EOF then
      AbortMessage('QueryNotFound', [ReportType, IntToStr(aEdit.Id)]);
    aEdit.Id := Query2.Fields[0].AsInteger;
    aEdit.Text := UnitQueriesBase.QueryNameDisplayed(Query2.Fields[1].AsString);
    FieldToStrings(Query2.Fields[2], aSqlCode);
  finally
    Query2.Free;
  end;
end;

procedure TFormAccountingExport.ReadQueryDefinition ( const aKeyword : string; const aEdit : TGEditButton; const aSqlCode : TStrings );

var
  Query: TGQuery;
  Value : string ;
begin
  // read query and SqlCode
  Value := FrameDefinition.ReadDefinitionItem(FrameDefinition.EditDefinition.Id, aKeyword );
  if Value <> '' then
  begin
    Query := TGQuery.Create(Datamodule1.Db, //-
      'SELECT Id, Name, SqlCode                   ' + //-
      'FROM Queries                               ' + //-
      'WHERE ReportType = ' + StringSql(ReportType) + //-
      '  AND Name = ' + StringSql(Value));
    try
      if Query.EOF then
        AbortMessage('QueryNotFound', [ReportType, aKeyword]);
      aEdit.Id := Query.Fields[0].AsInteger;
      aEdit.Text := UnitQueriesBase.QueryNameDisplayed(Query.Fields[1].AsString);
      FieldToStrings(Query.Fields[2], aSqlCode );
    finally
      Query.Free;
    end;
  end;
end;

//----------------------------------------------------------------------------------------
// read specific definition from database
//----------------------------------------------------------------------------------------
procedure TFormAccountingExport.ReadDefinition;

var
  Code: smallint;
  Value: string;

begin
  EditPeriod.StartText := LangIndepStrToSymbolicDate(
    FrameDefinition.ReadDefinitionItem(FrameDefinition.EditDefinition.Id, 'StartDate'));
  EditPeriod.EndText := LangIndepStrToSymbolicDate(
    FrameDefinition.ReadDefinitionItem(FrameDefinition.EditDefinition.Id, 'EndDate'));
  Code := StrToIntDef(FrameDefinition.ReadDefinitionItem(
    FrameDefinition.EditDefinition.Id, 'FieldDelimiter'), 9);

  if chr(Code) in ['|', ',', ';'] then
    FieldDelimiter := char(Code)
  else
    FieldDelimiter := chr(9);

  case FieldDelimiter of
    '|': EditFieldSeparator.ItemIndex := 1;
    ',': EditFieldSeparator.ItemIndex := 2;
    ';': EditFieldSeparator.ItemIndex := 3;
    else
      EditFieldSeparator.ItemIndex := 0;
  end;

  // read queries
  ReadQueryDefinition ( 'ValidationQuery', EditValidationQuery, ValidationSqlCode );
  ReadQueryDefinition ( 'Query', EditQuery, ExtractionSqlCode );

  // read charset
  Value := FrameDefinition.ReadDefinitionItem(FrameDefinition.EditDefinition.Id,
    'CharSet');
  if Value = '' then
    Value := 'UTF-8';
  EditCharSet.ItemIndex := EditCharSet.Items.IndexOf(Value);

  EditExportFileName.FileName := IniFileParam.ReadString(CurrentConfiguration, 'ExportFileName', '');
  BtnSave.Enabled := False;
end;

//----------------------------------------------------------------------------------------
//  Select or manage definitions
//----------------------------------------------------------------------------------------
procedure TFormAccountingExport.EditDefinitionButtonClick(Sender: TObject);

var
  IsDistribution: boolean;

begin
  if SelectReportDefinition(ReportType, FrameDefinition.EditDefinition,
    IsDistribution) then
    ReadDefinition;
end;

//------------------------------------------------------------------------------------------------
//   Check changes to save before closing or loading or reading new parameters
//------------------------------------------------------------------------------------------------
procedure TFormAccountingExport.CheckDefinitionSaved;

begin
  if BtnSave.Enabled and FrameDefinition.SaveDefinitionConfirmation then
    BtnSaveClick(nil);
end;

//----------------------------------------------------------------------------------
//   A parameter is changed
//----------------------------------------------------------------------------------
procedure TFormAccountingExport.EditDefinitionChange(Sender: TObject);

begin
  BtnSave.Enabled := True;
end;

procedure TFormAccountingExport.EditFieldSeparatorChange(Sender: TObject);
begin
  if EditFieldSeparator.ItemIndex = 0 then
    FieldDelimiter := chr(9)
  else
    FieldDelimiter := EditFieldSeparator.Text[1];
  EditDefinitionChange(Sender);
end;

procedure TFormAccountingExport.EditValidationQueryButtonClick(Sender: TObject);
begin
  if TFormQueries.Select('AccountingExport', EditValidationQuery, True) then
    if EditValidationQuery.Id = 0 then
      ValidationSqlCode.Clear
    else
      ReadQuery(EditValidationQuery, ValidationSqlCode );
end;

procedure TFormAccountingExport.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  InifileParam.WriteString(CurrentConfiguration,
    FrameDefinition.ReportType + ' Definition', FrameDefinition.EditDefinition.Text);
end;

//----------------------------------------------------------------------------------
//   Confirm definitions chnages before closing the form
//----------------------------------------------------------------------------------
procedure TFormAccountingExport.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  CheckDefinitionSaved;
end;

//----------------------------------------------------------------------------------
//   Initialize Form
//----------------------------------------------------------------------------------
procedure TFormAccountingExport.FormCreate(Sender: TObject);

begin
  ValidationSqlCode := TStringList.Create;
  ExtractionSqlCode := TStringList.Create;
  FrameDefinition.EditLayout.Visible := False;
  FrameDefinition.InitDefinitionsAndLayouts('AccountingExport');
  FrameDefinition.OnChange := @EditDefinitionChange;
  // fill charsets
  EditCharSet.Clear;
  GetSupportedEncodings(EditCharSet.Items);
  EditCharSet.ItemIndex := 0;
  // read parameters
  ReadDefinition;
end;

//----------------------------------------------------------------------------------
//   Select a query
//----------------------------------------------------------------------------------
procedure TFormAccountingExport.EditQueryButtonClick(Sender: TObject);

begin
  if TFormQueries.Select('AccountingExport', EditQuery) then
    ReadQuery(EditQuery, ExtractionSqlCode);
end;

procedure TFormAccountingExport.FormDestroy(Sender: TObject);
begin
  ExtractionSqlCode.Free;
end;

procedure TFormAccountingExport.BtnMoreParametersClick(Sender: TObject);
begin
  EditValidationQuery.Visible := not EditValidationQuery.Visible ;
  EditCharSet.Visible := EditValidationQuery.Visible;
  EditFieldSeparator.Visible := EditValidationQuery.Visible ;
  EditQuery.Visible := EditValidationQuery.Visible;
end;

end.
