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
unit GEditButton;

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
  GCommon,
  GLabel,
  gdbconnection,
  Db;

type

  { TCustomGEditButton }

  TCustomGEditButton = class(TCustomGLabelEdit)
  private
    FEdit             : TEdit          ;
    FLabel            : TLabel         ;
    FButton           : TBitBtn        ;
    FId               : TId            ;
    FMaxLength: integer;
    FOnBtnClick       : TNotifyEvent   ;
    FOnChange         : TNotifyEvent   ;
    FDirectInput      : boolean        ;
    FLRGlyph          : string         ;
    procedure DefaultLTROrientation;
    function getVisible: boolean;
    procedure MajEditReadOnly ;
    procedure BtnClick( Sender: TObject);
    function GetHeight: integer;
    function GetText: string;
    procedure SetDirectInput(const AValue: boolean);
    procedure SetHeight(const AValue: integer);
    procedure SetId(const AValue: TId);
    procedure SetLRGlyph(AValue: string);
    procedure SetMaxEditWidth;
    procedure SetMaxLength(AValue: integer);
    procedure SetText(const AValue: string);
    function GetWidth: integer;
    procedure SetWidth(const AValue: integer);
    procedure SetEditWidth;
  protected
    procedure ChangeEdit(Sender: TObject); virtual;
    procedure ResizeControls; override ;
    procedure SetEnabled(Value: boolean); override ;
    procedure SetReadOnly(const Value: boolean); override;
    procedure SetVisible(AValue: boolean); override;
    procedure Loaded; override ;
    property Height : integer read GetHeight write SetHeight ;
    property ReadOnly : boolean read GetReadOnly write SetReadOnly;
    property Width : integer read GetWidth write SetWidth ;
    property Id : Tid read Fid write SetId ;
    property OnButtonClick: TNotifyEvent read FOnBtnClick write FOnBtnClick;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property Text : string read GetText write SetText;
    property DirectInput : boolean read FDirectInput write SetDirectInput default false ;
    property LRGlyph : string read FLRGlyph write SetLRGlyph ;
    property MaxLength : integer read FMaxLength write setMaxLength ;
    property Visible : boolean read getVisible write setVisible;
  public
    procedure Translate; override ;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy ; override ;
    function FieldName : string; override; // name of the Id field
    procedure Clear; override;
    procedure Display(const aQuery: TGQuery); override;  // display the value(s)
    procedure AssignSQLParam ( const aParam : TGSqlParam );override;
  end;

  { TGEditButton }

  TGEditButton = class(TCustomGEditButton)
  public
    constructor Create ( AOwner : TComponent ); override ;
  published
    property Align default alTop ;
    property Anchors;
    property BorderSpacing;
    property BorderStyle;
    property Caption;
    property CaptionWidth;
    property Color;
    property DirectInput;
    property Enabled;
    property Id;
    property MaxLength;
    property OnButtonClick;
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
    property PopupMenu;
    property ReadOnly;
    property TabOrder;
    property TabStop;
    property Text ;
    property Visible;
  end;

procedure Register;

implementation

uses
  GTranslations,
  GTranslationsBase;

procedure Register;
begin
  RegisterComponents('Gestinux',[TGEditButton]);
end;

constructor TGEditButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  LRGlyph := 'tgeditbutton_search';
end;

procedure TCustomGEditButton.MajEditReadOnly;

begin
  FEdit.Visible := not ReadOnly and DirectInput ;
end;

function TCustomGEditButton.getVisible: boolean;
begin
  result := Inherited Visible ;
end;

procedure TCustomGEditButton.BtnClick(Sender: TObject);

var
  OldId : TId ;

begin
  if Assigned(FOnBtnClick) then
  begin
    OldId := Id ;
    FOnBtnClick(Self);
    if Assigned(FOnChange) and (Id <> OldId) then
      FOnChange(Self);
  end;
end;

function TCustomGEditButton.GetHeight: integer;
begin
  result := inherited Height ;
end;

function TCustomGEditButton.GetText: string;

begin
  if FEdit = nil then
    result := ''
  else
    result := FEdit.Text ;
end;

procedure TCustomGEditButton.SetDirectInput(const AValue: boolean);
begin
  if AValue <> FDirectInput then
  begin
    FDirectInput:=AValue;
    MajEditReadOnly ;
  end;
end;

procedure TCustomGEditButton.SetReadOnly(const Value: boolean);

begin
  inherited SetReadOnly(Value);
  if Value <> ReadOnly then
  begin
    FButton.Visible := not Value;
    MajEditReadOnly;
  end;
end;

procedure TCustomGEditButton.SetHeight(const AValue: integer);
begin
  if AValue <> Height then
  begin
    inherited Height := AValue;
    ResizeControls;
  end;
end;

procedure TCustomGEditButton.SetId(const AValue: TId);
begin
  if Fid <> AValue then
  begin
    FId:=AValue;
    if Assigned(OnChange) then
      OnChange(Self);
  end;
end;

procedure TCustomGEditButton.SetLRGlyph(AValue: string);

begin
  if not Assigned(FButton) or (FLRGlyph=AValue) then Exit;
  FButton.LoadGlyphFromLazarusResource(AValue);
  FLRGlyph:=AValue;
end;

procedure TCustomGEditButton.SetMaxLength(AValue: integer);

begin
  if FMaxLength <> AValue then
    begin
    FMaxLength:=AValue;
    if assigned(FEdit) then
      begin
      FEdit.MaxLength := aValue ;
      SetEditWidth;
      end;
    end;
end;

procedure TCustomGEditButton.SetText(const AValue: string);
begin
  if FEdit <> nil then
  begin
    FEdit.Text := aValue ;
    FLabel.Caption := aValue ;
  end;
end;

//----------------------------------------------------------------------------
// When some change is made in the TEdit
//----------------------------------------------------------------------------
procedure TCustomGEditButton.ChangeEdit(Sender: TObject);

begin
  if Assigned(OnChange) then
    OnChange(Self);
end;

function TCustomGEditButton.GetWidth: integer;

begin
  result := inherited Width ;
end;

procedure TCustomGEditButton.SetVisible(AValue: boolean);
begin
  inherited SetVisible(AValue);
  if (FButton <> nil) and (FButton.Visible <> aValue) then
    FButton.Visible := aValue ;
end;

procedure TCustomGEditButton.SetMaxEditWidth ;

begin
  if CurrentOrientation = loLTR then
    begin
    FLabel.Anchors := FLabel.Anchors + [akRight];
    FEdit.Anchors := FEdit.Anchors + [akRight];
    end
  else
    begin
    FLabel.Anchors := FLabel.Anchors + [akLeft];
    FEdit.Anchors := FEdit.Anchors + [akLeft];
    end;
end;

//----------------------------------------------------------------------------
// Compute and set optimal width depending on MaxLength
//----------------------------------------------------------------------------
procedure TCustomGEditButton.SetEditWidth ;
var
  ActualWidth,SelfWidth : integer;
begin
  if FEdit.MaxLength = 0 then
    SetMaxEditWidth
  else
  begin
    // Maxchars > 0
    ActualWidth := GetMaxEditWidth ( FEdit );
    SelfWidth := Width;
    if CaptionWidth+FButton.Width+ActualWidth < SelfWidth then
    begin
      FEdit.Align := alNone;
      FEdit.Anchors := FEdit.Anchors - [akLeft,akRight];
      FEdit.ClientWidth:= ActualWidth - FButton.Width ;
      if CurrentOrientation = loLTR then
        FEdit.Left := LabelCaption.Width + FButton.Width + 1
      else
        FEdit.Left := ClientWidth - FEdit.Width - LabelCaption.Width - FButton.Width -1 ;
    end
    else
      FEdit.Align := alClient;
    end;
end;

procedure TCustomGEditButton.SetWidth(const AValue: integer);
begin
  if inherited Width <> AValue then
  begin
    inherited Width := AValue ;
    ResizeControls ;
  end;
end;

procedure TCustomGEditButton.ResizeControls;

begin
  inherited ;
  if (FButton <> nil) and (FEdit <> nil) and (FLabel <> nil) then
  begin
    // Resize button
    FButton.Height := Height;
    FButton.Width := Height;
    // Resize edit
    FEdit.Height := Height;
    FLabel.Height := Height;
    SetEditWidth;
  end;
end;

procedure TCustomGEditButton.SetEnabled(Value: boolean);

begin
  inherited SetEnabled(Value);
  if assigned(FButton) then
    FButton.Enabled := Value ;
  if DirectInput and assigned(FEdit) then
    FEdit.Enabled := Value ;
end;

procedure TCustomGEditButton.Clear;

begin
  Id := 0 ;
  Text := '';
end;

procedure TCustomGEditButton.Display(const aQuery: TGQuery);

begin
  Id := aQuery.FieldByName(FieldName).AsInteger;
  Text := aQuery.FieldByName(Copy(FieldName,1,Length(FieldName)-2)+'Text').AsString;
end;

procedure TCustomGEditButton.AssignSQLParam(const aParam: TGSqlParam);
begin
  if Id = 0 then
    aParam.Clear
  else
    aParam.AsInteger := Id;
end;

constructor TCustomGEditButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  // TBitBtn
  FButton := TBitBtn.Create(Self) ;
  FButton.Parent := Self ;
  FButton.Width := Height ;
  FButton.Height := Height ;
  FButton.Top := 0 ;
  FButton.Caption := '';
  FButton.Margin := -2 ;
  FButton.TabStop := false ;
  FButton.OnClick := @BtnClick ;
  FButton.ShowHint := true ;

  // no glyph
  LRGlyph := '';

  // TEdit for Direct Input
  FEdit := TEdit.Create(Self);
  FEdit.Parent := Self ;
  FEdit.AutoSize := false ;
  FEdit.Top := 0 ;
  FEdit.Alignment := taLeftJustify ;
  FEdit.Text := '';
  FEdit.Font.Style := [fsBold];
  FEdit.ShowHint := true ;
  FEdit.ParentColor := false ;
  FEdit.OnChange := @ChangeEdit ;
  FEdit.Visible := false ;
  FEdit.Height := Height ;

  // TLabel when ReadOnly
  FLabel := TLabel.Create(Self);
  FLabel.Parent := Self ;
  FLabel.Autosize := false ;
  FLabel.Height := FEdit.Height ;
  FLabel.Top := FEdit.Top ;
  FLabel.Alignment := taLeftJustify ;
  FLabel.Layout:= tlCenter;
  FLabel.Caption := '';
  FLabel.Font.Style := [fsBold];
  FLabel.ShowHint := true ;

  // set default orientation
  DefaultLTROrientation;

  if csDesigning in ComponentState then
    ResizeControls ;

end;

destructor TCustomGEditButton.Destroy;
begin
  FButton.Free;
  FEdit.Free;
  FLabel.Free;
  inherited Destroy;
end;

function TCustomGEditButton.FieldName: string;
begin
  Result:=inherited FieldName+'Id' ;
end;

procedure TCustomGEditButton.Loaded;

begin
  inherited Loaded;
  FButton.LoadGlyphFromLazarusResource(LRGlyph);
  Translate ;
  MajEditReadOnly;
  ResizeControls ;
  FEdit.Hint := Hint ;
end;

procedure TCustomGEditButton.DefaultLTROrientation;

begin
  FButton.AnchorSide[akLeft].Control := LabelCaption;
  FButton.AnchorSide[akLeft].Side := asrRight;
  FButton.Anchors := FButton.Anchors + [akLeft];

  FEdit.BiDiMode:= bdLeftToRight;
  FEdit.Alignment := taLeftJustify ;
  FEdit.AnchorSide[akLeft].Control := FButton;
  FEdit.AnchorSide[akLeft].Side := asrRight;
  FEdit.AnchorSide[akRight].Control := Self;
  FEdit.AnchorSide[akRight].Side := asrRight;
  FEdit.Anchors := FEdit.Anchors + [akLeft,akRight];

  FLabel.Alignment := taLeftJustify ;
  FLabel.AnchorSide[akLeft].Control := FButton;
  FLabel.AnchorSide[akLeft].Side := asrRight;
  FLabel.AnchorSide[akRight].Control := Self;
  FLabel.AnchorSide[akRight].Side := asrRight;
  FLabel.Anchors := FLabel.Anchors + [akRight,akLeft];
end;

procedure TCustomGEditButton.Translate;
begin
  FEdit.Anchors := FEdit.Anchors - [akLeft,akRight];
  FButton.Anchors := FButton.Anchors - [akLeft,akRight];
  FLabel.Anchors := FLabel.Anchors - [akLeft,akRight];
  inherited Translate;
  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
    begin
    FButton.AnchorSide[akRight].Control := LabelCaption;
    FButton.AnchorSide[akRight].Side := asrLeft;
    FButton.Anchors := FButton.Anchors + [akRight];

    FEdit.BiDiMode:= bdRightToLeft;
    FEdit.Alignment := taRightJustify ;
    FEdit.AnchorSide[akRight].Control := FButton;
    FEdit.AnchorSide[akRight].Side := asrLeft;
    FEdit.AnchorSide[akLeft].Control := Self;
    FEdit.AnchorSide[akLeft].Side := asrLeft;
    FEdit.Anchors := FEdit.Anchors + [akRight,akLeft];

    FLabel.Alignment := taRightJustify ;
    FLabel.AnchorSide[akRight].Control := FButton;
    FLabel.AnchorSide[akRight].Side := asrLeft;
    FLabel.AnchorSide[akLeft].Control := Self;
    FLabel.AnchorSide[akLeft].Side := asrLeft;
    FLabel.Anchors := FLabel.Anchors + [akRight,akLeft];
    end;

  if not (csDesigning in ComponentState) then
    begin
    FEdit.Hint := Hint ;
    FButton.Hint := TranslateText ( 'General', 'ButtonSearch.Hint', '');
    end;
end;

initialization
  // resource file for components images
  {$I lrs/geditbutton.lrs}

end.
