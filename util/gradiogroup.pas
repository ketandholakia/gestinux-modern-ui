//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
//                                                          //
// The source code of gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit gradiogroup;

{$mode objfpc}

interface

uses
  Classes,
  SysUtils,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  Buttons,
  EditBtn,
  GLabel ;

type

  { TCustomGRadioGroup }
  TCustomGRadioGroup = class(TCustomGLabelEdit)
   private
     FRadioGroup : TRadioGroup  ;
     function GetItems: TStrings;
     function GetItemIndex: integer;
     procedure SetItemIndex(const AValue: integer);
     procedure SetItems(const AValue: TStrings);
     procedure Change(Sender: TObject);
   protected
     property ItemIndex: integer read GetItemIndex write SetItemIndex;
     property Items : TStrings read GetItems write SetItems ;
     procedure Loaded; override ;
     procedure ResizeControls; override ;
     procedure SetEnabled(aValue: boolean); override ;
   public
     constructor Create(AOwner: TComponent); override;
     destructor Destroy ; override ;
     procedure Translate; override;
     procedure SetFocus; override;
   end;

type

  TGRadioGroup = class(TCustomGRadioGroup)
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property Caption;
    property CaptionWidth;
    property Color;
    property Enabled;
    property ItemIndex;
    property Items;
    property OnChange;
    property OnEnter;
    property OnExit;
    property OnResize;
    property ParentColor;
    property TabOrder;
    property TabStop;
    property Visible;
  end;

procedure Register;

implementation

uses
  GTranslationsBase;

procedure Register;
begin
  RegisterComponents('Gestinux',[TGRadioGroup]);
end;

{ TCustomGRadioGroup }

function TCustomGRadioGroup.GetItems: TStrings;
begin
  result := FRadioGroup.Items;
end;

function TCustomGRadioGroup.GetItemIndex: integer;

begin
  result := FRadioGroup.ItemIndex;
end;

procedure TCustomGRadioGroup.SetItemIndex(const AValue: integer);

begin
  if (aValue <> FRadioGroup.ItemIndex) and (aValue < FRadioGroup.Items.Count) then
    FRadioGroup.ItemIndex := aValue ;
end;

procedure TCustomGRadioGroup.SetItems(const AValue: TStrings);
begin
  if aValue <> FRadioGroup.Items then
    FRadioGroup.Items.Assign(aValue);
end;

procedure TCustomGRadioGroup.Change(Sender: TObject);
begin
  FRadioGroup.OnClick := nil ;
  try
    if Assigned(OnChange) then
      OnChange(Self);
  finally
    FRadioGroup.OnClick := @Change ;
  end;
end;

procedure TCustomGRadioGroup.Loaded;

begin
  inherited Loaded;
  FRadioGroup.Columns := Items.Count;
  Translate ;
  ResizeControls ;
end;

procedure TCustomGRadioGroup.ResizeControls;

var
  RemainingWidth : integer ;

begin
  inherited ;
  if FRadioGroup <> nil then
  begin
    // Resize edit
    RemainingWidth := Width-CaptionWidth ;
    if RemainingWidth > 0 then
      FRadioGroup.Width := RemainingWidth
    else
      Width := FRadioGroup.Left+FRadioGroup.Width;
    FRadioGroup.Left := CaptionWidth;

    // This is a workaround for a bug in Lazarus 1.0.6
    // Ok for 26 < height < 40 ; not correct if height > 40
    FRadioGroup.Height := Height ;
    {$ifdef Windows}
    FRadioGroup.Top := -8 ;
    {$else}
    FRadioGroup.Top := 0;
    {$endif}
  end;
end;

procedure TCustomGRadioGroup.SetEnabled(aValue: boolean);
begin
  FRadioGroup.Enabled := aValue ;
end;

constructor TCustomGRadioGroup.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  // RadioGroup
  FRadioGroup := TRadioGroup.Create(Self);
  FRadioGroup.Parent := Self ;
  FRadioGroup.Autosize := false;
  FRadioGroup.ShowHint := true ;
  FRadioGroup.AutoFill:= false;
  FRadioGroup.OnClick := @Change;

  if csDesigning in ComponentState then
    ResizeControls;
end;

destructor TCustomGRadioGroup.Destroy;
begin
  FRadioGroup.Free ;
  inherited Destroy;
end;

//----------------------------------------------------------------------------
// translate items
//----------------------------------------------------------------------------
procedure TCustomGRadioGroup.Translate;

var
  i : integer ;

begin
  inherited ;
  FRadioGroup.Hint := Hint ;
  for i := 0 to FRadioGroup.Items.Count - 1 do
    FRadioGroup.Items[i] := TranslateText(Owner.ClassName, Name + '.' + IntToStr(i)+ '.Caption', FRadioGroup.Items[i] );
end;

procedure TCustomGRadioGroup.SetFocus;
begin
  FRadioGroup.SetFocus ;
end;

initialization
  // resource file for components images
  {$I lrs/gradiogroup.lrs}

end.
