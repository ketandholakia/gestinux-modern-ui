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
unit GLabel;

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
  GdbConnection,
  gtheme,
  Db,
  GTranslations,
  GTranslationsBase;

type
   TDbToDisplayEvent = procedure (const aQuery: TGQuery; const aFieldName : string) of object;
   TEntryToSqlEvent = function (const aText: string) : string of object;
   TCustomGLabel = class(TCustomLabel)
     // An ancestor of TGPanel only with automatic translation
   protected
     property Anchors;
     property BorderSpacing;
     property Visible;
     property Caption ;
     property Font;
     property Align default AlTop;
     property Alignment default taCenter;
     property Color default clDefault;
     procedure Loaded ; override ;
   public
     procedure Translate;
     constructor Create(Aowner: Tcomponent); override;
   end;

   TGLabel = class(TCustomGLabel)
   published
     // panel properties
     property Anchors;
     property BorderSpacing;
     property Visible;
     property Caption ;
     property Font;
     property Align default AlTop;
     property Alignment default taCenter;
     property Color default clDefault;
   end;

   // TCustomGLabelEdit : An ancestor of all Edit controls in Gestinux
   //                     Made of a TLabel and 1 or more Edit/entry controls
   //                     on a TPanel
   TCustomGLabelEdit = class(TCustomPanel)
   private
     FLabelCaption     : TLabel         ;
     FCaption          : string         ;
     FCaptionWidth     : integer        ;
     FCaptionAlignment : TAlignment     ;
     FCaptionFont      : TFont          ;
     FNoCaption        : boolean        ;
     FReadOnly         : boolean        ;
     FNoDbLink         : boolean        ;
     FEnabled          : boolean        ;
     FOnChange         : TNotifyEvent   ;
     procedure DefaultLTROrientation;
     procedure SetCaption(const aValue: string);
     procedure SetCaptionWidth(const aValue: integer);
     procedure SetCaptionAlignment (const aValue: TAlignment);
     procedure SetCaptionFont (const aValue: TFont);
     procedure SetNoCaption(AValue: boolean);
   protected
     function GetReadOnly : boolean; virtual;
     function GetNoDbLink: boolean; virtual;
     procedure SetReadOnly(const Value: boolean); virtual;
     procedure SetEnabled(Value: boolean); override ;
     procedure SetName(const Value: TComponentName); override;
     property Caption : string read FCaption write SetCaption ;
     property CaptionWidth : integer read FCaptionWidth write SetCaptionWidth;
     property NoCaption : boolean read FNoCaption write SetNoCaption ;
     property CaptionAlignment : TAlignment read FCaptionAlignment write SetCaptionAlignment;
     property CaptionFont : TFont read FCaptionFont write SetCaptionFont;
     property OnChange: TNotifyEvent read FOnChange write FOnChange ;
   public
     procedure Translate; virtual;
     constructor Create(AOwner: TComponent); override;
     destructor Destroy ; override ;
     function LabelCaption : TLabel ;
     function FieldName : string; virtual;
     function GetMaxEditWidth(const aEdit: TEdit): integer;
     procedure Clear; virtual; abstract; // display NULL value
     procedure Display (const aQuery : TGQuery); virtual; abstract; // display the value(s)
     procedure AssignSQLParam ( const aParam : TGSqlParam ); virtual; abstract;  // assign the controls value to query parameter
     procedure ResizeControls; virtual;
     // To prevent saving in database with TGEntryPanel.Save
     property NoDbLink : boolean read GetNoDbLink write FNoDbLink ;
     // To prevent change of data, but allowing copy to clipboard
     property ReadOnly : boolean read GetReadOnly write SetReadOnly ;
   end;

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('Gestinux',[TGLabel]);
end;

//----------------------------------------------------------------------------
// returns max edit width depending on font
//----------------------------------------------------------------------------
function TCustomGLabelEdit.GetMaxEditWidth (const aEdit : TEdit): integer;
var
  Bitmap: TBitMap;
begin
Bitmap:=TBitMap.Create;
try
  Bitmap.Canvas.Font.Name:= aEdit.Font.Name ;
  Bitmap.Canvas.Font.PixelsPerInch:= aEdit.Font.PixelsPerInch;
  Bitmap.Canvas.Font.Size := aEdit.Font.Size;
  Bitmap.Canvas.Font.Style := aEdit.Font.Style;
  Result := Bitmap.Canvas.TextWidth(StringOfChar('W', aEdit.MaxLength+1 ) );
finally
  Bitmap.free ;
end;
end;

procedure TCustomGLabelEdit.SetCaption(const aValue: string);
begin
  FCaption := aValue ;
  if aValue = '' then
    FLabelCaption.Caption := ''
  else
    begin
    if CurrentOrientation = loLTR then
      FLabelCaption.Caption := aValue+' : '
    else
      FLabelCaption.Caption := ' : ' + aValue;
    end;
end;

procedure TCustomGLabelEdit.SetCaptionWidth(const aValue: integer);
begin
  if (FLabelCaption  <> nil) and (FCaptionWidth <> AValue) then
  begin
    FCaptionWidth := AValue ;
    FLabelCaption.Width:= AValue;
  end;
end;

procedure TCustomGLabelEdit.SetCaptionAlignment(const aValue: TAlignment);
begin
  if FCaptionAlignment <> aValue then
  begin
    FCaptionAlignment := aValue ;
    FLabelCaption.Alignment := aValue ;
  end;
end;

procedure TCustomGLabelEdit.SetCaptionFont(const aValue: TFont);
begin
  if not FCaptionFont.IsEqual(aValue) then
  begin
    FLabelCaption.Font.Assign(aValue);
    FLabelCaption.Invalidate;
  end;
end;

procedure TCustomGLabelEdit.SetNoCaption(AValue: boolean);
begin
  if FNoCaption=AValue then Exit;
  FNoCaption:=AValue;
  FLabelCaption.Visible := not aValue ;
  if aValue then
    FLabelCaption.Width := 0 ;
end;

function TCustomGLabelEdit.GetReadOnly: boolean;
begin
  Result := FReadOnly;
end;

procedure TCustomGLabelEdit.ResizeControls;

begin
end;

procedure TCustomGLabelEdit.SetReadOnly(const Value: boolean);

begin
  FReadOnly := Value;
end;

procedure TCustomGLabelEdit.SetEnabled(Value: boolean);

begin
  FEnabled := Value;
end;

procedure TCustomGLabelEdit.SetName(const Value: TComponentName);

begin
  inherited SetName (Value);
  inherited Caption := '';
  if Caption <> Value then
    Caption := Value;
end;

procedure TCustomGLabelEdit.DefaultLTROrientation;

begin
  FLabelCaption.Alignment := taRightJustify;
  FLabelCaption.Align := alLeft;
end;

function TCustomGLabelEdit.GetNoDbLink: boolean;
begin
  // can be overrided in some descendants
  Result := FNoDbLink;
end;

constructor TCustomGLabelEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle -[csSetCaption,csAcceptsControls];

  // a TLabel
  FLabelCaption  := TLabel.Create(Self);
  FLabelCaption.Parent := Self ;
  FLabelCaption.AutoSize := false ;
  FLabelCaption.Layout := tlCenter ;
  FLabelCaption.Width := 150 ;
  FLabelCaption.ParentColor := true;
  FLabelCaption.Transparent := true;
  FLabelCaption.Font.Name := ThemeFontName;
  FLabelCaption.Font.Color := clThemeText;

  // default properties
  BevelOuter := BvNone ;
  Height := 26 ;
  ParentShowHint := true ;
  ParentColor := true;
  Align := alTop ;
  BorderSpacing.Around:= 3;
  NoCaption := false ;
  NoDbLink := false;

  //ResizeControls;

  DefaultLTROrientation;
end;

procedure TCustomGLabelEdit.Translate;

begin
  Caption := TranslateText(Owner.ClassName, Name + '.Caption', Caption );
  Hint := TranslateText(Owner.ClassName, Name + '.Hint', Hint);
  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
    begin
    FLabelCaption.Alignment := taLeftJustify;
    FLabelCaption.Align := alRight;
    end;
end;

destructor TCustomGLabelEdit.Destroy;
begin
  FLabelCaption.Free ;
  inherited Destroy;
end;

function TCustomGLabelEdit.LabelCaption: TLabel;
begin
  result := FLabelCaption ;
end;

function TCustomGLabelEdit.FieldName: string;

begin
  Assert ( copy( Name, 1, 4)= 'Edit', 'Control name '+Name+' must start with ''Edit''');
  result := copy(Name, 5, length(Name) - 4);
end;

constructor TCustomGLabel.Create(Aowner: Tcomponent);

  begin
    inherited Create(Aowner);
    AutoSize := false ;
    Width := 180 ;
    Height := 23 ;
    Layout := tlCenter ;
    ParentShowHint := true ;
    Wordwrap := true ;
    Align := AlTop;
    Alignment := taCenter;
    Font.Name := ThemeFontName;
    Font.Color := clThemeText;
  end;

procedure TCustomGLabel.Loaded;
begin
  inherited Loaded;
  if not (csDesigning in ComponentState) then
    Translate;
end;

procedure TCustomGLabel.Translate;

begin
  inherited;
  Caption := TranslateText(Owner.ClassName, Name + '.Caption', Caption);
  Hint := TranslateText(Owner.ClassName, Name + '.Hint', Hint);
end;

initialization
  // resource file for components images
  {$I lrs/glabel.lrs}

end.
