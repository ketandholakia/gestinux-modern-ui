//**********************************************************//
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//**********************************************************//

// Shows forms as tab pages inside the main window instead of modal windows.
// The form instance is the one prepared by its Launch method; it is embedded
// in a tab page and detached (not destroyed) when its tab is closed.

unit UnitTabManager;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, ComCtrls, Menus;

type
  { TTabManager }

  TTabManager = class(TComponent)
  private
    FPageControl: TPageControl;
    procedure CloseActivePage(Sender: TObject);
  public
    constructor Create(aParent: TWinControl); reintroduce;
    // Embed the form in a new tab, or activate its tab if already embedded
    function OpenForm(aForm: TForm): TTabSheet;
    procedure CloseTab(aSheet: TTabSheet);
  end;

// Removes a form from its tab page, hides it and removes the tab
procedure DetachForm(aForm: TForm);

// True when the form is shown in a tab page instead of its own window
function IsEmbeddedForm(aForm: TCustomForm): boolean;

implementation

function IsEmbeddedForm(aForm: TCustomForm): boolean;
begin
  Result := (aForm <> nil) and (aForm.Parent is TTabSheet);
end;

{ TTabManager }

constructor TTabManager.Create(aParent: TWinControl);
var
  Menu: TPopupMenu;
  Item: TMenuItem;
begin
  inherited Create(aParent);

  FPageControl := TPageControl.Create(Self);
  FPageControl.Parent := aParent;
  FPageControl.Align := alClient;

  Menu := TPopupMenu.Create(Self);
  Item := TMenuItem.Create(Menu);
  Item.Caption := 'Close tab';
  Item.OnClick := @CloseActivePage;
  Menu.Items.Add(Item);
  FPageControl.PopupMenu := Menu;
end;

procedure TTabManager.CloseActivePage(Sender: TObject);
begin
  if Assigned(FPageControl.ActivePage) then
    CloseTab(FPageControl.ActivePage);
end;

function TTabManager.OpenForm(aForm: TForm): TTabSheet;
var
  i: integer;
begin
  for i := 0 to FPageControl.PageCount - 1 do
    if aForm.Parent = FPageControl.Pages[i] then
    begin
      FPageControl.ActivePageIndex := i;
      Exit(FPageControl.Pages[i]);
    end;

  Result := TTabSheet.Create(FPageControl);
  Result.PageControl := FPageControl;
  Result.Caption := aForm.Caption;

  aForm.BorderStyle := bsNone;
  aForm.Parent := Result;
  aForm.Align := alClient;
  aForm.Visible := True;
  FPageControl.ActivePage := Result;
end;

procedure TTabManager.CloseTab(aSheet: TTabSheet);
var
  F: TForm;
begin
  if (aSheet.ControlCount > 0) and (aSheet.Controls[0] is TForm) then
  begin
    F := TForm(aSheet.Controls[0]);
    F.Close;
    if not F.Visible then
      DetachForm(F);
  end
  else
    aSheet.Free;
end;

procedure DetachForm(aForm: TForm);
var
  Sheet: TTabSheet;
begin
  if not (aForm.Parent is TTabSheet) then
    Exit;
  Sheet := TTabSheet(aForm.Parent);
  aForm.Visible := False;
  aForm.Parent := nil;
  Sheet.Free;
end;

end.
