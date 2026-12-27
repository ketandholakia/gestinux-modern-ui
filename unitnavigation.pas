//**********************************************************//
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//**********************************************************//

// Main window navigation: a sidebar with the sections (first level of the
// main menu) and, on its right, the actions of the selected section.

unit UnitNavigation;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, Forms, Menus, ExtCtrls, StdCtrls,
  ComCtrls, LCLType, LCLIntf, LazUTF8, UnitTabManager;

type
  TNavKind = (nkSection, nkAction, nkToggle);

  { TNavButton : flat button, usable with mouse and keyboard }

  TNavButton = class(TCustomControl)
  private
    FKind: TNavKind;
    FHovered: boolean;
    FSelected: boolean;
    FCollapsed: boolean;
    procedure SetSelected(aValue: boolean);
    procedure SetCollapsed(aValue: boolean);
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure KeyDown(var Key: word; Shift: TShiftState); override;
  public
    MenuItem: TMenuItem;
    constructor CreateNav(aOwner: TComponent; aParent: TWinControl;
      aKind: TNavKind; aMenuItem: TMenuItem);
    property Selected: boolean read FSelected write SetSelected;
    property Collapsed: boolean read FCollapsed write SetCollapsed;
  end;

  { TNavigation }

  TNavigation = class(TComponent)
  private
    FForm: TForm;
    FMenu: TPopupMenu;
    FStatusBar: TStatusBar;
    FSidebar: TPanel;
    FContent: TPanel;
    FActionsPanel: TPanel;
    FBrand: TLabel;
    FTitle: TLabel;
    FToggle: TNavButton;
    FSections: TList;
    FActions: TList;
    FSelected: TMenuItem;
    FCollapsed: boolean;
    FTabManager: TTabManager;
    function Px(aValue: integer): integer;
    procedure ContentResize(Sender: TObject);
    procedure SectionClick(Sender: TObject);
    procedure ActionClick(Sender: TObject);
    procedure ToggleClick(Sender: TObject);
    procedure ShowHintOf(Sender: TObject);
    procedure LayoutSidebar;
    procedure LayoutActions;
    procedure SetCollapsed(aValue: boolean);
  public
    constructor Create(aForm: TForm; aParent: TWinControl; aMenu: TPopupMenu;
      aStatusBar: TStatusBar); reintroduce;
    destructor Destroy; override;
    procedure Select(aSection: TMenuItem);
    // Refresh the captions, taken from the menu items
    procedure Translate;
    property Selected: TMenuItem read FSelected;
    property Collapsed: boolean read FCollapsed write SetCollapsed;
    property TabManager: TTabManager read FTabManager;
  end;

implementation

uses
  gtheme;

const
  SidebarWidth = 200;
  CollapsedWidth = 56;
  ItemHeight = 40;
  CardHeight = 46;
  CardMinWidth = 180;
  Gap = 8;
  Margin = 20;

{ TNavButton }

constructor TNavButton.CreateNav(aOwner: TComponent; aParent: TWinControl;
  aKind: TNavKind; aMenuItem: TMenuItem);
begin
  inherited Create(aOwner);
  FKind := aKind;
  MenuItem := aMenuItem;
  ControlStyle := ControlStyle + [csOpaque];
  Parent := aParent;
  TabStop := True;
  Cursor := crHandPoint;
end;

procedure TNavButton.SetSelected(aValue: boolean);
begin
  FSelected := aValue;
  Invalidate;
end;

procedure TNavButton.SetCollapsed(aValue: boolean);
begin
  FCollapsed := aValue;
  Invalidate;
end;

procedure TNavButton.Paint;
var
  R: TRect;
  Back, Fore: TColor;
  ButtonText: string;
  Style: TTextStyle;
begin
  R := ClientRect;
  Back := clThemeSurface;
  Fore := clThemeText;
  if FSelected then
  begin
    Back := clThemeActive;
    Fore := clThemeActiveText;
  end
  else if FHovered then
    Back := clThemeHover;

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Back;
  Canvas.FillRect(R);

  // border of the cards, and keyboard focus
  if Focused or (FKind = nkAction) then
  begin
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Color := clThemeBorder;
    if Focused or FHovered then
      Canvas.Pen.Color := clThemePrimary;
    Canvas.Rectangle(R);
  end;

  ButtonText := Caption;
  Style := Canvas.TextStyle;
  Style.Layout := tlCenter;
  Style.Alignment := taLeftJustify;
  Style.SingleLine := True;
  Style.EndEllipsis := True;
  if (FKind = nkToggle) or FCollapsed then
    Style.Alignment := taCenter;
  if FCollapsed and (FKind = nkSection) then
    ButtonText := UTF8Copy(ButtonText, 1, 1);
  if Style.Alignment = taLeftJustify then
    InflateRect(R, -Scale96ToForm(14), 0);

  Canvas.Font := Font;
  Canvas.Font.Color := Fore;
  Canvas.Brush.Style := bsClear;
  Canvas.TextRect(R, R.Left, R.Top, ButtonText, Style);
end;

procedure TNavButton.MouseEnter;
begin
  inherited MouseEnter;
  FHovered := True;
  Invalidate;
end;

procedure TNavButton.MouseLeave;
begin
  inherited MouseLeave;
  FHovered := False;
  Invalidate;
end;

procedure TNavButton.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TNavButton.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

procedure TNavButton.KeyDown(var Key: word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if (Key = VK_RETURN) or (Key = VK_SPACE) then
  begin
    Key := 0;
    Click;
  end;
end;

{ TNavigation }

constructor TNavigation.Create(aForm: TForm; aParent: TWinControl;
  aMenu: TPopupMenu; aStatusBar: TStatusBar);

  function NewPanel(aPanelParent: TWinControl; aAlign: TAlign;
    aColor: TColor): TPanel;
  begin
    Result := TPanel.Create(Self);
    Result.Parent := aPanelParent;
    Result.Align := aAlign;
    Result.BevelOuter := bvNone;
    Result.Caption := '';
    Result.ParentColor := False;
    Result.Color := aColor;
  end;

var
  i: integer;
  Button: TNavButton;
  ActionsPanel: TPanel;
begin
  inherited Create(aForm);
  FForm := aForm;
  FMenu := aMenu;
  FStatusBar := aStatusBar;
  FSections := TList.Create;
  FActions := TList.Create;

  // content first, so that the sidebar keeps the left side
  FSidebar := NewPanel(aParent, alLeft, clThemeSurface);
  FSidebar.Width := Px(SidebarWidth);
  FContent := NewPanel(aParent, alClient, clThemeBackground);

  // brand label on sidebar
  FBrand := TLabel.Create(Self);
  FBrand.Parent := FSidebar;
  FBrand.Caption := 'Gestinux';
  FBrand.Font.Name := ThemeFontName;
  FBrand.Font.Size := 13;
  FBrand.Font.Style := [fsBold];
  FBrand.Font.Color := clThemeText;

  // action cards area at top (title + action cards)
  FActionsPanel := NewPanel(FContent, alTop, clThemeBackground);
  FActionsPanel.Height := Px(96);
  FActionsPanel.OnResize := @ContentResize;

  FTitle := TLabel.Create(Self);
  FTitle.Parent := FActionsPanel;
  FTitle.Font.Assign(FBrand.Font);
  FTitle.Font.Size := 15;
  FTitle.Left := Px(Margin);
  FTitle.Top := Px(16);

  // tab manager for in-window forms (takes remaining space)
  FTabManager := TTabManager.Create(FContent);

  for i := 0 to FMenu.Items.Count - 1 do
    if FMenu.Items[i].Visible then
    begin
      Button := TNavButton.CreateNav(Self, FSidebar, nkSection, FMenu.Items[i]);
      Button.OnClick := @SectionClick;
      Button.OnEnter := @ShowHintOf;
      Button.OnMouseEnter := @ShowHintOf;
      FSections.Add(Button);
    end;

  FToggle := TNavButton.CreateNav(Self, FSidebar, nkToggle, nil);
  FToggle.OnClick := @ToggleClick;

  Translate;
  LayoutSidebar;
end;

destructor TNavigation.Destroy;
begin
  FSections.Free;
  FActions.Free;
  inherited Destroy;
end;

function TNavigation.Px(aValue: integer): integer;
begin
  Result := FForm.Scale96ToForm(aValue);
end;

procedure TNavigation.LayoutSidebar;
var
  i, W: integer;
  Button: TNavButton;
begin
  if FCollapsed then
    FSidebar.Width := Px(CollapsedWidth)
  else
    FSidebar.Width := Px(SidebarWidth);
  W := FSidebar.Width - Px(2 * Gap);

  FBrand.Visible := not FCollapsed;
  FBrand.SetBounds(Px(Margin), Px(16), FBrand.Width, FBrand.Height);

  if FCollapsed then
    FToggle.Caption := '»'
  else
    FToggle.Caption := '«';
  FToggle.SetBounds(FSidebar.Width - Px(Gap + 32), Px(12), Px(32), Px(32));
  if FCollapsed then
    FToggle.Left := (FSidebar.Width - FToggle.Width) div 2;

  for i := 0 to FSections.Count - 1 do
  begin
    Button := TNavButton(FSections[i]);
    Button.Collapsed := FCollapsed;
    Button.SetBounds(Px(Gap), Px(60 + i * (ItemHeight + 4)), W, Px(ItemHeight));
    Button.TabOrder := i;
  end;
end;

procedure TNavigation.LayoutActions;
var
  i, Columns, Rows, W, Available: integer;
begin
  Available := FActionsPanel.ClientWidth - Px(2 * Margin);
  Columns := (Available + Px(Gap)) div Px(CardMinWidth + Gap);
  if Columns < 1 then
    Columns := 1;
  W := (Available - (Columns - 1) * Px(Gap)) div Columns;
  for i := 0 to FActions.Count - 1 do
    TNavButton(FActions[i]).SetBounds(
      Px(Margin) + (i mod Columns) * (W + Px(Gap)),
      Px(48) + (i div Columns) * Px(CardHeight + Gap),
      W, Px(CardHeight));
  // grow the panel so every row of cards is visible
  Rows := (FActions.Count + Columns - 1) div Columns;
  if Rows < 1 then
    Rows := 1;
  FActionsPanel.Height := Px(48) + Rows * Px(CardHeight + Gap) + Px(Margin);
end;

procedure TNavigation.ContentResize(Sender: TObject);
begin
  LayoutActions;
end;

procedure TNavigation.Select(aSection: TMenuItem);
var
  i: integer;
  Button: TNavButton;
begin
  if (aSection = nil) or (aSection = FSelected) then
    exit;
  FSelected := aSection;

  for i := 0 to FSections.Count - 1 do
    TNavButton(FSections[i]).Selected :=
      TNavButton(FSections[i]).MenuItem = aSection;

  for i := 0 to FActions.Count - 1 do
    TNavButton(FActions[i]).Free;
  FActions.Clear;

  for i := 0 to aSection.Count - 1 do
    if aSection.Items[i].Visible then
    begin
      Button := TNavButton.CreateNav(Self, FActionsPanel, nkAction, aSection.Items[i]);
      Button.OnClick := @ActionClick;
      Button.OnEnter := @ShowHintOf;
      Button.OnMouseEnter := @ShowHintOf;
      FActions.Add(Button);
    end;

  Translate;
  LayoutActions;
end;

procedure TNavigation.Translate;
var
  i: integer;
  Button: TNavButton;
begin
  for i := 0 to FSections.Count - 1 do
  begin
    Button := TNavButton(FSections[i]);
    Button.Caption := Button.MenuItem.Caption;
    Button.Invalidate;
  end;
  for i := 0 to FActions.Count - 1 do
  begin
    Button := TNavButton(FActions[i]);
    Button.Caption := Button.MenuItem.Caption;
    Button.Invalidate;
  end;
  if Assigned(FSelected) then
    FTitle.Caption := FSelected.Caption;
end;

procedure TNavigation.SectionClick(Sender: TObject);
begin
  Select(TNavButton(Sender).MenuItem);
end;

procedure TNavigation.ActionClick(Sender: TObject);
begin
  TNavButton(Sender).MenuItem.Click;
end;

procedure TNavigation.ToggleClick(Sender: TObject);
begin
  Collapsed := not Collapsed;
end;

procedure TNavigation.SetCollapsed(aValue: boolean);
begin
  if aValue = FCollapsed then
    exit;
  FCollapsed := aValue;
  LayoutSidebar;
end;

procedure TNavigation.ShowHintOf(Sender: TObject);
begin
  FStatusBar.SimpleText := TNavButton(Sender).MenuItem.Hint;
end;

end.
