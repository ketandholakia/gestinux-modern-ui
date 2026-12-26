//**********************************************************//
//    Copyright (c) 2010-2024 Martin RODOT                  //
//                                                          //
// The source code of gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit GColorEdit;

{$mode objfpc}{$H+}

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
  ColorBox,
  GLabel,
  GDbConnection,
  DB;

type

  { TCustomGColorEdit }

  TCustomGColorEdit = class(TCustomGLabelEdit)
  private
    FColorEdit: TColorBox;
    procedure DefaultLTROrientation;
    function GetReadOnly: boolean;
    procedure SetReadOnly(AValue: boolean);
    procedure SetColorValue(const AValue: TColor);
    function GetColorValue: TColor;
    procedure Change(Sender: TObject);
  protected
    property Color: integer read GetColorValue write SetColorValue;
    procedure Loaded; override;
    procedure SetEnabled(aValue: boolean); override;
    property ReadOnly: boolean read GetReadOnly write SetReadOnly;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Translate; override;
    procedure SetFocus; override;
    procedure Clear; override;
    procedure Display(const aQuery: TGQuery); override;  // display the value(s)
    procedure AssignSQLParam(const aParam: TGSqlParam); override;
  end;


type
  TGColorEdit = class(TCustomGColorEdit)
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property Caption;
    property CaptionWidth;
    property Color;
    property Constraints;
    property Enabled;
    property Font;
    property OnChange;
    property OnClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnResize;
    property ParentFont;
    property PopupMenu;
    property ReadOnly;
    property TabStop;
    property TabOrder;
  end;

procedure Register;

implementation

uses
  GTranslations,
  GTranslationsBase;

procedure Register;

begin
  RegisterComponents('Gestinux', [TGColorEdit]);
end;

{ TCustomGColorEdit }

function TCustomGColorEdit.GetReadOnly: boolean;

begin
  Result := FColorEdit.ReadOnly;
end;

procedure TCustomGColorEdit.SetColorValue(const AValue: TColor);
begin
  FColorEdit.Selected := aValue;
end;

procedure TCustomGColorEdit.SetReadOnly(AValue: boolean);

begin
  FColorEdit.ReadOnly := AValue;
end;

function TCustomGColorEdit.GetColorValue: TColor;

begin
  Result := FColorEdit.Selected;
end;

procedure TCustomGColorEdit.Change(Sender: TObject);

begin
  FColorEdit.OnChange := nil;
  try
    if Assigned(OnChange) then
      OnChange(Self);
  finally
    FColorEdit.OnChange := @Change;
  end;
end;

procedure TCustomGColorEdit.Clear;
begin
  Color := clNone;
end;

procedure TCustomGColorEdit.Display(const aQuery: TGQuery);

begin
  Color := aQuery.FieldByName(FieldName).AsInteger;
end;

procedure TCustomGColorEdit.AssignSQLParam(const aParam: TGSqlParam);
begin
  aParam.AsInteger := Color;
end;

procedure TCustomGColorEdit.Loaded;

begin
  inherited;
  ResizeControls;
  FColorEdit.Hint := Hint;
end;

procedure TCustomGColorEdit.SetEnabled(aValue: boolean);

begin
  FColorEdit.Enabled := aValue;
end;


procedure TCustomGColorEdit.DefaultLTROrientation;

begin
  FColorEdit.BiDiMode := bdLeftToRight;
  FColorEdit.AnchorSide[akLeft].Control := LabelCaption;
  FColorEdit.AnchorSide[akLeft].Side := asrRight;
  FColorEdit.AnchorSide[akRight].Control := Self;
  FColorEdit.AnchorSide[akRight].Side := asrRight;
  FColorEdit.Anchors := FColorEdit.Anchors + [akLeft, akRight];
end;

procedure TCustomGColorEdit.Translate;
begin
  FColorEdit.Anchors := FColorEdit.Anchors - [akLeft, akRight];
  inherited Translate;
  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
  begin
    FColorEdit.BiDiMode := bdRightToLeft;
    FColorEdit.AnchorSide[akRight].Control := LabelCaption;
    FColorEdit.AnchorSide[akRight].Side := asrLeft;
    FColorEdit.AnchorSide[akLeft].Control := Self;
    FColorEdit.AnchorSide[akLeft].Side := asrLeft;
    FColorEdit.Anchors := FColorEdit.Anchors + [akRight, akLeft];
  end;
  if not (csDesigning in ComponentState) then
    FColorEdit.Hint := Hint;
end;

constructor TCustomGColorEdit.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);

  FColorEdit := TColorBox.Create(Self);
  FColorEdit.Parent := Self;
  FColorEdit.AutoSize := False;
  FColorEdit.Top := 0;
  FColorEdit.Font.Style := [fsBold];
  FColorEdit.ShowHint := True;
  FColorEdit.OnChange := @Change;
  // set default orientation
  DefaultLTROrientation;
  if csDesigning in ComponentState then
    ResizeControls;
end;

destructor TCustomGColorEdit.Destroy;

begin
  FColorEdit.Free;
  inherited Destroy;
end;

procedure TCustomGColorEdit.SetFocus;

begin
  FColorEdit.SetFocus;
end;

initialization
  // resource file for components images
  {$I lrs/gcoloredit.lrs}

end.
