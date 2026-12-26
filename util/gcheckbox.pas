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
unit GCheckBox;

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
  StdCtrls,
  ExtCtrls,
  Buttons,
  EditBtn,
  GLabel,
  gdbconnection,
  gtheme,
  Db;

type

  { TCustomGCheckBox }

  TCustomGCheckBox = class(TCustomGLabelEdit)
  private
    FCheckBox: TCheckBox;
    procedure DefaultLTROrientation;
    function GetAllowGrayed: boolean;
    procedure SetAllowGrayed(const AValue: boolean);
    procedure SetChecked(const AValue: boolean);
    function GetChecked: boolean;
    function GetState: TCheckBoxState;
    procedure SetState(const AValue: TCheckBoxState);
    procedure Change(Sender: TObject);
  protected
    property Checked: boolean read GetChecked write SetChecked;
    property State: TCheckBoxState read GetState write SetState;
    property AllowGrayed: boolean read GetAllowGrayed write SetAllowGrayed;
    procedure Loaded; override;
    procedure SetEnabled(Value: boolean); override;
    function GetEnabled: boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Enabled read GetEnabled write SetEnabled;
    procedure SetFocus; override;
    procedure Clear; override;
    procedure Display(const aQuery: TGQuery); override;
    procedure AssignSQLParam ( const aParam : TGSqlParam );override;
    procedure Translate; override;
  end;

  TGCheckBox = class(TCustomGCheckBox)
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property BorderStyle;
    property Caption;
    property CaptionWidth;
    property Color;
    property Enabled;
    property OnChange;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property ParentColor;
    property ParentFont;
    property TabOrder;
    property TabStop;
    property Visible;
    property Checked;
    property State;
    property AllowGrayed;
    property NoDbLink;
  end;

procedure Register;

implementation

uses
  GTranslations,
  GTranslationsBase;

procedure Register;
begin
  RegisterComponents('Gestinux', [TGCheckBox]);
end;

procedure TCustomGCheckBox.SetChecked(const AValue: boolean);
begin
  if FCheckBox <> nil then
    FCheckBox.Checked := aValue;
end;

function TCustomGCheckBox.GetState: TCheckBoxState;
begin
  if FCheckBox = nil then
    Result := cbUnchecked
  else
    Result := FCheckBox.State;
end;

function TCustomGCheckBox.GetAllowGrayed: boolean;
begin
  if FCheckBox = nil then
    Result := False
  else
    Result := FCheckBox.AllowGrayed;
end;

procedure TCustomGCheckBox.SetAllowGrayed(const AValue: boolean);
begin
  if FCheckBox <> nil then
    FCheckBox.AllowGrayed := aValue;
end;

function TCustomGCheckBox.GetChecked: boolean;
begin
  if FCheckBox = nil then
    Result := False
  else
    Result := FCheckBox.Checked;
end;

function TCustomGCheckBox.GetEnabled: boolean;
begin
  Result := FCheckBox.Enabled;
end;

procedure TCustomGCheckBox.Change(Sender: TObject);
begin
  FCheckBox.OnChange := nil;
  try
    if Assigned(OnChange) then
      OnChange(Self);
  finally
    FCheckBox.OnChange := @Change;
  end;
end;

procedure TCustomGCheckBox.SetState(const AValue: TCheckBoxState);
begin
  if FCheckBox <> nil then
    FCheckBox.State := aValue;
end;

procedure TCustomGCheckBox.Clear;
begin
  Checked := False;
end;

procedure TCustomGCheckBox.Display(const aQuery: TGQuery);

begin
  Checked := aQuery.FieldByName(FieldName).AsBoolean;
end;

procedure TCustomGCheckBox.AssignSQLParam(const aParam: TGSqlParam);
begin
  if Checked then
    aParam.AsInteger := 1
  else
    aParam.AsInteger := 0;
end;

procedure TCustomGCheckBox.DefaultLTROrientation;

begin
  FCheckBox.AnchorSide[akLeft].Control := LabelCaption;
  FCheckBox.AnchorSide[akLeft].Side := asrRight;
  FCheckBox.Anchors := FCheckBox.Anchors + [akLeft];
end;

procedure TCustomGCheckBox.Translate;
begin
  FCheckBox.Anchors := FCheckBox.Anchors - [akLeft,akRight];
  inherited Translate;
  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
    begin
    FCheckBox.AnchorSide[akRight].Control := LabelCaption;
    FCheckBox.AnchorSide[akRight].Side := asrLeft;
    FCheckBox.Anchors := FCheckBox.Anchors + [akRight];
    FCheckBox.Left := ClientWidth - FCheckBox.Width;
    end;
end;

procedure TCustomGCheckBox.Loaded;
begin
  inherited;
  Translate;
  ResizeControls;
  FCheckBox.Hint := Hint;
end;

procedure TCustomGCheckBox.SetEnabled(Value: boolean);

begin
  inherited;
  if FCheckBox <> nil then
    FCheckBox.Enabled := Value;
end;

constructor TCustomGCheckBox.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [CSACCEPTSCONTROLS];

  // CheckBox
  FCheckBox := TCheckBox.Create(Self);
  FCheckBox.Parent := Self;
  FCheckBox.Width := 100;
  FCheckBox.Top := 0;
  FCheckBox.Caption := '';
  FCheckBox.ShowHint := True;
  FCheckBox.ParentColor := False;
  FCheckBox.Color := clThemeSurface;
  FCheckBox.Font.Name := ThemeFontName;
  FCheckBox.Font.Color := clThemeText;
  FCheckBox.AllowGrayed := False;
  FCheckBox.OnChange := @Change;
  FCheckBox.AnchorToCompanion(akLeft, 0, LabelCaption);
  DefaultLTROrientation;
  if csDesigning in ComponentState then
  begin
    // default alignment
    Align := alTop;
    BorderSpacing.Around := 3;
    ResizeControls;
  end;
end;

destructor TCustomGCheckBox.Destroy;
begin
  FCheckBox.Free;
  inherited Destroy;
end;

procedure TCustomGCheckBox.SetFocus;
begin
  inherited SetFocus;
  FCheckBox.SetFocus;
end;

initialization
  // resource file for component image
  {$I lrs/gcheckbox.lrs}

end.
