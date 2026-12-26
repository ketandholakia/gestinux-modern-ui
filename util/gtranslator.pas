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
unit GTranslator;

interface

uses
  SysUtils, Classes, Graphics, LResources, Controls, Forms, Dialogs, ExtCtrls,
  StdCtrls, IniFiles, Buttons, ComCtrls, types, GForm, GButton, GEdit, GPanel,
  GLabel;

type

  { TFormTranslator }

  TFormTranslator = class(TGForm)
    BtnClean: TGButton;
    BtnCountMissing: TGButton;
    BtnFindSection: TGButton;
    BtnNextMissing: TGButton;
    EditTextTrad: TEdit;
    EditTextRef: TEdit;
    LabelTextTrad: TGLabel;
    LabelTextRef: TGLabel;
    PanelTextTrad: TGPanel;
    PanelTextRef: TGPanel;
    LabelLanguageRef: TLabel;
    PanelHaut: TPanel;
    PanelBas: TPanel;
    EditSectionsList: TListBox;
    EditKeysList: TListBox;
    Splitter1: TSplitter;
    PanelBottom: TPanel;
    StatusBar1: TStatusBar;
    procedure BtnCleanClick(Sender: TObject);
    procedure BtnCountMissingClick(Sender: TObject);
    procedure EditKeysListDrawItem(Control: TWinControl; Index: integer;
      ARect: TRect; State: TOwnerDrawState);
    procedure EditSectionsListClick(Sender: TObject);
    procedure EditTextRefChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure BtnNextMissingClick(Sender: TObject);
    procedure EditKeysListClick(Sender: TObject);
    procedure BtnFindSectionClick(Sender: TObject);
  private
    CodeTranslation: string;
    CodeReference: string;
    StatusMessage: string;
    procedure DisplayStatus(const aMessage: string; const Qty: integer = 0);
    procedure FindMissing(const StartingSection, StartingKey: integer;
      const FindFirst: boolean);
    procedure CleanSection(const aSectionName: string; const aOutput: TStrings;
      var aNb: integer);
  protected
    procedure Translate; override;
  public
    { Déclarations publiques }
    procedure DisplayReference(const aFileName: TFileName; const aFormClassName: string);
    procedure DisplayTranslation(const aFileName: TFileName);
    procedure UpdateEntry;
    procedure DisplayKeys;
    procedure DisplayOneTranslation;
    class procedure Launch(const aRefFileName: TFileName;
      const aTradFileName: TFileName; const aFormClassName: string);
  end;

type
  TObjSectionKey = class
    Section, Key: string;
  public
    constructor Create(aSection, aKey: string);
  end;

var
  FormTranslator: TFormTranslator;

implementation

{$R *.lfm}

uses
  LclType,
  FileUtil,
  GTranslations,
  GTranslationsBase,
  GMessage;

var
  IniFileRef: TIniFile = nil;
  IniFileTrad: TIniFile = nil;
  SectionToUpdate: string;
  KeyToUpdate: string;

{ TObjSectionKey }

constructor TObjSectionKey.Create(aSection, aKey: string);
begin
  inherited Create;
  Section := aSection;
  Key := aKey;
end;

class procedure TFormTranslator.Launch(const aRefFileName: TFileName;
  const aTradFileName: TFileName; const aFormClassName: string);

begin
  if not FileExists(aRefFileName) then
  begin
    DisplayMessage(nil, ClassName, 'ReferenceFileNotFound', [aRefFileName],
      mtWarning, '');
    abort;
  end;
  if aTradFileName = '' then
  begin
    DisplayMessage(nil, ClassName, 'NoActiveTranslationFile', [], mtWarning, '');
    abort;
  end;
  if not FileExists(aTradFileName) then
  begin
    DisplayMessage(nil, ClassName, 'TranslationFileNotFound',
      [aTradFileName], mtWarning, '');
    abort;
  end;
  if FormTranslator = nil then
    Application.CreateForm(TFormTranslator, FormTranslator);
  FormTranslator.DisplayReference(aRefFileName, aFormClassName);
  FormTranslator.DisplayTranslation(aTradFileName);
  FormTranslator.ShowModal;
end;

//--------------------------------------------------------------
// Returns true if the language code is valid
//--------------------------------------------------------------
function LangueValide(Langue: string): boolean;

var
  I: integer;

begin
  Result := False;
  if Length(Langue) <> 5 then
  begin
    DisplayMessage(nil, 'TFormLanguages', 'InvalidLanguageCodeLength',
      [Langue], mtWarning, '');
    exit;
  end;
  for I := 1 to 2 do
    if not (Langue[I] in ['a'..'z']) then
    begin
      DisplayMessage(nil, 'TFormLanguages', 'InvalidLanguageCode',
        [Langue], mtWarning, '');
      exit;
    end;
  if Langue[3] <> '_' then
  begin
    DisplayMessage(nil, 'TFormLanguages', 'InvalidLanguageCode',
      [Langue], mtWarning, '');
    exit;
  end;
  for I := 4 to 5 do
    if not (Langue[I] in ['A'..'Z']) then
    begin
      DisplayMessage(nil, 'TFormLanguages', 'InvalidLanguageCode',
        [Langue], mtWarning, '');
      exit;
    end;
  Result := True;
end;

//--------------------------------------------------------------
// Extract the language code from the filename
//--------------------------------------------------------------
function ExtractCode(const aFileName: string): string;

begin
  Result := ChangeFileExt(ExtractFileName(aFileName), '');
  if Copy(Result, 6, 5) = '_util' then
    Result := Copy(Result, 1, 5);
  if not LangueValide(Result) then
    abort;
end;

procedure TFormTranslator.DisplayReference(const aFileName: TFileName;
  const aFormClassName: string);

begin
  IniFileRef := TIniFile.Create(aFileName);

  // Display language code
  CodeReference := ExtractCode(aFileName);
  if aFormClassName = '' then
  begin
    // Display all sections
    IniFileRef.ReadSections(EditSectionsList.Items);
    EditSectionsList.Visible := True;
    BtnFindSection.Visible := True;
  end
  else
  begin
    // Display only one section
    EditSectionsList.Items.Clear;
    EditSectionsList.Items.Add(aFormClassName);
    Caption := Caption + '(' + aFormClassName + ')';
    EditSectionsList.Visible := False;
    BtnFindSection.Visible := False;
  end;

  PanelTextTrad.Visible := True;
  PanelTextRef.Visible := True;

  if EditSectionsList.Items.Count > 0 then
  begin
    EditSectionsList.ItemIndex := 0;
    EditSectionsListClick(Self);
  end;
  PanelHaut.Visible := True;
  Statusbar1.SimpleText := TranslateText(ClassName, 'Ready');
end;

function ItemReadOnly(const aItem: string): boolean;

begin
  Result := (aItem = '') or (Copy(aItem, 1, 2) = '//') or (aItem = 'LanguageCode');
end;

procedure TFormTranslator.EditKeysListDrawItem(Control: TWinControl;
  Index: integer; ARect: TRect; State: TOwnerDrawState);

var
  Item: string;

begin
  // Background
  if Index = EditKeysList.ItemIndex then
  begin
    EditKeysList.Canvas.Pen.Color := clHighlight;
    EditKeysList.Canvas.Font.Color := clHighlightText;
  end
  else
  begin
    EditKeysList.Canvas.Pen.Color := clWindow;
    EditKeysList.Canvas.Font.Color := clWindowText;
  end;

  EditKeysList.Canvas.Brush.Color := EditKeysList.Canvas.Pen.Color;
  EditKeysList.Canvas.Rectangle(Arect);

  Item := EditKeysList.Items[Index];
  if ItemReadOnly(Item) then
    // comment
    EditKeysList.Canvas.Font.Style := [fsBold, fsItalic]
  else
    // normal display
    EditKeysList.Canvas.Font.Style := [];

  EditKeysList.Canvas.TextRect(ARect, ARect.Left + 3, ARect.Top + 3, Item);
end;

//------------------------------------------------------------------------------
//  Search for translated items not found in reference language for one Section
//------------------------------------------------------------------------------
procedure TFormTranslator.CleanSection(const aSectionName: string;
  const aOutput: TStrings; var aNb: integer);

var
  Keys: TStringList;
  I: integer;
  Key, Value: string;
  SectionDisplayed: boolean;

begin
  SectionDisplayed := False;
  Keys := TStringList.Create;
  try
    if not IniFileRef.SectionExists(aSectionName) then
    begin
      if not SectionDisplayed then
      begin
        aOutput.Add('');
        aOutput.Add(TranslateMessage(ClassName, 'SectionToDelete', [aSectionName]));
        SectionDisplayed := True;
      end;
      Inc(aNb);
      aOutput.AddObject(TranslateMessage(ClassName, 'DeleteAll', []),
        TObjSectionKey.Create(aSectionName, '*'));
      exit;
    end;
    IniFileTrad.ReadSection(aSectionName, Keys);
    for I := 0 to Keys.Count - 1 do
    begin
      Key := trim(Keys[I]);
      if not ItemReadOnly(Key) then
      begin
        Value := IniFileRef.ReadString(aSectionName, Keys[I], '');
        if Value = '' then
        begin
          if not SectionDisplayed then
          begin
            aOutput.Add('');
            aOutput.Add(TranslateMessage(ClassName, 'SectionToDelete', [aSectionName]));
            SectionDisplayed := True;
          end;
          Inc(aNb);
          aOutput.AddObject(TranslateMessage(ClassName, 'KeyToDelete', [Key]),
            TObjSectionKey.Create(aSectionName, Key));
        end;
      end;
    end;
  finally
    Keys.Free;
  end;
end;

procedure TFormTranslator.DisplayStatus(const aMessage: string; const Qty: integer = 0);

begin
  StatusMessage := aMessage;
  Statusbar1.SimpleText := TranslateMessage(ClassName, StatusMessage, [Qty]);
  Application.ProcessMessages;
end;

//------------------------------------------------------------------------------
//  Translate by code, since Edit controls are not TGEdit
//------------------------------------------------------------------------------
procedure TFormTranslator.Translate;

begin
  inherited Translate;
  LabelTextRef.Caption := TranslateMessage(ClassName, 'LabelTextRef.Caption',
    [CodeReference]) + ' : ';
  EditTextRef.Hint := TranslateMessage(ClassName, 'EditTextRef.Hint', []);
  LabelTextTrad.Caption := TranslateMessage(ClassName, 'LabelTextTrad.Caption',
    [CodeTranslation]) + ' : ';
  EditTextTrad.Hint := TranslateMessage(ClassName, 'EditTextTrad.Hint', []);

  if CurrentOrientation = loLTR then
  begin
    EditTextTrad.BiDiMode := bdLeftToRight;
    EditTextTrad.Alignment := taLeftJustify;
  end
  else
  begin
    EditTextTrad.BiDiMode := bdRightToLeft;
    EditTextTrad.Alignment := taRightJustify;
  end;

  DisplayStatus(StatusMessage);
end;

//------------------------------------------------------------------------------
//  Search for translated items not found in reference language
//------------------------------------------------------------------------------
procedure TFormTranslator.BtnCleanClick(Sender: TObject);

var
  Output, Sections: TStringList;
  I, Nb: integer;
  ObjSectionKey: TObjSectionKey;

begin
  UpdateEntry;
  // search for first missing translation
  DisplayStatus('CleaningTranslation');
  Output := TStringList.Create;
  Nb := 0;
  Sections := TStringList.Create;
  try
    IniFileTrad.ReadSections(Sections);
    for I := 0 to Sections.Count - 1 do
      CleanSection(Sections[I], Output, Nb);
    if Output.Count = 0 then
      InformationMessage('NothingToClean', [])
    else
    begin
      if ConfirmationMessage('ConfirmCleaning', [Nb, Output.Text]) <> mrYes then
        exit;
      // removing
      for I := 0 to Output.Count - 1 do
      begin
        if Output.Objects[I] <> nil then
        begin
          ObjSectionKey := TObjSectionKey(Output.Objects[I]);
          if ObjSectionKey.Key = '*' then
            IniFileTrad.EraseSection(ObjSectionKey.Section)
          else
            IniFileTrad.DeleteKey(ObjSectionKey.Section, ObjSectionKey.Key);
        end;
      end;
      InformationMessage('CleaningDone', [Nb]);
    end;
  finally
    Output.Free;
    Sections.Free;
    DisplayStatus('Ready');
  end;
end;

procedure TFormTranslator.BtnCountMissingClick(Sender: TObject);

var
  S, K: integer;

begin
  // save current position
  S := EditSectionsList.ItemIndex;
  K := EditKeysList.ItemIndex;
  try
    FindMissing(0, 0, False);
  finally
    // restore position
    EditKeysList.ItemIndex := -1;
    EditSectionsList.ItemIndex := -1;
    EditSectionsList.ItemIndex := S;
    EditSectionsList.MakeCurrentVisible;
    EditSectionsListClick(Self);
    DisplayKeys;
    EditKeysList.ItemIndex := K;
    EditKeysList.MakeCurrentVisible;
  end;
end;

procedure TFormTranslator.DisplayTranslation(const aFileName: TFileName);

begin
  // Display language CodeTranslation
  CodeTranslation := ExtractCode(aFileName);
  if CodeTranslation = CodeReference then
    AbortMessage('TranslationCodeEqualToReference', [CodeTranslation]);
  IniFileTrad := TIniFile.Create(aFileName);
  DisplayOneTranslation;
  PanelHaut.Visible := True;
  Translate;
end;

//------------------------------------------------------------------------------
// writes the translated text entered
//------------------------------------------------------------------------------
procedure TFormTranslator.UpdateEntry;

begin
  if (IniFileTrad <> nil) and (SectionToUpdate <> '') and (KeyToUpdate <> '') then
  begin
    if EditTextRef.Tag = 1 then
    begin
      try
        IniFileTrad.WriteString(SectionToUpdate, KeyToUpdate, EditTextTrad.Text);
        EditTextRef.Tag := 0;
      except
        on E : Exception do
          AbortMessage('ErrorWritingLanguageFile', [e.message], 'Translating' );
      end;
    end;
  end;
end;

procedure TFormTranslator.DisplayOneTranslation;

var
  Section, Key: string;

begin
  if (IniFileRef = nil) or (IniFileTrad = nil) or (EditSectionsList.Items.Count = 0) or
    (EditKeysList.Items.Count = 0) then
  begin
    PanelTextTrad.Visible := False;
    PanelTextRef.Visible := False;
    exit;
  end;

  Section := EditSectionsList.Items[EditSectionsList.ItemIndex];
  Key := EditKeysList.Items.Names[EditKeysList.ItemIndex];
  // Display new reference
  PanelTextTrad.Visible := not ItemReadOnly(Key);
  PanelTextRef.Visible := PanelTextTrad.Visible;
  if PanelTextRef.Visible then
  begin
    EditTextRef.Text := IniFileRef.ReadString(Section, Key, '');
    EditTextTrad.Text := IniFileTrad.ReadString(Section, Key, '');
    ActiveControl := EditTextTrad;
    EditTextRef.Tag := 0;
  end;
end;

//-----------------------------------------
// Affichage des clefs sous la section
//-----------------------------------------
procedure TFormTranslator.DisplayKeys;

var
  Section: string;

begin
  Section := EditSectionsList.Items[EditSectionsList.ItemIndex];
  if IniFileRef <> nil then
  begin
    IniFileRef.ReadSectionRaw(Section, EditKeysList.Items);
    if EditKeysList.Items.Count > 0 then
      EditKeysList.ItemIndex := 0;
    DisplayOneTranslation;
  end;
end;

procedure TFormTranslator.EditSectionsListClick(Sender: TObject);

begin
  UpdateEntry;
  SectionToUpdate := EditSectionsList.Items[EditSectionsList.ItemIndex];
  KeyToUpdate := '';
  DisplayKeys;
end;

procedure TFormTranslator.EditTextRefChange(Sender: TObject);

begin
  EditTextRef.Tag := 1;
end;

procedure TFormTranslator.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  try
    UpdateEntry;
  except
    // to allow FormClose after  any error
  end;
  FreeAndNil(IniFileTrad);
  FreeAndNil(IniFileRef);
end;

procedure TFormTranslator.FormCreate(Sender: TObject);
begin
  IsUtilForm := True;
end;

procedure TFormTranslator.FindMissing(const StartingSection, StartingKey: integer;
  const FindFirst: boolean);

var
  Sections, Keys: TStringList;
  I, K, N, Count: integer;
  Key, Value, X: string;

begin
  Count := 0;
  UpdateEntry;

  // search for first missing translation
  DisplayStatus('CheckingTranslations');
  Sections := TStringList.Create;
  Keys := TStringList.Create;
  try
    Sections.AddStrings(EditSectionsList.Items);
    I := StartingSection;
    K := StartingKey;
    while I < Sections.Count do
    begin
      InifileRef.ReadSectionRaw(Sections[I], Keys);
      while K < Keys.Count do
      begin
        Key := Keys.Names[K];
        if not ItemReadOnly(Key) then
        begin
          Value := InifileTrad.ReadString(Sections[I], Key, '');
          if Value = '' then
          begin
            // not translated, display and stop
            N := EditSectionsList.Items.Count;
            X := EditSectionsList.Items.DelimitedText;
            EditSectionsList.ItemIndex := I;
            EditSectionsList.MakeCurrentVisible;
            EditSectionsListClick(Self);
            DisplayKeys;
            EditKeysList.ItemIndex := K;
            EditKeysList.MakeCurrentVisible;
            KeyToUpdate := EditKeysList.Items.Names[K];
            DisplayOneTranslation;
            BtnNextMissing.Default := True;
            if FindFirst then
            begin
              DisplayStatus('MissingTranslation');
              exit;
            end
            else
              Inc(Count);
          end;
        end;
        Inc(K);
      end;
      Inc(I);
      K := 0;
    end;
  finally
    Sections.Free;
    Keys.Free;
  end;

  if FindFirst then
  begin
    InformationMessage('AllTranslationsArePresent', []);
    DisplayStatus('AllTranslationsArePresent');
  end
  else
    DisplayStatus('NumberOfMissingTranslations', Count);
end;

procedure TFormTranslator.BtnNextMissingClick(Sender: TObject);

begin
  FindMissing(EditSectionsList.ItemIndex, EditKeysList.ItemIndex, True);
end;

procedure TFormTranslator.EditKeysListClick(Sender: TObject);

begin
  UpdateEntry;
  KeyToUpdate := EditKeysList.Items.Names[EditKeysList.ItemIndex];
  DisplayOneTranslation;
end;

procedure TFormTranslator.BtnFindSectionClick(Sender: TObject);

var
  Searched: string;
  I: integer;
  Found: boolean;

begin
  UpdateEntry;
  Found := False;
  Searched := Uppercase(InputBox(TranslateText(ClassName, 'FindASection'),
    TranslateText(Name, 'SectionName'), ''));
  if Searched <> '' then
  begin
    DisplayStatus('Searching');
    for I := EditSectionsList.ItemIndex + 1 to EditSectionsList.Items.Count - 1 do
    begin
      if Pos(Searched, Uppercase(EditSectionsList.Items[I])) > 0 then
      begin
        EditSectionsList.ItemIndex := I;
        EditSectionsListClick(Self);
        Found := True;
        DisplayKeys;
        break;
      end;
    end;
    if Found then
      DisplayStatus('Ready')
    else
      DisplayStatus('NotFound');
  end;
end;

end.
