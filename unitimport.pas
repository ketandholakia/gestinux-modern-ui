//**********************************************************//
//    Copyright (c) 2010-2022 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitImport;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  SdfData,
  DB,
  FileUtil,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  Grids,
  ExtCtrls,
  Buttons,
  DBGrids,
  IniFiles,
  ZDataset,
  ZConnection,
  GCommon,
  GdbConnection,
  GTable,
  Gedit,
  GSpinEdit,
  GCheckBox,
  GComboBox,
  GRadioGroup,
  GLabel,
  GMemo,
  GForm,
  GButton,
  GPanel,
  GFileEdit,
  UnitImportCommon;

const
  ImportType_Unknown = -1;
  ImportType_FileDelimited = 0;
  ImportType_FileFixed = 1;
  ImportType_SqlQuery = 2;

const
  Salt = 21;

type
  // to reduce confusion since TSdfDataSet is inheriting from TFixedFormatDataSet
  TFileDataSet = TFixedFormatDataSet;
  // all files fixed or sdf. Do not instantiate TFixedFormatDataSet
  TFixedColumnsDataSet = class(TFileDataSet); // only fixed
  TDelimitedColumnsDataSet = class(TSdfDataSet); // only delimited

  TAccountingRecordImportData = class(TImportData)
    LastDate: TDateTime;
    LastText: string;
    LastJournal: string;
  end;

  { TFormImport }
  TFormImport = class(TGForm)
    BtnConnect: TGButton;
    Btnimport: TGButton;
    BtnSave: TGButton;
    BtnSaveParamsFile: TGButton;
    Editcharset: TGCombobox;
    Editdateformat: TGEdit;
    EditDecimalFormat: TGComboBox;
    Editfieldnames1stline: TGCheckbox;
    Editfieldseparator: TGCombobox;
    Edithostname: TGEdit;
    EditImportFileName: TGFileEdit;
    EditNbLinesToSkipAtEnd: TGSpinEdit;
    EditParamsFileName: TGFileEdit;
    EditUsername: TGEdit;
    EditSqlQuery: TGMemo;
    EditPassword: TGEdit;
    Editport: TGSpinedit;
    Editprotocol: TGCombobox;
    Edittruevalues: TGEdit;
    DatasourceImport: TDatasource;
    EditDatabase: TGEdit;
    GPanel1: TGPanel;
    GPanel2: TGPanel;
    GridDestination: TStringGrid;
    GridImport: TDBGrid;
    EditNbLinesToSkipAtBegin: TGSpinEdit;
    LabelStatus: TGLabel;
    PanelBtnImportName: TGPanel;
    PanelCharset: TGPanel;
    PanelDatabase: TGPanel;
    PanelDecimalFormat: TGPanel;
    PanelGrids: TGPanel;
    PanelImportFileName: TGPanel;
    PanelNameAndType: TGPanel;
    PanelParamsFileName: TGPanel;
    PanelProtocol: TGPanel;
    PanelSqlParams: TGPanel;
    PanelFileParams: TGPanel;
    PanelInputFormat: TGPanel;
    PanelTop: TGPanel;
    PanelBottom: TGPanel;
    RadioGroupImportType: TGRadioGroup;
    SaveDialogImportParams: TSaveDialog;
    ImportDb: TZConnection;
    ImportQuery: TZQuery;
    ScrollBox: TScrollBox;
    procedure BtnConnectClick(Sender: TObject);
    procedure Btnimportclick(Sender: TObject);
    procedure BtnSaveParamsFileClick(Sender: TObject);
    procedure DatasourceImportStateChange(Sender: TObject);
    procedure EditFieldNames1stLineChange(Sender: TObject);
    procedure EditSqlParamChange(Sender: TObject);
    procedure EditImportFileNameChange(Sender: TObject);
    procedure EditParamsFileNameChange(Sender: TObject);
    procedure Formkeydown(Sender: TObject; var Key: word; Shift: Tshiftstate);
    procedure FormShow(Sender: TObject);
    procedure Griddestinationcolrowmoved(Sender: TObject; Iscolumn: boolean;
      Sindex, Tindex: integer);
    procedure GridDestinationDblClick(Sender: TObject);
    procedure Griddestinationheaderclick(Sender: TObject; Iscolumn: boolean;
      Index: integer);
    procedure Griddestinationmouseup(Sender: TObject; Button: Tmousebutton;
      Shift: Tshiftstate; X, Y: integer);
    procedure GridImportColumnSized(Sender: TObject);
    procedure Gridimportdblclick(Sender: TObject);
    procedure GridImportTitleClick(Column: Tcolumn);
    procedure ParamChange(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure RadioGroupImportTypeChange(Sender: TObject);
  private
    Initialized: boolean;
    procedure AdjustColWidths;
    procedure AssignFieldValue(const FieldInfo: TFieldInfo);
    procedure AssignSourceFields;
    procedure ChangeFixedFieldSize(const Dataset: TFixedColumnsDataSet;
      const Colindex: integer; const Newsize: integer);
    procedure Connectsqlquery;
    procedure CreateFieldsFromDestinationTable(const aImportData: TImportData;
      const aDestinationTable: TGTable);
    procedure CreateFixedFields(const Dataset: TFixedColumnsDataSet);
    procedure DecodeDecimalFormat(const Decimalformat: string);
    procedure DimPanelGrids;
    procedure DisplayDataset;
    procedure DisplayFieldNumbers;
    procedure DisplayImportGrid;
    procedure DisplayStatus(const aSection: string; const aMessage: string;
      const aArgs: TArgs);
    procedure FilterSourceDataset(Dataset: TDataset; var Accept: boolean);
    function FixedColumnName(const aIndex, aSize: integer): string;
    function GetDestField(const aFieldName: string): integer;
    procedure ImportMessage(const aImportData: TImportData);
    procedure ImportStandard(var aImportData: TImportData);
    procedure InitParams;
    procedure Init_DestinationGrid;
    procedure Insert_Fields_Not_Found(const aFoundFields: string);
    class function Launch2(const aChained : boolean; const aParamFileName: TFileName): boolean;
    procedure Maintainrightfiller;
    function NumberedColumnName(const aIndex: integer): string;
    procedure ReadDestinationFields(const aImportData: TImportData;
      const Inifile: Tinifile);
    procedure ReadParams;
    procedure SaveParams(FileName: TFileName);
    function Selecteddelimiter: char;
    procedure SizeGridImportAsDestination;
    procedure StringOnGetText(Sender: TField; var aText: string; DisplayText: boolean);
    procedure SetStatus(const aSection: string; const aMessage: string;
      const aArgs: array of const);
  public
    DestinationTable: TGTable;
    SourceDataSet: TDataSet;
    // for LabelStatus
    StatusSection: string;
    StatusMessage: string;
    StatusArgs: TArgs;
    Chained : boolean;
    procedure Import;
    procedure ClearImportData(var aImportData: TImportData); deprecated;
    procedure AddImportField(const aImportData: TImportData;
      const aFieldName: string; const aFieldType: TFieldType = ftString;
      const aConversionFunction: TConversionFunction = nil); deprecated;
    procedure GenericInitProcess(const aImportdata: Timportdata);
    procedure GenericPostProcess(const aImportdata: Timportdata);
    procedure GenericEndProcess(const aImportdata: Timportdata);
    class function Launch(const aChained : boolean;
      const aDefinitionProc: TImportDefinitionProc;
      const aParamFileName: TFileName): boolean;
    procedure Translate; override;
  end;

var
  FormImport: TFormImport;
  ImportData: TImportData;
  RecordCount: integer;
  ImportInProgress: boolean = False;
  DrawColSeparator: boolean = False;
  LastColSeparator: integer = -1;

implementation

{$R *.lfm}

uses
  LConvEncoding,
  LCLType,
  variants,
  GTranslationsBase,
  UnitDataModule;

//------------------------------------------------------------------------
//  Generic init procedure
//------------------------------------------------------------------------
procedure TFormImport.GenericInitProcess(const aImportdata: Timportdata);

begin
  // Nothing to do
end;

//------------------------------------------------------------------------------------
//  Insert a new record using SQL
//------------------------------------------------------------------------------------
procedure TFormImport.GenericPostProcess(const aImportdata: Timportdata);

var
  F: integer;
  Value: variant;
  Sql, Values: string;
  VType: TVarType;

begin
  // Build INSERT Query
  Sql := 'INSERT INTO ' + aImportData.ItemName + '( ';
  Values := ')  VALUES  ( ';
  for F := 0 to Length(aImportData.FieldInfos) - 1 do
  begin
    Value := aImportData.FieldInfos[F].Value;
    VType := Vartype(Value);
    Sql += aImportData.FieldInfos[F].DestFieldName;
    if VType = varstring then
      Values += QuotedStr(Value)
    else
    if VType = varnull then
      Values += 'NULL'
    else
      Values += IntToStr(Value);
    Sql += ',';
    Values += ',';
  end;
  // Remove ending commas
  Sql := Copy(Sql, 1, Length(Sql) - 1) + Copy(Values, 1, Length(Values) - 1) + ')';
  // Run
  Datamodule1.Db.ExecSqlRaise(Sql);
  Inc(aImportData.LinesWritten);
end;

//--------------------------------------------------------------------------------------------
//  Final validation
//--------------------------------------------------------------------------------------------
procedure TFormImport.GenericEndProcess(const aImportdata: Timportdata);
begin
  Datamodule1.Db.Commit;
end;

//--------------------------------------------------------------------------------------------
//  Assign values for destination field
//--------------------------------------------------------------------------------------------
procedure TFormImport.AssignFieldValue(const FieldInfo: TFieldInfo);

begin
  if FieldInfo.SourceField = nil then
  begin
    FieldInfo.Value := FieldInfo.ConstantValue;
    // this is required for MariaDb
    if (FieldInfo.Value = '') and (FieldInfo.DestFieldType = ftInteger) then
      FieldInfo.Value := NULL;
  end
  else
  begin
    if FieldInfo.SourceField.DataType in [ftString, ftWideString,
      ftMemo, ftWideMemo] then
      FieldInfo.Value := FieldInfo.SourceField.DisplayText
    else
      FieldInfo.Value := FieldInfo.SourceField.Value;
  end; // field imported

  if (FieldInfo.ConversionFunction <> nil) and (FieldInfo.Value <> NULL) then
    FieldInfo.Value := FieldInfo.ConversionFunction(FieldInfo.Value);
end;

//--------------------------------------------------------------------------------------------
//  To display StatusLine
//--------------------------------------------------------------------------------------------
procedure TFormImport.DisplayStatus(const aSection: string;
  const aMessage: string; const aArgs: TArgs);

begin
  LabelStatus.Caption := GFormat(TranslateText(StatusSection, StatusMessage),
    StatusArgs);
end;


//--------------------------------------------------------------------------------------------
//  Save arguments for the status message and display it in current language
//--------------------------------------------------------------------------------------------
procedure TFormImport.SetStatus(const aSection: string; const aMessage: string;
  const aArgs: array of const);

var
  i: integer;
  str: string;

begin
  StatusSection := aSection;
  StatusMessage := aMessage;
  SetLength(StatusArgs, Length(aArgs));
  for i := 0 to Length(aArgs) - 1 do
  begin
    case aArgs[i].Vtype of
      vtInteger: str := IntToStr(aArgs[i].VInteger);
      vtInt64: str := IntToStr(aArgs[i].VInt64^);
      vtQWord: str := IntToStr(aArgs[i].VQWord^);
      vtString: str := aArgs[i].VString^;
      else
        raise Exception.Create('Unsupported Type in arguments ' + IntToStr(I + 1));
    end;
    StatusArgs[i] := str;
  end;
  DisplayStatus(StatusSection, StatusMessage, StatusArgs);
end;

//--------------------------------------------------------------------------------------------
//  Main routine to import
//--------------------------------------------------------------------------------------------
procedure TFormImport.ImportStandard(var aImportData: TImportData);

var
  K: integer;
  LinesRead: integer;

begin
  Assert(Length(aImportData.FieldInfos) > 0);
  LinesRead := 0;

  SourceDataSet.First;
  while not SourceDataSet.EOF do
  begin
    Inc(LinesRead);
    SetStatus(ClassName, 'RecordRead', [LinesRead, RecordCount]);
    Application.ProcessMessages;
    if StopImportProcess then
    begin
      // if ESCAPE key was pressed and confirmed
      SetStatus(ClassName, 'ImportCancelled', []);
      abort;
    end;

    try
      // Assign values
      for K := 0 to Length(aImportData.FieldInfos) - 1 do
        AssignFieldValue(TFieldInfo(aImportData.FieldInfos[K]));

      // save the record
      if assigned(aImportData.ImportPostProc) then
        aImportData.ImportPostProc(aImportData)
      else
        GenericPostProcess(aImportData);

      if StopImportProcess then
      begin
        SetStatus(ClassName, 'ImportCancelled', []);
        abort;
      end;
    except
      on E: Exception do
      begin
        if ConfirmationMessage('InvalidRecord',
          [aImportData.ItemNameSingular, LinesRead, E.message], HelpKeyword) = mrNo then
        begin
          abort;
        end;
      end;
    end;

    // Next record to import
    SourceDataSet.Next;
  end;

  try
    //if Assigned(aImportData.EndProc) then
    //  aImportData.EndProc(aImportData)
    //else
    if Assigned(aImportData.ImportEndProc) then
      aImportData.ImportEndProc(aImportData)
    else
      GenericEndProcess(aImportData);
  except
    on E: Exception do
    begin
      AbortMessage('InvalidRecord', [aImportData.ItemNameSingular, LinesRead, E.message],
        HelpKeyword);
    end;
  end;

  SetStatus(ClassName, 'RecordRead', [LinesRead, RecordCount]);
  ImportMessage(aImportData);
end;

//-----------------------------------------------------------------------------
//  Obsolete, to be replaced
//-----------------------------------------------------------------------------
procedure TFormImport.AddImportField(const aImportData: TImportData;
  const aFieldName: string; const aFieldType: TFieldType = ftString;
  const aConversionFunction: TConversionFunction = nil);

begin
  aImportData.AddImportField(aFieldName, aFieldType, aConversionFunction);
end;

//-----------------------------------------------------------------------------
//  Assign SourceFields from GridDestination to ImportData
//-----------------------------------------------------------------------------
procedure TFormImport.AssignSourceFields;

var
  I: integer;
  FieldInfo: TFieldInfo;

begin
  for I := 0 to GridDestination.ColCount - 1 do
  begin
    FieldInfo := TFieldInfo(GridDestination.Objects[I, 0]);
    if FieldInfo <> nil then
    begin
      if I < SourceDataset.Fields.Count then
        FieldInfo.SourceField := SourceDataset.Fields[I];
    end;
  end;
end;

procedure TFormImport.Import;

var
  OldDecimalSeparator: char;
  OldThousandSeparator: char;
  OldShortDateFormat: string;
  OldCurrencyDecimals: byte;
  OldDecimalMultiplicator: integer;

begin
  // Save current value of Decimal and Thousand Separator
  // The thousand separator is set to NUL to prevent a bug in FPC 2.2 when Decimal and Thousand Separator are the same
  OldDecimalSeparator := DefaultFormatSettings.DecimalSeparator;
  OldThousandSeparator := DefaultFormatSettings.ThousandSeparator;
  OldCurrencyDecimals := DefaultFormatSettings.CurrencyDecimals;
  OldDecimalMultiplicator := DecimalMultiplicator;
  OldShortDateFormat := DefaultFormatSettings.ShortDateFormat;

  DecodeDecimalFormat(EditDecimalFormat.Text);
  DefaultFormatSettings.ThousandSeparator := chr(0);
  DefaultFormatSettings.ShortDateFormat := EditDateFormat.Text;
  DefaultFormatSettings.DateSeparator := DateSeparatorFromFormat;
  TrueValueForImport := EditTrueValues.Text;
  ImportInProgress := True;
  StopImportProcess := False;
  try
    AssignSourceFields;
    ImportStandard(ImportData);
  finally
    DefaultFormatSettings.DecimalSeparator := OldDecimalSeparator;
    DefaultFormatSettings.CurrencyDecimals := OldCurrencyDecimals;
    DecimalMultiplicator := OldDecimalMultiplicator;
    DefaultFormatSettings.ThousandSeparator := OldThousandSeparator;
    DefaultFormatSettings.ShortDateFormat := OldShortDateFormat;
    DefaultFormatSettings.DateSeparator := DateSeparatorFromFormat;
    ImportInProgress := False;
  end;
end;

//-----------------------------------------------------------------------------
//  to be replaced by UnitImportCommon.ClearImportData
//-----------------------------------------------------------------------------
procedure TFormImport.ClearImportData(var aImportData: TImportData);
begin
  UnitImportCommon.ClearImportData(aImportData, '', '');
end;

//-----------------------------------------------------------------------------
//  Save import parameters in IniFile
//-----------------------------------------------------------------------------
procedure TFormImport.SaveParams(FileName: TFileName);

var
  Inifile: Tinifile;
  K: integer;
  DestFieldName: string;

begin
  Inifile := TInifile.Create(FileName);
  try
    Inifile.EraseSection(ImportData.ItemName);
    Inifile.WriteInteger(ImportData.ItemName, 'Import type',
      RadioGroupImportType.ItemIndex);
    if RadioGroupImportType.ItemIndex in [ImportType_FileDelimited,
      ImportType_FileFixed] then
      Inifile.WriteString(ImportData.ItemName, 'Import filename',
        EditImportFileName.FileName)
    else
      Inifile.DeleteKey(ImportData.ItemName, 'Import filename');
    IniFile.WriteInteger(ImportData.ItemName, 'SkipAtBegin',
      EditNbLinesToSkipAtBegin.Value);
    IniFile.WriteInteger(ImportData.ItemName, 'SkipAtEnd',
      EditNbLinesToSkipAtEnd.Value);
    if RadioGroupImportType.ItemIndex = ImportType_FileDelimited then
      IniFile.WriteInteger(ImportData.ItemName, 'Import field separator',
        Ord(SelectedDelimiter))
    else
      Inifile.DeleteKey(ImportData.ItemName, 'Import field separator');
    IniFile.WriteString(ImportData.ItemName, 'Import charset', EditCharSet.Text);
    IniFile.WriteString(ImportData.ItemName, 'Import decimal format',
      EditDecimalFormat.Text);
    IniFile.WriteString(ImportData.ItemName, 'Import date format', EditDateFormat.Text);
    IniFile.WriteBool(ImportData.ItemName, 'Import fieldnames on first line',
      EditFieldNames1stLine.Checked);
    IniFile.WriteString(ImportData.ItemName, 'True Values', EditTrueValues.Text);
    if RadioGroupImportType.ItemIndex = ImportType_SqlQuery then
    begin
      IniFile.WriteString(ImportData.ItemName, 'HostName', EditHostName.Text);
      IniFile.WriteString(ImportData.ItemName, 'Database', EditDatabase.Text);
      IniFile.WriteInteger(ImportData.ItemName, 'Port', EditPort.Value);
      IniFile.WriteString(ImportData.ItemName, 'Protocol', EditProtocol.Text);
      IniFile.WriteString(ImportData.ItemName, 'Username', EditUsername.Text);
      IniFile.WriteString(ImportData.ItemName, 'Password',
        Encrypt('123' + EditPassword.Text + '456', Salt));
      IniFile.WriteString(ImportData.ItemName, 'SqlQuery', EditSqlQuery.Text);
    end
    else
    begin
      IniFile.DeleteKey(ImportData.ItemName, 'HostName');
      IniFile.DeleteKey(ImportData.ItemName, 'Database');
      IniFile.DeleteKey(ImportData.ItemName, 'Port');
      IniFile.DeleteKey(ImportData.ItemName, 'Protocol');
      IniFile.DeleteKey(ImportData.ItemName, 'Username');
      IniFile.DeleteKey(ImportData.ItemName, 'Password');
      IniFile.DeleteKey(ImportData.ItemName, 'SqlQuery');
    end;
    // destination table field order
    IniFile.WriteInteger(ImportData.ItemName, 'DestColCount', GridDestination.ColCount);
    for K := 0 to GridDestination.ColCount - 1 do
    begin
      if GridDestination.Objects[K, 0] <> nil then
      begin
        DestFieldName := TFieldInfo(GridDestination.Objects[K, 0]).DestFieldName;
        IniFile.WriteString(ImportData.ItemName, 'DestCol ' +
          IntToStr(K), DestFieldName);
        if TFieldInfo(GridDestination.Objects[K, 0]).ConstantValue <> '' then
        begin
          IniFile.WriteString(ImportData.ItemName, 'ConstantValue ' + IntToStr(K),
            TFieldInfo(GridDestination.Objects[K, 0]).ConstantValue);
        end;
      end;
    end;

    if SourceDataset is TFixedColumnsDataSet then
    begin
      // Fixed field size (last column is not saved)
      Inifile.WriteInteger(ImportData.ItemName, 'FixedFields',
        SourceDataSet.Fields.Count - 1);
      for K := 0 to SourceDataset.Fields.Count - 2 do
      begin
        Inifile.WriteInteger(ImportData.ItemName, 'FixedFieldSize ' +
          IntToStr(K), SourceDataSet.Fields[K].Size);
      end;
    end;
    Tag := 0;
  finally
    Inifile.Free;
  end;
end;

//-----------------------------------------------------------------------------
// To display the title in GridDestination
//-----------------------------------------------------------------------------
function NameDestinationField(const ItemName: string;
  const FieldInfo: TFieldInfo): string;

begin
  if FieldInfo = nil then
    Result := TranslateText('TFormImport', 'UnusedField')
  else
  begin
    if FieldInfo.DestFieldName = 'UpdateDate' then
      Result := TranslateText('General', FieldInfo.DestFieldName)
    else
      Result := TranslateText('TForm' + ItemName, FieldInfo.DestFieldName);
    if FieldInfo.ConstantValue <> '' then
      Result := Result + ' [' + FieldInfo.ConstantValue + ']';
  end;
end;

//-----------------------------------------------------------------------------
// insert fields not found in parameter file, before last (not imported) column
//-----------------------------------------------------------------------------
procedure TFormImport.Insert_Fields_Not_Found(const aFoundFields: string);

var
  I, L: integer;

begin
  for I := 0 to Length(ImportData.FieldInfos) - 1 do
  begin
    if Pos(QuotedStr(ImportData.FieldInfos[I].DestFieldName), aFoundFields) = 0 then
    begin
      L := GridDestination.ColCount;
      GridDestination.InsertColRow(True, L);
      GridDestination.Objects[L - 1, 0] := ImportData.FieldInfos[I];
      GridDestination.Cells[L - 1, 0] :=
        NameDestinationField(ImportData.ItemName, ImportData.FieldInfos[I]);
    end;
  end;
  GridDestination.AutoAdjustColumns;
end;

//-----------------------------------------------------------------------------
// Initialize Grid with only one dummy column "not imported"
//-----------------------------------------------------------------------------
procedure TFormImport.Init_DestinationGrid;

begin
  GridDestination.ColCount := 1;
  GridDestination.Objects[0, 0] := nil;
  GridDestination.Cells[0, 0] := TranslateText(ClassName, 'UnusedField');
end;

//-----------------------------------------------------------------------------
// read column order for delimited file or SQL
//-----------------------------------------------------------------------------
procedure TFormImport.ReadDestinationFields(const aImportData: TImportData;
  const Inifile: Tinifile);

var
  I, L: integer;
  FieldName: string;
  FieldIndex: integer;
  Found: string;

begin
  Init_DestinationGrid;
  Found := ',';

  // read fields having a stored position
  for I := 0 to IniFile.ReadInteger(aImportData.ItemName, 'DestColCount', 0) - 1 do
  begin
    // insert new column before last one
    L := GridDestination.ColCount;
    GridDestination.InsertColRow(True, L);
    FieldName := IniFile.ReadString(aImportData.ItemName, 'DestCol ' + IntToStr(I), '');
    FieldIndex := GetDestField(FieldName);
    if FieldIndex < 0 then
      GridDestination.Cells[L - 1, 0] := TranslateText(ClassName, 'UnusedField')
    else
    begin
      aImportData.FieldInfos[FieldIndex].ConstantValue :=
        IniFile.ReadString(aImportData.ItemName, 'ConstantValue ' + IntToStr(I), '');
      GridDestination.Objects[L - 1, 0] := aImportData.FieldInfos[FieldIndex];
      GridDestination.Cells[L - 1, 0] :=
        NameDestinationField(aImportData.ItemName, aImportData.FieldInfos[FieldIndex]);
      Found += QuotedStr(FieldName) + ',';
    end;
  end;

  Insert_Fields_Not_Found(Found);
end;

//-----------------------------------------------------------------------------
// read a decimal format and find the decimal separator and the decimals number
// if there is decimals, the separator must be followed by the corresponding number of numeric placeholder
// E.G :   9.99   means decimal separator is point, and max number of decimals is 2
//         9,999  means decimal separator is comma, and max number of decimals is 3
//         9      means no decimal (same for an emptystring)
//-----------------------------------------------------------------------------
procedure TFormImport.DecodeDecimalFormat(const Decimalformat: string);

var
  i: byte;

begin
  I := length(DecimalFormat);
  while (I > 0) and (EditDecimalFormat.Text[I] in ['9', '#', '0']) do
  begin
    Dec(I);
  end;
  if I = 0 then
  begin
    DefaultFormatSettings.DecimalSeparator := chr(0);
    DefaultFormatSettings.CurrencyDecimals := 0;
    DecimalMultiplicator := 1;
  end
  else
  begin
    DefaultFormatSettings.DecimalSeparator := EditDecimalFormat.Text[I];
    DefaultFormatSettings.CurrencyDecimals := length(EditDecimalFormat.Text) - I;
    DecimalMultiplicator := CalcDecimalMultiplicator;
  end;
end;

//-----------------------------------------------------------------------------
// returns index of a field in FieldInfos array, or -1 if not found
//-----------------------------------------------------------------------------
function TFormImport.GetDestField(const aFieldName: string): integer;

var
  F: integer;
  FieldInfo: TFieldInfo;

begin
  Result := -1;
  for F := 0 to Length(ImportData.FieldInfos) - 1 do
  begin
    FieldInfo := TFieldInfo(ImportData.FieldInfos[F]);
    if FieldInfo.DestFieldName = aFieldName then
    begin
      Result := F;
      exit;
    end;
  end;
end;

//-----------------------------------------------------------------------------
// Initialize Destination field from an existing gestinux table structure
//-----------------------------------------------------------------------------
procedure TFormImport.CreateFieldsFromDestinationTable(const aImportData: TImportData;
  const aDestinationTable: TGTable);

var
  F: integer;
  Field: TField;

begin
  for F := 0 to aDestinationTable.Fields.Count - 1 do
  begin
    Field := aDestinationTable.Fields[F];
    if (Field.FieldName <> 'Id') and (Field.FieldName <> 'UpdateDate') then
      aImportData.AddImportField(Field.FieldName, Field.DataType);
  end;
end;

function Default_True_Strings: string;

var
  I: integer;

begin
  Result := '';
  for i := low(TrueBoolStrs) to high(TrueBoolStrs) do
    Result := Result + TrueBoolStrs[i] + ';';
  if Result = '' then
    Result := BoolToStr(True);
end;


//-----------------------------------------------------------------------------
// Initilalize parameters for creation
//-----------------------------------------------------------------------------
procedure TFormImport.InitParams;

begin
  RadioGroupImportType.ItemIndex := 0;
  RadioGroupImportTypeChange(Self);
  ImportDb.GetProtocolNames(EditProtocol.Items);
  EditFieldSeparator.ItemIndex := 0;
  EditFieldNames1stLine.Checked := False;
  EditNbLinesToSkipAtBegin.Value := 0;
  EditNbLinesToSkipAtEnd.Value := 0;
  EditDecimalFormat.ItemIndex :=
    EditDecimalFormat.Items.IndexOf('9' + DefaultFormatSettings.DecimalSeparator + '99');
  EditDateFormat.Text := DefaultFormatSettings.ShortDateFormat;
  EditTrueValues.Text := Default_True_Strings;
  EditCharSet.ItemIndex := EditCharSet.Items.IndexOf(EditCharSet.Text);
  if EditCharSet.ItemIndex < 0 then
    EditCharSet.ItemIndex := 0;
  Init_DestinationGrid;
  Insert_Fields_Not_Found('');
end;

//-----------------------------------------------------------------------------
// TODO : change to a object method of TCustomGComboBox
//-----------------------------------------------------------------------------
procedure SelectCode(const aComboBox: TGCombobox; const aCode: string);

var
  I: integer;
  Found: boolean;

begin
  Found := False;
  for I := 0 to aComboBox.Items.Count - 1 do
    if Assigned(aComboBox.Items.Objects[I]) and
      (TObjCode(aComboBox.Items.Objects[I]).Code = aCode) then
    begin
      Found := True;
      aComboBox.ItemIndex := I;
    end;
  if not Found then
    aComboBox.ItemIndex := -1;
end;

//-----------------------------------------------------------------------------
// read import parameters
//-----------------------------------------------------------------------------
procedure TFormImport.ReadParams;

var
  Inifile: Tinifile;
  Read: string;

begin
  BtnConnect.Enabled := False;
  SetStatus(ClassName, 'ReadingParameters', []);
  // to avoid display for each field.onchange event
  Initialized := False;
  Inifile := TInifile.Create(EditParamsFilename.FileName);
  try
    RadioGroupImportType.ItemIndex :=
      Inifile.ReadInteger(ImportData.ItemName, 'Import type', ImportType_Unknown);
    RadioGroupImportTypeChange(Self);
    ReadDestinationFields(ImportData, IniFile);
    EditImportFileName.FileName :=
      Inifile.ReadString(ImportData.ItemName, 'Import filename', '');
    if ExtractFileDir(EditImportFileName.FileName) = '' then
      EditImportFileName.FileName :=
        ExtractFileDir(IniFile.FileName) + DirectorySeparator +
        EditImportFileName.FileName;
    EditNbLinesToSkipAtBegin.Value :=
      IniFile.ReadInteger(ImportData.ItemName, 'SkipAtBegin', 0);
    EditNbLinesToSkipAtEnd.Value :=
      IniFile.ReadInteger(ImportData.ItemName, 'SkipAtEnd', 0);
    SelectCode(EditFieldSeparator,
      Chr(Inifile.ReadInteger(ImportData.ItemName, 'Import field separator', Ord(','))));
    EditCharSet.ItemIndex := EditCharSet.Items.IndexOf(
      Inifile.ReadString(ImportData.ItemName, 'Import charset', EditCharSet.Text));
    if EditCharSet.ItemIndex < 0 then
      EditCharSet.ItemIndex := 0;
    EditDecimalFormat.Text := Inifile.ReadString(ImportData.ItemName,
      'Import decimal format', '9' + DefaultFormatSettings.DecimalSeparator + '99');
    EditDateFormat.Text := Inifile.ReadString(ImportData.ItemName,
      'Import date format', DefaultFormatSettings.ShortDateFormat);
    if EditCharSet.ItemIndex < 0 then
    begin
      EditCharSet.ItemIndex := 0;
    end;
    EditFieldNames1stLine.Checked :=
      IniFile.ReadBool(ImportData.ItemName, 'Import fieldnames on first line',
      EditFieldNames1stLine.Checked);
    EditTrueValues.Text := IniFile.ReadString(ImportData.ItemName,
      'True Values', Default_True_Strings);
    EditHostName.Text := IniFile.ReadString(ImportData.ItemName,
      'HostName', EditHostName.Text);
    EditPort.Value := IniFile.ReadInteger(ImportData.ItemName, 'Port',
      EditPort.Value);
    EditDatabase.Text := IniFile.ReadString(ImportData.ItemName,
      'Database', EditDatabase.Text);

    // initialize all sgbd drivers avalaible
    EditProtocol.Items.Clear;
    ImportDb.GetProtocolNames(EditProtocol.Items);

    if RadioGroupImportType.ItemIndex = ImportType_SqlQuery then
    begin
      // protocol
      Read := IniFile.ReadString(ImportData.ItemName, 'Protocol', EditProtocol.Text);
      EditProtocol.ItemIndex := EditProtocol.Items.IndexOf(Read);
      EditUsername.Text := IniFile.ReadString(ImportData.ItemName, 'Username', '');
      Read := Inifile.ReadString(ImportData.ItemName, 'Password', '');
      EditPassword.Text := copy(Decrypt(Read, Salt), 4, Length(Read) - 6);
      EditSqlQuery.Text := IniFile.ReadString(ImportData.ItemName,
        'SqlQuery', EditSqlQuery.Text);
    end
    else
    begin
      EditProtocol.ItemIndex := -1;
      EditUsername.Clear;
      EditPassword.Clear;
      EditSqlQuery.Clear;
    end;
    Tag := 0;
  finally
    Initialized := True;
    Inifile.Free;
  end;
end;

//-----------------------------------------------------------------
// Click BtnSave
//-----------------------------------------------------------------
procedure TFormImport.BtnSaveParamsFileClick(Sender: TObject);

begin
  SaveDialogImportParams.FileName := EditParamsFileName.FileName;
  SaveDialogImportParams.InitialDir := ExtractFileDir(SaveDialogImportParams.FileName);
  if SaveDialogImportParams.Execute then
  begin
    SaveParams(SaveDialogImportParams.FileName);
    EditParamsFileName.FileName := SaveDialogImportParams.FileName;
    InifileParam.WriteString('FormImports', 'ImportParams',
      SaveDialogImportParams.FileName);
  end;
end;

procedure TFormImport.DatasourceImportStateChange(Sender: TObject);

var
  c: integer;

begin
  BtnImport.Enabled := Enabled and assigned(DataSourceImport.Dataset) and
    DataSourceImport.Dataset.Active and (DataSourceImport.Dataset.RecordCount > 0);

  // display header with charset conversion
  if EditFieldNames1stLine.Checked and (EditCharSet.Text <> EncodingUTF8) then
  begin
    for c := 0 to GridImport.columns.Count - 1 do
      GridImport.columns[c].Title.Caption :=
        ConvertEncoding(GridImport.columns[c].Title.Caption, EditCharSet.Text,
        EncodingUTF8);
  end;
end;

//-----------------------------------------------------------------------------
//  Field header in the import grid for unnamed fields
//-----------------------------------------------------------------------------
function TFormImport.NumberedColumnName(const aIndex: integer): string;

begin
  Result := TranslateMessage(ClassName, 'FieldNumber', [aIndex + 1]);
end;

//-----------------------------------------------------------------------------
//  Field header in the import grid for fixed dataset
//-----------------------------------------------------------------------------
function TFormImport.FixedColumnName(const aIndex, aSize: integer): string;

begin
  Result := TranslateMessage(ClassName, 'FieldNumber', [aIndex + 1]) +
    ' (' + IntToStr(aSize) + ')';
end;

procedure TFormImport.DisplayFieldNumbers;

var
  i: integer;
  l: string;

begin
  for i := 0 to SourceDataset.FieldCount - 1 do
  begin
    l := NumberedColumnName(I);
    SourceDataset.Fields[i].DisplayLabel := l;
    GridImport.Columns[i].Title.Caption := l;
  end;
end;

procedure TFormImport.EditFieldNames1stLineChange(Sender: TObject);

begin
  ParamChange(Sender);
  if not EditFieldNames1stLine.Checked then
    DisplayFieldNumbers;
end;

procedure TFormImport.EditSqlParamChange(Sender: TObject);

begin
  ParamChange(Sender);
  BtnConnect.Enabled := (EditHostName.Text <> '') and (EditProtocol.ItemIndex > 0) and
    (EditSqlQuery.Text <> '');
end;

//----------------------------------------------------------------------------
// Maintain one and only one empty column on the right to be used as a filler

// An empty column is created if necessary and extra unused empty columns are deleted
// To be used as "filler" meaning nothing to do with an import field
//----------------------------------------------------------------------------
procedure TFormImport.Maintainrightfiller;

var
  I: integer;

begin
  if GridDestination.Objects[GridDestination.ColCount - 1, 0] <> nil then
  begin
    // the last column is not empty, we add one
    GridDestination.ColCount := GridDestination.ColCount + 1;
    GridDestination.Objects[GridDestination.ColCount - 1, 0] := nil;
    GridDestination.Cells[GridDestination.ColCount - 1, 0] :=
      NameDestinationField(ImportData.ItemName, nil);
  end;

  // delete empty and unused columns (excepted the last one)
  I := GridDestination.ColCount - 2;
  while I > GridImport.Columns.Count - 1 do
  begin
    if GridDestination.Objects[I, 0] = nil then
    begin
      GridDestination.DeleteColRow(True, I);
    end;
    Dec(I);
  end;
end;

//-----------------------------------------------------------------------------
// Compute width of the largest grid
//-----------------------------------------------------------------------------
procedure TFormImport.DimPanelGrids;

var
  I, LDest, LData: integer;

begin
  LDest := 0;
  for I := 0 to GridDestination.ColCount - 1 do
    LDest := LDest + GridDestination.ColWidths[I] + 1;
  LData := 0;
  for I := 0 to GridImport.Columns.Count - 1 do
    LData := LData + GridImport.Columns[I].Width + 1;
  if LDest > LData then
    PanelGrids.Width := LDest
  else
    PanelGrids.Width := LData;
end;

//----------------------------------------------------------------------------
//  After initial display
//  The width of columns are adjusted to the widest between DestinationGrid and ImportGrid
//----------------------------------------------------------------------------
procedure TFormImport.AdjustColWidths;

var
  i, maxcol: integer;

begin
  GridDestination.AutoAdjustColumns;
  MaxCol := GridDestination.ColCount - 1;
  if MaxCol > GridImport.Columns.Count - 1 then
    MaxCol := GridImport.Columns.Count - 1;

  for i := 0 to MaxCol do
    if GridDestination.ColWidths[I] < GridImport.Columns[I].Width then
      GridDestination.ColWidths[I] := GridImport.Columns[I].Width;

  for i := 0 to maxcol do
    if GridImport.Columns[I].Width < GridDestination.ColWidths[I] then
      GridImport.Columns[I].Width := GridDestination.ColWidths[I];
end;

//-----------------------------------------------------------------------------
//  Initialize fixed dataset default schema from fields of the destination table
//-----------------------------------------------------------------------------
procedure TFormImport.CreateFixedFields(const Dataset: TFixedColumnsDataSet);

var
  I, N, FieldIndex: integer;
  Size, TotalSize, MaxSize: integer;
  Inifile: Tinifile;

begin
  // delete all fields (and events assigned to fields)
  Dataset.Active := False;
  Dataset.Schema.Clear;
  TotalSize := 0;
  FieldIndex := 0;

  // get maximum record size (without display)
  DataSet.Active := True;
  MaxSize := Dataset.RecordSize;
  DataSet.Active := False;

  // Read sizes from inifile
  Inifile := TInifile.Create(EditParamsFilename.FileName);
  try
    N := Inifile.ReadInteger(ImportData.ItemName, 'FixedFields', 0);
    for i := 0 to N - 1 do
    begin
      Size := Inifile.ReadInteger(ImportData.ItemName, 'FixedFieldSize ' +
        IntToStr(I), 10);
      TotalSize += Size;
      if Size > 0 then
      begin
        Dataset.Schema.Add(FixedColumnName(FieldIndex, Size) + '=' + IntToStr(Size));
        FieldIndex += 1;
      end;
    end;
  finally
    Inifile.Free;
  end;

  if DataSet.Schema.Count = 0 then
  begin
    // nothing in inifile, read sizes from Destination fields
    for I := 0 to GridDestination.ColCount - 1 do
    begin
      Size := 10;
      if GridDestination.Objects[I, 0] <> nil then
      begin
        if TFieldInfo(GridDestination.Objects[I, 0]).DestFieldType in
          [ftDateTime, ftDate] then
        begin
          Size := Length(Editdateformat.Text);
        end;
        if TFieldInfo(GridDestination.Objects[I, 0]).DestFieldSize > 0 then
        begin
          Size := TFieldInfo(GridDestination.Objects[I, 0]).DestFieldSize;
        end;
      end;
      TotalSize += Size;
      Dataset.Schema.Add(FixedColumnName(FieldIndex, Size) + '=' + IntToStr(Size));
      FieldIndex += 1;
    end;
  end;

  // Add a column for remaining length
  Size := MaxSize - TotalSize;
  if Size > 0 then
    Dataset.Schema.Add(FixedColumnName(FieldIndex, Size) + '=' + IntToStr(Size));
end;

//-----------------------------------------------------------------------------
//  Change a field size in a fixed dataset
//-----------------------------------------------------------------------------
procedure TFormImport.ChangeFixedFieldSize(const Dataset: TFixedColumnsDataSet;
  const Colindex: integer; const Newsize: integer);

var
  I, Size, OldSize, TotalSize, MaxSize: integer;
  PrevSchema: TStringList;

begin
  PrevSchema := TStringList.Create;
  try
    PrevSchema.Assign(TFixedColumnsDataSet(Dataset).Schema);

    // delete all fields
    Dataset.Active := False;
    Dataset.Schema.Clear;
    TotalSize := 0;

    // get maximum record size
    DataSet.Active := True;
    MaxSize := Dataset.RecordSize;
    DataSet.Active := False;

    for I := 0 to PrevSchema.Count - 1 do
    begin
      OldSize := StrToIntDef(PrevSchema.ValueFromIndex[I], 0);
      if I <> ColIndex then
      begin
        Size := OldSize;
      end
      else
      begin
        Size := NewSize;
      end;

      if TotalSize + Size > MaxSize then
        // maximum size
      begin
        Size := MaxSize - TotalSize;
      end;

      if I = PrevSchema.Count - 1 then
      begin
        // last column
        if (I = ColIndex) and (NewSize < OldSize) then
        begin
          // we add a new column before the last one
          Dataset.Schema.Add(FixedColumnName(Dataset.Schema.Count, Size) +
            '=' + IntToStr(Size));
          TotalSize += Size;
        end;
        // last column : we force to remaining size
        Size := MaxSize - TotalSize;
        if Size > 0 then
          Dataset.Schema.Add(FixedColumnName(Dataset.Schema.Count, Size) +
            '=' + IntToStr(Size));
      end
      else
      begin
        // normal columns
        if Size > 0 then
          Dataset.Schema.Add(FixedColumnName(Dataset.Schema.Count, Size) +
            '=' + IntToStr(Size));
      end;
      TotalSize += Size;
    end;
  finally
    PrevSchema.Free;
    DisplayDataset;
  end;
end;

//-----------------------------------------------------------------------------
//  Opens the dataset and display the import grid
//-----------------------------------------------------------------------------
procedure TFormImport.DisplayDataset;

var
  F: integer;

begin
  if (SourceDataSet = nil) or ((SourceDataset is TZReadOnlyQuery) and
    not ImportDb.Connected) then
  begin
    GridImport.Visible := False;
    DataSourceImport.Enabled := False;
    SetStatus(ClassName, 'ImportSourceNotSpecified', []);
    exit;
  end;

  DataSourceImport.DataSet := SourceDataSet;
  SourceDataSet.Active := True;

  // set an event to convert the character set at display
  for F := 0 to SourceDataSet.FieldCount - 1 do
    SourceDataSet.Fields[F].OnGetText := @StringOnGetText;

  DataSourceImport.Enabled := True;

  GridImport.Visible := True;
  MaintainRightFiller;
  AdjustColWidths;

  RecordCount := SourceDataSet.RecordCount - EditNbLinesToSkipAtBegin.Value -
    EditNbLinesToSkipAtEnd.Value;
  if RecordCount < 1 then
  begin
    GridImport.Visible := False;
    DataSourceImport.Enabled := False;
    SetStatus(ClassName, 'NoRecordToImport',
      [SourceDataSet.RecordCount, EditNbLinesToSkipAtBegin.Value +
      EditNbLinesToSkipAtEnd.Value]);
    exit;
  end;

  DimPanelGrids;
  SetStatus(ClassName, 'RecordToImport', [RecordCount]);
end;

//-----------------------------------------------------------------------------
//  Returns the delimiter choosen in the ComboBox
//-----------------------------------------------------------------------------
function TFormImport.SelectedDelimiter: char;

var
  Str: string;

begin
  Str := EditFieldSeparator.ItemIndexCode;
  if Str = '' then
    Result := chr(0)
  else
    Result := Str[1];
end;

//-----------------------------------------------------------------------------
//  Filter for delimited or fixed files, to skip lines at begin or at end
//-----------------------------------------------------------------------------
procedure TFormImport.FilterSourceDataset(Dataset: TDataset; var Accept: boolean);

begin
  if Editfieldnames1stline.Checked then
    Accept := (Dataset.RecNo = 1) or (Dataset.RecNo > 1 + EditNbLinesToSkipAtBegin.Value)
  else
    Accept := Dataset.RecNo > EditNbLinesToSkipAtBegin.Value;

  Accept := Accept and (Dataset.RecNo <= Dataset.RecordCount -
    EditNbLinesToSkipAtEnd.Value);
end;

//-----------------------------------------------------------------------------
//  Display the import grid
//-----------------------------------------------------------------------------

procedure TFormImport.DisplayImportGrid;

begin
  SetStatus(ClassName, 'DisplayImportGrid', []);
  DataSourceImport.Enabled := False;
  GridImport.Visible := False;

  if not Initialized then
    exit;

  if SourceDataSet <> nil then
  begin
    SourceDataSet.Active := False;
    SourceDataSet.Free;
  end;

  case RadioGroupImportType.ItemIndex of
    ImportType_Unknown: exit;

    ImportType_FileDelimited:
    begin
      SourceDataSet := TDelimitedColumnsDataSet.Create(Self);
    end;
    ImportType_FileFixed:
    begin
      SourceDataSet := TFixedColumnsDataSet.Create(Self);
    end;
    ImportType_SqlQuery:
    begin
      SourceDataSet := TZReadOnlyQuery.Create(Self);
    end;
  end;

  SourceDataset.FieldDefs.Clear;
  if SourceDataSet is TFileDataSet then
  begin
    if not FileExists(EditImportFileName.FileName) then
      exit;
    // fixed or SDF
    TFileDataSet(SourceDataSet).FileName := EditImportFileName.FileName;
    TFileDataSet(SourceDataSet).ReadOnly := True;
    if SourceDataSet is TDelimitedColumnsDataSet then
    begin
      TDelimitedColumnsDataSet(SourceDataSet).Delimiter := SelectedDelimiter;
      TDelimitedColumnsDataSet(SourceDataSet).FirstLineAsSchema :=
        EditFieldNames1stLine.Checked;
      GridImport.ParentFont := True;
    end
    else
    begin
      GridImport.Font.Name := 'courier new';
      CreateFixedFields(TFixedColumnsDataSet(SourceDataSet));
      // to prevent garbage characters ???
      ChangeFixedFieldSize(TFixedColumnsDataSet(SourceDataSet), -1, 0);
    end;
    if (EditNbLinesToSkipAtBegin.Value > 0) or (EditNbLinesToSkipAtEnd.Value > 0)then
    begin
      SourceDataSet.OnFilterRecord := @FilterSourceDataset;
      SourceDataSet.Filtered := True;
    end
    else
      SourceDataSet.Filtered := False;
  end
  else
  begin
    // not file, Db
    GridImport.ParentFont := True;
    ConnectSqlQuery;
    SourceDataSet.Filtered := False;
  end;
  // for the filter
  SourceDataSet.Active := true;
  SourceDataSet.Refresh;
  DisplayDataSet;
  if EditFieldNames1stLine.Visible and not EditFieldNames1stLine.Checked then
    DisplayFieldNumbers;
end;

procedure TFormImport.Connectsqlquery;

begin
  ImportDb.Connected := False;
  SourceDataSet.Active := False;

  if (EditProtocol.ItemIndex < 0) or (EditHostName.Text = '') then
    exit;

  try
    ImportDb.Protocol := EditProtocol.Text;
    ImportDb.HostName := EditHostName.Text;
    ImportDb.Port := EditPort.Value;
    ImportDb.Database := EditDatabase.Text;
    ImportDb.User := EditUsername.Text;
    ImportDb.Password := EditPassword.Text;
    ImportDb.Connected := True;
  except
    On e: Exception do
    begin
      ImportDb.Connected := False;
      SetStatus('TFormIdentification', 'UnableToConnect',
        [EditHostName.Text, EditUsername.Text, e.message]);
      exit;
    end;
  end;

  try
    TZReadOnlyQuery(SourceDataSet).Connection := ImportDb;
    TZReadOnlyQuery(SourceDataSet).Sql.Clear;
    TZReadOnlyQuery(SourceDataSet).Sql.Add(EditSqlQuery.Text);
    TZReadOnlyQuery(SourceDataSet).Active := True;
  except
    On e: Exception do
    begin
      ImportDb.Connected := False;
      SetStatus('DataModule', 'SqlError', [EditSqlQuery.Text, e.message]);
    end;
  end;
end;

procedure TFormImport.BtnConnectClick(Sender: TObject);

begin
  ConnectSqlQuery;
  DisplayImportGrid;
  BtnConnect.Enabled := False;
end;

procedure TFormImport.Btnimportclick(Sender: TObject);
begin
  Import;
end;

procedure TFormImport.EditImportFileNameChange(Sender: TObject);

begin
  ParamChange(Sender);
end;

procedure TFormImport.EditParamsFileNameChange(Sender: TObject);

begin
  ReadParams;
  if Initialized then
    DisplayImportGrid;
  InifileParam.WriteString('FormImports', 'ImportParams', EditParamsFileName.FileName);
end;

procedure TFormImport.Formkeydown(Sender: TObject; var Key: word; Shift: Tshiftstate);

begin
  if (Key = VK_ESCAPE) and ImportInProgress then
  begin
    if ConfirmationMessage('StopImportProcess', [], HelpKeyword) = mrYes then
    begin
      StopImportProcess := True;
    end;
    Key := 0;
    exit;
  end;
end;

procedure TFormImport.FormShow(Sender: TObject);
begin
  PanelTop.Enabled := not Chained;
  BtnImport.Visible := not Chained;
end;

procedure TFormImport.Griddestinationcolrowmoved(Sender: TObject;
  Iscolumn: boolean; Sindex, Tindex: integer);
begin
  MaintainRightFiller;
  SizeGridImportAsDestination;
end;

procedure TFormImport.GridDestinationDblClick(Sender: TObject);
begin
  GridDestination.AutoAdjustColumns;
  SizeGridImportAsDestination;
end;

//------------------------------------------------------------------------------------
//  Click Grid Header to define a constant value for the field
//------------------------------------------------------------------------------------
procedure TFormImport.Griddestinationheaderclick(Sender: TObject;
  Iscolumn: boolean; Index: integer);

var
  Rep, ExRep: string;
  FieldInfo: TFieldInfo;

begin
  assert(isColumn);
  FieldInfo := TFieldInfo(GridDestination.Objects[Index, 0]);
  if FieldInfo <> nil then
  begin
    Rep := FieldInfo.ConstantValue;
    ExRep := Rep;
    if InputQuery(Format(TranslateText(ClassName, 'EnterAConstantValue'),
      [GridDestination.Cells[Index, 0]]), TranslateText(ClassName,
      'ConstantValue'), Rep) then
    begin
      if Rep <> ExRep then
      begin
        FieldInfo.ConstantValue := Rep;
        GridDestination.Cells[Index, 0] :=
          NameDestinationField(ImportData.ItemName, FieldInfo);
        GridDestination.AutoAdjustColumns;
        SizeGridImportAsDestination;
        Tag := 1;
      end;
    end;
  end;
end;

procedure TFormImport.SizeGridImportAsDestination;

var
  i: integer;

begin
  for i := 0 to GridImport.Columns.Count - 1 do
    if i < GridDestination.ColCount then
      GridImport.Columns[I].Width := GridDestination.ColWidths[I];
  DimPanelGrids;
end;

procedure TFormImport.Griddestinationmouseup(Sender: TObject;
  Button: Tmousebutton; Shift: Tshiftstate; X, Y: integer);

begin
  SizeGridImportAsDestination;
end;

// -----------------------------------------------------------------------
// Size Destination as Import
// -----------------------------------------------------------------------
procedure TFormImport.GridImportColumnSized(Sender: TObject);

var
  i: integer;

begin
  for i := 0 to GridDestination.ColCount - 1 do
    if i < GridImport.Columns.Count then
      GridDestination.ColWidths[I] := GridImport.Columns[I].Width;
  DimPanelGrids;
end;

// -----------------------------------------------------------------------
// Autosize import grid, and destination grid like import grid
// -----------------------------------------------------------------------
procedure TFormImport.Gridimportdblclick(Sender: TObject);
begin
  GridImport.AutoAdjustColumns;
  GridImportColumnSized(Sender);
end;

procedure TFormImport.GridImportTitleClick(Column: Tcolumn);

var
  Rep: string;
  ColIndex, NewSize: integer;

begin
  if not (SourceDataset is TFixedColumnsDataSet) then
    exit;
  ColIndex := Column.index;
  Rep := IntToStr(SourceDataSet.Fields[ColIndex].Size);
  if not InputQuery(TranslateText(ClassName, 'DefineCharNumber'),
    NumberedColumnName(ColIndex), Rep) then
    exit;
  NewSize := strtointdef(Rep, -1);
  if NewSize < 0 then
  begin
    ErrorMessage('InvalidNumberOfChars', [Rep], '');
    exit;
  end;

  if NewSize <> SourceDataSet.Fields[ColIndex].Size then
  begin
    ChangeFixedFieldSize(TFixedColumnsDataSet(SourceDataSet), ColIndex, NewSize);
    Tag := 1; // ParamChange(nil);
  end;
end;

procedure TFormImport.ParamChange(Sender: TObject);

begin
  Tag := 1;
  if Initialized then
  begin
    try
      DisplayImportGrid;
    except
      // no error reported
    end;
  end;
end;

procedure TFormImport.FormActivate(Sender: TObject);

begin
  if not Initialized then
  begin
    Caption := TranslateText(ClassName + '.' + ImportData.ItemName,
      'Caption', 'Importing ' + ImportData.ItemNamePlural);
    Initialized := True;
  end;
end;

procedure TFormImport.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  Initialized := False;
  if SourceDataset <> nil then
  begin
    SourceDataSet.Close;
    SourceDataSet.Free;
    SourceDataSet := nil;
  end;
end;

procedure TFormImport.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  if ImportInProgress then
  begin
    CanClose := False;
    if ConfirmationMessage('StopImportProcess', [], HelpKeyWord) = mrYes then
      StopImportProcess := True;
  end
  else
  begin
    if Tag = 1 then
      case ConfirmationMessage('SaveImportParameters', [], HelpKeyWord) of
        mrYes: BtnSaveParamsFileClick(Sender);
        mrCancel: CanClose := False;
        mrNo: CanClose := True;
      end
    else
      CanClose := True;
  end;
end;

//------------------------------------------------------------------------
//  Create the form and the Memory Dataset
//------------------------------------------------------------------------
procedure TFormImport.FormCreate(Sender: TObject);

begin
  Initialized := False;
  SourceDataSet := nil;

  // fill charsets
  EditCharSet.Clear;
  GetSupportedEncodings(EditCharSet.Items);
  // 1st item should be empty and removed
  // 2nd item should be UTF-8 and will be selected by default
  if EditCharSet.Items[0] = '' then
    EditCharSet.Delete(0);

  // fill field separators
  Editfieldseparator.Items.Clear;
  Editfieldseparator.AddItem(';', ';');
  Editfieldseparator.AddItem(',', ',');
  Editfieldseparator.AddItem('|', '|');
  Editfieldseparator.AddItem('<TAB>', chr(9));

  HelpKeyword := ImportData.HelpPage;
  DestinationTable := nil;
  EditParamsFileName.InitialDir := DIR_IMPORTS;
  EditParamsfilename.Enabled := ImportData.ParamFileName <> '';
  Btnimport.Enabled := False;
end;

//------------------------------------------------------------------------
//  When the Import type is changed
//------------------------------------------------------------------------
procedure TFormImport.RadioGroupImportTypeChange(Sender: TObject);

begin
  PanelSqlParams.Visible := RadioGroupImportType.ItemIndex = ImportType_SqlQuery;
  PanelFileParams.Visible := RadioGroupImportType.ItemIndex in
    [ImportType_FileDelimited, ImportType_FileFixed];

  EditFieldSeparator.Visible :=
    RadioGroupImportType.ItemIndex = ImportType_FileDelimited;
  EditFieldNames1stLine.Visible :=
    RadioGroupImportType.ItemIndex = ImportType_FileDelimited;

  if RadioGroupImportType.ItemIndex = ImportType_SqlQuery then
  begin
    if BtnConnect.Enabled then
      ConnectSqlQuery;
  end
  else
  begin
    BtnConnect.Enabled := False;
    ImportDb.Connected := False;
  end;
  ParamChange(Sender);
end;

//------------------------------------------------------------------------
//  To convert the charset when displayed
//------------------------------------------------------------------------
procedure TFormImport.StringOnGetText(Sender: TField; var aText: string;
  DisplayText: boolean);

begin
  if EditCharSet.Text = EncodingUTF8 then
    // no conversion
    aText := Sender.AsString
  else
    aText := ConvertEncoding(Sender.AsString, EditCharSet.Text, EncodingUTF8);
end;

//------------------------------------------------------------------------
//  Message when import is completed
//------------------------------------------------------------------------
procedure TFormImport.ImportMessage(const aImportData: TImportData);

begin
  if aImportData.LinesWritten = 0 then
    InformationMessage('ImportedNone', [aImportData.ItemNameSingular])
  else if aImportData.LinesWritten = 1 then
    InformationMessage('ImportSuccessful', [1, aImportData.ItemNameSingular])
  else
    InformationMessage('ImportSuccessful', [ImportData.LinesWritten,
      aImportData.ItemNamePlural]);
end;

//------------------------------------------------------------------------
//  Generic call to import form
//------------------------------------------------------------------------
class function TFormImport.Launch2(const aChained : boolean; const aParamFileName: TFileName): boolean;

begin
  ImportData.ParamFileName := aParamFileName;
  if FormImport <> nil then
  begin
    // free form used previously for another item
    FormImport.Free;
    FormImport := nil;
  end;
  Application.CreateForm(TFormImport, FormImport);
  if aParamFileName = '' then
    FormImport.InitParams
  else
    FormImport.Editparamsfilename.FileName := aParamFileName;
  FormImport.Chained := aChained;
  if aChained then
  begin
    FormImport.Show;
    FormImport.Import;
    FormImport.Close;
  end
  else
    Result := FormImport.ShowModal = mrOk;
end;

//------------------------------------------------------------------------
//  Generic call to import form
//------------------------------------------------------------------------
class function TFormImport.Launch( const aChained : boolean;
  const aDefinitionProc: TImportDefinitionProc;
  const aParamFileName: TFileName ): boolean;

begin
  Assert(aDefinitionProc <> nil);
  ImportData := TImportData.Create;
  aDefinitionProc(ImportData);
  Result := Launch2(aChained, aParamFileName);
end;


//------------------------------------------------------------------------
//  To translate when language is changed by F4
//------------------------------------------------------------------------
procedure TFormImport.Translate;

var
  I: integer;
  FieldInfo: TFieldInfo;

begin
  inherited Translate;
  EditParamsFileName.Filter := TranslateText('General', 'InifilesFilter');
  ImportData.ItemNameSingular :=
    TranslateText('TForm' + ImportData.ItemName, 'ItemNameSingular',
    ImportData.ItemName);
  ImportData.ItemNamePlural :=
    TranslateText('TForm' + ImportData.ItemName, 'ItemNamePlural',
    ImportData.ItemNameSingular);

  Caption := TranslateMessage(ClassName, 'Caption', [ImportData.ItemNamePlural]);
  // translate column headers
  for I := 0 to GridDestination.ColCount - 1 do
  begin
    FieldInfo := TFieldInfo(GridDestination.Objects[I, 0]);
    GridDestination.Cells[I, 0] := NameDestinationField(ImportData.ItemName, FieldInfo);
  end;

  // translate 2nd line for fixed formats, or for delimited format without field names
  if Assigned(SourceDataset) then
  begin
    if SourceDataSet is TFixedColumnsDataSet then
    begin
      for i := 0 to SourceDataset.FieldCount - 1 do
        SourceDataset.Fields[i].DisplayLabel :=
          FixedColumnName(I, SourceDataset.Fields[i].Size);
    end;
    if (SourceDataSet is TDelimitedColumnsDataSet) and not
      EditFieldNames1stLine.Checked then
      DisplayFieldNumbers;
  end;
  DisplayStatus(StatusSection, StatusMessage, StatusArgs);
end;

end.
