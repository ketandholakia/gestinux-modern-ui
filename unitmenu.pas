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
  GLanguages, GPanel, UnitNavigation;

type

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
    procedure DisplayCaption;
  public
    Navigation: TNavigation;
  end;

var
  FormMenu: TFormMenu;

implementation

{$R *.lfm}

uses
  GCommon,
  gtheme,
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
  if Assigned(Navigation) then
  begin
    MainMenu.Translate;
    Navigation.Translate;
  end;
end;

//---------------------------------------------------------------------------
// Called on each show of the form
//---------------------------------------------------------------------------
procedure TFormMenu.FormShow(Sender: TObject);
var
  i: integer;
  LastSection: string;
begin
  Assert(Assigned(Datamodule1));
  if Assigned(Navigation) then
    exit;
  Navigation := TNavigation.Create(Self, MainPanel, MainMenu, StatusBar);
  Navigation.Collapsed := InifileParam.ReadBool(ClassName, 'SidebarCollapsed', False);
  // reopen the last section used
  LastSection := InifileParam.ReadString(ClassName, 'LastSection', '');
  Navigation.Select(MainMenu.Items[0]);
  for i := 0 to MainMenu.Items.Count - 1 do
    if MainMenu.Items[i].Name = LastSection then
      Navigation.Select(MainMenu.Items[i]);
end;

procedure TFormMenu.FormCreate(Sender: TObject);

begin
  Font.Name := ThemeFontName;
  Color := clThemeBackground;
end;

procedure TFormMenu.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  // save state of the sidebar
  if Assigned(Navigation) and Assigned(Navigation.Selected) then
  begin
    IniFileParam.WriteString(ClassName, 'LastSection', Navigation.Selected.Name);
    IniFileParam.WriteBool(ClassName, 'SidebarCollapsed', Navigation.Collapsed);
  end;
end;

procedure TFormMenu.FormDestroy(Sender: TObject);
begin
  // Navigation is owned by the form
end;

procedure TFormMenu.MainMenuClicked(Sender: TObject);
begin
  Assert(Sender is TMenuItem);
  if Assigned(Navigation) then
    Navigation.Select(TMenuItem(Sender));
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
