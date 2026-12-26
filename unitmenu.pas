//**********************************************************//
//    Copyright (c) 2010-2022 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitMenu;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  Buttons, Menus, ExtCtrls, LCLType, StdCtrls, ComCtrls, GMenu, GForm,
  GLanguages, GPanel;

type

  { TMenuPanel --  TODO : move to a specific unit}

  TMenuPanel = class(TPanel)
    // A panel + One sub menu
    MenuItem: TMenuItem;
    TreeView: TTreeView;
  private
    procedure AddSubItems(const aParentNode: TTreeNode; const aMenuItem: TMenuItem;
      const aSection: string);
    procedure TreeView1KeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure TreeViewClick(Sender: TObject);
    procedure TreeViewSelectionChanged(Sender: TObject);
  public
    constructor Create(aOwner: TComponent; const aMenuItem: TMenuItem;
      const aMainMenuList: TList); reintroduce;
    procedure Translate;
  end;

  { TFormMenu }
  TFormMenu = class(TGForm)
    MainPanel: TGPanel;
    MainMenu: TGPopupMenu;
    MenuItemInventory: TMenuItem;
    MenuItemWarehouses: TMenuItem;
    MenuItemAbout: TMenuItem;
    MenuItemAccounting: TMenuItem;
    MenuItemAccountingEntry: TMenuItem;
    MenuItemAccountingExport: TMenuItem;
    MenuItemAccounts: TMenuItem;
    MenuItemAreas: TMenuItem;
    MenuItemBalance: TMenuItem;
    MenuItemBalanceExport: TMenuItem;
    MenuItemBalanceSheet: TMenuItem;
    MenuItemBankStatements: TMenuItem;
    MenuItemCompany: TMenuItem;
    MenuItemContactTitles: TMenuItem;
    MenuItemCountries: TMenuItem;
    MenuItemCustomerGroups: TMenuItem;
    MenuItemCustomerPayments: TMenuItem;
    MenuItemCustomers: TMenuItem;
    MenuItemDatabase: TMenuItem;
    MenuItemDeliveryBills: TMenuItem;
    MenuItemExit: TMenuItem;
    MenuItemFiscalYears: TMenuItem;
    MenuItemGeneralLedger: TMenuItem;
    MenuItemHelp: TMenuItem;
    MenuItemImport: TMenuItem;
    MenuItemInvoices: TMenuItem;
    MenuItemJournal: TMenuItem;
    MenuItemJournals: TMenuItem;
    MenuItemLanguage: TMenuItem;
    MenuItemOnLineHelp: TMenuItem;
    MenuItemOrders: TMenuItem;
    MenuItemParameters: TMenuItem;
    MenuItemPaymentModes: TMenuItem;
    MenuItemProductGroups: TMenuItem;
    MenuItemProducts: TMenuItem;
    MenuItemProductsProducts: TMenuItem;
    MenuItemQuotes: TMenuItem;
    MenuItemReconcile: TMenuItem;
    MenuItemSales: TMenuItem;
    MenuItemSalesCategories: TMenuItem;
    MenuItemTariffs: TMenuItem;
    MenuItemTaxes: TMenuItem;
    MenuItemTemplates: TMenuItem;
    MenuItemUnits: TMenuItem;
    MenuItemUsers: TMenuItem;
    StatusBar: TStatusBar;
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure MenuItemAccountingExportClick(Sender: TObject);
    procedure MenuItemDeliveryBillsClick(Sender: TObject);
    procedure MenuItemFiscalYearsClick(Sender: TObject);
    procedure MenuItemInventoryClick(Sender: TObject);
    procedure MenuItemOrdersClick(Sender: TObject);
    procedure MainMenuClicked(Sender: TObject);
    procedure MenuItemQuotesClick(Sender: TObject);
    procedure MenuItemBalanceExportClick(Sender: TObject);
    procedure Menuitemareasclick(Sender: TObject);
    procedure Menuitemcontacttitlesclick(Sender: TObject);
    procedure MenuItemCustomerPaymentsClick(Sender: TObject);
    procedure MenuItemCustomersClick(Sender: TObject);
    procedure MenuItemBankStatementsClick(Sender: TObject);
    procedure MenuItemBalanceSheetClick(Sender: TObject);
    procedure Menuitemcompanyclick(Sender: TObject);
    procedure Menuitemcountriesclick(Sender: TObject);
    procedure Menuitemcustomergroupsclick(Sender: TObject);
    procedure Menuitemimportclick(Sender: TObject);
    procedure Menuiteminvoicesclick(Sender: TObject);
    procedure Menuitemjournalclick(Sender: TObject);
    procedure MenuItemLanguageClick(Sender: TObject);
    procedure MenuItemAccountsClick(Sender: TObject);
    procedure MenuItemDatabaseClick(Sender: TObject);
    procedure MenuItemExitClick(Sender: TObject);
    procedure MenuItemGeneralLedgerClick(Sender: TObject);
    procedure MenuItemJournalsClick(Sender: TObject);
    procedure MenuItemAccountingEntryClick(Sender: TObject);
    procedure MenuItemOnLineHelpClick(Sender: TObject);
    procedure MenuItemPaymentModesClick(Sender: TObject);
    procedure MenuItemProductGroupsClick(Sender: TObject);
    procedure MenuItemProductsProductsClick(Sender: TObject);
    procedure MenuItemReconcileClick(Sender: TObject);
    procedure MenuItemBalanceClick(Sender: TObject);
    procedure Menuitemsalescategoriesclick(Sender: TObject);
    procedure Menuitemtariffsclick(Sender: TObject);
    procedure Menuitemtaxesclick(Sender: TObject);
    procedure MenuItemTemplatesClick(Sender: TObject);
    procedure Menuitemunitsclick(Sender: TObject);
    procedure MenuItemAboutclick(Sender: TObject);
    procedure CustomExceptionHandler(Sender: TObject; E: Exception);
    procedure MenuItemUsersClick(Sender: TObject);
    procedure MenuItemWarehousesClick(Sender: TObject);
    procedure Translate; override;
  private
    MainMenuList: TList;
    procedure DisplayCaption;
  end;

var
  FormMenu: TFormMenu;

implementation

{$R *.lfm}

uses
  GCommon,
  GTranslationsBase,
  GDatabase,
  GDbConnectionBase,
  GMessage,
  GDbConnection,
  UnitImports,
  UnitCountries,
  UnitContactTitles,
  UnitCompany,
  UnitUsers,
  unitaccountingentry,
  UnitBankStatements,
  UnitDatamodule,
  UnitReconciliation,
  UnitGeneralLedger,
  UnitJournalReport,
  unitBalance,
  UnitBalanceSheet,
  UnitAccountingExport,
  UnitBalanceExport,
  UnitAccountingTemplates,
  UnitAccounts,
  UnitJournals,
  UnitFiscalPeriods,
  UnitProducts,
  UnitProductGroups,
  UnitQuotes,
  UnitSalesInvoices,
  UnitCustomers,
  UnitCustomerPayments,
  UnitCustomerGroups,
  UnitTaxes,
  UnitTariffs,
  UnitUnits,
  UnitSalesCategories,
  UnitPaymentModes,
  UnitAreas,
  UnitAbout,
  UnitOrders,
  UnitDeliveryBills,
  UnitWarehouses,
  UnitInventory,
  UnitCheckDatabase;

const
  MaxMenuRows = 3;
  MaxMenuCols = 2;

var
  MenuColors: array of TColor;
  NbColorUsed: integer = 0;

procedure TMenuPanel.AddSubItems(const aParentNode: TTreeNode;
  const aMenuItem: TMenuItem; const aSection: string);

var
  i: integer;
  node: TTreeNode;
  CaptionText: string;

begin
  for i := 0 to aMenuItem.Count - 1 do
  begin
    CaptionText := TranslateText(aSection, aMenuItem.Items[i].Name + '.Caption');
    Node := aParentNode.TreeView.Items.AddChildObject(aParentNode,
      CaptionText, aMenuItem.Items[i]);
    AddSubItems(Node, aMenuItem.Items[i], aSection);
  end;
end;

constructor TMenuPanel.Create(aOwner: TComponent; const aMenuItem: TMenuItem;
  const aMainMenuList: TList);
var
  i, k, l: integer;
  AColor: TColor;
  Node: TTreeNode;
  Section: string;
begin
  inherited Create(aOwner);
  Caption := '';
  MenuItem := aMenuItem;
  i := aMainMenuList.Count;
  k := i mod MaxMenuCols;
  l := i div MaxMenuCols;
  aMainMenuList.Add(Self);
  assert(aOwner is TCustomPanel);
  Parent := TCustomPanel(aOwner);
  Width := TCustomPanel(aOwner).ClientWidth div MaxMenuCols;
  Height := TCustomPanel(aOwner).ClientHeight div MaxMenuRows;
  Left := k * Width;
  Top := l * Height;

  // Find a new background color
  repeat
    Inc(NbColorUsed);
    AColor := MenuColors[NbColorUsed mod Length(MenuColors)];
  until (NbColorUsed >= Length(MenuColors) - 1) or
    (((k = 0) or (TMenuPanel(aMainMenuList.Items[i - 1]).Color <> AColor)) // à gauche
      and ((i + 1 >= aMainMenuList.Count) or
      (TMenuPanel(aMainMenuList.Items[i + 1]).Color <> AColor)) // à droite
      and ((l = 0) or (TMenuPanel(aMainMenuList.Items[i - MaxMenuCols]).Color <>
      AColor)) // au dessus
      and ((i - MaxMenuCols < 0) or
      (TMenuPanel(aMainMenuList.Items[i - MaxMenuCols]).Color <> AColor)) // en dessous
    );
  Color := AColor;

  // Add a TreeView
  TreeView := TTreeView.Create(aOwner);
  TreeView.Parent := Self;
  TreeView.Align := alClient;
  TreeView.ShowRoot := True;
  TreeView.ShowLines := False;
  TreeView.ReadOnly := True;
  TreeView.ScrollBars := ssAutoBoth;

  TreeView.BackgroundColor := aColor;
  TreeView.OnClick := @TreeViewClick;
  TreeView.OnDblClick := @TreeViewClick;
  TreeView.OnSelectionChanged := @TreeViewSelectionChanged;
  TreeView.OnKeyDown := @TreeView1KeyDown;

  Section := aOwner.Owner.ClassName;
  Node := TreeView.Items.AddObject(
    nil, TranslateText(Section, aMenuItem.Name + '.Caption'), aMenuItem);

  // Add sub-items to TreeView
  AddSubItems(Node, aMenuItem, Section);
end;

procedure TMenuPanel.Translate;
var
  i: integer;
  SubMenuItem: TMenuItem;
  P: TWinControl;
begin
  // find parent form
  P := Parent;
  while Assigned(P) and not (P is TGForm) do
    P := P.Parent;
  if not Assigned(P) then
    exit;
  // translate items
  for i := 0 to TreeView.Items.Count - 1 do
  begin
    SubMenuItem := TMenuItem(TreeView.Items[I].Data);
    TreeView.Items[I].Text := TranslateText(P.ClassName, SubMenuItem.Name + '.Caption');
  end;
end;

//-------------------------------------------------------------------
// Exception handling
//-------------------------------------------------------------------
procedure TFormMenu.CustomExceptionHandler(Sender: TObject; E: Exception);

begin
  if E is EGDbConnectionError then
    DisplayMessage( Self, 'TFormDatabase', EGDbError(E).MessageId, [EGdbConnectionError(E).Database,EGdbConnectionError(E).Host,EGdbConnectionError(E).User, E.Message], mtError, 'EGDbError')
  else
    if E is EGDbError then
      DisplayMessage( Self, 'TFormDatabase', EGDbError(E).MessageId, [E.Message,EGDbError(E).Sql,EGDbError(E).ObjectName], mtError, 'EGDbError')
    else
      if E is EGDbMetadataError then
        // same as previous, but parameters 2 and 3 are inverted
        // this is to avoid correction of all translations
        DisplayMessage( Self, 'TFormDatabase', EGDbError(E).MessageId, [E.Message,EGDbError(E).ObjectName,EGDbError(E).Sql], mtError, 'EGDbMetadataError')
      else
        DisplayMessage( Self, 'General', 'UnexpectedError', [E.Message], mtError, 'UnexpectedError');
end;

//-------------------------------------------------------------------
// Display caption with Application and Configuration name
//-------------------------------------------------------------------
procedure TFormMenu.DisplayCaption;
var
  ConfigName: string;
begin
  ConfigName := CurrentConfiguration;
  Caption := TranslateText('TFormMenu', 'Caption', 'GESTINUX : Main menu');
  if (ConfigName <> '') and (ConfigName <> ConnectPrefix) then
    Caption := Caption + ' - ' + Copy(ConfigName, Length(ConnectPrefix) + 1, Length(ConfigName) - Length(ConnectPrefix) + 1);
end;

//-------------------------------------------------------------------
// Display Form caption and Current configuration if set
//-------------------------------------------------------------------
procedure TFormMenu.Translate;

var
  i: integer;

begin
  inherited Translate;
  DisplayCaption;
  // translate menu
  if Assigned(MainMenuList) then
    for i := 0 to MainMenuList.Count - 1 do
      TMenuPanel(MainMenuList[i]).Translate;
end;

//---------------------------------------------------------------------------
// Node is clicked
//---------------------------------------------------------------------------
procedure TMenuPanel.TreeViewClick(Sender: TObject);

var
  Node: TTreeNode;
  Item: TMenuItem;

begin
  Node := TTreeView(Sender).Selected;
  if Assigned(Node) then
  begin
    if Node.Data = nil then
    begin
      // parent node
      Node.Expanded := not Node.Expanded;
    end
    else
    begin
      // menu node, open
      Item := TMenuItem(Node.Data);
      if Item.Count > 0 then
        Node.Expanded := not Node.Expanded
      else
        Item.Click;
    end;
  end;
end;
//---------------------------------------------------------------------------
// Return on selected node
//---------------------------------------------------------------------------
procedure TMenuPanel.TreeView1KeyDown(Sender: TObject; var Key: word;
  Shift: TShiftState);
begin
  if Key = VK_RETURN then
    TreeViewClick(Sender);
end;

//---------------------------------------------------------------------------
// Change node selected
//---------------------------------------------------------------------------
procedure TMenuPanel.TreeViewSelectionChanged(Sender: TObject);
var
  Node: TTreeNode;
  Item: TMenuItem;

begin
  Node := TTreeView(Sender).Selected;
  if Node.Data <> nil then
  begin
    // menu node
    Item := TMenuItem(Node.Data);
    if Node.Level = 0 then
      // save last active menu
      IniFileParam.WriteString(Name, 'LastMenu', Item.Name);
    TFormMenu(Owner.Owner).StatusBar.SimpleText := Item.Hint;
  end;
end;

//---------------------------------------------------------------------------
// Called on each show of the form
//---------------------------------------------------------------------------
procedure TFormMenu.FormShow(Sender: TObject);
var
  i: integer;
  MenuPanel: TMenuPanel;
begin
  Assert(Assigned(Datamodule1));
  // Display 1st level of menus
  for i := 0 to MainMenu.Items.Count - 1 do
  begin
    MenuPanel := TMenuPanel.Create(MainPanel, MainMenu.Items[i], MainMenuList);
    if InifileParam.ReadBool(ClassName, MenuPanel.MenuItem.Name, False) then
    begin
      MenuPanel.TreeView.Items[0].Expanded := True;
      MenuPanel.SetFocus;
    end;
  end;
end;

procedure TFormMenu.FormCreate(Sender: TObject);

begin
  // list of possible colors
  SetLength(MenuColors, 6);
  MenuColors[0] := RGBToColor(240, 240, 110);
  MenuColors[1] := RGBToColor(240, 110, 240);
  MenuColors[2] := RGBToColor(110, 240, 240);
  MenuColors[3] := RGBToColor(110, 110, 240);
  MenuColors[4] := RGBToColor(110, 240, 110);
  MenuColors[5] := RGBToColor(240, 110, 110);
  // initialize list of panels
  MainMenuList := TList.Create;
  NbColorUsed := 0;
end;

procedure TFormMenu.FormClose(Sender: TObject; var CloseAction: TCloseAction);
var
  i: integer;
  MenuPanel: TMenuPanel;
  Node: TTreeNode;
begin
  // save state of menus
  for i := 0 to MainMenuList.Count - 1 do
  begin
    MenuPanel := TMenuPanel(MainMenuList[I]);
    Node := MenuPanel.TreeView.Items[0];
    if Assigned(Node) and Node.Expanded then
      IniFileParam.WriteBool(ClassName, MenuPanel.MenuItem.Name, True)
    else
      IniFileParam.DeleteKey(ClassName, MenuPanel.MenuItem.Name);
  end;
end;

procedure TFormMenu.FormDestroy(Sender: TObject);
begin
  MainMenuList.Free;
end;

procedure TFormMenu.FormResize(Sender: TObject);
var
  i, k, l, w, h: integer;
  MenuPanel: TMenuPanel;
begin
  if Assigned(MainMenuList) then
  begin
    w := ClientWidth div MaxMenuCols;
    h := ClientHeight div MaxMenuRows;
    for i := 0 to MainMenuList.Count - 1 do
    begin
      k := i mod MaxMenuCols;
      l := i div MaxMenuCols;
      MenuPanel := TMenuPanel(MainMenuList[i]);
      MenuPanel.Left := k * w;
      MenuPanel.Top := l * h;
      MenuPanel.Height := h;
      MenuPanel.Width := w;
    end;
  end;
end;

procedure TFormMenu.MainMenuClicked(Sender: TObject);
var
  i: integer;
  MenuPanel: TMenuPanel;

begin
  Assert(Sender is TMenuItem);
  for i := 0 to MainMenuList.Count - 1 do
    if TMenuPanel(MainMenuList.Items[i]).MenuItem = TMenuItem(Sender) then
    begin
      MenuPanel := TMenuPanel(MainMenuList.Items[i]);
      MenuPanel.OnClick(nil);
      exit;
    end;
end;

//-------------------------------------------------------------------
//  Display OnLine Help
//-------------------------------------------------------------------
procedure TFormMenu.MenuItemOnLineHelpClick(Sender: TObject);

begin
  DisplayHelp(HELP_MAIN_PAGE);
end;

//-------------------------------------------------------------------
//  Displays form for language choice
//-------------------------------------------------------------------
procedure TFormMenu.MenuItemLanguageClick(Sender: TObject);

var
  i: integer;
  prev_language: string;
begin
  prev_language := GetCurrentLanguage;
  TFormLanguages.Launch;

  // language was changed ?
  if GetCurrentLanguage <> prev_language then
  begin
    // reload countries in the new language
    UnitCheckDatabase.InitCountries(Self);
    // retranslate forms already created
    for i := 0 to Screen.FormCount - 1 do
      if Screen.Forms[i] is TGForm then
        TGForm(Screen.Forms[i]).Translate;
  end;
end;

//-------------------------------------------------------------------
//  Display form for database parameters
//-------------------------------------------------------------------
procedure TFormMenu.MenuItemDatabaseClick(Sender: TObject);

begin
  if FormDatabase = nil then
    FormDatabase := TFormDatabase.Create(Self);
  FormDatabase.Connection := DataModule1.Db;
  try
    FormDatabase.ProcCheckDatabase := @UnitCheckDatabase.CheckDatabaseInteractive;
    FormDatabase.ShowModal;
  finally
    DisplayCaption;
  end;
end;

//-------------------------------------------------------------------
//  Close application
//-------------------------------------------------------------------
procedure TFormMenu.MenuItemExitClick(Sender: TObject);

begin
  Close;
end;

//------------------------------------------------------------------------------
// Standard launches
//------------------------------------------------------------------------------
procedure TFormMenu.MenuItemUsersClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormUsers.Launch;
end;

procedure TFormMenu.MenuItemWarehousesClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormWarehouses.Launch;
end;

procedure TFormMenu.MenuItemAccountingExportClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormAccountingExport.Launch;
end;

procedure TFormMenu.MenuItemDeliveryBillsClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormDeliveryBills.Launch;
end;

procedure TFormMenu.MenuItemFiscalYearsClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormFiscalPeriods.Launch;
end;

procedure TFormMenu.MenuItemInventoryClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormInventory.Launch;
end;

procedure TFormMenu.MenuItemOrdersClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormOrders.Launch;
end;

procedure TFormMenu.MenuItemQuotesClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormQuotes.Launch;
end;

procedure TFormMenu.MenuItemBalanceExportClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormBalanceExport.Launch;
end;

procedure TFormMenu.Menuitemareasclick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormAreas.Launch;
end;

procedure TFormMenu.Menuitemcontacttitlesclick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormContactTitles.Launch;
end;

procedure TFormMenu.MenuItemCustomerPaymentsClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormCustomerPayments.Launch;
end;

procedure TFormMenu.MenuItemCustomersClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormCustomers.Launch;
end;

procedure TFormMenu.MenuItemBankStatementsClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormBankStatements.Launch(Self);
end;

procedure TFormMenu.MenuItemBalanceSheetClick(Sender: TObject);

begin
  ConnectAndCheckDatabase(Self);
  TFormBalanceSheet.Launch;
end;

procedure TFormMenu.MenuItemAboutclick(Sender: TObject);
begin
  TFormAbout.Launch;
end;

procedure TFormMenu.Menuitemcompanyclick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormCompany.Launch;
end;

procedure TFormMenu.Menuitemcountriesclick(Sender: TObject);

begin
  ConnectAndCheckDatabase(Self);
  TFormCountries.Launch;
end;

procedure TFormMenu.Menuitemcustomergroupsclick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormCustomerGroups.Launch;
end;

procedure TFormMenu.MenuItemImportclick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  try
    TFormImports.Launch;
  finally
    // in case of a restore, database was changed
    DisplayCaption;
  end;
end;

procedure TFormMenu.Menuiteminvoicesclick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormSalesInvoices.Launch;
end;

procedure TFormMenu.Menuitemjournalclick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormJournalReport.Launch;
end;

procedure TFormMenu.MenuItemGeneralLedgerClick(Sender: TObject);

begin
  ConnectAndCheckDatabase(Self);
  TFormGeneralLedger.Launch;
end;

procedure TFormMenu.MenuItemJournalsClick(Sender: TObject);

begin
  ConnectAndCheckDatabase(Self);
  TFormJournals.Launch;
end;

procedure TFormMenu.MenuItemAccountsClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormAccounts.Launch;
end;

procedure TFormMenu.MenuItemAccountingEntryClick(Sender: TObject);

begin
  ConnectAndCheckDatabase(Self);
  TFormAccountingEntries.Launch;
end;

procedure TFormMenu.MenuItemPaymentModesClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormPaymentModes.Launch;
end;

procedure TFormMenu.MenuItemProductGroupsClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormProductGroups.Launch;
end;

procedure TFormMenu.MenuItemProductsProductsClick(Sender: TObject);

begin
  ConnectAndCheckDatabase(Self);
  TFormProducts.Launch;
end;

procedure TFormMenu.MenuItemReconcileClick(Sender: TObject);

begin
  ConnectAndCheckDatabase(Self);
  TFormReconciliation.Launch_AccountReconciliation;
end;

procedure TFormMenu.MenuItemBalanceClick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormBalance.Launch;
end;

procedure TFormMenu.Menuitemsalescategoriesclick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormSalesCategories.Launch;
end;

procedure TFormMenu.Menuitemtariffsclick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormTariffs.Launch;
end;

procedure TFormMenu.Menuitemtaxesclick(Sender: TObject);

begin
  ConnectAndCheckDatabase(Self);
  TFormTaxes.Launch;
end;

procedure TFormMenu.MenuItemTemplatesClick(Sender: TObject);

begin
  ConnectAndCheckDatabase(Self);
  TFormAccountingTemplates.Launch;
end;

procedure TFormMenu.Menuitemunitsclick(Sender: TObject);
begin
  ConnectAndCheckDatabase(Self);
  TFormUnits.Launch;
end;

end.
