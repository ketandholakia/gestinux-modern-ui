//**********************************************************//
//    Copyright (c) 2010-2021 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit GDatabase;

{$mode objfpc}{$H+}

interface

uses
  gedit, Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics,
  Dialogs, ExtCtrls, Buttons, ComCtrls, StdCtrls, inifiles, GDbConnection,
  GSpinEdit, GCheckBox, GComboBox, GForm, GButton, GEditbutton, GDatabases,
  GPageControl, GPanel, GFileEdit, GLabel, GName;

type
  TCheckAfterConnect = (NeverCheck, AlwaysCheck, VersionCheck);
  TProcCheckDatabase = procedure(const aParent: TGForm;
    const aCheckAfterConnect: TCheckAfterConnect);

  { TFormDatabase }

  TFormDatabase = class(TGForm)
    BtnHelp: TGButton;
    BtnConnect: TGButton;
    BtnSaveParameters: TGButton;
    BtnDelete: TGButton;
    EditCheck: TGCheckBox;
    EditDatabase: TGEditButton;
    EditHostName: TGEdit;
    EditParametersName: TGComboBox;
    EditPort: TGSpinEdit;
    EditProtocol: TGComboBox;
    EditSslCa: TGFileEdit;
    EditSslCert: TGFileEdit;
    EditSslKey: TGFileEdit;
    EditUseSSL: TGCheckBox;
    EditDriver: TGFileEdit;
    // MemoAdditional must be a TMemo, not a TGMemo
    // because it is filled in english and LTR (parameter=value)
    MemoAdditional: TMemo;
    PanelAdditional: TGPanel;
    PageControl: TGPageControl;
    PanelStandard: TGPanel;
    PanelSSL: TGPanel;
    LabelAdditionalInfo: TGLabel;
    PanelBottom: TGPanel;
    TabSheetAdditional: TTabSheet;
    TabSheetStandard: TTabSheet;
    TabSheetSsl: TTabSheet;
    procedure BtnDeleteClick(Sender: TObject);
    procedure BtnConnectClick(Sender: TObject);
    procedure Btnhelpclick(Sender: TObject);
    procedure BtnSaveParametersClick(Sender: TObject);
    procedure EditProtocolChange(Sender: TObject);
    procedure EditDatabaseButtonClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure EditServerParamChange(Sender: TObject);
    procedure EditParametersNameChange(Sender: TObject);
    procedure EditUseSSLChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    function ConfirmWriteParameters: boolean;
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
    procedure FormShow(Sender: TObject);
  private
    procedure ClearParameters;
    procedure ConnectToServer(const aDb: TGDbConnection);
    procedure LoadParameterNames;
    procedure ReadParameters(const aInifile: Tinifile; const aConnectname: string);
    procedure SaveParameters;
    procedure WriteParameters(const aInifile: Tinifile; const aConnectname: string);
    class function Launch: word;
  public
    // When a valid database is connected
    Connection: TGDbConnection;
    ValidParam: boolean;
    // callback function to be set from application
    ProcCheckDatabase: TProcCheckDatabase;
    class function ConfigurationLabel(const aDatabaseName, aHostName: string ): string;
    procedure Translate; override;
    procedure TryConnectDatabase(const aDb: TGDbConnection; const aDatabaseName: string; const aCheckAfterConnect: TCheckAfterConnect);
  end;

var
  FormDatabase: TFormDatabase;

implementation

uses
  GTranslationsBase,
  GCommon,
  GDbConnectionBase,
  GDbIdentification,
  GSplash;

{$R *.lfm}

const
  SectionAdditional = '+';

procedure TFormDatabase.SaveParameters;

var
  NewConfigName, DefaultConfigName: string;
  I: integer;
  Line, Key: string;

begin
  if EditUseSSL.Checked then
  begin
    if EncodeProtocol(EditProtocol.Text) <> DBMS_MySql then
      AbortMessage('SslNotSupportedForProtocol', [EditProtocol.Text]);
    // Check SSL parameters
    if not FileExists(EditSslCa.FileName) then
    begin
      PageControl.ActivePage := TabSheetSsl;
      AbortMessage('SslFileNotFound', [EditSslCa.FileName]);
    end;
    if not FileExists(EditSslCert.FileName) then
    begin
      PageControl.ActivePage := TabSheetSsl;
      AbortMessage('SslFileNotFound', [EditSslCert.FileName]);
    end;
    if not FileExists(EditSslKey.FileName) then
    begin
      PageControl.ActivePage := TabSheetSsl;
      AbortMessage('SslFileNotFound', [EditSslKey.FileName]);
    end;
  end;

  if (EditDriver.FileName <> '') and not FileExists(EditDriver.FileName) then
  begin
    PageControl.ActivePage := TabSheetAdditional;
    AbortMessage('InvalidDriverFileName', [EditDriver.FileName]);
  end;

  for I := 0 to MemoAdditional.Lines.Count - 1 do
  begin
    Line := trim(MemoAdditional.Lines[I]);
    if Line <> '' then
    begin
      Key := MemoAdditional.Lines.Names[I];
      if (Key = '') or (copy(Key, 1, 9) = 'MYSQL_SSL') then
      begin
        PageControl.ActivePage := TabSheetAdditional;
        AbortMessage('InvalidAdditionalParameter', [Line]);
      end;
    end;
  end;
  if Trim(EditParametersName.Text) = '' then
    DefaultConfigName := TranslateMessage(ClassName, 'DefaultConfigName',
      [EditDatabase.Text, EditHostName.Text])
  else
    DefaultConfigName := EditParametersName.Text;
  NewConfigName := TFormName.InputName(ClassName, 'EnterParametersName',
    'ConnectionName', DefaultConfigName);
  if NewConfigName <> EditParametersName.Text then
  begin
    if EditParametersName.IndexOf(NewConfigName) >= 0 then
    begin
      if ConfirmationMessage('ConfirmReplacingParameters', [], HelpKeyword) <> mrYes then
        exit;
    end
    else
    begin
      EditParametersName.Add(NewConfigName);
      EditParametersName.Enabled := EditParametersName.Items.Count > 1;
    end;
  end;
  WriteParameters(IniFileParam, NewConfigName);
  EditParametersName.Text := NewConfigName;
end;

procedure TFormDatabase.BtnSaveParametersClick(Sender: TObject);
begin
  SaveParameters;
end;

procedure TFormDatabase.EditProtocolChange(Sender: TObject);

begin
  TabSheetSSL.TabVisible := EncodeProtocol(EditProtocol.Text) = DBMS_MySql;
  if not TabSheetSSL.TabVisible then
    EditUseSsl.Checked := False;
  PageControl.Update;
  EditServerParamChange(Sender);
end;

//----------------------------------------------------------------------------
//  Select a database on the server or create a new one
//----------------------------------------------------------------------------
procedure TFormDatabase.EditDatabaseButtonClick(Sender: TObject);
var
  PreviousDatabase : string;
begin
  ConnectToServer(Connection);
  if not Connection.Connected then
    exit;
  if FormDatabases = nil then
    Application.CreateForm(TFormDatabases, FormDatabases);
  PreviousDatabase := EditDatabase.Text;
  FormDatabases.FillDatabaseList;
  if FormDatabases.ShowModal = mrOk then
  begin
    EditDatabase.Text := FormDatabases.ListBoxDatabases.Items[FormDatabases.ListBoxDatabases.ItemIndex];
    if EditDatabase.Text <> PreviousDatabase then
      EditParametersName.Clear;
  end;
end;

procedure TFormDatabase.EditChange(Sender: TObject);
begin
  Tag := 1;
end;

procedure TFormDatabase.EditServerParamChange(Sender: TObject);
begin
  Tag := 1;
  if Connection <> nil then
    Connection.Connected := False;
end;

procedure TFormDatabase.EditParametersNameChange(Sender: TObject);

begin
  if not ConfirmWriteParameters then
    exit;
  ReadParameters(IniFileParam, EditParametersName.Text);
  Tag := 0;
end;

procedure TFormDatabase.EditUseSSLChange(Sender: TObject);

begin
  EditSslCa.Enabled := EditUseSSL.Checked;
  EditSslCert.Enabled := EditUseSSL.Checked;
  EditSslKey.Enabled := EditUseSSL.Checked;
  EditChange(Sender);
end;

//-----------------------------------------------------------------------------
// After connexion when modified parameters are not saved
//-----------------------------------------------------------------------------
function TFormDatabase.ConfirmWriteParameters: boolean;

begin
  if Tag = 1 then
  begin
    case ConfirmationMessage('ConfirmSaveParameters', [], HelpKeyword) of
      mrYes:
      begin
        SaveParameters;
        Tag := 0;
        Result := True;
      end;
      mrNo:
      begin
        Tag := 0;
        Result := True;
      end;
      else
        Result := False;
    end;
  end
  else
    Result := True;
end;

//----------------------------------------------------------------------------
// dropped inifile(s) containing connection data
// Every [Connect ...] section contained in input file(s) is added
// to ParameterFile.
// The first [Connect ...] section is made active.
//----------------------------------------------------------------------------
procedure TFormDatabase.FormDropFiles(Sender: TObject;
  const FileNames: array of string);

var
  i, j, k: integer;
  IniFile: TIniFile;
  Sections, Section: TStringList;
  Value, FirstConnectName: string;

begin
  FirstConnectName := '';
  Sections := TStringList.Create;
  Section := TStringList.Create;
  try
    for i := 0 to length(FileNames) - 1 do
    begin
      // for each file dropped
      IniFile := TIniFile.Create(Filenames[i]);
      try
        IniFile.ReadSections(Sections);
        for j := 0 to Sections.Count - 1 do
        begin
          // for each section of the inifile droppped
          if copy(Sections[j], 1, Length(ConnectPrefix)) = ConnectPrefix then
          begin
            if FirstConnectName = '' then
              FirstConnectName :=
                copy(Sections[j], Length(ConnectPrefix) + 1,
                length(Sections[j]) - Length(ConnectPrefix));
            IniFile.ReadSection(Sections[j], Section);
            for k := 0 to Section.Count - 1 do
            begin
              Value := IniFile.ReadString(Sections[j], Section[k], '');
              if Value <> '' then
                IniFileParam.WriteString(Sections[j], Section[k], Value);
            end;
          end;
        end;
      finally
        IniFile.Free;
      end;
    end; // for
  finally
    Section.Free;
    Sections.Free;
  end;
  SetCurrentConfiguration(FirstConnectName);
  LoadParameterNames;
end;

//----------------------------------------------------------------------------
//  Open on the first tab
//----------------------------------------------------------------------------
procedure TFormDatabase.FormShow(Sender: TObject);

begin
  PageControl.ActivePageIndex := 0;
  Screen.Cursor := crDefault;
  EditParametersName.Enabled := EditParametersName.Items.Count > 0;
end;

//----------------------------------------------------------------------------
//  Can we close the window
//----------------------------------------------------------------------------
procedure TFormDatabase.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := ConfirmWriteParameters;
end;

//----------------------------------------------------------------------------
// Connect to the server with no database selected
//----------------------------------------------------------------------------
procedure TFormDatabase.ConnectToServer(const aDb: TGDbConnection);
var
  Section: string;
begin
  Assert(Connection <> nil);
  Section := 'Server ' + EditHostName.Text;
  TFormIdentification.Init(Section, '', EditHostName.Text );
  if FormIdentification.ShowModal <> mrOk then
    abort;
  TryConnectDatabase(aDb, '', NeverCheck);
end;

class function TFormDatabase.ConfigurationLabel ( const aDatabaseName, aHostName : string ):string;

begin
  result := Format(TranslateText(ClassName, 'ConfigName', aDatabaseName + ' on ' + aHostName), [aDatabaseName, aHostName]);
end;

//----------------------------------------------------------------------------
//  Connect button clicked
//----------------------------------------------------------------------------
procedure TFormDatabase.BtnConnectClick(Sender: TObject);

var
  Existing: boolean;
  DatabaseList: TStringList;
begin
  ModalResult := mrNone;
  if trim(EditDatabase.Text) = '' then
    AbortMessage('DatabaseNameRequired', []);
  TFormIdentification.Init(ConfigurationSection(EditParametersName.Text), EditDatabase.Text, EditHostName.Text);
  if FormIdentification.ShowModal <> mrOk then
    abort;
  TryConnectDatabase(Connection, EditDatabase.Text, NeverCheck);
  if Assigned(ProcCheckDatabase) then
    if EditCheck.Checked then
      ProcCheckDatabase(Self, AlwaysCheck)
    else
      ProcCheckDatabase(Self, VersionCheck);
  if EditParametersName.Text = '' then
    EditParametersName.Text := ConfigurationLabel ( EditDatabase.Text, EditHostName.Text );
  ConfirmWriteParameters;
  SetCurrentConfiguration(EditParametersName.Text);
  ModalResult := mrOk;
end;

procedure TFormDatabase.ClearParameters;
begin
  EditParametersName.Enabled := False;
  EditProtocol.ItemIndex := -1;
  EditHostName.Clear;
  EditPort.Clear;
  EditDatabase.Clear;
  EditCheck.Clear;
end;

procedure TFormDatabase.Btnhelpclick(Sender: TObject);
begin
  DisplayHelp(HelpKeyWord);
end;

procedure TFormDatabase.BtnDeleteClick(Sender: TObject);

var
  ItemIndex: integer;

begin
  ItemIndex := EditParametersName.ItemIndex;
  Assert(ItemIndex >= 0);
  if ConfirmationMessage('ConfirmDeleteParameters', [], HelpKeyword) <> mrYes then
    exit;
  IniFileParam.EraseSection(ConfigurationSection(EditParametersName.Text));
  EditParametersName.Delete(EditParametersName.ItemIndex);
  if ItemIndex < EditParametersName.Items.Count then
    // next item if not last one
    EditParametersName.ItemIndex := ItemIndex
  else
    // previous item if not first one, no item selected else
    EditParametersName.ItemIndex := ItemIndex - 1;
  if EditParametersName.ItemIndex < 0 then
    ClearParameters
  else
    ReadParameters(InifileParam, EditParametersName.Text);
  Tag := 0;
end;

procedure TFormDatabase.ReadParameters(const aInifile: Tinifile; const aConnectname: string);

var
  Section, AdditionalSection, Key: string;
  Protocol_param: string;
  P : TDBMSType;
  Additional: TStringList;
  I: integer;
begin
  Section := ConfigurationSection(aConnectname);
  AdditionalSection := Section + SectionAdditional;
  Protocol_param := aInifile.ReadString(Section, 'Protocol', '');
  P := EncodeProtocolFromZeos(Protocol_param);
  if P = DBMS_Unsupported then
    P := DBMS_MySql;
  EditProtocol.ItemIndex := EditProtocol.IndexOf(DecodeProtocol(P));
  EditHostName.Text := aInifile.ReadString(Section, 'Hostname', EditHostName.Text);
  EditPort.Value := aInifile.ReadInteger(Section, 'Port', EditPort.Value);
  EditDatabase.Text := aInifile.ReadString(Section, 'Database', Application.Title);
  // Identification
  TFormIdentification.Init(Section, EditDatabase.Text, EditHostName.Text );
  // SSL
  EditUseSSL.Checked := aInifile.ReadBool(Section, 'Use SSL', False);
  EditUseSSLChange(nil);
  EditSslCa.FileName := aInifile.ReadString(Section, 'MYSQL_SSL_CA', '');
  EditSslCert.FileName := aInifile.ReadString(Section, 'MYSQL_SSL_CERT', '');
  EditSslKey.FileName := aInifile.ReadString(Section, 'MYSQL_SSL_KEY', '');
  // additional parameters
  EditDriver.FileName := aInifile.ReadString(Section, 'LibraryLocation', '');
  Additional := TStringList.Create;
  try
    aInifile.ReadSection(AdditionalSection, Additional);
    MemoAdditional.Lines.Clear;
    for i := 0 to Additional.Count - 1 do
    begin
      Key := Additional[I];
      MemoAdditional.Lines.Add(Key + '=' + aInifile.ReadString(
        AdditionalSection, Key, ''));
    end;
  finally
    Additional.Free;
  end;
  Tag := 0;
end;

procedure TFormDatabase.WriteParameters(const aInifile: Tinifile;
  const aConnectname: string);

var
  Section, AdditionalSection, Line, Key: string;
  I: integer;

begin
  Section := ConfigurationSection(aConnectname);
  AdditionalSection := Section + SectionAdditional;
  // Protocol is saved as Zeos convention
  aInifile.WriteString(Section, 'Protocol', DecodeProtocolToZeos(EncodeProtocol(EditProtocol.Text)));
  aInifile.WriteString(Section, 'Database', EditDatabase.Text);
  aInifile.WriteString(Section, 'Hostname', EditHostName.Text);
  aInifile.WriteInteger(Section, 'Port', EditPort.Value);
  aInifile.WriteBool(Section, 'Use SSL', EditUseSSL.Checked);

  // SSL
  if EditSslCa.FileName = '' then
    aInifile.DeleteKey(Section, 'MYSQL_SSL_CA')
  else
    aInifile.WriteString(Section, 'MYSQL_SSL_CA', EditSslCa.FileName);
  if EditSslCert.FileName = '' then
    aInifile.DeleteKey(Section, 'MYSQL_SSL_CERT')
  else
    aInifile.WriteString(Section, 'MYSQL_SSL_CERT', EditSslCert.FileName);
  if EditSslKey.FileName = '' then
    aInifile.DeleteKey(Section, 'MYSQL_SSL_KEY')
  else
    aInifile.WriteString(Section, 'MYSQL_SSL_KEY', EditSslKey.FileName);

  if EditDriver.FileName <> '' then
    aInifile.WriteString(Section, 'LibraryLocation', EditDriver.Filename)
  else
    aInifile.DeleteKey(Section, 'LibraryLocation');

  if MemoAdditional.Lines.Count > 0 then
  begin
    // free additional parameters
    for I := 0 to MemoAdditional.Lines.Count - 1 do
    begin
      Line := trim(MemoAdditional.Lines[I]);
      if Line <> '' then
      begin
        Key := MemoAdditional.Lines.Names[I];
        aInifile.WriteString(AdditionalSection, Key, MemoAdditional.Lines.Values[Key]);
      end;
    end;
  end
  else
    aInifile.EraseSection(AdditionalSection);
  aInifile.UpdateFile;
  Tag := 0;
end;

procedure TFormDatabase.Translate;
begin
  inherited;
  EditSslCa.Filter := TranslateText(ClassName, 'OpenSslFile.Filter',
    'pem files|*.pem|Certificates|All files|*.*');
  EditSslCert.Filter := EditSslCa.Filter;
  EditSslKey.Filter := EditSslCa.Filter;
end;

procedure TFormDatabase.LoadParameterNames;

var
  i: integer;
  CurrentConfigurationName: string;

begin
  ValidParam := False;
  // Read stored parameters starting with ConnectPrefix
  InifileParam.ReadSections(EditParametersName.Items);
  i := 0;
  while i <= EditParametersName.Count - 1 do
  begin
    CurrentConfigurationName := EditParametersName.Items[i];
    if copy(EditParametersName.Items[i], 1, Length(ConnectPrefix)) <> ConnectPrefix then
      EditParametersName.Delete(i)
    else
    begin
      EditParametersName.Items[i] :=
        copy(EditParametersName.Items[i], Length(ConnectPrefix) + 1,
        length(EditParametersName.Items[i]) - Length(ConnectPrefix));
      Inc(i);
    end;
  end;

  EditParametersName.Sorted := True;
  EditParametersName.Enabled := EditParametersName.Items.Count > 1;

  // current parameters
  if EditParametersName.Items.Count = 0 then
    EditParametersName.Clear
  else
  begin
    // get active parameters, first connect by default
    CurrentConfigurationName :=
      Copy(CurrentConfiguration, Length(ConnectPrefix) + 1,
      Length(CurrentConfiguration) - Length(ConnectPrefix) + 2);

    EditParametersName.ItemIndex :=
      EditParametersName.Items.IndexOf(CurrentConfigurationName);
    if EditParametersName.ItemIndex < 0 then
      // not found, take 1st connect
      EditParametersName.ItemIndex := 0;
    // read parameters
    ReadParameters(InifileParam, EditParametersName.Text);
    ValidParam := EditParametersName.Text <> '';
  end;
  Tag := 0;
end;

procedure TFormDatabase.FormCreate(Sender: TObject);
var
  Protocol : TDBMSType;
begin
  IsUtilForm := True;
  // make a list of available protocols
  EditProtocol.ClearItems;
  For Protocol := Low(TDBMSType) to High(TDBMSType) do
    if Protocol <> DBMS_Unsupported then
      EditProtocol.Add(DecodeProtocol(Protocol));
  LoadParameterNames;
  Translate;
end;

//------------------------------------------------------------------------------------
//  Try to connect to the database, and show a message and abort if not possible
//-----------------------------------------------------------------------------------
procedure TFormDatabase.TryConnectDatabase(const aDb: TGDbConnection;
  const aDatabaseName: string; const aCheckAfterConnect: TCheckAfterConnect);
var
  PreviousUser, PreviousPassword : string; P : string;
begin
  SplashShow(Self, ClassName, 'ConnectingToServer', [EditHostName.Text]);
  try
    if aDb.Connected then
      aDb.Connected := False;
    aDb.Protocol := DecodeProtocolToZeos(EncodeProtocol(EditProtocol.Text));
    P := aDb.Protocol;
    aDb.HostName := EditHostName.Text;
    aDb.Port := EditPort.Value;
    aDb.Properties.Clear;
    if EditUseSSL.Checked then
    begin
      // Add properties for SSL / MYSQL
      aDb.Properties.Add('MYSQL_SSL=TRUE');
      aDb.Properties.Add('MYSQL_SSL_CA=' + EditSslCa.FileName);
      aDb.Properties.Add('MYSQL_SSL_CERT=' + EditSslCert.FileName);
      aDb.Properties.Add('MYSQL_SSL_KEY=' + EditSslKey.FileName);
    end;
    // Additional parameters
    aDb.LibraryLocation := EditDriver.FileName;
    aDb.Properties.AddStrings(MemoAdditional.Lines);
    if aDatabaseName = '' then
    begin
      aDb.Database := aDb.NoDatabase;
    end
    else
    begin
      aDb.Database := aDatabaseName;
      SplashShow(Self, ClassName, 'ConnectingToDatabase', [aDb.Database, EditHostName.Text]);
    end;
    //TFormIdentification.Init(ConfigurationSection(EditParametersName.Text), aDb.Database, aDb.HostName);
    aDb.User := FormIdentification.EditUsername.Text;
    aDb.Password := FormIdentification.EditPassword.Text;
    try
      aDb.Connected := True;
    except
      On e: Exception do
      begin
        aDb.Connected := False;
        SplashClose;
        Screen.Cursor := crDefault;
        if aDatabaseName = '' then
          AbortMessage('UnableToConnect', [EditHostName.Text, aDb.User, e.message], 'UnableToConnect')
        else
          AbortMessage('UnableToConnectDatabase', [aDatabaseName, EditHostName.Text, aDb.User, e.message], 'UnableToConnect');
      end;
    end;
  finally
    SplashClose;
    Screen.Cursor := crDefault;
  end;
end;

//------------------------------------------------------------------------------------
//  Create if not existing and show form
//-----------------------------------------------------------------------------------
class function TFormDatabase.Launch: word;

begin
  if not Assigned(FormDatabase) then
    Application.CreateForm(TFormDatabase, FormDatabase);
  Result := FormDatabase.ShowModal;
end;


end.
