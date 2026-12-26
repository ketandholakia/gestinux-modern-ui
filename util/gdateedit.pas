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
unit GDateEdit;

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

  { TCustomGDateEdit }

  TCustomGDateEdit = class(TCustomGLabelEdit)
  private
    FTextDate: string;
    FCalendarButton: TBitBtn;
    FDateEdit: TEdit;
    FCalendarDialog: TCalendarDialog;
    procedure DefaultLTROrientation;
    function GetReadOnly: boolean;
    function GetText: string;
    procedure SetText(const AValue: string);
    procedure SetDate(const AValue: TDateTime);
    procedure SetEditSize;
    procedure SetReadOnly(AValue: boolean);
    function GetDate: TDateTime;
    procedure Change(Sender: TObject);
  protected
    property Date: TDateTime read GetDate write SetDate stored False;
    property Text: string read GetText write SetText stored False;
    property ReadOnly: boolean read GetReadOnly write SetReadOnly;
    procedure Loaded; override;
    procedure SetEnabled(aValue: boolean); override;
    procedure CalendarClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Translate; override;
    procedure SetFocus; override;
    procedure ResizeControls; override;
    procedure Clear; override;
    procedure Display(const aQuery: TGQuery); override;  // display the value(s)
    procedure AssignSQLParam(const aParam: TGSqlParam); override;
  end;

type
  TGDateEdit = class(TCustomGDateEdit)
  public
    property Date;
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property Caption;
    property CaptionWidth;
    property NoCaption;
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
    property ReadOnly;
    property TabOrder;
    property TabStop;
    property Text;
    property Visible;
  end;

type

  { TCustomGPeriodEdit }

  TCustomGPeriodEdit = class(TCustomGLabelEdit)
  private
    FStartDateEdit: TGDateEdit;
    FEndDateEdit: TGDateEdit;
    FReadOnly: boolean;
    FEnabled: boolean;
    procedure DefaultLTROrientation;
    function GetStartDate: TDateTime;
    function GetStartText: string;
    procedure SetStartDate(const AValue: TDateTime);
    procedure SetStartText(const AValue: string);
    function GetEndDate: TDateTime;
    function GetEndText: string;
    procedure SetEndDate(const AValue: TDateTime);
    procedure SetEndText(const AValue: string);
    procedure SetReadOnly(AValue: boolean);
    procedure Change(Sender: TObject);
  protected
    procedure SetEnabled(AValue: boolean); override;
    property StartDate: TDateTime read GetStartDate write SetStartDate;
    property StartText: string read GetStartText write SetStartText;
    property EndDate: TDateTime read GetEndDate write SetEndDate;
    property EndText: string read GetEndText write SetEndText;
    procedure Loaded; override;
    procedure ResizeControls; override;
    property ReadOnly: boolean read FReadOnly write SetReadOnly;
    property Enabled: boolean read FEnabled write SetEnabled;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Translate; override;
    procedure SetFocus; override;
    procedure Validate;
    procedure Clear; override;
    procedure Display(const aQuery: TGQuery); override;  // display the value(s)
    procedure AssignSQLParam(const aParam: TGSqlParam); override;
  end;

type
  TGPeriodEdit = class(TCustomGPeriodEdit)
  public
    property StartDate;
    property EndDate;
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property Caption;
    property CaptionWidth;
    property Color;
    property Enabled;
    property NoDbLink;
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
    property ReadOnly;
    property TabOrder;
    property TabStop;
    property StartText;
    property EndText;
    property Visible;
  end;


function RelativeDate(const aText: string): boolean;
function LangIndepSymbolicDateToStr(const aText: string): string;
function LangIndepStrToDate(const aText: string): TDateTime;
function LangIndepStrToSymbolicDate(const aText: string): string;

procedure Register;

implementation

uses
  GCommon,
  GTranslations,
  GTranslationsBase,
  GMessage;

procedure Register;
begin
  RegisterComponents('Gestinux', [TGDateEdit, TGPeriodEdit]);
end;

//==============================================================================
//       Date functions
//==============================================================================

//------------------------------------------------------------------------------------------------
//   Returns true if the date is given as a symbolic code
//   Up to now, the only symbolic code is 'M [+|-  n' for first day of -n st month
//   TODO : process other relative dates
//------------------------------------------------------------------------------------------------
function RelativeDate(const aText: string): boolean;

var
  Text: string;

begin
  Text := uppercase(trim(aText));
  Result := (Pos('BM', Text) = 1) or (Pos('EM', Text) = 1);
end;

//------------------------------------------------------------------------------------------------
//  Get first date of a month relative to today  (BM [+|-  n ]
//------------------------------------------------------------------------------------------------
function Get_BM_Date(const aText: string): TDateTime;

var
  Text: string;
  D, M, Y: word;
  MI: integer;

begin
  Text := uppercase(trim(aText));
  DecodeDate(Now, Y, M, D);
  if (length(Text) > 1) then
  begin
    MI := M + StrToIntDef(Copy(Text, 3, length(Text) - 1), 0);
    while MI <= 0 do
    begin
      MI += 12;
      Y -= 1;
    end;
    while MI > 12 do
    begin
      MI -= 12;
      Y += 1;
    end;
    M := MI;
  end;

  Result := EncodeDate(Y, M, 1);
end;

//------------------------------------------------------------------------------------------------
//  Get last day of a month relative to today  (EM [+|-  n ]
//------------------------------------------------------------------------------------------------
function Get_EM_Date(const aText: string): TDateTime;

var
  D, M, Y: word;

begin
  DecodeDate(Get_BM_Date(aText), Y, M, D);
  M += 1;
  if M > 12 then
  begin
    M := 1;
    Y += 1;
  end;
  Result := EncodeDate(Y, M, 1) - 1;
end;

//------------------------------------------------------------------------------------------------
//   Convert a relative date into an absolute
//------------------------------------------------------------------------------------------------
function ComputeDate(const aText: string;
  const aDefaultDate: TDateTime): TDateTime;

var
  Text: string;

begin
  Text := Uppercase(Trim(aText));
  if Pos('BM', Text) = 1 then
    Result := Get_BM_Date(Text)
  else if Pos('EM', Text) = 1 then
    Result := Get_EM_Date(Text)
  else
  begin
    Result := 0;
    DisplayMessage(nil, 'General', 'InvalidDate', [aText, FormatSettings.ShortDateFormat],
      mtWarning, '');
    Abort;
  end;
end;

//----------------------------------------------------------------------------------------------
//  If symbolic, date is stored as-is
//  Else it is decoded and stored in a language independent format
//----------------------------------------------------------------------------------------------
function LangIndepSymbolicDateToStr(const aText: string): string;
begin
  if (aText = '') or RelativeDate(aText) then
    Result := aText
  else
    Result := FormatDateTime('yyyy-mm-dd', StrToDate(aText));
end;

//--------------------------------------------------------------------------
//  Convert a string to a date, regardless the local date format settings
//--------------------------------------------------------------------------
function LangIndepStrToDate(const aText: string): TDateTime;

var
  OldDateFormat: string;
  OldDateSeparator: char;

begin
  if aText = '' then
    Result := 0
  else
  begin
    OldDateFormat := DefaultFormatSettings.ShortDateFormat;
    OldDateSeparator := DefaultFormatSettings.DateSeparator;
    try
      DefaultFormatSettings.ShortDateFormat := 'YYYY-MM-DD';
      DefaultFormatSettings.DateSeparator := '-';
      try
        Result := StrToDate(aText);
      except
        Result := 0;
      end;
    finally
      DefaultFormatSettings.ShortDateFormat := OldDateFormat;
      DefaultFormatSettings.DateSeparator := OldDateSeparator;
    end;
  end;
end;

//--------------------------------------------------------------------------
//  Convert a date parameter in the local format, only when it is not symbolic
//--------------------------------------------------------------------------
function LangIndepStrToSymbolicDate(const aText: string): string;

begin
  if (aText = '') or RelativeDate(aText) then
    Result := aText
  else
    Result := DateToStr(LangIndepStrToDate(aText));
end;

//------------------------------------------------------------------------------------------------
//               TCustomGDateEdit
//------------------------------------------------------------------------------------------------

function TCustomGDateEdit.GetReadOnly: boolean;

begin
  Result := FDateEdit.ReadOnly;
end;

//-----------------------------------------------------------------------------
//   returns the displayed text
//-----------------------------------------------------------------------------
function TCustomGDateEdit.GetText: string;

begin
  Result := FDateEdit.Text;
  FTextDate := Result;
end;

//-----------------------------------------------------------------------------
//   assign a valid formatted date or a symbolic relative date
//-----------------------------------------------------------------------------
procedure TCustomGDateEdit.SetText(const AValue: string);

begin
  FTextDate := aValue;
  FDateEdit.Text := AValue;
end;

//-----------------------------------------------------------------------------
//   get the absolute date, or computed relative date
//-----------------------------------------------------------------------------
function TCustomGDateEdit.GetDate: TDateTime;

begin
  if RelativeDate(Text) then
    Result := ComputeDate(Text, Now)
  else if trim(Text) = '' then
    Result := 0
  else
    try
      Result := GStrToDate(Text);
    except
      raise Exception.Create (Format(TranslateText('General', 'InvalidDate'), [Text, FormatSettings.ShortDateFormat]) );
    end;
end;

//-----------------------------------------------------------------------------
//   assign a valid absolute date (including 0 which is blank)
//-----------------------------------------------------------------------------
procedure TCustomGDateEdit.SetDate(const AValue: TDateTime);

begin
  if AValue = 0 then
    FDateEdit.Text := ''
  else
  begin
    FDateEdit.Text := DateToStr(AValue);
  end;
end;

procedure TCustomGDateEdit.SetReadOnly(AValue: boolean);

begin
  FDateEdit.ReadOnly := AValue;
  FCalendarButton.Visible := not AValue;
end;

procedure TCustomGDateEdit.Change(Sender: TObject);
begin
  FDateEdit.OnChange := nil;
  try
    if Assigned(OnChange) then
      OnChange(Self);
  finally
    FDateEdit.OnChange := @Change;
  end;
end;

//---------------------------------------------------------------------------
//  Set width of the TEdit to enter date
//  TODO : compute the optimal with something like
//---------------------------------------------------------------------------
procedure TCustomGDateEdit.SetEditSize;

begin
  FDateEdit.ClientWidth := 100;
  FDateEdit.MaxLength := Length(FormatSettings.ShortDateFormat);
  // minimize width (does nothing if right anchored)
  Width := CaptionWidth + FDateEdit.Width + FCalendarButton.Width;
end;

//---------------------------------------------------------------------------
//  Set date to NULL
//---------------------------------------------------------------------------
procedure TCustomGDateEdit.Clear;
begin
  FDateEdit.Text := EmptyString;
end;

procedure TCustomGDateEdit.Display(const aQuery: TGQuery);

begin
  Date := aQuery.FieldByName(FieldName).AsDateTime;
end;

procedure TCustomGDateEdit.AssignSQLParam(const aParam: TGSqlParam);
begin
  aParam.AsDateTime := Date ;
end;

procedure TCustomGDateEdit.Loaded;
begin
  inherited;
  ResizeControls;
  SetEditSize;
  FDateEdit.Hint := Hint;
  Text := '';
end;

procedure TCustomGDateEdit.ResizeControls;

begin
  inherited ResizeControls;
end;

procedure TCustomGDateEdit.SetEnabled(aValue: boolean);
begin
  FDateEdit.Enabled := aValue;
  FCalendarButton.Enabled := aValue;
end;

procedure TCustomGDateEdit.CalendarClick(Sender: TObject);

begin
  if Date = 0 then
    FCalendarDialog.Date := Now
  else
    try
      FCalendarDialog.Date := Date;
    except
      FCalendarDialog.Date := Now;
    end;
  FCalendarDialog.Title := Caption;
  if FCalendarDialog.Execute then
    Date := FCalendarDialog.Date;
end;

constructor TCustomGDateEdit.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [CSACCEPTSCONTROLS];

  FTextDate := '';

  // TBitBtn
  FCalendarButton := TBitBtn.Create(Self);
  FCalendarButton.Parent := Self;
  FCalendarButton.Name := Name + '_CalBtn';
  FCalendarButton.Width := Height;
  FCalendarButton.Height := Height;
  FCalendarButton.Top := 0;
  FCalendarButton.LoadGlyphFromLazarusResource('tgdateedit_calendar');
  FCalendarButton.Caption := '';
  FCalendarButton.Spacing := 1;
  FCalendarButton.TabStop := False;
  FCalendarButton.OnClick := @CalendarClick;
  FCalendarButton.ShowHint := True;

  // TEdit
  FDateEdit := TEdit.Create(Self);
  FDateEdit.Parent := Self;
  FDateEdit.Name := Name + '_Edit';
  FDateEdit.AutoSize := False;
  FDateEdit.Width := 150;
  FDateEdit.Top := 0;
  FDateEdit.Height := Height ;
  FDateEdit.Alignment := taLeftJustify;
  FDateEdit.Font.Style := [fsBold];
  FDateEdit.ShowHint := True;
  FDateEdit.ParentColor := false ;
  FDateEdit.Text := '';
  FDateEdit.OnChange := @Change;

  // TCalendarDialog
  FCalendarDialog := TCalendarDialog.Create(FCalendarButton);
  FCalendarDialog.DialogPosition := poOwnerFormCenter;

  // set default orientation
  DefaultLTROrientation;

  if csDesigning in ComponentState then
    ResizeControls ;

end;

destructor TCustomGDateEdit.Destroy;
begin
  FDateEdit.Free;
  inherited Destroy;
end;

//------------------------------------------------------------------------------
// set default orientation
//------------------------------------------------------------------------------
procedure TCustomGDateEdit.DefaultLTROrientation;

begin
  FCalendarButton.AnchorSide[akLeft].Control := LabelCaption;
  FCalendarButton.AnchorSide[akLeft].Side := asrRight;
  FCalendarButton.Anchors := FCalendarButton.Anchors + [akLeft];

  FDateEdit.BiDiMode:= bdLeftToRight;
  FDateEdit.Alignment := taLeftJustify ;
  FDateEdit.AnchorSide[akLeft].Control := FCalendarButton;
  FDateEdit.AnchorSide[akLeft].Side := asrRight;
  FDateEdit.AnchorSide[akRight].Control := Self;
  FDateEdit.AnchorSide[akRight].Side := asrRight;
  FDateEdit.Anchors := FDateEdit.Anchors + [akLeft,akRight];
end;

procedure TCustomGDateEdit.Translate;

begin
  // must be before inherited Translate to allow Label alignment
  FDateEdit.Anchors := FDateEdit.Anchors - [akLeft,akRight];
  FCalendarButton.Anchors := FCalendarButton.Anchors - [akLeft,akRight];
  inherited Translate;
  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
    begin
    FCalendarButton.AnchorSide[akRight].Control := LabelCaption;
    FCalendarButton.AnchorSide[akRight].Side := asrLeft;
    FCalendarButton.Anchors := FCalendarButton.Anchors + [akRight];
    FDateEdit.BiDiMode:= bdRightToLeft;
    FDateEdit.AnchorSide[akRight].Control := FCalendarButton;
    FDateEdit.AnchorSide[akRight].Side := asrLeft;
    FDateEdit.AnchorSide[akLeft].Control := Self;
    FDateEdit.AnchorSide[akLeft].Side := asrLeft;
    FDateEdit.Anchors := FDateEdit.Anchors + [akRight,akLeft];
    FDateEdit.Alignment := taRightJustify ;
    end;

  if not (csDesigning in ComponentState) then
    FDateEdit.Hint := Hint ;

  FCalendarDialog.CancelCaption :=
    TranslateText('General', 'DateEdit.Cancel', 'Cancel');
  FCalendarDialog.OKCaption := TranslateText('General', 'DateEdit.OK', 'OK');
end;

procedure TCustomGDateEdit.SetFocus;
begin
  FDateEdit.SetFocus;
end;

function TCustomGPeriodEdit.GetStartDate: TDateTime;
begin
  Result := FStartDateEdit.Date;
end;

function TCustomGPeriodEdit.GetStartText: string;
begin
  Result := FStartDateEdit.Text;
end;

procedure TCustomGPeriodEdit.SetStartDate(const AValue: TDateTime);
begin
  FStartDateEdit.Date := AValue;
end;

procedure TCustomGPeriodEdit.SetStartText(const AValue: string);
begin
  FStartDateEdit.Text := AValue;
end;

function TCustomGPeriodEdit.GetEndDate: TDateTime;
begin
  Result := FEndDateEdit.Date;
end;

function TCustomGPeriodEdit.GetEndText: string;
begin
  Result := FEndDateEdit.Text;
end;

procedure TCustomGPeriodEdit.SetEndDate(const AValue: TDateTime);
begin
  FEndDateEdit.Date := AValue;
end;

procedure TCustomGPeriodEdit.SetEndText(const AValue: string);
begin
  FEndDateEdit.Text := AValue;
end;

procedure TCustomGPeriodEdit.SetReadOnly(AValue: boolean);
begin
  FReadOnly := aValue;
  FStartDateEdit.ReadOnly := aValue;
  FEndDateEdit.ReadOnly := aValue;
end;

procedure TCustomGPeriodEdit.Change(Sender: TObject);
begin
  FStartDateEdit.OnChange := nil;
  FEndDateEdit.OnChange := nil;
  try
    if Assigned(OnChange) then
      OnChange(Self);
  finally
    FStartDateEdit.OnChange := @Change;
    FEndDateEdit.OnChange := @Change;
  end;
end;

procedure TCustomGPeriodEdit.Clear;
begin
  FStartDateEdit.Clear;
  FEndDateEdit.Clear;
end;

procedure TCustomGPeriodEdit.Display(const aQuery: TGQuery);

begin
  StartDate := aQuery.FieldByName(FieldName+'Start').AsInteger ;
  EndDate := aQuery.FieldByName(FieldName+'End').AsInteger;
end;

procedure TCustomGPeriodEdit.AssignSQLParam(const aParam: TGSqlParam);
begin
  exit;
end;

procedure TCustomGPeriodEdit.Loaded;
begin
  inherited Loaded;
  ResizeControls;
  FStartDateEdit.Hint := Hint;
  FStartDateEdit.OnChange := @Change;
  FStartDateEdit.Text := '';

  FEndDateEdit.Hint := Hint;
  FEndDateEdit.OnChange := @Change;
  FEndDateEdit.Text := '';
  Translate;
end;

procedure TCustomGPeriodEdit.ResizeControls;

begin
  inherited ResizeControls;
  FStartDateEdit.ResizeControls;
  FEndDateEdit.ResizeControls;
end;

procedure TCustomGPeriodEdit.Validate;

begin
  if (EndDate > 0) and (StartDate > EndDate) then
  begin
    DisplayMessage(nil, 'General', 'StartDateAfterEndDate', [], mtWarning, '');
    Abort;
  end;
end;

procedure TCustomGPeriodEdit.SetEnabled(AValue: boolean);

begin
  FEnabled := aValue;
  FStartDateEdit.Enabled := aValue;
  FEndDateEdit.Enabled := aValue;
end;

constructor TCustomGPeriodEdit.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);

  FStartDateEdit := TGDateEdit.Create(Self);
  FStartDateEdit.Parent := Self;
  FStartDateEdit.Name := Name + '_StartDateEdit';
  // no default top align
  FStartDateEdit.Align := AlNone;
  FStartDateEdit.BorderSpacing.Around := 0;
  FStartDateEdit.Top := 0;
  FStartDateEdit.Height := Height;
  // no caption, we use only the ancestor caption
  FStartDateEdit.NoCaption := True;

  FEndDateEdit := TGDateEdit.Create(Self);
  FEndDateEdit.Parent := Self;
  FEndDateEdit.Name := Name + '_EndDateEdit';
  FEndDateEdit.Align := AlNone;
  FEndDateEdit.BorderSpacing.Around := 0;
  FEndDateEdit.Top := 0;
  FEndDateEdit.Height := Height;
  FEndDateEdit.Caption := 'to';
  FEndDateEdit.CaptionWidth := 20;

  Enabled := True;

  if csDesigning in ComponentState then
    ResizeControls;
end;

destructor TCustomGPeriodEdit.Destroy;

begin
  FStartDateEdit.Destroy;
  FEndDateEdit.Destroy;
  inherited Destroy;
end;

//------------------------------------------------------------------------------
// set default orientation
//------------------------------------------------------------------------------
procedure TCustomGPeriodEdit.DefaultLTROrientation;

begin
  FStartDateEdit.AnchorSide[akLeft].Control := LabelCaption;
  FStartDateEdit.AnchorSide[akLeft].Side := asrRight;
  FStartDateEdit.Anchors := FStartDateEdit.Anchors + [akLeft];

  FEndDateEdit.AnchorSide[akLeft].Control := FStartDateEdit;
  FEndDateEdit.AnchorSide[akLeft].Side := asrRight;
  FEndDateEdit.Anchors := FEndDateEdit.Anchors + [akLeft];
end;

//------------------------------------------------------------------------------
procedure TCustomGPeriodEdit.Translate;

begin
  // must be before inherited Translate to allow Label alignment
  FStartDateEdit.Anchors := FStartDateEdit.Anchors - [akLeft,akRight];
  FEndDateEdit.Anchors := FEndDateEdit.Anchors - [akLeft,akRight];
  inherited Translate;
  // translate calendar
  FStartDateEdit.Translate;
  FEndDateEdit.Translate;
  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
    begin
    FStartDateEdit.AnchorSide[akRight].Control := LabelCaption;
    FStartDateEdit.AnchorSide[akRight].Side := asrLeft;
    FStartDateEdit.Anchors := FStartDateEdit.Anchors + [akRight];
    FStartDateEdit.Color:= clSkyBlue;
    FEndDateEdit.AnchorSide[akRight].Control := FStartDateEdit;
    FEndDateEdit.AnchorSide[akRight].Side := asrLeft;
    FEndDateEdit.Anchors := FEndDateEdit.Anchors + [akRight];
    end;

  // translate
  FEndDateEdit.Hint := FStartDateEdit.Hint;
  FEndDateEdit.Caption := TranslateText('General', 'EndDate.Caption', 'to');
  FEndDateEdit.CaptionWidth := Canvas.TextWidth(FEndDateEdit.Caption + '_:_');
end;

procedure TCustomGPeriodEdit.SetFocus;

begin
  FStartDateEdit.SetFocus;
end;


initialization
  // resource file for components images
  {$I lrs/gdateedit.lrs}

end.
