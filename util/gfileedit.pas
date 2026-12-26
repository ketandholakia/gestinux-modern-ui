//**********************************************************//
//    Copyright (c) 2010-2019 M.R.IT                        //
//                                                          //
// The source code of gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit GFileEdit;

{$mode objfpc}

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
  GCommon,
  GLabel,
  GEditButton;

type
  { TCustomGFileEdit }

  TCustomGFileEdit = class(TCustomGEditButton)
  private
    FOpenDialog: TFileDialog;
    FFileName: TFileName;
    FFilter: string;
    FInitialDir: TFileName;
    FSave: boolean;
    function GetDefaultExtension: string;
    procedure SetFileName(AValue: TFileName);
    procedure SetInitialDir(AValue: TFileName);
    procedure ButtonClick(Sender: TObject);
  protected
    function GetNoDbLink: boolean; override;
    procedure Loaded; override;
    procedure ChangeEdit(Sender: TObject); override;
    property FileName: TFileName read FFileName write SetFileName;
    property Filter: string read FFilter write FFilter;
    property InitialDir: TFileName read FInitialDir write SetInitialDir;
    property Save: boolean read FSave write FSave;
    // a file name should never be stored in a Database
    property NoDbLink: boolean read GetNoDbLink default True;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;


  { TGFileEdit }

  TGFileEdit = class(TCustomGFileEdit)
  public
    property Filename;
    property InitialDir;
  published
    property Align default alTop;
    property Anchors;
    property BorderSpacing;
    property BorderStyle;
    property Caption;
    property CaptionWidth;
    property Color;
    property DirectInput;
    property Enabled;
    property Filter;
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
    property Save;
    property TabOrder;
    property TabStop;
    property Visible;
  end;

procedure Register;

implementation

uses LCLProc;

procedure Register;
begin
  RegisterComponents('Gestinux', [TGFileEdit]);
end;

{---------------------------------------- TCustomGFileEdit --------------}

procedure TCustomGFileEdit.SetFileName(AValue: TFileName);
begin
  if FFileName = AValue then
    Exit;
  FFileName := AValue;
  Text := AValue;
end;

procedure TCustomGFileEdit.SetInitialDir(AValue: TFileName);
begin
  if FInitialDir = AValue then
    Exit;
  FOpenDialog.InitialDir := AValue;
  FInitialDir := AValue;
end;

// -----------------------------------------------------------------------------
// find default extension from 1st item of the filter
// -----------------------------------------------------------------------------
function TCustomGFileEdit.GetDefaultExtension: string;

var
  FilterList: TStringList;
  FirstItem: string;

begin
  Result := '';
  FilterList := TStringList.Create;
  try
    // first line
    FilterList.Delimiter := '|';
    FilterList.DelimitedText := Filter;
    if FilterList.Count < 1 then
      exit;
    FirstItem := FilterList[1];

    // extension
    FilterList.Delimiter := '.';
    FilterList.DelimitedText := FirstItem;
    if FilterList.Count < 2 then
      exit;
    Result := lowercase(FilterList[1]);
  finally
    FilterList.Free;
  end;
end;

function TCustomGFileEdit.GetNoDbLink: boolean;
begin
  // never store in database a filename (system dependant)
  Result := True;
end;

//-----------------------------------------------------------------------------
//  Click button to select file
//-----------------------------------------------------------------------------
procedure TCustomGFileEdit.ButtonClick(Sender: TObject);

var
  DirName: TFileName;

begin
  FOpenDialog.Title := Hint;
  FOpenDialog.FileName := ExtractFileName(FileName);
  FOpenDialog.Filter := FFilter;

  // set initial directory from filename, if valid
  if FileName = '' then
    FOpenDialog.InitialDir := InitialDir
  else
  begin
    DirName := ExtractFilePath(FileName);
    if DirectoryExists(DirName) then
      FOpenDialog.InitialDir := DirName
    else
      FOpenDialog.InitialDir := InitialDir;
  end;

  FOpenDialog.DefaultExt := GetDefaultExtension;

  if FOpenDialog.Execute then
    FileName := FOpenDialog.FileName;

end;

procedure TCustomGFileEdit.Loaded;

begin
  inherited Loaded;
  if Save then
    FOpenDialog := TSaveDialog.Create(Self)
  else
    FOpenDialog := TOpenDialog.Create(Self);
  Translate;
end;

procedure TCustomGFileEdit.ChangeEdit(Sender: TObject);
begin
  FileName := Text;
  inherited ChangeEdit(Sender);
end;

constructor TCustomGFileEdit.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);
  FOpenDialog := nil;
  LRGlyph := 'tgfileedit_search';
  OnButtonClick := @ButtonClick;
end;

destructor TCustomGFileEdit.Destroy;

begin
  if Assigned(FOpenDialog) then
    FreeAndNil(FOpenDialog);
  inherited Destroy;
end;

initialization
  // resource file for components images and button image
  {$I lrs/gfileedit.lrs}

end.
