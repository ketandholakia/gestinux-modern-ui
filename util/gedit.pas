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
unit GEdit;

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
  gtranslations,
  GLabel,
  GDbConnection,
  GTranslationsBase,
  gtheme,
  Db;

type

  { TCustomGEdit }

  TCustomGEdit = class(TCustomGLabelEdit)
  private
    FEdit     : TEdit          ;
    FCharCase : TEditCharCase ;
    FPassword: Boolean;
    FOnEntryToSql : TEntryToSqlEvent;
    FOnDbToDisplay : TDbToDisplayEvent;
    procedure DefaultLTROrientation;
    function GetMaxLength: integer;
    function GetReadOnly: boolean;
    function getSelText: string;
    function getSelLentgh: integer;
    function getSelStart: integer;
    procedure SetEditWidth;
    procedure SetText(const AValue: string);
    function GetText: string;
    procedure SetCharCase(const AValue: TEditCharCase);
    procedure SetMaxLength(const AValue: integer);
    procedure SetPassWord(const AValue: Boolean);
    procedure Change(Sender: TObject);
  protected
    property Text : string read GetText write SetText;
    procedure Loaded; override ;
    procedure ResizeControls; override ;
    procedure SetEnabled(Value: boolean); override ;
    procedure SetReadOnly(const Value: boolean); override;
    property MaxLength : integer read GetMaxLength write SetMaxLength default 0;
    property ReadOnly : boolean read GetReadOnly write SetReadOnly ;
    property CharCase: TEditCharCase read FCharCase write SetCharCase default ecNormal;
    property Password: Boolean read FPassword write SetPassWord ;
    property OnDbToDisplay : TDbToDisplayEvent read FOnDbToDisplay write FOnDbToDisplay;
    property OnEntryToSql : TEntryToSqlEvent read FOnEntryToSql write FOnEntryToSql;
    property SelText : string read getSelText;
    property SelStart : integer read getSelStart;
    property SelLength : integer read getSelLentgh;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy ; override ;
    procedure SetFocus; override;
    procedure Translate; override;
    procedure Clear;override;
    procedure Display(const aQuery: TGQuery); override;  // display the value(s)
    procedure AssignSQLParam ( const aParam : TGSqlParam );override;
  end;

  TGEdit = class(TCustomGEdit)
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property BorderStyle;
    property Caption;
    property CaptionWidth;
    property Text ;
    property CharCase;
    property Color;
    property Enabled;
    property Font;
    property MaxLength;
    property Password;
    property NoDbLink;
    property OnChange;
    property OnDbToDisplay;
    property OnEnter;
    property OnEntryToSql;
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
    property SelText;
    property SelStart;
    property SelLength;
    property TabOrder;
    property TabStop;
    property Visible;
  end;

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('Gestinux',[TGEdit]);
end;

{ TCustomGEdit }

procedure TCustomGEdit.SetCharCase(const AValue: TEditCharCase);
begin
  if FCharCase=AValue then exit;
  FCharCase:=AValue;
  FEdit.CharCase := AValue ;
end;

procedure TCustomGEdit.SetMaxLength(const AValue: integer);
begin
  if FEdit.MaxLength=AValue then exit;
  FEdit.MaxLength := AValue ;
  if not (csLoading in ComponentState) then
    SetEditWidth;
end;


procedure TCustomGEdit.SetPassWord(const AValue: Boolean);
begin
  if FPassword=AValue then exit;
  FPassword:=AValue;
  if AValue then
  begin
    FEdit.PasswordChar:= '*';
    FEdit.EchoMode := emPassword ;
  end
  else
  begin
    FEdit.PasswordChar:= chr(0);
    FEdit.Echomode := emNormal ;
  end;
end;

function TCustomGEdit.GetText: string;

begin
  if FEdit = nil then
    result := ''
  else
    result := FEdit.Text;
end;

procedure TCustomGEdit.SetText(const AValue: string);

begin
  if FEdit.Text <> aValue then
  begin
    FEdit.Text := aValue ;
    Change (Self);
  end;
end;

function TCustomGEdit.GetReadOnly: boolean;
begin
  result := FEdit.ReadOnly ;
end;

function TCustomGEdit.getSelText: string;
begin
  Result := FEdit.SelText;
end;

function TCustomGEdit.getSelLentgh: integer;
begin
  Result := FEdit.SelLength;
end;

function TCustomGEdit.getSelStart: integer;
begin
  Result := Fedit.SelStart;
end;

function TCustomGEdit.GetMaxLength: integer;
begin
  result := FEdit.MaxLength;
end;

procedure TCustomGEdit.Change(Sender: TObject);

begin
  if Assigned(OnChange) then
    OnChange(Self);
end;

//----------------------------------------------------------------------------
// Compute and set optimal width depending on MaxLength
//----------------------------------------------------------------------------
procedure TCustomGEdit.SetEditWidth ;
var
  ActualWidth,SelfWidth : integer;
begin
if FEdit.MaxLength = 0 then
  FEdit.Align := alClient
else
begin
  // Maxchars > 0
  ActualWidth := GetMaxEditWidth ( FEdit );
  SelfWidth := Width;
  if CaptionWidth+ActualWidth < SelfWidth then
  begin
    FEdit.Align := alNone;
    FEdit.Anchors := FEdit.Anchors - [akLeft,akRight];
    FEdit.ClientWidth:= ActualWidth ;
    if CurrentOrientation = loLTR then
      FEdit.Left := LabelCaption.Width + 1
    else
      FEdit.Left := ClientWidth - FEdit.Width - LabelCaption.Width;
  end
  else
    FEdit.Align := alClient;
  end;
end;

procedure TCustomGEdit.ResizeControls;

begin
  if FEdit <> nil then
  begin
    // Resize edit
    SetEditWidth;
  end;
end;

procedure TCustomGEdit.SetEnabled(Value: boolean);

begin
  FEdit.Enabled := Value ;
end;

procedure TCustomGEdit.SetFocus;

begin
  inherited SetFocus;
  Fedit.SetFocus ;
end;

//------------------------------------------------------------------------------
// set default orientation
//------------------------------------------------------------------------------
procedure TCustomGEdit.DefaultLTROrientation;

begin
  FEdit.BiDiMode:= bdLeftToRight;
  FEdit.Alignment := taLeftJustify ;
  FEdit.AnchorSide[akLeft].Control := LabelCaption;
  FEdit.AnchorSide[akLeft].Side := asrRight;
  FEdit.AnchorSide[akRight].Control := Self;
  FEdit.AnchorSide[akRight].Side := asrRight;
  FEdit.Anchors := FEdit.Anchors + [akLeft,akRight];
end;

procedure TCustomGEdit.Translate;
begin
  // must be before inherited Translate to allow Label alignment
  FEdit.Anchors := FEdit.Anchors - [akLeft,akRight];
  inherited Translate;
  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
    begin
    FEdit.BiDiMode:= bdRightToLeft;
    FEdit.Alignment := taRightJustify ;
    FEdit.AnchorSide[akRight].Control := Self;
    FEdit.AnchorSide[akRight].Side := asrLeft;
    FEdit.Anchors := FEdit.Anchors + [akRight];
    FEdit.Left := ClientWidth - FEdit.Width;
    end;
  FEdit.Font.Name := Font.Name;
  FEdit.Font.Size := Font.Size;
  ResizeControls ;
  if not (csDesigning in ComponentState) then
    FEdit.Hint := Hint ;
end;

procedure TCustomGEdit.SetReadOnly(const Value: boolean);

begin
  inherited SetReadOnly(Value);
  FEdit.ReadOnly := Value ;
  if Value then
    FEdit.ParentColor := True
  else
    FEdit.Color := clWhite;
end;

procedure TCustomGEdit.AssignSQLParam(const aParam: TGSqlParam);

begin
  if assigned (FOnEntryToSql) then
    aParam.AsString := FOnEntryToSql(Text)
  else
    aParam.AsString := Text;
end;

procedure TCustomGEdit.Display (const aQuery : TGQuery);

var
  Field : TField;

begin
  if assigned (FOnDbToDisplay) then
    FOnDbToDisplay(aQuery, FieldName)
  else
    begin
    Field := aQuery.FindField(FieldName);
    if Assigned(Field) then
      Text := Field.AsString ;
    end;
end;

procedure TCustomGEdit.Loaded;

begin
  inherited ;
  Translate ;
end;

procedure TCustomGEdit.Clear;

begin
  Text := '';
end;

constructor TCustomGEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  // TEdit
  FEdit := TEdit.Create(Self);
  FEdit.Parent := Self ;
  FEdit.AutoSize := false ;
  FEdit.Top := 0 ;
  FEdit.Caption := '';
  FEdit.Font.Style := [fsBold];
  FEdit.Font.Name := ThemeFontName;
  FEdit.ShowHint := true ;
  FEdit.ParentColor := false ;
  FEdit.Color := clThemeSurface;
  FEdit.Font.Color := clThemeText;
  FEdit.OnChange := @Change ;

  // set default orientation
  DefaultLTROrientation;

  if csDesigning in ComponentState then
    ResizeControls;
end;

destructor TCustomGEdit.Destroy;
begin
  FEdit.Free ;
  inherited Destroy;
end;

initialization
  // resource file for components images
  {$I lrs/gedit.lrs}

end.
