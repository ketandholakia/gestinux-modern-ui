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
unit GMemo;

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
  GDbConnection,
  gtheme,
  Db ;

type

  { TCustomGMemo }

  TCustomGMemo = class(TCustomGLabelEdit)
  private
    FMemo     : TMemo          ;
    FMaxLength : integer ;
    procedure DefaultLTROrientation;
    function GetLines: TStrings;
    function GetReadOnly: boolean;
    function getVisible: boolean;
    procedure SetLines(const AValue: TStrings);
    procedure SetText(const AValue: string);
    function GetText: string;
    procedure SetMaxLength(const AValue: integer);
    procedure Change(Sender: TObject);
  protected
    property Text : string read GetText write SetText;
    property Lines : TStrings read GetLines write SetLines ;
    procedure Loaded; override ;
    procedure ResizeControls; override ;
    procedure SetEnabled(Value: boolean); override ;
    procedure SetReadOnly(Value: boolean);
    procedure SetVisible(AValue: boolean); override ;
    property MaxLength : integer read FMaxLength write SetMaxLength ;
    property ReadOnly : boolean read GetReadOnly write SetReadOnly ;
    property Visible : boolean read getVisible write setVisible;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy ; override ;
    procedure SetFocus; override;
    procedure Translate; override;
    procedure Clear; override;
    procedure Display(const aQuery: TGQuery); override;  // display the lines in TMemo
    procedure AssignSQLParam ( const aParam : TGSqlParam );override;
  end;

  TGMemo = class(TCustomGMemo)
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property BorderStyle;
    property Caption;
    property CaptionWidth;
    property Lines ;
    property Text ;
    property Color;
    property Enabled;
    property MaxLength;
    property NoCaption;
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
    property ReadOnly;
    property TabOrder;
    property TabStop;
    property Visible;
  end;

procedure Register;

implementation

uses
  GCommon,
  GTranslationsBase;

procedure Register;
begin
  RegisterComponents('Gestinux',[TGMemo]);
end;

procedure TCustomGMemo.SetMaxLength(const AValue: integer);
begin
  if FMaxLength=AValue then exit;
  FMaxLength:=AValue;
  FMemo.MaxLength := AValue ;
end;

function TCustomGMemo.GetText: string;
begin
  if FMemo = nil then
    result := ''
  else
    result := FMemo.Text;
end;

procedure TCustomGMemo.SetText(const AValue: string);
begin
  FMemo.Text := aValue ;
end;

function TCustomGMemo.GetReadOnly: boolean;
begin
  result := FMemo.ReadOnly ;
end;

function TCustomGMemo.getVisible: boolean;
begin
  result := inherited Visible ;
end;

function TCustomGMemo.GetLines: TStrings;
begin
    result := FMemo.Lines;
end;

procedure TCustomGMemo.SetLines(const AValue: TStrings);

begin
  if aValue <> FMemo.Lines then
    FMemo.Lines.Assign(aValue);
end;

procedure TCustomGMemo.Change(Sender: TObject);

begin
  FMemo.OnChange := nil ;
  try
    if Assigned(OnChange) then
      OnChange(Self);
  finally
    FMemo.OnChange := @Change ;
  end;
end;

procedure TCustomGMemo.SetVisible(AValue: boolean);
begin
  inherited SetVisible(AValue);
  if (FMemo <> nil) and (FMemo.Visible <> aValue) then
    FMemo.Visible := aValue ;
end;

procedure TCustomGMemo.ResizeControls;
begin
  inherited ;
  if FMemo <> nil then
    FMemo.Height := Height ;
end;

procedure TCustomGMemo.SetEnabled(Value: boolean);
begin
  FMemo.Enabled := Value ;
end;

procedure TCustomGMemo.SetFocus;

begin
  inherited SetFocus;
  FMemo.SetFocus ;
end;

procedure TCustomGMemo.SetReadOnly(Value: boolean);

begin
  FMemo.ReadOnly := Value ;
end;

procedure TCustomGMemo.Loaded;

begin
  inherited ;
  Translate ;
  ResizeControls ;
  FMemo.Hint := Hint ;
end;

procedure TCustomGMemo.Clear;

begin
  FMemo.Clear ;
end;

procedure TCustomGMemo.Display(const aQuery: TGQuery);

begin
  FieldToStrings ( aQuery.FieldByName(FieldName), FMemo.Lines );
end;

procedure TCustomGMemo.AssignSQLParam(const aParam: TGSqlParam);
begin
StringsToParam (Lines, aParam);
end;

//------------------------------------------------------------------------------
// set default orientation
//------------------------------------------------------------------------------
procedure TCustomGMemo.DefaultLTROrientation;
begin
  FMemo.BiDiMode:= bdLeftToRight;
  FMemo.Alignment := taLeftJustify ;
  FMemo.AnchorSide[akLeft].Control := LabelCaption;
  FMemo.AnchorSide[akLeft].Side := asrRight;
  FMemo.AnchorSide[akRight].Control := Self;
  FMemo.AnchorSide[akRight].Side := asrRight;
  FMemo.Anchors := FMemo.Anchors + [akLeft,akRight];
end;

procedure TCustomGMemo.Translate;

begin
  FMemo.Anchors := FMemo.Anchors - [akLeft,akRight];
  inherited Translate;
  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
    begin
    FMemo.BiDiMode:= bdRightToLeft;
    FMemo.Alignment := taRightJustify ;
    FMemo.AnchorSide[akRight].Control := LabelCaption;
    FMemo.AnchorSide[akRight].Side := asrLeft;
    FMemo.AnchorSide[akLeft].Control := Self;
    FMemo.AnchorSide[akLeft].Side := asrLeft;
    FMemo.Anchors := FMemo.Anchors + [akRight,akLeft];
    end;

  if not (csDesigning in ComponentState) then
    FMemo.Hint := Hint ;
end;

constructor TCustomGMemo.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  LabelCaption.Layout := tlTop ;

  // TMemo
  FMemo := TMemo.Create(Self);
  FMemo.Parent := Self ;
  FMemo.Width := 200 ;
  FMemo.Top := 0 ;
  FMemo.Font.Style := [fsBold];
  FMemo.Font.Name := ThemeFontName;
  FMemo.ShowHint := true ;
  FMemo.ParentColor := false ;
  FMemo.Color := clThemeSurface;
  FMemo.Font.Color := clThemeText;
  FMemo.OnChange := @Change ;

  DefaultLTROrientation;

  if csDesigning in ComponentState then
    ResizeControls;

end;

destructor TCustomGMemo.Destroy;
begin
  FMemo.Free ;
  inherited Destroy;
end;

initialization
  // resource file for component image
  {$I lrs/gmemo.lrs}

end.
