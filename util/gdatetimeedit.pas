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
unit GDateTimeEdit;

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
  ExtDlgs,
  Buttons,
  EditBtn,
  GLabel,
  GDbConnection,
  Db;

type

  { TCustomGDateTimeEdit }

  TCustomGDateTimeEdit = class(TCustomGLabelEdit)
  private
    FDateEdit: TDateEdit;
    FDirectInput: boolean;
    FTimeEdit: TTimeEdit;
    FReadOnly: boolean;
    FEnabled: boolean;
    function GetDateTime: TDateTime;
    function GetMaxEditWidth(const aEdit: TCustomControl; const aText: string
      ): integer;
    function GetReadOnly: boolean;
    procedure SetDateTime(const AValue: TDateTime);
    procedure SetDirectInput(AValue: boolean);
    procedure SetReadOnly(AValue: boolean);
    procedure Change(Sender: TObject);
    procedure SetEditWidth;
  protected
    procedure SetEnabled(AValue: boolean); override;
    property DateTime: TDateTime read GetDateTime write SetDateTime;
    procedure Loaded; override;
    procedure ResizeControls; override;
    property ReadOnly: boolean read FReadOnly write SetReadOnly;
    property Enabled: boolean read FEnabled write SetEnabled;
    property DirectInput: boolean read FDirectInput write SetDirectInput;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetFocus; override;
    procedure SetEditSize;
    procedure Clear; override;
    procedure Display(const aQuery: TGQuery); override;  // display the value(s)
    procedure AssignSQLParam(const aParam: TGSqlParam); override;
  end;

type
  TGDateTimeEdit = class(TCustomGDateTimeEdit)
  public
    property DateTime;
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property Caption;
    property CaptionWidth;
    property DirectInput;
    property Enabled;
    property NoDbLink;
    property OnChange;
    property OnEnter;
    property OnExit;
    property ReadOnly;
    property TabOrder;
    property TabStop;
    property Visible;
  end;

procedure Register;

implementation

uses
  GCommon,
  GTranslationsBase,
  GMessage,
  GDateEdit;

procedure Register;
begin
  RegisterComponents('Gestinux', [TGDateTimeEdit]);
end;

//==============================================================================
//       Date functions
//==============================================================================

//------------------------------------------------------------------------------------------------
//               TCustomGDateTimeEdit
//------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------
// returns max edit width depending on font
//----------------------------------------------------------------------------
function TCustomGDateTimeEdit.GetMaxEditWidth (const aEdit : TCustomControl; const aText:string): integer;
var
  Bitmap: TBitMap;
begin
Bitmap:=TBitMap.Create;
try
  Bitmap.Canvas.Font.Name:= aEdit.Font.Name ;
  Bitmap.Canvas.Font.PixelsPerInch:= aEdit.Font.PixelsPerInch;
  Bitmap.Canvas.Font.Size := aEdit.Font.Size;
  Bitmap.Canvas.Font.Style := aEdit.Font.Style;
  Result := Bitmap.Canvas.TextWidth(aText);
finally
  Bitmap.free ;
end;
end;

function TCustomGDateTimeEdit.GetReadOnly: boolean;

begin
  Result := FDateEdit.ReadOnly;
end;

//-----------------------------------------------------------------------------
//   get the absolute date
//-----------------------------------------------------------------------------
function TCustomGDateTimeEdit.GetDateTime: TDateTime;

begin
  Result := FDateEdit.Date + FTimeEdit.Time;
end;

//-----------------------------------------------------------------------------
//   assign a valid absolute date
//-----------------------------------------------------------------------------
procedure TCustomGDateTimeEdit.SetDateTime(const AValue: TDateTime);

begin
  FDateEdit.Date := Trunc(AValue);
  FTimeEdit.Time:= AValue - Trunc(AValue);
end;

procedure TCustomGDateTimeEdit.SetDirectInput(AValue: boolean);
begin
  FDateEdit.DirectInput := AValue;
  FTimeEdit.DirectInput := AValue;
  FDirectInput:=AValue;
end;

//---------------------------------------------------------------------------
//  Set width of the TEdit to enter date
//---------------------------------------------------------------------------
procedure TCustomGDateTimeEdit.SetEditSize;

begin
  FDateEdit.MaxLength := Length(FormatSettings.ShortDateFormat);
  FTimeEdit.MaxLength := Length(FormatSettings.ShortTimeFormat);
  SetEditWidth;
end;

procedure TCustomGDateTimeEdit.Display(const aQuery: TGQuery);

begin
  DateTime := aQuery.FieldByName(FieldName).AsDateTime;
end;

procedure TCustomGDateTimeEdit.AssignSQLParam(const aParam: TGSqlParam);
begin
  aParam.AsDateTime := DateTime;
end;

constructor TCustomGDateTimeEdit.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [CSACCEPTSCONTROLS];

  // TDateEdit
  FDateEdit := TDateEdit.Create(Self);
  FDateEdit.Parent := Self;
  FDateEdit.Name := Name + '_DateEdit';
  FDateEdit.AutoSize := False;
  FDateEdit.Width := 150;
  FDateEdit.Top := 0;
  FDateEdit.AnchorToCompanion(akLeft, 0, LabelCaption);
  FDateEdit.Alignment := taLeftJustify;
  FDateEdit.ParentFont:= TRUE;
  FDateEdit.Font.Style := [fsBold];
  FDateEdit.ShowHint := True;
  FDateEdit.Text := '';
  FDateEdit.MaxLength:= Length(DateToStr(Now));
  FDateEdit.OnChange := @Change;

  // TTimeEdit
  FTimeEdit := TTimeEdit.Create(Self);
  FTimeEdit.Parent := Self;
  FTimeEdit.Name := Name + '_TimeEdit';
  FTimeEdit.AutoSize := False;
  FTimeEdit.Width := 150;
  FTimeEdit.Top := 0;
  FTimeEdit.Alignment := taLeftJustify;
  FTimeEdit.ParentFont:= TRUE;
  FTimeEdit.Font.Style := [fsBold];
  FTimeEdit.ShowHint := True;
  FTimeEdit.AnchorToCompanion(akLeft, 0, FDateEdit);
  FTimeEdit.Text := '';
  FTimeEdit.MaxLength:= Length(TimeToStr(Now));
  FTimeEdit.OnChange := @Change;

  if csDesigning in ComponentState then
    ResizeControls;

end;

procedure TCustomGDateTimeEdit.SetReadOnly(AValue: boolean);
begin
  FReadOnly := aValue;
  FDateEdit.ReadOnly := aValue;
  FTimeEdit.ReadOnly := aValue;
end;

procedure TCustomGDateTimeEdit.Change(Sender: TObject);
begin
  FDateEdit.OnChange := nil;
  FTimeEdit.OnChange := nil;
  try
    if Assigned(OnChange) then
      OnChange(Self);
  finally
    FDateEdit.OnChange := @Change;
    FTimeEdit.OnChange := @Change;
  end;
end;

procedure TCustomGDateTimeEdit.SetEditWidth;
var
  ActualDateWidth,ActualTimeWidth,SelfWidth : integer;
begin
  ActualDateWidth := GetMaxEditWidth ( FDateEdit, StringOfChar('M', FDateEdit.MaxLength) );
  ActualTimeWidth := GetMaxEditWidth ( FTimeEdit, TimeToStr(EncodeTime(12,59,59,9))) + 16;
  SelfWidth := Width;
  if CaptionWidth+ActualDateWidth+ActualTimeWidth < SelfWidth then
  begin
    FDateEdit.Align := alNone;
    FDateEdit.Anchors := FDateEdit.Anchors - [akLeft,akRight];
    FDateEdit.ClientWidth:= ActualDateWidth ;
    if CurrentOrientation = loLTR then
      FDateEdit.Left := LabelCaption.Width + 1
    else
      FDateEdit.Left := ClientWidth - FDateEdit.Width - FTimeEdit.Width - LabelCaption.Width;
    FTimeEdit.Align := alNone;
    FTimeEdit.Anchors := FTimeEdit.Anchors - [akLeft,akRight];
    FTimeEdit.ClientWidth:= ActualTimeWidth ;
    if CurrentOrientation = loLTR then
      FTimeEdit.Left := LabelCaption.Width + FDateEdit.Width + 2
    else
      FTimeEdit.Left := ClientWidth - FTimeEdit.Width - LabelCaption.Width;
  end
  else
    begin
    FDateEdit.Align := alLeft;
    FTimeEdit.Align := alClient;
    end;
end;

//---------------------------------------------------------------------------
//  Set date and time to NULL
//---------------------------------------------------------------------------
procedure TCustomGDateTimeEdit.Clear;
begin
  FDateEdit.Clear;
  FTimeEdit.Clear;
end;

procedure TCustomGDateTimeEdit.Loaded;
begin
  inherited Loaded;
  ResizeControls;
  FDateEdit.Hint := Hint;
  FDateEdit.OnChange := @Change;
  FDateEdit.Text := '';

  FTimeEdit.Hint := Hint;
  FTimeEdit.OnChange := @Change;
  FTimeEdit.Text := '';
  Translate;
end;

procedure TCustomGDateTimeEdit.ResizeControls;

begin
  inherited ResizeControls;
  FDateEdit.Height := Height;
  FTimeEdit.Height := Height;
  if Assigned(FDateEdit) and Assigned(FTimeEdit) then
    SetEditWidth;
end;

procedure TCustomGDateTimeEdit.SetEnabled(AValue: boolean);

begin
  FEnabled := aValue;
  FDateEdit.Enabled := aValue;
  FTimeEdit.Enabled := aValue;
end;

destructor TCustomGDateTimeEdit.Destroy;

begin
  FDateEdit.Destroy;
  FTimeEdit.Destroy;
  inherited Destroy;
end;

procedure TCustomGDateTimeEdit.SetFocus;

begin
  FDateEdit.SetFocus;
end;


initialization
  // resource file for components images
  {$I lrs/gdatetimeedit.lrs}

end.
