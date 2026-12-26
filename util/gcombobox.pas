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
unit GComboBox;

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
  Db;

type

  { TCustomGComboBox }

  TCustomGComboBox = class(TCustomGLabelEdit)
  private
    FComboBox: TComboBox;
    procedure Change(Sender: TObject);
    procedure DefaultLTROrientation;
    function GetItemIndex: integer;
    function GetItems: TStrings;
    function GetItemText(i: integer): string;
    function GetSorted: boolean;
    function GetText: string;
    procedure SetItemIndex(const AValue: integer);
    procedure SetItems(const AValue: TStrings);
    procedure SetItemText(i: integer; const AValue: string);
    procedure SetSorted(const AValue: boolean);
    procedure SetText(const AValue: string);
  protected
    procedure Loaded; override;
    procedure SetEnabled(Value: boolean); override;
    property ItemIndex: integer read GetItemIndex write SetItemIndex;
    property Text: string read GetText write SetText;
    property Sorted: boolean read getSorted write SetSorted;
    property Items: TStrings read GetItems write SetItems;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetFocus; override;
    function IndexOf(const aValue: string): integer;
    function Add(const aValue: string): integer;
    function Count: integer;
    procedure AddStrings(const aStrings: TStrings);
    procedure Delete(const aIndex: integer);
    procedure Translate; override;
    property ItemText[i: integer]: string read GetItemText write SetItemText;
    function ItemCode(const aIndex: integer): string;
    function ItemIndexCode: string;
    procedure AddItem(const aText, aCode: string);
    procedure InsertItem(const aPos: integer; const aText, aCode: string);
    procedure SetDefaultCodes;
    // sets codes to ItemIndex+1 => never sort items after translation !
    procedure ClearItems; // delete all items and frees objects TObjCode
    procedure Clear; override; // sets the itemIndex to -1; don't clear items
    procedure Display(const aQuery: TGQuery); override;
    procedure AssignSQLParam ( const aParam : TGSqlParam );override;
  end;

  TGComboBox = class(TCustomGComboBox)
  published
    property Align default alTop;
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
    property Text;
    property Visible;
    property ItemIndex;
    // when Sorted, we can't translate and keep the right ItemIndex
    property Sorted;
    property Items;
  end;

procedure Register;

implementation

uses
  GCommon,
  GTranslations,
  GTranslationsBase;

procedure Register;
begin
  RegisterComponents('Gestinux', [TGComboBox]);
end;

{ TCustomGComboBox }

procedure TCustomGComboBox.Change(Sender: TObject);
begin
  FComboBox.OnChange := nil;
  try
    if Assigned(OnChange) then
      OnChange(Self);
  finally
    FComboBox.OnChange := @Change;
  end;
end;

function TCustomGComboBox.GetItemIndex: integer;
begin
  Result := FComboBox.ItemIndex;
end;

function TCustomGComboBox.GetItems: TStrings;

begin
  Result := FComboBox.Items;
end;

function TCustomGComboBox.GetItemText(i: integer): string;
begin
  Result := FComboBox.Items[i];
end;

function TCustomGComboBox.getSorted: boolean;
begin
  Result := FComboBox.Sorted;
end;

function TCustomGComboBox.GetText: string;
begin
  Result := FComboBox.Text;
end;

procedure TCustomGComboBox.SetItemIndex(const AValue: integer);
begin
  FComboBox.ItemIndex := aValue;
end;

procedure TCustomGComboBox.SetItems(const AValue: TStrings);
begin
  if aValue <> FComboBox.Items then
    FComboBox.Items.Assign(aValue);
end;

procedure TCustomGComboBox.SetItemText(i: integer; const AValue: string);
begin
  FComboBox.Items[i] := aValue;
end;

procedure TCustomGComboBox.SetSorted(const AValue: boolean);
begin
  FComboBox.Sorted := aValue;
end;

procedure TCustomGComboBox.SetText(const AValue: string);
begin
  FComboBox.ItemIndex := IndexOf(aValue);
  FComboBox.Text := aValue;
end;

//------------------------------------------------------------------------------
// Unlike the ComboBox LCL component this do not empty item list !
// Only sets to -1 the ItemIndex
//------------------------------------------------------------------------------
procedure TCustomGComboBox.Clear;
begin
  FComboBox.ItemIndex := -1;
end;

procedure TCustomGComboBox.Display(const aQuery: TGQuery);

var
  I: integer;
  Found: boolean;
  Val : string;

begin
  Found := False;
  Val := aQuery.FieldByName(FieldName).AsString;
  for I := 0 to Items.Count - 1 do
    if ItemCode(I) = aQuery.FieldByName(FieldName).AsString then
    begin
      Found := True;
      ItemIndex := I;
    end;
  if not Found then
    ItemIndex := -1;
end;

procedure TCustomGComboBox.AssignSQLParam(const aParam: TGSqlParam);

begin
  if ItemCode(ItemIndex) = '' then
    aParam.Clear
  else
    aParam.AsString := ItemCode(ItemIndex);
end;

//------------------------------------------------------------------------------
// set default orientation
//------------------------------------------------------------------------------
procedure TCustomGComboBox.DefaultLTROrientation;

begin
  FComboBox.BiDiMode:= bdLeftToRight;
  FComboBox.AnchorSide[akLeft].Control := LabelCaption;
  FComboBox.AnchorSide[akLeft].Side := asrRight;
  FComboBox.AnchorSide[akRight].Control := Self;
  FComboBox.AnchorSide[akRight].Side := asrRight;
  FComboBox.Anchors := FComboBox.Anchors + [akLeft,akRight];
end;

procedure TCustomGComboBox.Translate;

var
  Index, I: integer;
  Code:string;

begin
  FComboBox.Anchors := FComboBox.Anchors - [akLeft,akRight];
  inherited Translate;
  if CurrentOrientation = loLTR then
    DefaultLTROrientation
  else
    begin
    FComboBox.BiDiMode:= bdRightToLeft;
    FComboBox.AnchorSide[akLeft].Control := Self;
    FComboBox.AnchorSide[akLeft].Side := asrLeft;
    FComboBox.AnchorSide[akRight].Control := LabelCaption;
    FComboBox.AnchorSide[akRight].Side := asrLeft;
    FComboBox.Anchors := FComboBox.Anchors + [akLeft,akRight];
    FComboBox.Left := ClientWidth - FComboBox.Width;
    end;
  Index := FComboBox.ItemIndex;
  // when sorted, we can't translate and keep the right ItemIndex
  if Sorted and (Index >= 0) then
    exit;
  // translate items
  FComboBox.Hint := Hint;
  for i := 0 to FComboBox.Items.Count - 1 do
    FComboBox.Items[i] := TranslateText(Owner.ClassName, Name + '.' + ItemCode(I), FComboBox.Items[i]);
  // update selected text
  if Index >= 0 then
    FComboBox.Text := FComboBox.Items[Index];
  FComboBox.ItemIndex := Index;
end;

procedure TCustomGComboBox.Loaded;

begin
  inherited Loaded;
  if csDesigning in ComponentState then
    exit;
  Translate;
  ResizeControls;
end;

procedure TCustomGComboBox.SetEnabled(Value: boolean);
begin
  FComboBox.Enabled := Value;
end;

function TCustomGComboBox.ItemCode(const aIndex: integer): string;

begin
  if (aIndex >= 0) and (aIndex < Items.Count) then
    if Assigned(Items.Objects[aIndex]) then
      result := TObjCode(Items.Objects[aIndex]).Code
    else
      result := inttostr(aIndex)
  else
    Result := '';
end;

function TCustomGComboBox.ItemIndexCode: string;

begin
  Result := ItemCode(ItemIndex);
end;

procedure TCustomGComboBox.AddItem(const aText, aCode: string);
begin
  Items.AddObject(aText, TObjCode.Create(aCode));
end;

procedure TCustomGComboBox.InsertItem(const aPos: integer; const aText, aCode: string);
begin
  Items.InsertObject(aPos, aText, TObjCode.Create(aCode));
end;

procedure TCustomGComboBox.SetDefaultCodes;

var
  I: integer;

begin
  // Set Codes as ItemIndex
  for I := 0 to Items.Count - 1 do
    Items.Objects[I] := TObjCode.Create(IntToStr(I));
end;

procedure TCustomGComboBox.ClearItems;

var
  I: integer;

begin
  for I := 0 to Items.Count - 1 do
    if assigned(Items.Objects[I]) then
    begin
      Items.Objects[I].Free;
      Items.Objects[I] := nil;
    end;
  Items.Clear;
end;

constructor TCustomGComboBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  // ComboBox
  FComboBox := TComboBox.Create(Self);
  FComboBox.Parent := Self;
  FComboBox.AutoSize := false ;
  FComboBox.Top := 0;
  FComboBox.ShowHint := True;
  FComboBox.Font.Style := [fsBold];
  FComboBox.Font.Name := ThemeFontName;
  FComboBox.Color := clThemeSurface;
  FComboBox.Font.Color := clThemeText;
  FComboBox.OnChange := @Change;
  // for autocompletion
  FComboBox.AutoComplete := True;
  FCombobox.OnSelect := @Change;
  // No DirectInput
  FCombobox.Style:= csDropDownList;
  // Default orientation
  DefaultLTROrientation;
  // Default size
  ResizeControls;
end;

destructor TCustomGComboBox.Destroy;
begin
  FComboBox.Free;
  inherited Destroy;
end;

procedure TCustomGComboBox.SetFocus;

begin
  FComboBox.SetFocus;
end;

function TCustomGComboBox.IndexOf(const aValue: string): integer;
begin
  Result := FComboBox.Items.IndexOf(aValue);
end;

function TCustomGComboBox.Add(const aValue: string): integer;
begin
  Result := FComboBox.Items.Add(aValue);
end;

function TCustomGComboBox.Count: integer;
begin
  Result := FComboBox.Items.Count;
end;

procedure TCustomGComboBox.AddStrings(const aStrings: TStrings);
begin
  FComboBox.Items.AddStrings(aStrings);
end;

procedure TCustomGComboBox.Delete(const aIndex: integer);
begin
  FComboBox.Items.Delete(aIndex);
end;

initialization
  // resource file for components images
  {$I lrs/gcombobox.lrs}

end.
