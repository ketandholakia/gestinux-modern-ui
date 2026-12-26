//**********************************************************//
//    Copyright (c) 2010-2022 Martin RODOT                  //
//                                                          //
// The source code of gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit gbutton;

{$mode objfpc}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, ExtCtrls, Buttons, EditBtn, GLabel ;

type
  TCustomGButton = class(TCustomBitBtn)
  private
    { Private declarations }
  protected
    { Protected declarations }
  public
    { Public declarations }
    constructor Create(TheOwner: TComponent); override;
    procedure Click; override;
    procedure Loaded; override;
    procedure Translate ;
  published
    { Published declarations }
  end;

  TGButton=class(TCustomGButton)
    property Anchors;
    property BorderSpacing;
    property Cancel;
    property Caption;
    property Color;
    property Default;
    property Enabled;
    property Glyph;
    property GlyphShowMode;
    property Kind;
    property Layout;
    property Margin;
    property ModalResult;
    property NumGlyphs;
    property OnClick;
    property ParentFont;
    property PopupMenu;
    property Spacing;
    property TabOrder;
    property TabStop;
    property Visible;
  end;

  { TCustomGSpeedButton }

  TCustomGSpeedButton = class(TCustomSpeedButton)
  private
    { Private declarations }
  protected
    { Protected declarations }
  public
    { Public declarations }
    constructor Create(TheOwner: TComponent); override;
    procedure Loaded; override;
    procedure Translate ;
  published
    { Published declarations }
  end;

  TGSpeedButton=class(TCustomGSpeedButton)
     property Anchors;
     property BorderSpacing;
     property Enabled;
     property Glyph;
     property NumGlyphs;
     property OnClick;
     property Visible;
     property Down ;
     property AllowAllUp ;
     property GroupIndex;
   end;




procedure Register;

implementation

uses gtranslations, GTranslationsBase, UnitTabManager ;

//---------------------------------------------------------------------------
// A button with a ModalResult only closes a modal form. In a tab page, a
// result set by the button (Save: mrOk, Cancel: mrCancel) closes the form
// instead, through Close so that CloseQuery still runs.
//---------------------------------------------------------------------------
procedure TCustomGButton.Click;

var
  Near, MainForm: TCustomForm;
  SavedResult: TModalResult;

begin
  Near := GetParentForm(Self, False);  // the form that holds the button
  if IsEmbeddedForm(Near) and (ModalResult <> mrNone) then
  begin
    MainForm := GetParentForm(Self);        // the main window, which LCL would set
    SavedResult := MainForm.ModalResult;
    Near.ModalResult := ModalResult;
    try
      inherited Click;                 // LCL sets Top.ModalResult, then fires OnClick
    finally
      MainForm.ModalResult := SavedResult;
    end;
    if Near.ModalResult <> mrNone then
    begin
      Near.ModalResult := mrNone;
      Near.Close;
    end;
  end
  else
    inherited Click;
end;

procedure Register;
begin
  RegisterComponents('Gestinux',[TGButton,TGSpeedButton]);
end;

{====================================== TCustomGSpeedButton ===================}

constructor TCustomGSpeedButton.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);
  ShowHint := true ;
  ShowCaption := false ;
end;

procedure TCustomGSpeedButton.Loaded;
begin
  inherited Loaded;
  if not (csDesigning in ComponentState) then
    Translate ;
end;

procedure TCustomGSpeedButton.Translate;

begin
  Hint := TranslateText(Owner.ClassName, Name + '.Hint', Hint)
end;

{=================================== TCustomGButton =========================}

constructor TCustomGButton.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);
  ShowHint := true ;
end;

procedure TCustomGButton.Loaded;
begin
  inherited Loaded;
  Translate ;
end;

procedure TCustomGButton.Translate;

begin
  // Generic translations depending on Button Name
  Caption := TranslateText('General', Name + '.Caption', Caption );
  Hint := TranslateText('General', Name + '.Caption', Hint );
  // Form specific translations if any
  Caption := TranslateText(Owner.ClassName, Name + '.Caption', Caption);
  Hint := TranslateText(Owner.ClassName, Name + '.Hint', Hint);
end;

initialization
  // resource file for components images
  {$I lrs/gbutton.lrs}
end.
