//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit GFolderEdit;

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
  { TCustomGFolderEdit }

  TCustomGFolderEdit = class(TCustomGEditButton)
  private
    FDialog: TSelectDirectoryDialog;
    FFolderName: TFileName;
    procedure SetFolderName(AValue: TFileName);
    procedure ButtonClick(Sender: TObject);
  protected
    function GetNoDbLink: boolean; override;
    procedure Loaded; override;
    procedure ChangeEdit(Sender: TObject); override;
    property FolderName: TFileName read FFolderName write SetFolderName;
    // a folder name should never be stored in a Database
    property NoDbLink: boolean read GetNoDbLink default True;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;


  { TGFileEdit }

  TGFolderEdit = class(TCustomGFolderEdit)
  public
    property Foldername;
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
    property OnChange;
    property OnEnter;
    property OnExit;
    property ParentColor;
    property ParentFont;
    property PopupMenu;
    property ReadOnly;
    property TabOrder;
    property TabStop;
    property Visible;
  end;

procedure Register;

implementation

uses LCLProc;

procedure Register;
begin
  RegisterComponents('Gestinux', [TGFolderEdit]);
end;

{---------------------------------------- TCustomGFolderEdit --------------}

procedure TCustomGFolderEdit.SetFolderName(AValue: TFileName);
begin
  if FFolderName = AValue then
    Exit;
  FFolderName := AValue;
  Text := AValue;
end;

function TCustomGFolderEdit.GetNoDbLink: boolean;
begin
  // never store in database a filename (system dependant)
  Result := True;
end;

//-----------------------------------------------------------------------------
//  Click button to select file
//-----------------------------------------------------------------------------
procedure TCustomGFolderEdit.ButtonClick(Sender: TObject);

begin
  FDialog.Title := Hint;
  FDialog.FileName := FolderName;
  FDialog.InitialDir := FolderName;
  if FDialog.Execute then
    FolderName := FDialog.FileName;
end;

procedure TCustomGFolderEdit.Loaded;

begin
  inherited Loaded;
  FDialog := TSelectDirectoryDialog.Create(Self);
  Translate;
end;

procedure TCustomGFolderEdit.ChangeEdit(Sender: TObject);
begin
  FolderName := Text;
  inherited ChangeEdit(Sender);
end;

constructor TCustomGFolderEdit.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);
  FDialog := nil;
  LRGlyph := 'tgfileedit_search';
  OnButtonClick := @ButtonClick;
end;

destructor TCustomGFolderEdit.Destroy;

begin
  if Assigned(FDialog) then
    FreeAndNil(FDialog);
  inherited Destroy;
end;

initialization
  // resource file for components images and button image
  {$I lrs/gfolderedit.lrs}

end.
