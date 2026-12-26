//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitSalesCategory;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  Buttons,
  GCommon,
  GDbConnection,
  GEdit,
  GEditButton,
  GGrid,
  GButton,
  GPanel,
  GForm;

type

  { TFormSalesCategory }

  TFormSalesCategory = class(TGForm)
    EditDefaultSalesAccount: TGEditButton;
    EditName: TGEdit;
    EditQuoteLayout: TGEditButton;
    EditOrderLayout: TGEditButton;
    EditDeliveryBillLayout: TGEditButton;
    EditInvoiceLayout: TGEditButton;
    Grid: TGGrid;
    PanelBottom: TGPanel;
    BtnSave: TGButton;
    BtnCancel: TGButton;
    PanelTop: TGEntryPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure EditLayoutButtonClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure EditDefaultSalesAccountButtonClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure GridClick(Sender: TObject);
    procedure GridGetCellEditable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
  private
    DefaultLayoutText: string;
    procedure DisplaySalesCategoryTaxes(const aId: TId; const aTaxGroup: integer);
    procedure ProcessDefaultLayout(const aEdit: TGEditButton);
  public
    Modified: boolean;
    procedure Display(const aId: TId; const aWithLock: TWithLock);
    procedure SetModified(const aState: boolean);
    procedure Translate; override;
    class function Launch(const aId: TId): TId;
  end;

var
  FormSalesCategory: TFormSalesCategory;

implementation

{$R *.lfm}

uses
  Grids,
  GTranslations,
  GDbConnectionBase,
  Unitdatamodule,
  UnitAccounts,
  UnitReportLayoutsBase,
  UnitReportLayouts,
  UnitTaxes;

const
  Col_Lib = 0;
  Col_Applicable = 1;
  Col_Required = 2;
  Col_Default_Tax = 3;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormSalesCategory.Launch(const aId: TId): TId;

begin
  if FormSalesCategory = nil then
    Application.CreateForm(TFormSalesCategory, FormSalesCategory);
  FormSalesCategory.Display(aId, WITH_LOCK);
  if FormSalesCategory.ShowModal = mrOk then
    Result := FormSalesCategory.PanelTop.Id
  else
    Result := 0;
end;

{ TFormSalesCategory }
procedure TFormSalesCategory.BtnSaveClick(Sender: TObject);

var
  TG: integer;

begin
  ModalResult := mrNone;

  // Check
  if EditName.Text = '' then
    AbortMessage('NameRequired', [], HelpKeyWord);

  // Save
  PanelTop.SaveToTable;

  // delete existing rows
  Datamodule1.Db.ExecSql(
    'DELETE FROM SalesCategoriesTaxes ' + //-
    'WHERE SalesCategoryId = ' + IdSql(PanelTop.Id));

  for TG := low(TaxGroupsLibs) to high(TaxGroupsLibs) do
    Datamodule1.Db.InsertSql('SalesCategoriesTaxes',
      'SalesCategoryId,GroupId,Applicable,Required',
      IdSql(PanelTop.Id) + ',' + IntToStr(TG) + ',' +
      Grid.Cells[Col_Applicable, TG] + ',' + Grid.Cells[Col_Required, TG],
      'Id');

  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

//--------------------------------------------------------------------------
//  Something was changed
//--------------------------------------------------------------------------
procedure TFormSalesCategory.EditChange(Sender: TObject);

begin
  SetModified(True);
end;

procedure TFormSalesCategory.EditLayoutButtonClick(Sender: TObject);

begin
  TFormReportLayouts.Select('SalesDoc', TGEditButton(Sender), False, nil);
  ProcessDefaultLayout(TGEditButton(Sender));
end;

procedure TFormSalesCategory.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  // workaround for bug 34930
  Grid.Options := Grid.Options - [goAlwaysShowEditor];
end;

//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormSalesCategory.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

//---------------------------------------------------------------------------
//  Create form. Set Grid.Rowcount depending on TaxGroups number
//---------------------------------------------------------------------------
procedure TFormSalesCategory.FormCreate(Sender: TObject);

begin
  Grid.DeleteAllRows;
  Translate;
end;

//------------------------------------------------------------------------
//  Select an account
//------------------------------------------------------------------------
procedure TFormSalesCategory.EditDefaultSalesAccountButtonClick(Sender: TObject);
begin
  TFormAccounts.Select(EditDefaultSalesAccount, '', True);
end;

procedure TFormSalesCategory.FormShow(Sender: TObject);
begin
  // workaround for bug 34930
  Grid.Options := Grid.Options + [goAlwaysShowEditor];
  ActiveControl.SetFocus;
end;

//------------------------------------------------------------------------
//  Checkbox is clicked
//------------------------------------------------------------------------
procedure TFormSalesCategory.GridClick(Sender: TObject);
begin
  if Grid.Col = Col_Applicable then
    if Grid.Cells[Col_Applicable, Grid.Row] = '1' then
      Grid.Cells[Col_Required, Grid.Row] := '0'
    else
      Grid.InvalidateCell(Col_Required, Grid.Row);

  if Grid.Col in [Col_Applicable, Col_Required] then
    SetModified(True);
end;

//------------------------------------------------------------------------
//  Allow checking required when applicable
//  Doesn't prevent clicks...  must use ValidateEntry for this
//------------------------------------------------------------------------
procedure TFormSalesCategory.GridGetCellEditable(Sender: TObject;
  ACol, ARow: integer; var Value: boolean);
begin
  Value := (ACol = Col_Applicable) or ((ACol = Col_Required) and
    (Grid.Cells[Col_applicable, aRow] = '1'));
end;

//------------------------------------------------------------------------
//  Display in grid for a taxgroup
//------------------------------------------------------------------------
procedure TFormSalesCategory.DisplaySalesCategoryTaxes(const aId: TId;
  const aTaxGroup: integer);

var
  Query: TGQuery;

begin
  // Tax Applicable and Required
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT SCT.Applicable,SCT.Required               ' + //-
    'FROM SalesCategoriesTaxes SCT                    ' + //-
    'WHERE SCT.SalesCategoryId =' + IdSql(aId) + '    ' + //-
    '  AND SCT.GroupId = ' + IntToStr(aTaxGroup));
  if Query.EOF then
  begin
    Grid.Cells[Col_Required, aTaxGroup] := '0';
    Grid.Cells[Col_Applicable, aTaxGroup] := '0';
  end
  else
  begin
    Grid.Cells[Col_Applicable, aTaxGroup] := Query.Fields[0].AsString;
    if Query.Fields[0].AsInteger = 1 then
    begin
      // tax applicable
      Grid.Cells[Col_Required, aTaxGroup] := Query.Fields[1].AsString;
      // Default Tax (read only)
      Query.Select(
        'SELECT T.Code,T.Name                          ' + //-
        'FROM Taxes T                                  ' + //-
        'WHERE T.GroupId=' + IntToStr(aTaxGroup) + '   ' + //-
        '  AND T.SalesDefault=1');
      if Query.EOF then
        Grid.Cells[Col_Default_Tax, aTaxGroup] := ''
      else
        Grid.Cells[Col_Default_Tax, aTaxGroup] :=
          Query.Fields[0].AsString + ' ' + Query.Fields[1].AsString;
    end
    else
    begin
      Grid.Cells[Col_Required, aTaxGroup] := '0';
      Grid.Cells[Col_Default_Tax, aTaxGroup] := '';
    end;
  end;
  Query.Free;
end;

procedure TFormSalesCategory.ProcessDefaultLayout(const aEdit: TGEditButton);

begin
  // translate the default text
  if TGEditButton(aEdit).Text = DEFAULT_LAYOUT then
    TGEditButton(aEdit).Text := DefaultLayoutText;
  // to allow dynamic translation
  if TGEditButton(aEdit).Text = DefaultLayoutText then
    aEdit.Tag := 1
  else
    aEdit.Tag := 0;
end;

procedure TFormSalesCategory.Display(const aId: TId; const aWithLock: TWithLock);

var
  TG: integer;

begin
  PanelTop.ReadFromQuery(aId, //-
    'SELECT SC.Name, SC.DefaultSalesAccountId,                           ' + //-
    '  AC.Name as DefaultSalesAccountText,                               ' + //-
    '  SC.QuoteLayoutId, RLQ.LayoutName AS QuoteLayoutText,              ' + //-
    '  SC.OrderLayoutId, RLO.LayoutName AS OrderLayoutText,              ' + //-
    '  SC.DeliveryBillLayoutId, RLD.LayoutName AS DeliveryBillLayoutText,' + //-

    '  SC.InvoiceLayoutId, RLI.LayoutName AS InvoiceLayoutText           ' + //-
    'FROM SalesCategories SC                                             ' + //-
    'LEFT JOIN Accounts AC ON AC.Id = SC.DefaultSalesAccountId           ' + //-
    'LEFT JOIN ReportLayouts RLQ ON RLQ.Id = SC.QuoteLayoutId            ' + //-
    'LEFT JOIN ReportLayouts RLO ON RLO.Id = SC.OrderLayoutId            ' + //-
    'LEFT JOIN ReportLayouts RLD ON RLD.Id = SC.DeliveryBillLayoutId     ' + //-
    'LEFT JOIN ReportLayouts RLI ON RLI.Id = SC.InvoiceLayoutId          ' + //-
    'WHERE SC.Id = ' + IdSql(aId), aWithLock);

  ProcessDefaultLayout(EditQuoteLayout);
  ProcessDefaultLayout(EditOrderLayout);
  ProcessDefaultLayout(EditDeliveryBillLayout);
  ProcessDefaultLayout(EditInvoiceLayout);

  for TG := low(TaxGroupsLibs) to High(TaxGroupsLibs) do
    DisplaySalesCategoryTaxes(PanelTop.Id, TG);
  Grid.SetColDefaultSize;

  SetModified(False);
  ActiveControl := EditName;
end;

procedure TFormSalesCategory.SetModified(const aState: boolean);

begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

procedure TFormSalesCategory.Translate;

var
  I: integer;

begin
  inherited Translate;

  // To translate the layout name when it is the default one
  DefaultLayoutText := TranslateDefaultLayoutName;
  if EditQuoteLayout.Tag = 1 then
    EditQuoteLayout.Text := DefaultLayoutText;
  if EditOrderLayout.Tag = 1 then
    EditOrderLayout.Text := DefaultLayoutText;
  if EditDeliveryBillLayout.Tag = 1 then
    EditDeliveryBillLayout.Text := DefaultLayoutText;
  if EditInvoiceLayout.Tag = 1 then
    EditInvoiceLayout.Text := DefaultLayoutText;

  // display tax groups translation
  for I := low(TaxGroupsLibs) to high(TaxGroupsLibs) do
  begin
    if Grid.RowCount <= I then
      Grid.AddRow;
    Grid.Cells[Col_lib, I] := TFormTaxes.LibTaxGroup(I);
  end;
  Grid.AutoSizeColumns;
end;

end.
