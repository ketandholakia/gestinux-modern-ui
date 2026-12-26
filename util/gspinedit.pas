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
unit GSpinEdit;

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
  Spin,
  GLabel,
  GDbConnection,
  Db;

type

  { TCustomGSpinEdit }

  TCustomGSpinEdit = class(TCustomGLabelEdit)
  private
    FSpinEdit : TSpinEdit          ;
    procedure DefaultLTROrientation;
    function GetIncrement: integer;
    function GetMaxValue: integer;
    function GetMinValue: integer;
    procedure SetIncrement(const AValue: integer);
    procedure SetMaxValue(const AValue: integer);
    procedure SetMinValue(const AValue: integer);
    procedure SetValue(const AValue: integer);
    function GetValue: integer;
    procedure Change(Sender: TObject);
  protected
    property Value : integer read GetValue write SetValue;
    procedure Loaded; override ;
    procedure ResizeControls; override ;
    procedure SetEnabled(aValue: boolean); override ;
    procedure SetReadOnly(const aValue: boolean); override;
    function GetReadOnly: boolean; override;
    property MaxValue : integer read GetMaxValue write SetMaxValue ;
    property MinValue : integer read GetMinValue write SetMinValue ;
    property ReadOnly : boolean read GetReadOnly write SetReadOnly ;
    property Increment : integer read GetIncrement write SetIncrement ;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy ; override ;
    procedure SetFocus; override;
    procedure Translate; override;
    function Text : string ;
    procedure Clear;override;
    procedure Display(const aQuery: TGQuery); override;  // display the value(s)
    procedure AssignSQLParam(const aParam: TGSqlParam); override;
  end;


type
  TGSpinEdit = class(TCustomGSpinEdit)
  published
    { Published declarations }
    property Align;
    property Anchors;
    property BorderSpacing;
    property Caption;
    property CaptionWidth;
    property Color;
    property Constraints;
    property Enabled;
    property Font;
    property Increment;
    property MaxValue;
    property MinValue;
    property OnChange;
    property OnClick;
    property OnEnter;
    property OnExit;
    Property OnKeyDown;
    property OnKeyPress;
    Property OnKeyUp;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnResize;
    property ParentFont;
    property PopupMenu;
    property ReadOnly;
    property TabStop;
    property TabOrder;
    property Value;
   end;

procedure Register;

implementation

uses
  GTranslations,
  GTranslationsBase;

procedure Register;

begin
  RegisterComponents('Gestinux',[TGSpinEdit]);
end;

{ TCustomGSpinEdit }

function TCustomGSpinEdit.GetMaxValue: integer;

begin
  result := FSpinEdit.MaxValue  ;
end;

function TCustomGSpinEdit.GetIncrement: integer;

begin
  result := FSpinEdit.Increment  ;
end;

function TCustomGSpinEdit.GetMinValue: integer;

begin
  result := FSpinEdit.MinValue  ;
end;

function TCustomGSpinEdit.GetReadOnly: boolean;

begin
  result := FSpinEdit.ReadOnly  ;
end;

procedure TCustomGSpinEdit.SetIncrement(const AValue: integer);

begin
  FSpinEdit.Increment := aValue ;
end;

procedure TCustomGSpinEdit.SetMaxValue(const AValue: integer);

begin
  FSpinEdit.MaxValue := AValue ;
  ResizeControls ;
end;

procedure TCustomGSpinEdit.SetMinValue(const AValue: integer);
begin
  FSpinEdit.MinValue := AValue ;
end;

procedure TCustomGSpinEdit.SetReadOnly(const aValue: boolean);

begin
  FSpinEdit.ReadOnly := AValue ;
end;

procedure TCustomGSpinEdit.SetValue(const AValue: integer);

begin
  if (AValue >= MinValue) and (AValue <= MaxValue) then
    FSpinEdit.Value := AValue ;
end;

function TCustomGSpinEdit.GetValue: integer;

begin
  result := FSpinEdit.Value  ;
end;

procedure TCustomGSpinEdit.Change(Sender: TObject);

begin
  FSpinEdit.OnChange := nil ;
  try
    if Assigned(OnChange) then
      OnChange(Self);
  finally
    FSpinEdit.OnChange := @Change ;
  end;
end;

procedure TCustomGSpinEdit.Clear;
begin
  Value := FSpinEdit.MinValue  ;
end;

procedure TCustomGSpinEdit.Display(const aQuery: TGQuery);

begin
  Value := aQuery.FieldByName(FieldName).AsInteger;
end;

procedure TCustomGSpinEdit.AssignSQLParam(const aParam: TGSqlParam);
begin
  aParam.AsInteger := Value;
end;

procedure TCustomGSpinEdit.Loaded;

begin
  inherited ;
  Translate;
  ResizeControls ;
end;

procedure TCustomGSpinEdit.ResizeControls;

begin
  inherited;
  FSpinEdit.Height := Height;
end;

procedure TCustomGSpinEdit.SetEnabled(aValue: boolean);

begin
  FSpinEdit.Enabled := aValue ;
end;

constructor TCustomGSpinEdit.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);
  FSpinEdit := TSpinEdit.Create(Self);
  FSpinEdit.Parent := Self ;
  FSpinEdit.AutoSize := false ;
  FSpinEdit.MaxValue := 32767;
  FSpinEdit.Width := 150;
  FSpinEdit.Top := 0 ;
  FSpinEdit.Alignment := taLeftJustify ;
  FSpinEdit.Font.Style := [fsBold];
  FSpinEdit.ShowHint := true ;
  FSpinEdit.OnChange := @Change;
  DefaultLTROrientation;
  ResizeControls;
end;

destructor TCustomGSpinEdit.Destroy;

begin
  FSpinEdit.Free ;
  inherited Destroy;
end;

procedure TCustomGSpinEdit.SetFocus;

begin
  FSpinEdit.SetFocus ;
end;

//------------------------------------------------------------------------------
// set default orientation
//------------------------------------------------------------------------------
procedure TCustomGSpinEdit.DefaultLTROrientation;

begin
  FSpinEdit.BiDiMode:= bdLeftToRight;
  FSpinEdit.AnchorSide[akLeft].Control := LabelCaption;
  FSpinEdit.AnchorSide[akLeft].Side := asrRight;
  FSpinEdit.AnchorSide[akRight].Control := Self;
  FSpinEdit.AnchorSide[akRight].Side := asrRight;
  FSpinEdit.Anchors := FSpinEdit.Anchors + [akLeft,akRight];
end;

procedure TCustomGSpinEdit.Translate;
begin
  FSpinEdit.Anchors := FSpinEdit.Anchors - [akLeft,akRight];
  inherited Translate;
  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
    begin
    FSpinEdit.BiDiMode:= bdRightToLeft;
    FSpinEdit.AnchorSide[akLeft].Control := Self;
    FSpinEdit.AnchorSide[akLeft].Side := asrLeft;
    FSpinEdit.AnchorSide[akRight].Control := LabelCaption;
    FSpinEdit.AnchorSide[akRight].Side := asrLeft;
    FSpinEdit.Anchors := FSpinEdit.Anchors + [akLeft,akRight];
    end;

  FSpinEdit.Hint := Hint ;
end;

function TCustomGSpinEdit.Text: string;
begin
  result := IntToStr(FSpinEdit.Value);
end;

initialization
  // resource file for components images
  {$I lrs/gspinedit.lrs}

end.
