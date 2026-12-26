//**********************************************************//
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//**********************************************************//

// Tab manager for in-window form display instead of modal windows.
// Each form opens as a tab page; switching tabs brings that form to front.

unit UnitTabManager;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, ComCtrls, ExtCtrls, Menus;

type
  { TTabManager }

  TTabManager = class(TComponent)
  private
    FPageControl: TPageControl;
    FFormList: TList;
    FOnTabChanged: TNotifyEvent;
    procedure PageControlChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
  public
    constructor Create(aParent: TWinControl); reintroduce;
    destructor Destroy; override;
    // Open or activate a form in a tab. Returns the tab page.
    function OpenForm(aFormClass: TFormClass; aFormName: string): TTabSheet;
    // Close a tab and its form
    procedure CloseTab(aSheet: TTabSheet);
    // Get the currently active form
    function GetActiveForm: TForm;
    property OnTabChanged: TNotifyEvent read FOnTabChanged write FOnTabChanged;
  end;

implementation

{ TTabManager }

constructor TTabManager.Create(aParent: TWinControl);
begin
  inherited Create(aParent);
  FFormList := TList.Create;

  FPageControl := TPageControl.Create(Self);
  FPageControl.Parent := aParent;
  FPageControl.Align := alClient;
  FPageControl.OnChange := @PageControlChange;
end;

destructor TTabManager.Destroy;
var
  i: integer;
begin
  // Close all open forms
  for i := FFormList.Count - 1 downto 0 do
    TForm(FFormList[i]).Close;
  FFormList.Free;
  inherited Destroy;
end;

procedure TTabManager.PageControlChange(Sender: TObject);
begin
  if Assigned(FOnTabChanged) then
    FOnTabChanged(Self);
end;

procedure TTabManager.FormCloseQuery(Sender: TObject; var CanClose: boolean);
var
  i: integer;
  F: TForm;
  Sheet: TTabSheet;
begin
  CanClose := True;
  if Sender is TForm then
  begin
    F := TForm(Sender);
    i := FFormList.IndexOf(F);
    if i >= 0 then
    begin
      if i < FPageControl.PageCount then
      begin
        Sheet := FPageControl.Pages[i];
        CloseTab(Sheet);
      end;
      FFormList.Delete(i);
    end;
  end;
end;

function TTabManager.OpenForm(aFormClass: TFormClass; aFormName: string): TTabSheet;
var
  i: integer;
  F: TForm;
  Sheet: TTabSheet;
begin
  // Check if form is already open
  for i := 0 to FFormList.Count - 1 do
  begin
    F := TForm(FFormList[i]);
    if F.ClassName = aFormClass.ClassName then
    begin
      // Reuse existing tab
      FPageControl.ActivePageIndex := i;
      Result := FPageControl.Pages[i];
      Exit;
    end;
  end;

  // Create new tab
  Sheet := TTabSheet.Create(FPageControl);
  Sheet.PageControl := FPageControl;
  Sheet.Caption := aFormName;

  // Create form as child of tab
  F := aFormClass.Create(Self);
  F.Parent := Sheet;
  F.Align := alClient;
  F.BorderStyle := bsNone;
  F.OnCloseQuery := @FormCloseQuery;

  FFormList.Add(F);
  FPageControl.ActivePageIndex := FPageControl.PageCount - 1;
  Result := Sheet;
end;

procedure TTabManager.CloseTab(aSheet: TTabSheet);
var
  i: integer;
begin
  for i := 0 to FPageControl.PageCount - 1 do
  begin
    if FPageControl.Pages[i] = aSheet then
    begin
      if i < FFormList.Count then
        TForm(FFormList[i]).Close;
      aSheet.Free;
      Exit;
    end;
  end;
end;

function TTabManager.GetActiveForm: TForm;
var
  i: integer;
begin
  i := FPageControl.ActivePageIndex;
  if (i >= 0) and (i < FFormList.Count) then
    Result := TForm(FFormList[i])
  else
    Result := nil;
end;

end.
