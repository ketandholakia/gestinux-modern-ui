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
unit GImage;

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
  GPanel,
  GDbConnection,
  GMessage,
  Db;

type

  { TCustomGimage }

  TCustomGimage = class(TCustomGLabelEdit)
  private
    FImage      : TImage ;
    FPanel      : TGPanel;
    FBtnOpen    : TSpeedButton ;
    FInitialDir : TFileName;
    FBtnSave    : TSpeedButton ;
    FBtnClear   : TSpeedButton;
    FOpenDialog : TOpenDialog;
    FSaveDialog : TSaveDialog;
    FReadOnly   : boolean;
    FDefaultExtension: string;
    FFilter:string;
    procedure DefaultLTROrientation;
    procedure FieldToPicture(const aField: TField);
    function getPicture: TPicture;
    function getVisible: boolean;
    procedure PictureToParam(const aParam: TGSqlParam);
    procedure SetPicture(const AValue: TPicture);
    procedure OpenButtonClick(Sender: TObject);
    procedure SaveButtonClick(Sender: TObject);
    procedure ClearButtonClick(Sender: TObject);
  protected
    property Picture : TPicture read getPicture write setPicture;
    procedure Loaded; override ;
    procedure SetReadOnly(aValue: boolean);
    procedure SetVisible(AValue: boolean); override ;
    property ReadOnly : boolean read FReadOnly write SetReadOnly ;
    property Visible : boolean read getVisible write setVisible;
    property InitialDir : TFileName read FInitialDir write FInitialDir;
    property DefaultExtension : string read FDefaultExtension write FDefaultExtension;
    property Filter : string read FFilter write FFilter;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy ; override ;
    procedure Translate; override;
    procedure Clear; override;
    procedure Display(const aQuery: TGQuery); override;
    procedure AssignSQLParam ( const aParam : TGSqlParam );override;
    procedure DropFiles(const FileNames: array of string);
  end;

  TGimage = class(TCustomGimage)
  public
    property InitialDir;
    property Picture; // no need to be published
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property BorderStyle;
    property Caption;
    property Color;
    property CaptionWidth;
    property DefaultExtension;
    property Filter;
    property Enabled;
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
  RegisterComponents('Gestinux',[TGimage]);
end;

function TCustomGimage.getVisible: boolean;
begin
  result := inherited Visible ;
end;

function TCustomGimage.getPicture: TPicture;
begin
  if Assigned(FImage) then
    result := FImage.Picture
  else
    result := nil;
end;

procedure TCustomGimage.SetPicture(const AValue: TPicture);
begin
  FImage.Picture := AValue;
  FBtnSave.Enabled := Assigned(AValue) and (AValue.Height > 0) and (AValue.Width > 0);
  FBtnClear.Enabled := FBtnSave.Enabled;
end;

// Default procedure to load image
procedure TCustomGimage.OpenButtonClick(Sender: TObject);
var
  FileName: TFileName;
  TempPicture : TPicture;

begin
  if not Assigned(FOpenDialog) then
    FOpenDialog := TOpenDialog.Create(Self);
  FOpenDialog.Title := Hint;
  FOpenDialog.FileName := '';
  FOpenDialog.Filter := FFilter;
  FOpenDialog.FilterIndex:= 0;
  FOpenDialog.InitialDir := FInitialDir;
  FOpenDialog.DefaultExt := FDefaultExtension;
  FOpenDialog.Options:=[ofExtensionDifferent,ofPathMustExist,ofEnableSizing,ofViewDetail,ofAutoPreview];
  if FOpenDialog.Execute then
    begin
    FileName := FOpenDialog.FileName;
    try
      if not Assigned(Picture) then
        Picture := TPicture.Create;
      Picture.LoadFromFile (FileName);
      FInitialDir:= ExtractFilePath(FileName);
      if Assigned(OnChange) then
        OnChange(Self);
    except
      on E : EInvalidGraphic do
        DisplayMessage(Parent, 'General', 'InvalidGraphicFile', [FileName], mtWarning, '');
      else
        raise ;
    end;
    end;
end;

procedure TCustomGimage.SaveButtonClick(Sender: TObject);

var
  FileName: TFileName;

begin
  if not Assigned(FSaveDialog) then
    FSaveDialog := TSaveDialog.Create(Self);
  FSaveDialog.Title := Hint;
  FSaveDialog.FileName := '';
  FSaveDialog.Filter := FFilter;
  FSaveDialog.FilterIndex:= 0;
  FSaveDialog.InitialDir := FInitialDir;
  FSaveDialog.DefaultExt := FDefaultExtension;
  FSaveDialog.Options:=[ofExtensionDifferent,ofPathMustExist,ofEnableSizing,ofViewDetail,ofAutoPreview];
  if FSaveDialog.Execute then
    begin
    FileName := FSaveDialog.FileName;
    if FileExists(FileName) then
      if DisplayMessage(Parent, 'General', 'ReplaceExistingFile', [FileName], mtConfirmation, '') <> mrYes then
        exit ;
    Picture.SaveToFile ( FileName );
    FInitialDir:= ExtractFilePath(FileName);
    end;
end;

procedure TCustomGimage.ClearButtonClick(Sender: TObject);
begin
  Clear;
end;

procedure TCustomGimage.Loaded;
begin
  inherited Loaded;
  if FInitialDir = '' then
    FInitialDir := GetUserDir;
  if FFilter = '' then
    FFilter := TranslateText('Images.Filter', 'Image files|*.png;*.jpg;*.jpeg;*.gif;*.xpm;*.bmp|All files|*.*');
  ResizeControls;
  FImage.Hint := Hint;
end;

procedure TCustomGimage.SetVisible(AValue: boolean);
begin
  inherited SetVisible(AValue);
  if (FImage <> nil) and (FImage.Visible <> aValue) then
    FImage.Visible := aValue ;
end;

procedure TCustomGimage.SetReadOnly(aValue: boolean);

begin
  if FReadOnly = aValue then exit ;
  FReadOnly := aValue ;
  FBtnOpen.Enabled := not aValue ;
  FBtnClear.Enabled := FBtnOpen.Enabled;
end;

procedure TCustomGimage.Clear;

begin
  Picture.Clear ;
  if Assigned(OnChange) then
    OnChange(Self);
end;

procedure TCustomGimage.FieldToPicture(const aField: TField );

var
  Stream: TStream;

begin
  assert(aField is TBlobField);
  Stream := TMemoryStream.Create;
  try
    TBlobField(aField).SaveToStream(Stream);
    if Stream.Size = 0 then
      Clear
    else
    begin
      Stream.Position := 0;
      Picture.Pixmap.LoadFromStream(Stream);
      if Assigned(OnChange) then
        OnChange(Self);
    end;
  finally
    Stream.Free;
  end;
end;

procedure TCustomGimage.Display(const aQuery: TGQuery);

begin
  FieldToPicture ( aQuery.FieldByName(FieldName) );
end;

procedure TCustomGimage.PictureToParam(const aParam: TGSqlParam);

var
  Stream: TStream;

begin
  Stream := TMemoryStream.Create;
  try
    Picture.PixMap.SaveToStream(Stream);
    Stream.Position := 0;
    aParam.LoadFromStream(Stream, ftBlob);
  finally
    Stream.Free;
  end;
end;

procedure TCustomGimage.AssignSQLParam(const aParam: TGSqlParam);
begin
  if Assigned(Picture) then
    PictureToParam( aParam )
  else
    aParam.Clear ;
end;

procedure TCustomGimage.DefaultLTROrientation;

begin
  // Anchor panel to caption
  FPanel.AnchorSide[akLeft].Control := LabelCaption;
  FPanel.AnchorSide[akLeft].Side := asrRight;
  FPanel.Anchors := FPanel.Anchors + [akLeft];
  // Anchor image to right side of panel
  FImage.AnchorSide[akLeft].Control := FPanel;
  FImage.AnchorSide[akLeft].Side := asrRight;
  FImage.Anchors := FImage.Anchors + [akLeft];
end;

procedure TCustomGimage.Translate;

begin
  FPanel.Anchors := FPanel.Anchors - [akLeft,akRight];
  FImage.Anchors := FImage.Anchors - [akLeft,akRight];
  inherited Translate;

  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
    begin
    // to caption
    FPanel.AnchorSide[akRight].Control := LabelCaption;
    FPanel.AnchorSide[akRight].Side := asrLeft;
    FPanel.Anchors := FPanel.Anchors + [akRight];
    // Anchor image to left side of panel
    FImage.AnchorSide[akRight].Control := FPanel;
    FImage.AnchorSide[akRight].Side := asrLeft;
    FImage.Anchors := FImage.Anchors + [akRight];
    end;

  if not (csDesigning in ComponentState) then
    FImage.Hint := Hint ;
end;

procedure TCustomGimage.DropFiles(const FileNames: array of string);

begin
  if Length(FileNames) > 1 then
    DisplayMessage(nil, 'General', 'CantLoadOnlyOneImage', [], mtWarning, '');
  try
    Picture.LoadFromFile(FileNames[0]);
    if Assigned(OnChange) then
      OnChange(Self);
  except
    On E: Exception do
      DisplayMessage(nil, 'General', 'CantLoadImage', [e.Message], mtWarning, '');
  end;
end;


constructor TCustomGimage.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  LabelCaption.Layout := tlTop ;
  Height := 120 ;

  // Panel for buttons
  FPanel := TGPanel.Create(Self);
  FPanel.Parent := Self;
  FPanel.Width := 35;
  // Anchor panel to bottom of parent
  FPanel.AnchorSide[akBottom].Control := Self;
  FPanel.AnchorSide[akBottom].Side := asrBottom;
  FPanel.Anchors := FPanel.Anchors + [akBottom];

  // TImage
  FImage := TImage.Create(Self);
  FImage.Parent := Self ;
  FImage.Width := 200 ;
  FImage.Top := 0 ;
  FImage.Font.Style := [fsBold];
  FImage.ShowHint := true ;
  FImage.Stretch:= true;
  FImage.Proportional:=true;
  FImage.Picture := nil;
  // Achor image to bottom of parent
  FImage.AnchorSide[akBottom].Side := asrBottom;
  FImage.AnchorSide[akBottom].Control := Self;
  FImage.Anchors := FImage.Anchors + [akBottom];

  // Open button below label
  FBtnOpen := TSpeedButton.Create(Self);
  FBtnOpen.Parent := FPanel;
  FBtnOpen.Align := alTop;
  FBtnOpen.LoadGlyphFromLazarusResource('tgimage_open');
  // Save button below Open Button
  FBtnSave := TSpeedButton.Create(Self);
  FBtnSave.Parent := FPanel;
  FBtnSave.Align := alTop;
  FBtnSave.LoadGlyphFromLazarusResource('tgimage_save');
  // Clear button below Save Button
  FBtnClear := TSpeedButton.Create(Self);
  FBtnClear.Parent := FPanel;
  FBtnClear.Align := alTop;
  FBtnClear.LoadGlyphFromLazarusResource('tgimage_clear');

  FBtnOpen.OnClick:= @OpenButtonClick;
  FBtnSave.OnClick:= @SaveButtonClick;
  FBtnClear.OnClick:= @ClearButtonClick;

  // Other default properties
  FInitialDir := '';
  FDefaultExtension := 'png';
  if csDesigning in ComponentState then
    ResizeControls;
end;

destructor TCustomGimage.Destroy;
begin
  if Assigned(FOpenDialog) then
    FOpenDialog.Free;
  FImage.Free ;
  FPanel.Free;
  inherited Destroy;
end;

initialization
  // resource file for component image
  // lazres gimage.lrs tgimage.xpm tgimage_clear.xpm tgimage_save.xpm tgimage_open.xpm
  {$I lrs/gimage.lrs}

end.
