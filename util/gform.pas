//**********************************************************//
//    Copyright (c) 2010-2024 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit GForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Dialogs, Controls, ProjectIntf, LMessages, GCommon;

// Message id to refresh forms
const
  LM_REFRESH = LM_USER + 1;

type
  { TGForm }

  TGForm = class(TForm)
  private
    FLCLVersion: string;
    procedure DisplayFormInformation;
    procedure LaunchTranslator;
    procedure ResizeControls(aControl: TWinControl);
    procedure DetachEmbedded(Data: PtrInt);
  protected
    IsUtilForm: boolean;
    // set True to run GTranslator with util language file instead of app language file
    procedure Loaded; override;
    procedure DoClose(var CloseAction: TCloseAction); override;
    procedure DoKeyDown(Sender: TObject; var Key: word; Shift: TShiftState); virtual;
    procedure Resize; override;
    procedure ReturnKey; virtual;
  public
    constructor Create(TheOwner: TComponent); override;
    procedure ToggleTranslation;
    procedure Translate; virtual;
    procedure ErrorMessage(const aMessageId: string; const aParams: array of const;
      const aHelpUrl: string = '');
    procedure AbortMessage(const aMessageId: string; const Params: array of const;
      const HelpUrl: string = '');
    function ConfirmationMessage(const MessageId: string;
      const Params: array of const; const HelpUrl: string = ''): integer;
    procedure InformationMessage(const MessageId: string; const Params: array of const);
    procedure CancelEntriesMessage(const aModified: boolean);
    procedure DisplayHelp(const aPage: string);
  published
    // never save in dfm (even when there is no parent) : get Lazarus version
    property LCLVersion: string read FLCLVersion write FLCLVersion stored False;
  end;

  { TFileDescPascalUnitWithGForm }

  TFileDescPascalUnitWithGForm = class(TFileDescPascalUnitWithResource)

  public
    constructor Create; override;
    function GetInterfaceUsesSection: string; override;
    function GetLocalizedName: string; override;
    function GetLocalizedDescription: string; override;
    function GetInterfaceSource(
      const Filename, SourceName, ResourceName: string): string;
      override;
    function GetImplementationSource(
      const Filename, SourceName, ResourceName: string): string; override;
  end;

procedure Register;

procedure Send_RefreshGrid_Message(const aForm: TGForm; const aId: TId);

implementation

uses
  GLabel,
  GTranslations,
  GTranslationsBase,
  GMessage,
  GMenu,
  GTranslator,
  LCLType,
  LCLIntf,
  ComCtrls,
  UnitTabManager,
  gtheme;

var
  RootUrl : string ='';


//------------------------------------------------------------------------------
// Send a Refresh Message to another form
//------------------------------------------------------------------------------
procedure Send_RefreshGrid_Message(const aForm: TGForm; const aId: TId);

begin
  if Assigned(aForm) then
    SendMessage(aForm.Handle, LM_REFRESH, 1, aId);
end;

{=============================== TGForm =======================================}


//-------------------------------------------------------------------
//  Translate all controls (for dynamic language change)
//-------------------------------------------------------------------
procedure TGForm.Translate;

begin
  // translate form caption
  Caption := TranslateText(ClassName, 'Caption', Caption);
  Hint := TranslateText(ClassName, 'Hint', Hint);

  // translate the main menu
  if Menu is TGMainMenu then
    TGMainMenu(Menu).Translate;

  // recursive translation of all wincontrols of the form
  TranslateWinControl(Self, ClassName);
end;

//-------------------------------------------------------------------
//  Select ReferenceLanguage/FileLanguage
//-------------------------------------------------------------------
procedure TGForm.ToggleTranslation;

begin
  if GetTranslatedLanguage = '' then
  begin
    try
      DisplayMessage(Self, 'TFormTranslator', 'NoActiveTranslationFile', [],
        mtWarning, HelpKeyWord);
    except
      // sometimes not possible
    end;
    exit;
  end;

  if GetCurrentLanguage <> GetReferenceLanguage then
    // use reference language
    SetLanguageCode(GetReferenceLanguage)
  else
  begin
    // use translated language
    SetLanguageFile(GetLanguageFile, GetLanguageFile_util, GetTranslatedLanguage, GetTranslatedOrientation );
  end;
  Translate;
end;

procedure TGForm.DisplayFormInformation;

begin
  DisplayMessage(Self, 'General', 'FormInformation', [ClassName, HelpKeyword],
    mtInformation, HelpKeyWord);
end;

procedure TGForm.LaunchTranslator;

begin
  // FormTranslator can't call itself !
  if ClassName <> 'TFormTranslator' then
  begin
    if IsUtilForm then
      TFormTranslator.Launch(GetRefLanguageFile_util, GetLanguageFile_util, ClassName)
    else
      TFormTranslator.Launch(GetRefLanguageFile, GetLanguageFile, ClassName);
    Translate;
  end;
end;

//-------------------------------------------------------------------
//  Display Help Page
//-------------------------------------------------------------------
procedure TGForm.DisplayHelp(const aPage: string);

var
  Page, Signet: string;
  SubDir: string;
  Url: string;
  P: integer;

begin
  if RootUrl = '' then
    RootUrl := IniFileParam.ReadString('', 'RootUrl', 'http://mrit.com/gestinux/mediawiki/index.php?title=' );

  // in case aPage is empty
  if aPage = '' then
    Page := 'Main_Page'
  else
    Page := aPage;

  // extract
  P := Pos('#', Page);
  if P = 0 then
    Signet := ''
  else
  begin
    Signet := copy(Page, P, length(Page) - P + 1);
    Page := copy(Page, 1, P - 1);
  end;
  // add language
  SubDir := '/' + copy(GetCurrentLanguage, 1, 2);
  if SubDir = '/en' then
    Subdir := '';
  Url := RootUrl + Page + SubDir + Signet;
  OpenUrl(Url);
end;

//-------------------------------------------------------------------
//  Process special keys
//-------------------------------------------------------------------
procedure TGForm.DoKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);

begin
  if ssCtrl in Shift then
    case Key of
      VK_F1: DisplayFormInformation;
      VK_F4: LaunchTranslator;
    end
  else
    case Key of
      VK_RETURN: ReturnKey;
      VK_ESCAPE: Close;
      VK_F1: DisplayHelp(HelpKeyWord);
      VK_F4: ToggleTranslation;
    end;
end;

procedure TGForm.ResizeControls ( aControl : TWinControl );

var
  I : integer;
begin
  for I := 0 to aControl.ControlCount-1 do
    begin
    if aControl.Controls[I] is TWinControl then
      begin
      if TWinControl(aControl.Controls[I]).ControlCount > 0 then
        ResizeControls(TWinControl(aControl.Controls[I]));
      if aControl.Controls[I] is TCustomGLabelEdit then
        TCustomGLabelEdit(aControl.Controls[I]).ResizeControls;
      end ;
    end;
end;

procedure TGForm.Resize;

var
  I : integer;
begin
  inherited Resize;
  ResizeControls ( Self);
end;

procedure TGForm.ReturnKey;
begin
  // do nothing  (if the directive abstract is set, there is a warning message in some forms ??)
end;

constructor TGForm.Create(TheOwner: TComponent);

begin
  inherited Create(TheOwner);
  IsUtilForm := False;
end;

//-------------------------------------------------------------------
//  Translate only the form caption
//-------------------------------------------------------------------
procedure TGForm.Loaded;

begin
  inherited Loaded;

  if csDesigning in ComponentState then
    exit;

  // apply Modern Light theme
  Color := clThemeBackground;
  Font.Name := ThemeFontName;

  // to trap F1 and ESC correctly, whenever a button is present
  // TODO : find how to avoid this property to be published (and initialize it to true)
  KeyPreview := True;
  assert(KeyPreview, 'KeyPreview must be true !');

  Translate;

  if AutoSize then
  // to avoid resizable windows when autosize
  // TODO : find how to avoid this property to be published
  // Assert ( BorderStyle = bsSingle, 'BorderStyle must be bsSingle when Autosize is true' )
  else
  begin
    //  Read size of the form
    Width := IniFileParam.ReadInteger(Name, 'FormWidth', Width);
    Height := IniFileParam.ReadInteger(Name, 'FormHeight', Height);
  end;

  if IniFileParam.ValueExists(Name, 'FormTop') then
  begin
    // Read position of the form
    Top := IniFileParam.ReadInteger(Name, 'FormTop', Top);
    Left := IniFileParam.ReadInteger(Name, 'FormLeft', Left);
    Position := poDesigned;
  end
  else
    // First time : center form over owner
    Position := poOwnerFormCenter;

  OnKeyDown := @DoKeyDown;
  KeyPreview := True;
end;

//-------------------------------------------------------------------------
//  Save size and position of the form
//-------------------------------------------------------------------------
procedure TGForm.DoClose(var CloseAction: TCloseAction);

begin
  if Parent is TTabSheet then
  begin
    inherited DoClose(CloseAction);
    Application.QueueAsyncCall(@DetachEmbedded, 0);
    exit;
  end;
  ForceDirectories(ExtractFileDir(ExpandFileName(IniFileParam.FileName)));
  IniFileParam.WriteInteger(Name, 'FormWidth', Width);
  IniFileParam.WriteInteger(Name, 'FormHeight', Height);
  IniFileParam.WriteInteger(Name, 'FormTop', Top);
  IniFileParam.WriteInteger(Name, 'FormLeft', Left);
  inherited DoClose(CloseAction);
end;

procedure TGForm.DetachEmbedded(Data: PtrInt);

begin
  DetachForm(Self);
end;

procedure TGForm.ErrorMessage(const aMessageId: string;
  const aParams: array of const; const aHelpUrl: string = '');

begin
  DisplayMessage(Self, ClassName, aMessageId, aParams, mtWarning, aHelpUrl);
end;

procedure TGForm.AbortMessage(const aMessageId: string; const Params: array of const;
  const HelpUrl: string = '');

begin
  ErrorMessage(aMessageId, Params, HelpUrl);
  Abort;
end;

procedure TGForm.InformationMessage(const MessageId: string;
  const Params: array of const);

begin
  DisplayMessage(Self, ClassName, MessageId, Params, mtInformation, HelpUrl);
end;

//---------------------------------------------------------------------------
//  When aModified is false, let the form closing
//  BtnCancel.Cancel=true BtnCancel.ModalResult=mrCancel
//  Else ask for confirmation.
//  When confirmed, must close the form, else abort
//---------------------------------------------------------------------------
procedure TGForm.CancelEntriesMessage(const aModified: boolean);

begin
  if aModified then
    if (DisplayMessage(Self, 'General', 'ConfirmEntryCancellation',
      [], mtConfirmation, HelpKeyword) <> mrYes) then
      Abort;
end;

function TGForm.ConfirmationMessage(const MessageId: string;
  const Params: array of const; const HelpUrl: string = ''): integer;

begin
  Result := DisplayMessage(Self, ClassName, MessageId, Params, mtConfirmation, HelpUrl);
end;

{==================== TFileDescPascalUnitWithMyForm ===========================}

procedure Register;

begin
  RegisterProjectFileDescriptor(TFileDescPascalUnitWithGForm.Create, FileDescGroupName);
end;

constructor TFileDescPascalUnitWithGForm.Create;
begin
  inherited Create;
  Name := 'Form'; // do not translate this
  ResourceClass := TGForm;
  UseCreateFormStatements := True;
  DefaultFilename := 'Form.pas';
  AddToProject := True;
  DeclareClassVariable := True;
end;

function TFileDescPascalUnitWithGForm.GetInterfaceUsesSection: string;
begin
  Result :=
    'Classes, SysUtils, Fileutil, Lresources, Forms, Controls, Graphics, Dialogs,' + LineEnding
    + '  ComCtrls, Buttons, GCommon, GForm';
end;

function TFileDescPascalUnitWithGForm.GetLocalizedName: string;
begin
  Result := 'GForm';
end;

function TFileDescPascalUnitWithGForm.GetLocalizedDescription: string;
begin
  Result := 'Form Ancestor for Gestinux';
end;

function TFileDescPascalUnitWithGForm.GetInterfaceSource(
  const Filename, SourceName, ResourceName: string): string;

var
  NewClassName: string;

var
  P: integer;
  remain: string;

begin
  NewClassName := 'T' + ResourceName;
  Result := inherited GetInterfaceSource(Filename, SourceName, ResourceName);
  // Add declaration for .Launch
  P := pos(NewClassName, Result);
  remain := copy(Result, P, length(Result) - P + 1);
  Result := copy(Result, 1, P - 1);

  P := pos('{ public declarations }', remain);
  Result += copy(remain, 1, P + 23) + '    class function Launch: word; ' +
    copy(remain, P + 24, Length(remain) - P - 25) + LineEnding;
end;

//-----------------------------------------------------------------------------
//  Create the launch class procedure
//-----------------------------------------------------------------------------
function TFileDescPascalUnitWithGForm.GetImplementationSource(
  const Filename, SourceName, ResourceName: string): string;

var
  NewClassName: string;

begin
  NewClassName := 'T' + ResourceName;
  Result := inherited GetImplementationSource(Filename, SourceName, ResourceName) + #13#10 +
    'class function ' + NewClassName + '.Launch: word;' + LineEnding +
    '' + LineEnding + 'begin' + LineEnding +
    '  if not Assigned(' + ResourceName + ') then' + LineEnding +
    '    Application.CreateForm(' + NewClassName + ',' + ResourceName + ');' + LineEnding +
    '  Result := ' + ResourceName + '.ShowModal;' + LineEnding +
    'end;' + LineEnding + LineEnding;
end;


end.
