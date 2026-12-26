//**********************************************************//
//    Copyright (c) 2010-2017 Martin RODOT                  //
//                                                          //
// The source code of gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit GLanguages;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  FileUtil,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ComCtrls,
  GEdit,
  GComboBox,
  GButton,
  GForm,
  GPageControl,
  GCheckBox,
  GEditButton,
  GPanel,
  GFileEdit;

type

  { TFormLanguages }

  TFormLanguages = class(TGForm)
    BtnOk: TGButton;
    BtnCancel: TGButton;
    BtnHelp: TGButton;
    BtnTranslator_App: TGButton;
    BtnTranslator_Util: TGButton;
    EditLanguage: TGComboBox;
    EditLanguageFileName: TGFileEdit;
    EditLanguageFileName_util: TGFileEdit;
    EditLanguageRef: TGComboBox;
    EditTranslationMode: TGCheckBox;
    PanelTranslatorButtons: TGPanel;
    Panel_Util: TGPanel;
    Panel_App: TGPanel;
    PageControl1: TGPageControl;
    Panel1: TGPanel;
    PanelTranslatorEntry: TGPanel;
    PanelBottom: TGPanel;
    TabSheetSimple: TTabSheet;
    TabSheetTranslator: TTabSheet;
    procedure BtnHelpClick(Sender: TObject);
    procedure BtnOkClick(Sender: TObject);
    procedure BtnTranslator_AppClick(Sender: TObject);
    procedure BtnTranslator_UtilClick(Sender: TObject);
    procedure CheckEditLanguages;
    procedure EditLanguageChange(Sender: TObject);
    procedure EditLanguageFileNameChange(Sender: TObject);
    procedure EditTranslationModeChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    procedure CheckFileWritable(aFileName: TFileName);
    procedure Display;
    procedure ValidateLanguageFileName(const aFileName: TFileName;
      const Suffix: string);
  public
    Modified: boolean;
    procedure SetModified(const aState: boolean);
    procedure Translate; override;
    class procedure Launch;
  end;

var
  FormLanguages: TFormLanguages;

implementation

{$R *.lfm}

uses
  IniFiles,
  GTranslationsBase,
  GCommon,
  GTranslator,
  LazUTF8;

procedure TFormLanguages.BtnOkClick(Sender: TObject);

var
  RefLanguage, Code, LanguageName: string;
  Orientation : TLanguageOrientation;
  TranslationMode: boolean;

begin
  ModalResult := mrNone;

  if EditTranslationMode.Checked then
    CheckEditLanguages;

  // define ref language as main
  RefLanguage := GetLanguageSelected(EditLanguage.Items, EditLanguage.ItemIndex);
  TranslationMode := False;
  IniFileParam.WriteString('Language', 'Current', RefLanguage);
  if EditLanguageFileName.FileName = '' then
  begin
    IniFileParam.DeleteKey('Language', 'File');
    IniFileParam.DeleteKey('Language', 'File_util');
    NoLanguageFile;
  end
  else
  begin
    ReadLanguage(EditLanguageFileName.FileName, Code, LanguageName, Orientation );
    IniFileParam.WriteString('Language', 'File', EditLanguageFileName.FileName);
    IniFileParam.WriteString('Language', 'File_util', EditLanguageFileName_util.FileName);

    // define translation language as main
    if EditTranslationMode.Checked then
    begin
      SetReferenceLanguage(RefLanguage);
      SetLanguageFile(EditLanguageFileName.FileName, EditLanguageFileName_util.FileName, Code, Orientation );
      TranslationMode := True;
    end;
  end;

  IniFileParam.WriteBool('Language', 'Translation', TranslationMode);
  if not TranslationMode then
    SetLanguageCode(RefLanguage);

  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormLanguages.CheckFileWritable ( aFileName : TFileName );
var
  Inifile : TInifile;
begin
Inifile := TInifile.Create( aFileName );
try
  try
    Inifile.WriteBool('Test', 'Rw', TRUE);
    Inifile.UpdateFile;
    Inifile.DeleteKey('Test', 'Rw');
  except
    AbortMessage ( 'LanguageFileNotWritable', [], 'Translating' );
  end;
finally
  Inifile.Free;
end;
end;

procedure TFormLanguages.BtnTranslator_AppClick(Sender: TObject);
begin
  CheckEditLanguages;
  CheckFileWritable ( EditLanguageFileName.FileName );
  TFormTranslator.Launch(GetRefLanguageFile, EditLanguageFileName.FileName, '');
end;

procedure TFormLanguages.BtnTranslator_UtilClick(Sender: TObject);
begin
  CheckEditLanguages;
  CheckFileWritable ( EditLanguageFileName_util.FileName );
  TFormTranslator.Launch(GetRefLanguageFile_util,
    EditLanguageFileName_util.FileName, '');
end;

// ----------------------------------------------------------------------------
// Affichage de l'aide avec le bouton
// ----------------------------------------------------------------------------
procedure TFormLanguages.BtnHelpClick(Sender: TObject);

begin
  DisplayHelp(HelpKeyword);
end;

// ----------------------------------------------------------------------------
// Check if the language filename is valid
// ----------------------------------------------------------------------------
procedure TFormLanguages.ValidateLanguageFileName(const aFileName: TFileName;
  const Suffix: string);

var
  Code, MainCode, CountryCode: string;

begin
  if trim(aFileName) = '' then
    AbortMessage('EditLanguageFileRequired', []);
  if ExtractFileExt(aFileName) <> '.ini' then
    AbortMessage('InvalidTranslationFileExt', []);
  Code := ChangeFileExt(ExtractFileName(aFileName), '');
  MainCode := UTF8Copy(Code, 1, 2);
  CountryCode := UTF8Copy(Code, 4, 2);
  if (UTF8Length(Code) <> 5 + Length(Suffix)) or (UTF8Copy(Code, 3, 1) <> '_') or
    (UTF8LowerCase(MainCode) <> MainCode) or (UTF8UpperCase(CountryCode) <>
    CountryCode) or (UTF8Copy(Code, 6, UTF8Length(Code) - 5) <> Suffix) then
    AbortMessage('InvalidTranslationFileName', [Code, Suffix]);
end;

// ----------------------------------------------------------------------------
// The language file is choosen from a file location to make a new translation
// ----------------------------------------------------------------------------
procedure TFormLanguages.CheckEditLanguages;

var
  LanguageCode_app, LanguageName_app, LanguageCode_util, LanguageName_util: string;
  Orientation_app, Orientation_util : TLanguageOrientation;
  IniFile: TInifile;

begin
  EditLanguageFileName.FileName := trim(EditLanguageFileName.FileName);
  EditLanguageFileName_util.FileName := trim(EditLanguageFileName_util.FileName);

  ValidateLanguageFileName(EditLanguageFileName.FileName, '');
  ValidateLanguageFileName(EditLanguageFileName_util.FileName, '_util');

  try
    ReadLanguage(EditLanguageFileName.FileName, LanguageCode_app, LanguageName_app, Orientation_app );
  except
    if LanguageCode_app = '?' then
      // invalid filename
      raise;
  end;

  try
    ReadLanguage(EditLanguageFileName_util.FileName, LanguageCode_util, LanguageName_util, Orientation_util);
  except
    if LanguageCode_util = '?' then
      // invalid filename
      raise;
  end;

  if LanguageCode_util <> LanguageCode_app then
    AbortMessage('EditLanguageFileCodesInconsistents',
      [LanguageCode_app, LanguageCode_util]);

  if (LanguageName_util <> '') and //-
     ((LanguageName_util <> LanguageName_app) or (Orientation_app <> Orientation_util)  ) then
    AbortMessage('EditLanguageFileNamesInconsistents',
      [LanguageName_app, LanguageName_util]);

  if LanguageName_app = '' then
  begin
    // file names are valid but not existing or without language name
    if not InputQuery(TranslateText(ClassName, 'NewTranslation'),
      TranslateText(ClassName, 'LanguageName') + ' :', LanguageName_app) then
      exit;
    // create new file
    Inifile := Tinifile.Create(UTF8toSys(EditLanguageFileName.FileName));
    try
      Inifile.WriteString('General', 'LanguageName', LanguageName_app);
    finally
      Inifile.Free;
    end;
  end;

  if LanguageName_util = '' then
  begin
    Inifile := Tinifile.Create(UTF8toSys(EditLanguageFileName_util.FileName));
    try
      Inifile.WriteString('General', 'LanguageName', LanguageName_app);
      LanguageName_util := LanguageName_app;
    finally
      Inifile.Free;
    end;
  end;

end;

// ----------------------------------------------------------------------------
// The language is choosen from the list of available languages
// ----------------------------------------------------------------------------
procedure TFormLanguages.EditLanguageChange(Sender: TObject);

begin
  Assert(TGComboBox(Sender).ItemIndex >= 0);
  SetModified(True);
  if Sender = EditLanguage then
    EditLanguageRef.ItemIndex := TGComboBox(Sender).ItemIndex
  else
    EditLanguage.ItemIndex := TGComboBox(Sender).ItemIndex;
end;

procedure TFormLanguages.EditLanguageFileNameChange(Sender: TObject);

begin
  BtnTranslator_App.Enabled := trim(EditLanguageFileName.FileName) <> '';
  BtnTranslator_Util.Enabled := trim(EditLanguageFileName_util.FileName) <> '';
  EditTranslationMode.Enabled :=
    BtnTranslator_App.Enabled and BtnTranslator_Util.Enabled and
    FileExists(UTF8toSys(EditLanguageFileName.FileName)) and
    FileExists(UTF8toSys(EditLanguageFileName_util.FileName));
  if not EditTranslationMode.Enabled then
    EditTranslationMode.Checked := False;
  SetModified(True);
end;

procedure TFormLanguages.EditTranslationModeChange(Sender: TObject);

begin
  SetModified(True);
end;

procedure TFormLanguages.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Display;
  CanClose := True;
end;

// ----------------------------------------------------------------------------
// Language data is read from inifile
// ----------------------------------------------------------------------------
procedure TFormLanguages.Display;
var
  Index : integer;
begin
  GetLanguageList(EditLanguage.Items, GetCurrentLanguage, Index );
  EditLanguage.ItemIndex := Index;
  GetLanguageList(EditLanguageRef.Items, GetReferenceLanguage, Index );
  EditLanguageRef.ItemIndex := Index;
  EditLanguageFileName.FileName := InifileParam.ReadString('Language', 'File', '');
  EditLanguageFileName_util.FileName := InifileParam.ReadString('Language', 'File_util', '');
  EditTranslationMode.Checked := IniFileParam.ReadBool('Language', 'Translation', False);
  EditLanguageFileNameChange(nil);
  SetModified(False);
end;

// ----------------------------------------------------------------------------
// Form is created
// ----------------------------------------------------------------------------
procedure TFormLanguages.FormCreate(Sender: TObject);

begin
  IsUtilForm := True;
  PageControl1.ActivePage := TabSheetSimple;
end;

procedure TFormLanguages.FormShow(Sender: TObject);
begin
  Display;
end;

procedure TFormLanguages.SetModified(const aState: boolean);
begin
  BtnOk.Enabled := aState;
  Modified := aState;
end;

procedure TFormLanguages.Translate;
begin
  inherited Translate;
  if CurrentOrientation = loLTR then
    begin
    PanelTranslatorButtons.Align := alRight
    end
  else
    begin
    PanelTranslatorButtons.Align := alLeft;
    end;
end;

class procedure TFormLanguages.Launch;

var
  i : integer ;

begin
  if FormLanguages = nil then
    Application.CreateForm(TFormLanguages, FormLanguages);
  FormLanguages.ShowModal;
end;

end.
