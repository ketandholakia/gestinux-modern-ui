//**********************************************************//
//    Copyright (c) 2010-2021 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitSalesDoc;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ComCtrls,
  Grids,
  LR_Class,
  LR_DBSet,
  LCLIntf,
  GCommon,
  GDbConnection,
  GDbConnectionBase,
  GGrid,
  GEdit,
  GEditButton,
  GDateEdit,
  GLabel,
  GButton,
  GForm,
  GPanel,
  GPageControl,
  UnitDataModule,
  UnitFrameReport,
  UnitCustomers,
  UnitSalesDocLinesTaxes,
  UnitSalesDocsBase;

const
  Col_Description = 0;
  Col_Quantity = 1;
  Col_Unit = 2;
  Col_Description2 = 3;
  Col_UnitPrice = 4;
  Col_Price = 5;
  Col_Taxes = 6;
  Col_Account = 7;
  Col_Warehouse = 8;
  Col_last_generic = 8;

const
  Col_Due_Date = 0;
  Col_Due_Percent = 1;
  Col_Due_Amount = 2;
  Col_Due_Payment = 3;
  Col_Due_RemainingAmount = 4;

const
  Col_Taxes_Group = 0;
  Col_Taxes_Name = 1;
  Col_Taxes_Amount = 2;

type
  TObjUnit = class(TObjId)
    Singular: string;
    Plural: string;
    DecimalNumber: integer; // not used
    constructor Create(const aId: TId = 0; aSingular: string = '';
      aPlural: string = ''; aDecimalNumber: integer = 0);
  end;

  { TObjProduct }

  TObjProduct = class(TObjId)
    StockManaged: boolean;
    constructor Create(const aId: TId = 0; aStockManaged: boolean = False);
    procedure Clear;
  end;

type
  { TFormSalesDoc }
  {==============================================================

  This form is a common ancestor for FormQuote, FormOrder, FormDeliveryBill and FormSalesInvoice
  It must not contain code specific to one of these documents

  However, TabSheetInvoice and its components are not specific to SalesInvoices,
  they store informations for the final invoice
  ==============================================================}
  TFormSalesDoc = class(TGForm)
    BtnDeleteLine: TGButton;
    BtnSubTotal: TGButton;
    BtnInsertLine: TGButton;
    BtnSelectAddress: TGButton;
    BtnSelectContact: TGButton;
    BtnSelectDeliveryAddress: TGButton;
    BtnSelectDeliveryContact: TGButton;
    BtnValidate: TGButton;
    BtnPreview: TGButton;
    DatasourceLines: TDatasource;
    DBDataSet: TfrDBDataSet;
    EditCode: TGEdit;
    EditArea: TGEditButton;
    EditDeliveryAddress1: TGEditButton;
    EditDeliveryAddress2: TGEdit;
    EditDeliveryCity: TGEdit;
    EditDeliveryContact: TGEditButton;
    EditDeliveryCountry: TGEditButton;
    EditDeliveryEDICode: TGEdit;
    EditDeliveryPostCode: TGEdit;
    EditExternalReference: TGEdit;
    Panel1: TGPanel;
    QueryDocCustomerAccountId: TLongintField;
    QueryDocDocCode: TStringField;
    QueryDocDocDate: TDateField;
    QueryDocLinesRowType: TSmallintField;
    TabSheetInvoice: TTabSheet;
    PanelInvoice: TGPanel;
    EditInvoiceAddress1: TGEditButton;
    EditInvoiceAddress2: TGEdit;
    EditInvoiceCity: TGEdit;
    EditInvoiceContact: TGEditButton;
    EditInvoiceCountry: TGEditButton;
    EditInvoicePostCode: TGEdit;
    Editpaymentmode: TGEditButton;
    EditSalesCategory: TGEditButton;
    EditTariff: TGEditButton;
    FrameReportSalesDoc: TFrameReport;
    frReport1: TfrReport;
    EditTotalAmount: TGEdit;
    EntryPanelDocument: TGEntryPanel;
    Grid: TGGrid;
    GridDues: TGGrid;
    GridTaxes: TGGrid;
    PanelDelivery: TGPanel;
    PanelLines: TGPanel;
    PanelLinesButtons: TGPanel;
    PanelPayments: TGPanel;
    QueryDocAreaName: TStringField;
    QueryDocCategoryName: TStringField;
    QueryDocCustomerName: TStringField;
    QueryDocDeliveryAddress1: TStringField;
    QueryDocDeliveryAddress2: TStringField;
    QueryDocDeliveryCity: TStringField;
    QueryDocDeliveryContactName: TStringField;
    QueryDocDeliveryCountryName: TStringField;
    QueryDocDeliveryPostCode: TStringField;
    QueryDocId: Tlongintfield;
    QueryDocInvoiceAddress1: TStringField;
    QueryDocInvoiceAddress2: TStringField;
    QueryDocInvoiceCity: TStringField;
    QueryDocInvoiceContactName: TStringField;
    QueryDocInvoiceCountryName: TStringField;
    QueryDocInvoicePostCode: TStringField;
    QueryDocInvoiceText: TStringField;
    QueryDocLines: TGQuery;
    QueryDoc: TGQuery;
    QueryDocLinesPlural: TStringField;
    QueryDocLinesSingular: TStringField;
    QueryDocLinesDescription: TStringField;
    QueryDocLinesDescription2: TStringField;
    QueryDocLinesId: TLongintField;
    QueryDocLinesPrice: TFloatField;
    QueryDocLinesQuantity: Tlongintfield;
    QueryDocLinesUnit: TStringField;
    QueryDocLinesUnitPrice: TFloatField;
    QueryDocPaymentModeName: TStringField;
    QueryDocTariffName: TStringField;
    PageControl: TGPageControl;
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditDate: TGDateEdit;
    EditCustomer: TGEditButton;
    PanelTop: TGPanel;
    PanelBottom: TGPanel;
    TabSheetDocument: TTabSheet;
    TabSheetTaxes: TTabSheet;
    TabSheetDelivery: TTabSheet;
    TabSheetLines: TTabSheet;
    TabsheetPayment: TTabSheet;
    procedure BtnCancelClick(Sender: TObject);
    procedure BtnDeleteLineClick(Sender: TObject);
    procedure BtnInsertLineClick(Sender: TObject);
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnPreviewClick(Sender: TObject);
    procedure BtnSelectDeliveryAddressClick(Sender: TObject);
    procedure BtnSubTotalClick(Sender: TObject);
    procedure BtnValidateClick(Sender: TObject);
    procedure Close(Sender: TObject);
    procedure Editareabuttonclick(Sender: TObject);
    procedure EditCustomerButtonClick(Sender: TObject);
    procedure EditCustomerChange(Sender: TObject);
    procedure BtnSelectDeliveryContactClick(Sender: TObject);
    procedure EditDeliveryCountryButtonClick(Sender: TObject);
    procedure BtnSelectInvoiceAddressClick(Sender: TObject);
    procedure BtnSelectInvoiceContactClick(Sender: TObject);
    procedure EditInvoiceCountryButtonClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure EditSalesCategoryButtonClick(Sender: TObject);
    procedure EditSalesCategoryChange(Sender: TObject);
    procedure EditPaymentModeButtonClick(Sender: TObject);
    procedure EditTariffButtonClick(Sender: TObject);
    procedure EditTariffChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure GridColRowInserted(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure GridDuesColRowDeleted(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure GridDuesColRowInserted(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure GridDuesGetCellEditable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
    procedure GridDuesGetCellSelectable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
    procedure GridDuesGetEditText(Sender: TObject; ACol, ARow: integer;
      var Value: string);
    procedure GridDuesGetRowDeletable(Sender: TObject; ARow: integer;
      var Value: boolean);
    procedure GridDuesGetRowEmpty(Sender: TObject; ARow: integer;
      var Value: boolean);
    procedure GridColRowDeleted(Sender: TObject; Iscolumn: boolean;
      Sindex, Tindex: integer);
    procedure GridDuesSetEditText(Sender: TObject; ACol, ARow: integer;
      const Value: string);
    procedure GridDuesValidateEntry(Sender: TObject; aCol, aRow: integer;
      const OldValue: string; var NewValue: string);
    procedure Grideditbuttonclick(Sender: TObject);
    procedure Gridgetcelleditable(Sender: TObject; Acol, Arow: integer;
      var Value: boolean);
    procedure GridGetRowDeletable(Sender: TObject; ARow: integer;
      var Value: boolean);
    procedure GridPrepareCanvas(Sender: TObject; aCol, aRow: integer;
      aState: TGridDrawState);
    procedure GridSelectCell(Sender: TObject; aCol, aRow: integer;
      var CanSelect: boolean);
    procedure GridTaxesPrepareCanvas(Sender: TObject; Acol, Arow: integer;
      Astate: Tgriddrawstate);
    procedure GridValidateEntry(Sender: TObject; aCol, aRow: integer;
      const OldValue: string; var NewValue: string);
    procedure PageControlPageChanged(Sender: TObject);
    procedure QueryDocLinesCalcFields(DataSet: TDataSet);
    procedure TabSheetLinesExit(Sender: TObject);
  private
    procedure ComputePayments;
    procedure ComputeSubTotal(const aRow: integer);
    procedure ComputeTaxes;
    procedure DeleteUnusedSubTotals;
    procedure DisplayDefaultPaymentTerms(const aId: TId);
    procedure DisplayDeliveryAddress(const aId: TId);
    procedure DisplayDeliveryContact(const aContactId: TId);
    procedure DisplayDues(const aNewCreditNote: boolean);
    procedure DisplayInvoiceAddress(const aId: TId);
    procedure DisplayInvoiceContact(const aContactId: TId);
    procedure DisplaySalesDocLines(const aSalesDocId: TId; const aCoeff: integer);
    procedure DisplayGridUnitName(const aRow: integer);
    procedure EditLayoutChange(Sender: TObject);
    procedure GenerateDocumentCode(const aCancellationDoc: boolean;
      var aDocumentNumber: integer);
    class procedure GetDefaultTax(const aSalesCategoryId: TId;
      const aGroupId: integer; out aRequired: boolean; out aTax: TTax);
    procedure GetProductAccount(const aProductId: TId; const aRow: integer);
    procedure GetProductTariff(const aProductId: TId; const aRow: integer);
    procedure GetProductTaxes(const aProductId: TId; const aRow: integer);
    procedure GridSelectUnit(const aQuantity: integer; const aId: TId);
    procedure GridSelectWareHouse(const aId: TId);
    procedure InitTaxes(const aObjtaxes: Tobjtaxes; const aBase: integer);
    procedure InsertDues(const aDocId: TId);
    procedure InsertLine(const aSalesDocId, aRow: integer);
    procedure InsertLines(const aSalesDocId: TId);
    procedure InsertLineTax(const aRowId, Ataxid: TId; aAmount: TAmount);
    procedure LoadUnitList;
    function MakeDueLines(const aSection: string; const aSalesDocId: TId): string;
    function MakeTaxCodes(const LineId: integer): string;
    function MakeTaxDetail(const aSection: string; const aSalesDocId: Tid): string;
    procedure RecomputeSubtotals;
    function SubtotalDescription(const aLevel: integer): string;
    procedure PreparePrint;
    procedure ReadLineTaxes(const aRow: integer; aLineId: TId;
      const aAmount: TAmount);
    procedure ComputeTotal;
    procedure ComputeRowPrice(const aRow: integer);
    procedure SelectSalesAccount;
    procedure SetDefaultSale(const aRow: integer);
    procedure ShowLinesTaxes;
    procedure SelectSalesDocProduct;
    function NewSubTotalLevel(const aRow: integer): integer;
    procedure ToggleNewDuesAllowed(aAllowed: boolean);
    function TotalDueAmount(const aExceptedRow: integer): integer;
    function Totalduepercent(const aExceptedRow: integer): integer;
    procedure ValidAccount(const aRow: integer; const OldValue: string;
      var NewValue: string);
    procedure Validadditionaltext(const Arow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidProduct(const aRow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidDueAmount(const Arow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidDueDate(const Arow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidDuePercent(const Arow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidQuantity(const Arow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidUnit(const Arow: integer; const OldValue: string;
      var NewValue: string);
    procedure ValidUnitPrice(const aRow: integer; const OldValue: string;
      var NewValue: string);
  protected
    // Sales journal and account
    JournalId: TId;
    JournalCode: string;
    DefaultAccountId: TId;
    DefaultAccountCodeName: string;
    Modified: boolean;
    Validated: boolean;
    DocId: TId;
    SalesDocReadOnly: boolean;
    SalesDocNumber: integer;
    CancellationDocument: boolean;
    GroupId: integer;
    TotalAfterTaxes: TAmount;
    UnitList: TStringList;
    TotalUptodate: boolean;
    ObjDefaultTaxes: TObjTaxes;
    procedure CheckSalesDoc; virtual;
    procedure SaveSalesDoc(const aValidate: boolean); virtual;
    procedure ReportGetValue(const ParName: string; var ParValue: variant); virtual;
    procedure ReportBeginBand(Band: TfrBand);
    procedure ReportBeginPage(pgNo: integer);
    procedure DisplayCustomer(const aCustomerRecord: TCustomerRecord); virtual;
    procedure Display(const aSalesDocId: TId; const aWithLock: TWithLock;
      const aNewCreditNote: boolean); virtual;
    procedure EnableEntry(const aReadOnly: boolean; const aCancellation: boolean);
    procedure SetModified(const Astate: boolean);
    function SubtotalLevel(const aRow: integer): integer;
    // methods to override for specific documents
    function SalesDocType: TSalesDocType; virtual; abstract;
    function NextNumberField(aCancellationDoc: boolean): string; virtual; abstract;
    function EncodingField(aCancellationDoc: boolean): string; virtual; abstract;
    class function LayoutIdField: string; virtual; abstract;
    function GetCustomerLayoutId(const aCustomerRecord: TCustomerRecord): TId;
      virtual; abstract;
    function ReportStringReplace(const aLrf: string): string; virtual; abstract;
    function SpecificLineFields: string; virtual;
    function SpecificLineJoin: string; virtual;
    procedure DisplaySpecificCells(const aQuery: TGQuery; const aRow: integer); virtual;
    procedure ValidWarehouse(const Arow: integer; const OldValue: string;
      var NewValue: string); virtual;
    procedure SpecificValidate(const aCol, aRow: integer;
      const OldValue: string; var NewValue: string); virtual;
    procedure Update_stock(const aFieldName: string);
    class procedure SetSalesCategoryDefaults(const aSalesCategoryId,
      aJournalId: TId; var aDefaultAccountId: TId;
  var aDefaultAccountCodeName: string; var aObjDefaultTaxes: TObjTaxes; out
  aLayoutId: TId);
  public
    procedure Translate; override;
    class procedure SetSalesCategoryDefaults(const aSalesCategoryId: TId; out
      aDefaultAccountId: TId; out aDefaultAccountCodeName: string; out
      aObjDefaultTaxes: TObjTaxes; out aLayoutId: TId);
  end;

var
  FormSalesDoc: TFormSalesDoc;

implementation

{$R *.lfm}

uses
  StrUtils,
  GTranslationsBase,
  GMessage,
  UnitAccounts,
  UnitAccountsBase,
  UnitTariffs,
  UnitSalesCategories,
  UnitPaymentModes,
  UnitCountries,
  UnitAreas,
  UnitCustomerAddresses,
  UnitCustomerContacts,
  UnitCompany,
  UnitUnits,
  UnitProducts,
  UnitTaxes,
  UnitProductStocks,
  UnitEDI;

procedure TFormSalesDoc.ReadLineTaxes(const aRow: integer; aLineId: TId;
  const aAmount: TAmount);

var
  Query: TGQuery;
  I: integer;
  ObjTaxes: TObjTaxes;

begin
  // Allocate one row for each group
  ObjTaxes := TObjTaxes(Grid.Objects[Col_Taxes, aRow]);
  SetLength(ObjTaxes.Taxes, Length(ObjDefaultTaxes.Taxes));
  for I := 0 to Length(ObjDefaultTaxes.Taxes) - 1 do
  begin
    ObjTaxes.Taxes[I].GroupId := ObjDefaultTaxes.Taxes[I].GroupId;
    ObjTaxes.Taxes[I].TaxId := 0;
    ObjTaxes.Taxes[I].Rate := 0;
    ObjTaxes.Taxes[I].Code := '';
    ObjTaxes.Taxes[I].Name := '';
    ObjTaxes.Taxes[I].AccountId := 0;
    ObjTaxes.Taxes[I].Amount := 0;
    ObjTaxes.Taxes[I].Required := False;
  end;

  // Get recorded taxes for the row
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT T.GroupId,SILT.TaxId,T.Rate,T.Code,T.Name,T.SalesAccountId, ' + //-
    '       SCT.Required                                                ' + //-
    'FROM SalesDocsLinesTaxes SILT                                      ' + //-
    'INNER JOIN Taxes T ON T.Id = SILT.TaxId                            ' + //-
    'INNER JOIN SalesCategoriesTaxes SCT                                ' + //-
    '        ON SCT.GroupId=T.GroupId                                   ' + //-
    '       AND SCT.SalesCategoryId=' + IdSql(EditSalesCategory.Id) + ' ' + //-
    'WHERE SILT.LineId = ' + IdSql(aLineId) + '                         ' + //-
    'ORDER BY T.GroupId');
  try
    while not Query.EOF do
    begin
      for I := 0 to Length(ObjDefaultTaxes.Taxes) - 1 do
        if ObjTaxes.Taxes[I].GroupId = Query.Fields[0].AsInteger then
        begin
          ObjTaxes.Taxes[I].TaxId := Query.Fields[1].AsInteger;
          ObjTaxes.Taxes[I].Rate := Query.Fields[2].AsInteger;
          ObjTaxes.Taxes[I].Code := Query.Fields[3].AsString;
          ObjTaxes.Taxes[I].Name := Query.Fields[4].AsString;
          ObjTaxes.Taxes[I].AccountId := Query.Fields[5].AsInteger;
          ObjTaxes.Taxes[I].Required := Query.Fields[6].AsInteger = 1;
        end;
      Query.Next;
    end; // while
    ObjTaxes.ComputeTotalTaxes(aAmount);
    Grid.Objects[Col_Taxes, aRow] := ObjTaxes;
  finally
    Query.Free;
  end;

  // display tax list in grid
  Grid.Cells[Col_Taxes, aRow] := ObjTaxes.List;
  Grid.Objects[Col_Taxes, aRow] := ObjTaxes;
end;

//------------------------------------------------------------------------------
// Display label for a subtotal
//------------------------------------------------------------------------------
function TFormSalesDoc.SubtotalDescription(const aLevel: integer): string;

begin
  Result := StringOfChar('*', aLevel) + ' ' + TranslateMessage(ClassName,
    'Subtotal', [aLevel]);
end;

//------------------------------------------------------------------------------
// Display each line of sales doc
//------------------------------------------------------------------------------
procedure TFormSalesDoc.DisplaySalesDocLines(const aSalesDocId: TId;
  const aCoeff: integer);

var
  Row: integer;
  UnitPrice, Price: integer;
  Query: TGQuery;
  Level : integer;
begin
  Grid.DeleteAllRows;
  Grid.columns[Col_Warehouse].Visible := False;
  Row := 0;
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT sdl.Id,sdl.Quantity,sdl.Unitid,u.Singular,sdl.ProductId,      ' + //-
    '       sdl.Description,sdl.Description2,sdl.UnitPrice,sdl.AccountId, ' + //-
    '       ac.Account,u.Plural,ac.Name,sdl.RowType,sdl.WarehouseId,      ' + //-
    '       wh.Name, p.StockManaged ' + SpecificLineFields + '            ' + //-
    'FROM SalesDocsLines sdl                                              ' + //-
    'LEFT JOIN Accounts ac ON ac.Id=sdl.AccountId                         ' + //-
    'LEFT JOIN Units u ON u.Id = sdl.UnitId                               ' + //-
    'LEFT JOIN Warehouses wh ON wh.Id = sdl.WarehouseId                   ' + //-
    'LEFT JOIN Products p ON p.Id = sdl.ProductId                         ' + //-
    SpecificLineJoin + '                                                  ' + //-
    'WHERE sdl.DocId = ' + IdSql(aSalesDocId) + '                         ' + //-
    'ORDER BY sdl.OrderNum');
  try
    while not Query.EOF do
    begin
      Grid.AddRow;
      Inc(Row);
      Grid.Cells[Col_Description, Row] := Query.Fields[5].AsString;
      Grid.Cells[Col_Description2, Row] := Query.Fields[6].AsString;
      Level := Query.Fields[12].AsInteger;
      TObjId(Grid.Objects[Col_Description2, Row]).Id := Level;
      if Level = 0 then
      begin
        if Query.Fields[4].AsInteger > 0 then
        begin
          // is a product
          TObjProduct(Grid.Objects[Col_Description, Row]).Id := Query.Fields[4].AsInteger;
          TObjId(Grid.Objects[Col_Quantity, Row]).Id := Query.Fields[0].AsInteger;
          TObjId(Grid.Objects[Col_Account, Row]).Id := Query.Fields[8].AsInteger;
          TObjProduct(Grid.Objects[Col_Description, Row]).StockManaged := Query.Fields[15].AsInteger = 1;
          if TObjProduct(Grid.Objects[Col_Description, Row]).StockManaged then
            Grid.columns[Col_Warehouse].Visible := True;
          // memo Unit Id
          TObjUnit(Grid.Objects[Col_Unit, Row]).Id := Query.Fields[2].AsInteger;
          TObjUnit(Grid.Objects[Col_Unit, Row]).Singular := Query.Fields[3].AsString;
          TObjUnit(Grid.Objects[Col_Unit, Row]).Plural := Query.Fields[10].AsString;
          TObjUnit(Grid.Objects[Col_Unit, Row]).DecimalNumber := 0;
          if not Query.Fields[1].IsNull then
            Grid.Cells[Col_Quantity, Row] := IntToStr(Query.Fields[1].AsInteger * aCoeff);
          DisplayGridUnitName(Row);
          // price
          UnitPrice := Query.Fields[7].AsInteger;
          // product line
          Grid.Cells[Col_UnitPrice, Row] := FormatAmount(UnitPrice);
          Price := UnitPrice * Query.Fields[1].AsInteger * aCoeff;
          Grid.Cells[Col_Price, Row] := FormatAmount(Price);
          // account
          Grid.Cells[Col_Account, Row] :=
            Query.Fields[9].AsString + ' ' + Query.Fields[11].AsString;
          if TObjProduct(Grid.Objects[Col_Description, Row]).StockManaged then
          begin
            // stock managed : warehouse
            Grid.Cells[Col_Warehouse, Row] := Query.Fields[14].AsString;
            TObjId(Grid.Objects[Col_Warehouse, Row]).Id := Query.Fields[13].AsInteger;
          end
          else
          begin
            // no stock, no warehouse
            Grid.Cells[Col_Warehouse, Row] := '';
            TObjId(Grid.Objects[Col_Warehouse, Row]).Id := 0;
          end;
          // get stored or default taxes
          ReadLineTaxes(Row, TObjId(Grid.Objects[Col_Quantity, Row]).Id, Price);
          Assert(Grid.objects[col_taxes, Row] <> nil);
          DisplaySpecificCells(Query, Row);
        end // product
      end  // level 0
      else
      begin
        // subtotal
        Grid.Cells[Col_Description, Row] := SubtotalDescription(Level);
        Grid.Cells[Col_UnitPrice, Row] := '';
        Grid.Cells[Col_Price, Row] := FormatAmount(Query.Fields[7].AsInteger);
      end;
      Query.Next;
    end;
  finally
    Query.Free;
  end;
  if Row > 0 then
   Grid.MemoValues(1);
  Grid.SetColDefaultSize;
end;


procedure TFormSalesDoc.SetModified(const Astate: boolean);

begin
  Modified := aState;
  BtnCancel.Enabled := Modified;
  BtnPreview.Enabled := (Grid.RowCount > 1) and not Grid.IsRowEmpty(1);
  BtnSave.Enabled := Modified and BtnPreview.Enabled;
  BtnValidate.Enabled := (Modified or not Validated) and BtnPreview.Enabled;
  if SalesDocReadOnly then
  begin
    Grid.Options := Grid.Options - [goAutoAddRows];
    Grid.GOptions := [];
  end
  else
  begin
    Grid.Options := Grid.Options + [goAutoAddRows];
    Grid.GOptions := [ggoDeleteRow, ggoInsertRow];
  end;
  BtnInsertLine.Enabled := not SalesDocReadOnly and not CancellationDocument;
  BtnDeleteLine.Enabled := not SalesDocReadOnly;
  BtnSubTotal.Enabled := not SalesDocReadOnly;
end;

//--------------------------------------------------------------------------------------------------
//  Display sales document
//--------------------------------------------------------------------------------------------------
procedure TFormSalesDoc.Display(const aSalesDocId: TId; const aWithLock: TWithLock;
  const aNewCreditNote: boolean);

var
  Query: TGQuery;
  LayoutId: integer;

begin
  SetSalesCategoryDefaults(EditSalesCategory.Id, JournalId, DefaultAccountId,
    DefaultAccountCodeName, ObjDefaultTaxes, LayoutId);

  if aSalesDocId = 0 then
  begin
    // new document
    PageControl.Visible := False;
    DocId := 0;
    SalesDocNumber := 0;
    if EditDate.Date = 0 then
      EditDate.Date := Now;
    EditExternalReference.Clear;
    EditCode.Visible := False;
    EditCode.Clear;
    EditCustomer.Clear;
    EditInvoiceContact.Clear;
    EditInvoiceAddress1.Clear;
    EditInvoiceAddress2.Clear;
    EditInvoiceCity.Clear;
    EditInvoicePostCode.Clear;
    EditInvoiceCountry.Clear;
    EditDeliveryContact.Clear;
    EditDeliveryAddress1.Clear;
    EditDeliveryAddress2.Clear;
    EditDeliveryCity.Clear;
    EditDeliveryPostCode.Clear;
    EditDeliveryCountry.Clear;
    EditSalesCategory.Clear;
    EditTariff.Clear;
    EditPaymentMode.Clear;
    EditArea.Clear;
    FrameReportSalesDoc.SetLayoutId(0);
    Grid.DeleteAllRows;
    Grid.AddRow;
    GridTaxes.DeleteAllRows;
    TotalAfterTaxes := 0;
    TotalUptodate := True;
    GridDues.DeleteAllRows;
    SalesDocReadOnly := False;
    Validated := False;
    CancellationDocument := False;
    Grid.Columns[Col_Warehouse].Visible := False;
  end
  else
  begin
    // edit sales document or make credit note
    Query := TGQuery.Create(DataModule1.Db, //-
      'SELECT DocDate,CustomerId,CustomerName,0,                        ' + //-
      '       InvoiceContactName,InvoiceAddress1,InvoiceAddress2,       ' + //-
      '       InvoiceCity,InvoicePostCode,InvoiceCountryId,             ' + //-
      '       TariffId,CategoryId,PaymentModeId,AreaId,                 ' + //-
      '       DeliveryContactName,DeliveryAddress1,DeliveryAddress2,    ' + //-
      '       DeliveryCity,DeliveryPostCode,DeliveryCountryId,LayoutId, ' + //-
      '       DocNumber, DocCode, Validated, DeliveryEdiCode,           ' + //-
      '       ExternalReference                                         ' + //-
      'FROM SalesDocs                                                   ' + //-
      'WHERE Id = ' + IdSql(aSalesDocId), aWithLock);
    try
      Assert(not Query.EOF);
      if aNewCreditNote then
      begin
        EditDate.Date := trunc(Now);
        EditExternalReference.Clear;
        EditCode.Clear;
        EditDeliveryContact.Clear;
        EditDeliveryAddress1.Clear;
        EditDeliveryAddress2.Clear;
        EditDeliveryCity.Clear;
        EditDeliveryPostCode.Clear;
        EditDeliveryCountry.Clear;
        EditArea.Clear;
        EditDeliveryEDICode.Clear;
        Validated := False;
        CancellationDocument := True;
        SalesDocReadOnly := False;
      end
      else
      begin
        EditDate.Date := Query.Fields[0].AsDateTime;
        EditCode.Text := Query.Fields[22].AsString;
        TFormAreas.Display(EditArea, Query.Fields[13].AsInteger);
        EditDeliveryContact.Text := Query.Fields[14].AsString;
        EditDeliveryAddress1.Text := Query.Fields[15].AsString;
        EditDeliveryAddress2.Text := Query.Fields[16].AsString;
        EditDeliveryCity.Text := Query.Fields[17].AsString;
        EditDeliveryPostCode.Text := Query.Fields[18].AsString;
        TFormCountries.Display(EditDeliveryCountry, Query.Fields[19].AsInteger);
        Validated := Query.Fields[23].AsInteger = 1;
        EditDeliveryEdiCode.Text := Query.Fields[24].AsString;
        EditExternalReference.Text := Query.Fields[25].AsString;
        CancellationDocument :=
          DataModule1.Db.SelectSqlInteger('SELECT SUM(Quantity) ' + //-
          'FROM SalesDocsLines  ' + //-
          'WHERE DocId = ' + IdSql(aSalesDocId)) < 0;
        SalesDocReadOnly := Validated;
      end;
      EditCustomer.Id := Query.Fields[1].AsInteger;
      EditCustomer.Text := Query.Fields[2].AsString;
      EditInvoiceContact.Text := Query.Fields[4].AsString;
      EditInvoiceAddress1.Text := Query.Fields[5].AsString;
      EditInvoiceAddress2.Text := Query.Fields[6].AsString;
      EditInvoiceCity.Text := Query.Fields[7].AsString;
      EditInvoicePostCode.Text := Query.Fields[8].AsString;
      TFormCountries.Display(EditInvoiceCountry, Query.Fields[9].AsInteger);
      TFormTariffs.Display(EditTariff, Query.Fields[10].AsInteger);
      TFormSalesCategories.Display(EditSalesCategory, Query.Fields[11].AsInteger);
      TFormPaymentModes.Display(Editpaymentmode, Query.Fields[12].AsInteger);
      FrameReportSalesDoc.SetLayoutId(Query.Fields[20].AsInteger);
      SalesDocNumber := Query.Fields[21].AsInteger;
      EditCode.Visible := Validated;
    finally
      Query.Free;
    end;

    // to display appropriate form's caption
    Translate;

    if aNewCreditNote then
    begin
      DisplaySalesDocLines(aSalesDocId, -1);
      DocId := 0;
    end
    else
    begin
      DisplaySalesDocLines(aSalesDocId, +1);
      DocId := aSalesDocId;
    end;
    if not SalesDocReadOnly and not CancellationDocument then
      // add an empty row for new entry
      Grid.AddRow;
    DisplayDues(CancellationDocument);
    PageControl.Visible := True;
    TabSheetDelivery.TabVisible := not CancellationDocument;
    SetModified(aNewCreditNote);
  end;  // DocId > 0
end;


procedure TFormSalesDoc.EnableEntry(const aReadOnly: boolean;
  const aCancellation: boolean);

begin
  // Set fields linked to accounting ReadOnly or ReadWrite
  EditDate.ReadOnly := aReadOnly;
  EditCustomer.ReadOnly := aReadOnly or aCancellation;
  EditCode.ReadOnly := aReadOnly;
  EditExternalReference.ReadOnly := aReadOnly;
  TabSheetInvoice.Enabled := not aReadOnly;
  TabSheetDelivery.Enabled := not aReadOnly;
  TabSheetLines.Enabled := not aReadOnly;
  TabsheetPayment.Enabled := not aReadOnly;
  TabSheetDocument.Enabled := not aReadOnly;
  PanelLinesButtons.Visible := not aReadOnly;
end;

function TFormSalesDoc.MakeTaxDetail(const aSection: string;
  const aSalesDocId: Tid): string;

var
  Query: TGQuery;
  CurrGroupId, PrevGroupId: integer;
  TotalGroup, Total: integer;
  CountGroup, CountTotal: integer;

begin
  Result := '';
  Query := TGQuery.Create(DataModule1.Db, //-
    'SELECT T.GroupId, T.Code, T.Name, SUM(SILT.Amount)     ' + //-
    'FROM SalesDocsLines SIL                                ' + //-
    'INNER JOIN SalesDocsLinesTaxes SILT                    ' + //-
    '        ON SILT.LineId = SIL.Id                        ' + //-
    'LEFT OUTER JOIN Taxes T                                ' + //-
    '             ON T.Id=SILT.TaxId                        ' + //-
    'WHERE SIL.DocId = ' + IdSql(aSalesDocId) + '           ' + //-
    'GROUP BY T.GroupId, T.Code, T.Name                     ' + //-
    'ORDER BY T.GroupId, T.Code');
  try
    PrevGroupId := Query.Fields[0].AsInteger;
    TotalGroup := 0;
    CountGroup := 0;
    Total := 0;
    CountTotal := 0;
    while not Query.EOF do
    begin
      CurrGroupId := Query.Fields[0].AsInteger;
      if CurrGroupId <> PrevGroupId then
      begin
        if CountGroup > 1 then
          Result += TranslateMessage(aSection, 'TotalTax',
            [TFormTaxes.LibTaxGroup(PrevGroupId)]) + ' =' +
            FormatAmount(TotalGroup) + chr(13) + chr(10);
        PrevGroupId := CurrGroupId;
        Total += TotalGroup;
        TotalGroup := 0;
        CountGroup := 0;
        Inc(CountTotal);
      end;
      Result += Query.Fields[1].AsString + ' (' + Query.Fields[2].AsString +
        ')  : ' + FormatAmount(Query.Fields[3].AsInteger) + chr(13) + chr(10);
      TotalGroup += Query.Fields[3].AsInteger;
      Inc(CountGroup);
      Query.Next;
    end;
    if CountGroup > 1 then
      // total tax group
      Result += TranslateMessage(aSection, 'TotalTax',
        [TFormTaxes.LibTaxGroup(PrevGroupId)]) + ' : ' + FormatAmount(TotalGroup) +
        chr(13) + chr(10);
    if CountTotal > 1 then
      // total taxes
      Result += TranslateMessage(aSection, 'TotalTaxes', []) + ' : ' +
        FormatAmount(Total + TotalGroup);
  finally
    Query.Free;
  end;
end;

//-----------------------------------------------------------------------------
//  Make a list if different tax codes to print on the sales document
//-----------------------------------------------------------------------------
function TFormSalesDoc.MakeTaxCodes(const LineId: integer): string;

var
  Query: TGquery;

begin
  Result := '';
  Query := TGQuery.Create(DataModule1.Db, //-
    'SELECT T.GroupId, T.Code                         ' + //-
    'FROM SalesDocsLinesTaxes SILT                    ' + //-
    'LEFT OUTER JOIN Taxes T ON T.Id=SILT.TaxId       ' + //-
    'WHERE LineId = ' + IntToStr(LineId) + ' ' + //-
    'ORDER BY T.GroupId');
  try
    while not Query.EOF do
    begin
      Result += Query.Fields[1].AsString;
      Query.Next;
      if not Query.EOF then
        Result += ',';
    end;
  finally
    Query.Free;
  end;
end;

function TFormSalesDoc.MakeDueLines(const aSection: string;
  const aSalesDocId: TId): string;

var
  Query: TGQuery;
  DuesCount: integer;
  DueDate: TDateTime;

begin
  Result := '';
  DuesCount := 0;
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT SDD.DueDate, SDD.Amount, MAX(M.MoveDate),                     ' + //-
    '       SDD.Amount+COALESCE(SUM(ML.Amount),0)                         ' + //-
    'FROM SalesDocsDues SDD                                               ' + //-
    'LEFT OUTER JOIN CustomerDuesPayments CDP ON CDP.SalesDocDueId=SDD.Id ' + //-
    'LEFT OUTER JOIN MoveLines ML ON ML.MoveLineId = CDP.MoveLineId       ' + //-
    'LEFT OUTER JOIN Moves M ON M.Id = ML.MoveNumber                      ' + //-
    'WHERE SDD.DocId = ' + IdSql(aSalesDocId) + '                         ' + //-
    'GROUP BY SDD.DueDate,SDD.Amount,SDD.Id                               ' + //-
    'ORDER BY SDD.DueDate                                                 ');
  try
    while not Query.EOF do
    begin
      Inc(DuesCount);
      DueDate := Query.Fields[0].AsDateTime;
      Result += Format(TranslateText(aSection, 'DueLine.Print'),
        [FormatAmount(Query.Fields[1].AsInteger), DateToStr(DueDate)]);
      if not Query.Fields[2].IsNull then
      begin
        Result += ' ' + Format(TranslateText(aSection, 'DuePaid.Print'),
          [Query.Fields[2].AsString]);
        if Query.Fields[3].AsInteger > 0 then
          Result += ', ' + Format(TranslateText(aSection, 'DueRemaining.Print'),
            [FormatAmount(Query.Fields[3].AsInteger)]);
      end;
      Result += chr(13) + chr(10);
      Query.Next;
    end;
  finally
    Query.Free;
  end;

  // No text when payed cash
  if (DuesCount = 1) and (DueDate <= EditDate.Date) then
    Result := '';
end;

//----------------------------------------------------------------------------------------
//  Get variables, used here for translations to translate default layout
//----------------------------------------------------------------------------------------
procedure TFormSalesDoc.ReportGetValue(const ParName: string; var ParValue: variant);

begin
  FrameReportSalesDoc.GetCommonVariableReport(ParName, ParValue);
  // current captions
  if ParName = 'DocDate' then
    ParValue := TranslateText(ClassName, 'DocDate.Print');
  if ParName = 'ExternalReference' then
    ParValue := TranslateText(ClassName, 'ExternalReference.Print');
  if ParName = 'Code' then
    ParValue := TranslateText(ClassName, 'Code.Print');
  if ParName = 'Quantity' then
    ParValue := TranslateText(ClassName, 'Grid.Quantity.Title');
  if ParName = 'Unit' then
    ParValue := TranslateText(ClassName, 'Grid.Unit.Title');
  if ParName = 'Product' then
    ParValue := TranslateText(ClassName, 'Grid.Product.Title');
  if ParName = 'Comment' then
    ParValue := TranslateText(ClassName, 'Grid.AdditionalText.Title');
  if ParName = 'UnitPrice' then
    ParValue := TranslateText(ClassName, 'Grid.UnitPrice.Title');
  if ParName = 'Price' then
    ParValue := TranslateText(ClassName, 'Grid.Price.Title');
  if ParName = 'Taxes' then
    ParValue := TranslateText(ClassName, 'Grid.Taxes.Title');
  if ParName = 'TaxCodes' then
    ParValue := MakeTaxCodes(QueryDocLinesId.AsInteger);
  if ParName = 'Account' then
    ParValue := TranslateText(ClassName, 'Grid.Account.Title');
  if ParName = 'PaymentMode' then
    ParValue := TranslateText(ClassName, 'PaymentMode.Print');
  if ParName = 'TotalBeforeTaxes' then
    ParValue := TranslateText(ClassName, 'TotalBeforeTaxes');
  if ParName = 'TotalTax' then
    ParValue := TranslateText(ClassName, 'TotalTax');
  if ParName = 'TotalAfterTaxes' then
    ParValue := TranslateText(ClassName, 'TotalAfterTaxes');
  if ParName = 'DueLines' then
    ParValue := MakeDueLines(ClassName, DocId);
  if ParName = 'TaxDetail' then
    ParValue := MakeTaxDetail(ClassName, DocId);
  if ParName = 'TotalAfterTaxesAmount' then
    ParValue := FormatAmount(TotalAfterTaxes);
end;

//----------------------------------------------------------------------------
//   Read the default tax for each group
//----------------------------------------------------------------------------
class procedure TFormSalesDoc.GetDefaultTax(const aSalesCategoryId: TId;
  const aGroupId: integer; out aRequired: boolean; out aTax: TTax);

var
  Query: TGQuery;

begin
  if aSalesCategoryId = 0 then
    aRequired := True
  else
    aRequired := DataModule1.db.SelectSqlInteger(
      'SELECT Required FROM SalesCategoriesTaxes SCT           ' + //-
      'WHERE SCT.SalesCategoryId = ' + IdSql(aSalesCategoryId) + //-
      '  AND GroupId = ' + IntToStr(aGroupId)) = 1;
  if not aRequired then
  begin
    // no tax for this group
    aTax.GroupId := 0;
    aTax.TaxId := 0;
    aTax.Code := '';
    aTax.Name := '';
    aTax.Rate := 0;
    aTax.AccountId := 0;
    aTax.Amount := 0;
    exit;
  end;

  // Get default tax
  Query := TGQuery.Create(DataModule1.db,
    'SELECT Id,Code,Name,Rate,SalesAccountId ' + //-
    'FROM Taxes                              ' + //-
    'WHERE GroupId = ' + IdSql(aGroupId) + ' ' + //-
    '  AND SalesDefault = 1');
  try
    aTax.GroupId := aGroupId;
    aTax.TaxId := Query.Fields[0].AsInteger;
    aTax.Code := Query.Fields[1].AsString;
    aTax.Name := Query.Fields[2].AsString;
    aTax.Rate := Query.Fields[3].AsInteger;
    aTax.AccountId := Query.Fields[4].AsInteger;
    aTax.Amount := 0;
  finally
    Query.Free;
  end;
end;

procedure TFormSalesDoc.FormShow(Sender: TObject);

begin
  repeat
    LoadUnitList;
    if UnitList.Count = 0 then
    begin
      if ConfirmationMessage('NoUnit', [], '') <> mrYes then
        Abort;
      TFormUnits.Launch;
    end;
  until UnitList.Count > 0;
  ActiveControl := EditDate;
  // workaround for bug 34930
  Grid.Options := Grid.Options + [goAlwaysShowEditor];
  GridDues.Options := GridDues.Options + [goAlwaysShowEditor];
end;

procedure TFormSalesDoc.GridColRowInserted(Sender: TObject; IsColumn: boolean;
  sIndex, tIndex: integer);

begin
  if not IsColumn then
  begin
    Grid.Objects[Col_Description, sindex] := TObjProduct.Create;
    Grid.Objects[Col_Unit, sindex] := TObjUnit.Create;
    Grid.Objects[Col_Quantity, sindex] := TObjId.Create(0);
    Grid.Objects[Col_Description2, sindex] := TObjId.Create(0);
    Grid.Objects[Col_Account, sindex] := TObjId.Create(0);
    Grid.Objects[Col_Taxes, sindex] := TObjTaxes.Create;
    Grid.Objects[Col_Warehouse, sindex] := TObjId.Create(0);
  end;
end;

procedure TFormSalesDoc.GridDuesColRowDeleted(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);
begin
  SetModified(True);
end;

//---------------------------------------------------------------------------
//  Trick to print the report summary only at the bottom of the last page
//---------------------------------------------------------------------------
procedure TFormSalesDoc.ReportBeginPage(pgNo: integer);

var
  PageNumber, TotalPages: variant;
  Band: TfrObject;

begin
  if FrameReportSalesDoc.Report.FinalPass then
  begin
    Band := FrameReportSalesDoc.Report.FindObject('PageFooter1');
    Assert(Band <> nil);
    PageNumber := 0;
    TotalPages := 0;
    FrameReportSalesDoc.Report.GetVariableValue('PAGE#', PageNumber);
    FrameReportSalesDoc.Report.GetVariableValue('TOTALPAGES', TotalPages);
    if PageNumber = TotalPages then
      Band.Height := 150
    else
      Band.Height := 0;
  end;
end;

procedure TFormSalesDoc.ReportBeginBand(Band: TfrBand);

var
  CurrentPage, TotalPages: variant;

begin
  if (Band.Typ = btPageFooter) and FrameReportSalesDoc.Report.FinalPass then
  begin
    CurrentPage := 0;
    TotalPages := 0;
    FrameReportSalesDoc.Report.GetVariableValue('PAGE#', CurrentPage);
    FrameReportSalesDoc.Report.GetVariableValue('TOTALPAGES', TotalPages);
    Band.Visible := (CurrentPage = TotalPages);
  end;

end;

//----------------------------------------------------------------------------
//  New row : display remaining percent
//----------------------------------------------------------------------------
procedure TFormSalesDoc.GridDuesColRowInserted(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);

begin
  Assert(not IsColumn);
  GridDues.Cells[Col_Due_Percent, sIndex] :=
    FormatPercent(10000 - TotalDuePercent(sIndex));
end;

//-----------------------------------------------------------------------------------------------------
// Can't edit amount if payment is made
// Can never edit payment date
//-----------------------------------------------------------------------------------------------------
procedure TFormSalesDoc.GridDuesGetCellEditable(Sender: TObject;
  ACol, ARow: integer; var Value: boolean);

begin
  Value := not SalesDocReadOnly and not CancellationDocument and
    not (ACol in [Col_Due_Payment, Col_Due_RemainingAmount]) and
    ((ACol <> Col_Due_Amount) or (GridDues.Cells[Col_Due_Payment, ARow] = ''));
end;

//-----------------------------------------------------------------------------------------------------
// Can't select amount due until total is non zero
//-----------------------------------------------------------------------------------------------------
procedure TFormSalesDoc.GridDuesGetCellSelectable(Sender: TObject;
  ACol, ARow: integer; var Value: boolean);
begin
  Value := (ACol in [Col_Due_Date, Col_Due_Percent]) or (TotalAfterTaxes <> 0);
end;

//-----------------------------------------------------------------------------------------------------
// This is done here because not possible in OnColRowDeleted
//-----------------------------------------------------------------------------------------------------
procedure TFormSalesDoc.GridDuesGetEditText(Sender: TObject;
  ACol, ARow: integer; var Value: string);
begin
  ToggleNewDuesAllowed((TotalAfterTaxes > 0) and (TotalDueAmount(0) < TotalAfterTaxes));
end;

procedure TFormSalesDoc.GridDuesGetRowDeletable(Sender: TObject;
  ARow: integer; var Value: boolean);
begin
  Value := GridDues.RowCount > 2;
  if not Value then
    exit;
  Value := GridDues.Cells[Col_Due_Payment, ARow] = '';
  if not Value then
    ErrorMessage('CantDeleteDueWhenPaymentStored', []);
end;

procedure TFormSalesDoc.GridDuesGetRowEmpty(Sender: TObject; ARow: integer;
  var Value: boolean);

begin
  // no date entered
  Value := (GridDues.Cells[Col_Due_Date, ARow] = '');
end;

//----------------------------------------------------------------------------
//  Validates due date
//----------------------------------------------------------------------------
procedure TFormSalesDoc.ValidDueDate(const Arow: integer; const OldValue: string;
  var NewValue: string);

var
  Date: TDate;

begin
  if NewValue = '' then
    AbortMessage('RequiredDueDate', [], '');

  try
    Date := GStrToDate(NewValue, EditDate.Date);
  except
    AbortMessage('InvalidDueDate', [NewValue], '');
  end;
  NewValue := DateToStr(Date);

  // 1st row Date must be > Invoice date
  if (aRow > GridDues.FixedRows) and
    (Date < GStrToDate(GridDues.Cells[Col_Due_Date, aRow - 1])) then
    AbortMessage('DueDateMustBeGreaterThanPreviousDueDate', [NewValue], '');
end;

function TFormSalesDoc.Totalduepercent(const aExceptedRow: integer): integer;

var
  R: integer;

begin
  Result := 0;
  for R := GridDues.FixedRows to GridDues.RowCount - 1 do
    if R <> aExceptedRow then
      Result += DecodePercent(GridDues.Cells[Col_Due_Percent, R]);
end;

function TFormSalesDoc.TotalDueAmount(const aExceptedRow: integer): integer;

var
  R: integer;

begin
  Result := 0;
  for R := GridDues.FixedRows to GridDues.RowCount - 1 do
    if (R <> aExceptedRow) and (GridDues.Cells[Col_Due_Date, R] <> '') then
      Result += DecodeAmount(GridDues.Cells[Col_Due_Amount, R]);
end;

//----------------------------------------------------------------------------
//  Validates due %
//----------------------------------------------------------------------------
procedure TFormSalesDoc.ValidDuePercent(const Arow: integer;
  const OldValue: string; var NewValue: string);

var
  Percent: integer;
  Amount: integer;

begin
  if NewValue = '' then
    // compute remaining
    Percent := 10000 - TotalDuePercent(aRow)
  else
  begin
    Percent := DecodePercent(NewValue);
    if Percent > 10000 then
      AbortMessage('DuePercentTotalMustBe100', [], '');
    if Percent + TotalDuePercent(aRow) > 10000 then
      AbortMessage('DuePercentTotalMustBe100', [], '');
  end;
  NewValue := FormatPercent(Percent);
  Amount := AmountByRate(TotalAfterTaxes, Percent);
  if (TotalAfterTaxes = 0) or (Amount = 0) then
    GridDues.Cells[Col_Due_Amount, aRow] := ''
  else
    GridDues.Cells[Col_Due_Amount, aRow] := FormatAmount(Amount);
end;

//----------------------------------------------------------------------------
//  Allow or disallow adding new rows in the grid
//----------------------------------------------------------------------------
procedure TFormSalesDoc.ToggleNewDuesAllowed(aAllowed: boolean);

begin
  if aAllowed then
  begin
    GridDues.GOptions := GridDues.GOptions + [ggoInsertRow];
    GridDues.Options := GridDues.Options + [goAutoAddRows];
  end
  else
  begin
    GridDues.GOptions := GridDues.GOptions - [ggoInsertRow];
    GridDues.Options := GridDues.Options - [goAutoAddRows];
  end;
end;

//----------------------------------------------------------------------------
//  Validates due amount
//----------------------------------------------------------------------------
procedure TFormSalesDoc.ValidDueAmount(const Arow: integer;
  const OldValue: string; var NewValue: string);

var
  Amount: TAmount;
  Percent: TPercent;

begin
  if NewValue = '' then
  begin
    ErrorMessage('RequiredDueAmount', [], '');
    Abort;
  end;
  try
    Amount := DecodeAmount(NewValue);
  except
    ErrorMessage('InvalidDueAmount', [], '');
    Abort;
  end;
  NewValue := FormatAmount(Amount);

  if (TotalAfterTaxes = 0) or (Amount = 0) then
    GridDues.Cells[Col_Due_Percent, aRow] := ''
  else
  begin
    Percent := PercentOf(TotalAfterTaxes, Amount);
    GridDues.Cells[Col_Due_Percent, aRow] := FormatPercent(Percent);
  end;

end;

//----------------------------------------------------------------------------
//  When a row is deleted
//----------------------------------------------------------------------------
procedure TFormSalesDoc.GridColRowDeleted(Sender: TObject; Iscolumn: boolean;
  Sindex, Tindex: integer);

begin
  SetModified(True);
  TotalUptodate := False;
end;

//----------------------------------------------------------------------------
//  After text is edited in Percent or Amount due cell
//  Allow or prevent adding or inserting new row, depending on total
//----------------------------------------------------------------------------
procedure TFormSalesDoc.GridDuesSetEditText(Sender: TObject;
  ACol, ARow: integer; const Value: string);

var
  NValue: string;
  Percent: TPercent;
  Amount: TAmount;

begin
  if aCol = Col_Due_Percent then
  begin
    // Percent modified
    if Value = '' then
    begin
      // percent will be computed : can't add or insert rows
      ToggleNewDuesAllowed(False);
    end
    else
    begin
      NValue := TrimRight(stringReplace(Value, '%', '', [rfReplaceAll]));
      try
        Percent := DecodeAmount(NValue);
        ToggleNewDuesAllowed((TotalAfterTaxes > 0) and
          (Percent + Totalduepercent(aRow) < 10000));
      except
      end;
    end;
  end;

  if aCol = Col_Due_Amount then
  begin
    // Amount modified
    if Value = '' then
    begin
      // Amount will be computed : can't add or insert rows
      ToggleNewDuesAllowed(False);
    end
    else
    begin
      try
        Amount := DecodeAmount(Value);
        ToggleNewDuesAllowed((TotalAfterTaxes > 0) and
          (Amount + TotalDueAmount(aRow) < TotalAfterTaxes));
      except
      end;
    end;
  end;
end;

//----------------------------------------------------------------------------
//  Validates a due cell
//----------------------------------------------------------------------------
procedure TFormSalesDoc.GridDuesValidateEntry(Sender: TObject;
  aCol, aRow: integer; const OldValue: string; var NewValue: string);

begin
  if GridDues.IsRowEmpty(aRow) then
    exit;

  if ActiveControl = BtnCancel then
  begin
    GridDues.CancelRow(GridDues.Row);
    exit;
  end;

  case Acol of
    0: ValidDueDate(aRow, OldValue, NewValue);
    1: ValidDuePercent(aRow, OldValue, NewValue);
    2: ValidDueAmount(aRow, OldValue, NewValue);
  end;
  if NewValue <> OldValue then
    SetModified(Modified or (NewValue <> OldValue));
end;

//----------------------------------------------------------------------------
//   For each existing tax group, add a row if there is not already a tax of this group
//   and compute the tax amount
//----------------------------------------------------------------------------
procedure TFormSalesDoc.InitTaxes(const aObjtaxes: Tobjtaxes; const aBase: integer);

var
  I: integer;

begin
  SetLength(aObjTaxes.Taxes, Length(ObjDefaultTaxes.Taxes));

  // add default if missing
  for I := 0 to Length(aObjTaxes.Taxes) - 1 do
  begin
    aObjTaxes.Taxes[I].GroupId := ObjDefaultTaxes.Taxes[I].GroupId;
    aObjTaxes.Taxes[I].TaxId := ObjDefaultTaxes.Taxes[I].TaxId;
    aObjTaxes.Taxes[I].Code := ObjDefaultTaxes.Taxes[I].Code;
    aObjTaxes.Taxes[I].Name := ObjDefaultTaxes.Taxes[I].Name;
    aObjTaxes.Taxes[I].Rate := ObjDefaultTaxes.Taxes[I].Rate;
    aObjTaxes.Taxes[I].AccountId := ObjDefaultTaxes.Taxes[I].AccountId;
  end;
  aObjTaxes.ComputeTotalTaxes(aBase);
end;

procedure TFormSalesDoc.ShowLinesTaxes;

var
  ObjTaxes: TObjTaxes;
  I: integer;
  Base: integer;

begin
  ObjTaxes := TObjTaxes(Grid.Objects[Col_Taxes, Grid.Row]);
  Base := DecodeAmount(Grid.Cells[Col_Price, Grid.row]);

  if FormSalesDocLinesTaxes = nil then
    Application.CreateForm(TFormSalesDocLinesTaxes, FormSalesDocLinesTaxes);

  // Display tax lines
  FormSalesDocLinesTaxes.DisplayTaxes(ObjTaxes.Taxes, Base);

  // Don't show when no tax applicable
  if FormSalesDocLinesTaxes.Grid.RowCount <= 1 then
  begin
    InformationMessage('NoTaxApplicable', []);
    exit;
  end;

  // select 1st row
  FormSalesDocLinesTaxes.Grid.Row := 2;
  FormSalesDocLinesTaxes.Grid.Col := Col_TaxName;
  FormSalesDocLinesTaxes.GridSelection(Self, Col_TaxName, 2);

  if TFormSalesDocLinesTaxes.Launch then
  begin
    // Store modified taxes with the invoice line
    for I := 1 to Length(ObjTaxes.Taxes) do
    begin
      if ObjTaxes.Taxes[I - 1].TaxId <>
        TObjId(FormSalesDocLinesTaxes.Grid.Objects[Col_TaxName, I]).Id then
      begin
        SetModified(True);
        TotalUptodate := False;
        ObjTaxes.Taxes[I - 1].TaxId :=
          TObjId(FormSalesDocLinesTaxes.Grid.Objects[Col_TaxName, I]).Id;
        ObjTaxes.Taxes[I - 1].Code :=
          FormSalesDocLinesTaxes.Grid.Cells[Col_TaxCode, I];
        ObjTaxes.Taxes[I - 1].Name :=
          FormSalesDocLinesTaxes.Grid.Cells[Col_TaxName, I];
        ObjTaxes.Taxes[I - 1].Rate :=
          DecodePercent(FormSalesDocLinesTaxes.Grid.Cells[Col_Rate, I]);
        ObjTaxes.Taxes[I - 1].AccountId :=
          TObjId(FormSalesDocLinesTaxes.Grid.Objects[Col_Rate, I]).Id;
      end;
    end;
    // Recompute taxes
    ObjTaxes.ComputeTotalTaxes(Base);
    // Display taxes codes
    Grid.Cells[Col_Taxes, Grid.Row] := ObjTaxes.List;
  end;
end;

procedure TFormSalesDoc.GetProductTariff(const aProductId: TId; const aRow: integer);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT PT.Price                                 ' + //-
    'FROM ProductTariffs PT                          ' + //-
    'WHERE PT.ProductId = ' + IdSql(aProductId) + '  ' + //-
    '  AND PT.TariffId = ' + IdSql(EditTariff.Id));
  Grid.Cells[Col_UnitPrice, aRow] := FormatAmount(Query.Fields[0].AsInteger);
  ComputeRowPrice(aRow);
end;

procedure TFormSalesDoc.GetProductAccount(const aProductId: TId; const aRow: integer);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT PSA.SalesAccountId, AC.Account, AC.Name             ' + //-
    'FROM ProductSalesAccounts PSA                              ' + //-
    'INNER JOIN Accounts AC ON AC.Id = PSA.SalesAccountId       ' + //-
    'WHERE PSA.ProductId = ' + IdSql(aProductId) + '            ' + //-
    '  AND PSA.SalesCategoryId = ' + IdSql(EditSalesCategory.Id));
  if Query.EOF then
    // Search default sales account
    Query.Select(
      'SELECT SC.DefaultSalesAccountId, AC.Account, AC.Name           ' + //-
      'FROM SalesCategories   SC                                      ' + //-
      'INNER JOIN Accounts AC ON AC.Id = SC.DefaultSalesAccountId     ' + //-
      'WHERE SC.Id = ' + IdSql(EditSalesCategory.Id));
  TObjId(Grid.Objects[Col_Account, aRow]).Id := Query.Fields[0].AsInteger;
  Grid.Cells[Col_Account, aRow] :=
    Query.Fields[1].AsString + ' ' + Query.Fields[2].AsString;
end;

procedure TFormSalesDoc.GetProductTaxes(const aProductId: TId; const aRow: integer);

var
  ObjTaxes: TObjTaxes;
  QueryTaxes: TGQuery;
  I, TG: integer;

begin
  TObjTaxes(Grid.Objects[Col_Taxes, aRow]).Free;
  ObjTaxes := TObjTaxes.Create;
  QueryTaxes := TGQuery.Create(Self);
  try
    QueryTaxes.Connection := Datamodule1.Db;
    // for each valid taxgroup
    SetLength(ObjTaxes.Taxes, Length(ObjDefaultTaxes.Taxes));
    for I := 0 to Length(ObjDefaultTaxes.Taxes) - 1 do
    begin
      TG := ObjDefaultTaxes.Taxes[I].GroupId;
      // Search if tax is applicable and Select Default Tax for the group
      QueryTaxes.Select(
        'SELECT T.Id,T.Code,T.SalesAccountId,T.Name,T.Rate,SCT.Applicable,' + //-
        '       SCT.Required                                              ' + //-
        'FROM SalesCategoriesTaxes SCT                                    ' + //-
        'LEFT OUTER JOIN Taxes T ON T.GroupId=' + IdSql(TG) + '           ' + //-
        '                       AND T.SalesDefault=1                      ' + //-
        'WHERE SCT.SalesCategoryId=' + IdSql(EditSalesCategory.Id) + '    ' + //-
        '  AND SCT.GroupId=' + IntToStr(TG));
      if QueryTaxes.Fields[5].AsInteger = 1 then
      begin
        // Applicable
        ObjTaxes.Taxes[I].GroupId := TG;
        ObjTaxes.Taxes[I].TaxId := QueryTaxes.Fields[0].AsInteger;
        ObjTaxes.Taxes[I].Code := QueryTaxes.Fields[1].AsString;
        ObjTaxes.Taxes[I].AccountId := QueryTaxes.Fields[2].AsInteger;
        ObjTaxes.Taxes[I].Name := QueryTaxes.Fields[3].AsString;
        ObjTaxes.Taxes[I].Rate := QueryTaxes.Fields[4].AsInteger;
        ObjTaxes.Taxes[I].Required := QueryTaxes.Fields[6].AsInteger = 1;
        // search specific tax for product*salescategory*taxgroup
        QueryTaxes.Select(
          'SELECT T.Id,T.Code,T.SalesAccountId,T.Name,T.Rate              ' + //-
          'FROM ProductTaxes PT                                           ' + //-
          'INNER JOIN Taxes T ON T.Id=PT.TaxId                            ' + //-
          'WHERE PT.ProductId = ' + IdSql(aProductId) + '                 ' + //-
          '  AND PT.SalesCategoryId = ' + IdSql(EditSalesCategory.Id) + ' ' + //-
          '  AND PT.GroupId=' + IntToStr(TG));
        if not QueryTaxes.EOF then
        begin
          // overload default tax
          ObjTaxes.Taxes[I].TaxId := QueryTaxes.Fields[0].AsInteger;
          ObjTaxes.Taxes[I].Code := QueryTaxes.Fields[1].AsString;
          ObjTaxes.Taxes[I].AccountId := QueryTaxes.Fields[2].AsInteger;
          ObjTaxes.Taxes[I].Name := QueryTaxes.Fields[3].AsString;
          ObjTaxes.Taxes[I].Rate := QueryTaxes.Fields[4].AsInteger;
        end;
      end; // Applicable
    end; // for each group
  finally
    QueryTaxes.Free;
  end;
  Grid.Objects[Col_Taxes, aRow] := ObjTaxes;
  // Display taxes codes
  Grid.Cells[Col_Taxes, Grid.Row] := ObjTaxes.List;
end;

procedure TFormSalesDoc.DisplayGridUnitName(const aRow: integer);

begin
  if Grid.Objects[col_unit, aRow] = nil then
    Grid.Cells[Col_Unit, aRow] := ''
  else
  begin
    if Abs(StrToIntDef(Grid.Cells[Col_Quantity, aRow], 0)) > 1 then
      Grid.Cells[Col_Unit, aRow] := TObjUnit(Grid.Objects[Col_Unit, aRow]).Plural
    else
      Grid.Cells[Col_Unit, aRow] := TObjUnit(Grid.Objects[Col_Unit, aRow]).Singular;
  end;
end;

procedure TFormSalesDoc.EditLayoutChange(Sender: TObject);
begin

end;

procedure TFormSalesDoc.SelectSalesDocProduct;

var
  Id: TId;
  ProductRecord: TProductRecord;

begin
  Id := TObjId(Grid.Objects[Col_Description, Grid.Row]).Id;
  if TFormProducts.Select(Id, ProductRecord) then
  begin
    TotalUptodate := False;
    TObjProduct(Grid.Objects[Col_Description, Grid.Row]).Id := ProductRecord.Id;
    TObjProduct(Grid.Objects[Col_Description, Grid.Row]).StockManaged :=
      ProductRecord.StockManaged;
    if ProductRecord.StockManaged then
      Grid.Columns[Col_Warehouse].Visible := True;
    TObjUnit(Grid.Objects[Col_Unit, Grid.Row]).Id := ProductRecord.SalesUnitId;
    TObjUnit(Grid.Objects[Col_Unit, Grid.Row]).Singular :=
      ProductRecord.SalesUnitSingular;
    TObjUnit(Grid.Objects[Col_Unit, Grid.Row]).Plural := ProductRecord.SalesUnitPlural;
    TObjUnit(Grid.Objects[Col_Unit, Grid.Row]).DecimalNumber := 0;
    Grid.Cells[Col_Description, Grid.Row] := ProductRecord.Name;
    DisplayGridUnitName(Grid.Row);
    Grid.Cells[Col_Description2, Grid.Row] := ProductRecord.PublicDescription;
    GetProductTariff(ProductRecord.Id, Grid.Row);
    GetProductAccount(ProductRecord.Id, Grid.Row);
    GetProductTaxes(ProductRecord.Id, Grid.Row);
    if Grid.Cells[Col_Price, Grid.Row] <> '' then
      TObjTaxes(Grid.Objects[Col_Taxes, Grid.Row]).ComputeTotalTaxes(
        DecodeAmount(Grid.Cells[Col_Price, Grid.Row]));
    Grid.SetFocus;
    Grid.GotoCell(Col_Quantity,Grid.Row);
    Grid.SetColDefaultSize;
  end;
end;


procedure TFormSalesDoc.SelectSalesAccount;

var
  Id: integer;

begin
  Id := TObjId(Grid.Objects[Col_Account, Grid.Row]).Id;
  if Id = 0 then
    Id := DefaultAccountId;

  if TFormAccounts.Select(Id) then
  begin
    // Check account
    if FormAccounts.QueryHeader.AsInteger = Header_regular then
    begin
      Grid.Cells[Col_Account, Grid.Row] :=
        FormAccounts.QueryAccount.AsString + ' ' + FormAccounts.QueryName.AsString;
      TObjId(Grid.Objects[Col_Account, Grid.Row]).Id := Id;
      SetModified(True);
    end
    else
      ErrorMessage('CantChooseThisAccount', [FormAccounts.QueryAccount.AsString],
        HelpKeyWord);
  end;
end;

//--------------------------------------------------------------------------------
//   Unit button is clicked
//--------------------------------------------------------------------------------
procedure TFormSalesDoc.GridSelectUnit(const aQuantity: integer; const aId: TId);

var
  TheName: string;
  Id: TId;

begin
  Id := aId;
  if TFormUnits.Select(aQuantity >= 2, Id, TheName) then
  begin
    LoadUnitList;
    // write the unit and store id in object
    Grid.Cells[Col_Unit, Grid.Row] := TheName;
    TObjId(Grid.Objects[Col_Unit, Grid.Row]).Id := Id;
    // Goto next cell
    Grid.SetFocus;
    Grid.Col := col_unit + 1;

  end;
end;

//--------------------------------------------------------------------------------
//   When the Edit button is clicked
//--------------------------------------------------------------------------------
procedure TFormSalesDoc.Grideditbuttonclick(Sender: TObject);

begin
  case Grid.Col of
    Col_Description: SelectSalesDocProduct;
    Col_Unit: GridSelectUnit(StrToIntDef(Grid.Cells[Col_Quantity, Grid.Row], 0),
        TObjId(Grid.Objects[Col_Unit, Grid.Row]).Id);
    Col_Taxes: ShowLinesTaxes;
    Col_Account: SelectSalesAccount;
    Col_WareHouse: GridSelectWareHouse(TObjId(Grid.Objects[Col_WareHouse, Grid.Row]).Id);
  end;
end;

//--------------------------------------------------------------------------------
//   Can't edit subtotal and computed cells
//--------------------------------------------------------------------------------
procedure TFormSalesDoc.Gridgetcelleditable(Sender: TObject;
  Acol, Arow: integer; var Value: boolean);
var
  IsProduct: boolean;
begin
  if SalesDocReadOnly then
    Value := False
  else
  begin
    IsProduct := (SubtotalLevel(aRow) = 0) and (TObjProduct(Grid.Objects[Col_Description,aRow]).Id > 0);
    case ACol of
      // only when product or comment
      Col_Description : Value := SubtotalLevel(aRow) = 0;
      // always editable
      Col_Description2 : Value := True;
      // columns editable only if not a subtotal
      Col_Quantity, Col_last_generic + 1..Maxint: Value := IsProduct;
      Col_Warehouse: Value :=
          IsProduct and TObjProduct(Grid.Objects[Col_Description, aRow]).StockManaged;
      // editable only if a non-zero quantity was entered
      Col_Unit: Value := IsProduct and
          (StrToIntDef(Grid.Cells[Col_Quantity, ARow], 0) <> 0) and
          not TObjProduct(Grid.Objects[Col_Description, ARow]).StockManaged;
      // editable only if an unit was entered
      Col_UnitPrice: Value := IsProduct and (Grid.Cells[Col_Unit, ARow] <> '');
      // editable only if a price was computed
      Col_Taxes, Col_Account: Value :=
          IsProduct and (Grid.Cells[Col_UnitPrice, ARow] <> '') and
          (DecodeAmount(Grid.Cells[Col_UnitPrice, ARow]) <> 0);
      else
        // never editable
        Value := False;
    end;
  end;
end;

procedure TFormSalesDoc.GridGetRowDeletable(Sender: TObject; ARow: integer;
  var Value: boolean);
begin
  Value := Grid.RowCount > 2;
end;

//----------------------------------------------------------------------------
//   When row is subtotal, use bold
//--------------------------------------------------------------------------
procedure TFormSalesDoc.GridPrepareCanvas(Sender: TObject; aCol, aRow: integer;
  aState: TGridDrawState);

begin
  if SubtotalLevel(aRow) = 0 then
    Grid.Canvas.Font.Style := []
  else
    Grid.Canvas.Font.Style := [fsBold];
end;

//-----------------------------------------------------------------------------------
//   Subtotal button is enabled only when there is above several rows of same level
//-----------------------------------------------------------------------------------
procedure TFormSalesDoc.GridSelectCell(Sender: TObject; aCol, aRow: integer;
  var CanSelect: boolean);

var
  R, N: integer;
  Level: integer;

begin
  if aRow > 1 then
  begin
    // find number of rows above to totalize
    R := aRow - 1;
    Level := SubtotalLevel(R);
    if Level = SubtotalLevel(aRow) then
      N := 1
    else
      N := 0;

    while (R > 0) and (SubtotalLevel(R) < Level + 1) do
    begin
      Dec(R);
      if SubtotalLevel(R) = Level then
        Inc(N);
    end;
  end
  else
    N := 0;
  BtnSubTotal.Visible := N > 1;
end;

//----------------------------------------------------------------------------
//   Write in Bold total before and after taxes
//--------------------------------------------------------------------------
procedure TFormSalesDoc.GridTaxesPrepareCanvas(Sender: TObject;
  Acol, Arow: integer; Astate: Tgriddrawstate);

begin
  if (Arow > 0) and (GridTaxes.Cells[Col_Due_Date, ARow] = '') then
    GridTaxes.Canvas.Font.Style := GridTaxes.Canvas.Font.Style + [fsBold]
  else
    GridTaxes.Canvas.Font.Style := GridTaxes.Canvas.Font.Style - [fsBold];
end;

procedure TFormSalesDoc.ValidProduct(const aRow: integer; const OldValue: string;
  var NewValue: string);
var
  c : integer;
begin
  if NewValue = '' then
    // description cleared => no product selected
    TObjProduct(Grid.Objects[Col_Description,aRow]).Clear;
  if TObjProduct(Grid.Objects[Col_Description,aRow]).Id > 0 then
    SetDefaultSale(aRow)
  else
  begin
    // no product selected => keep descriptions and allow description2
    for c := 0 to Grid.colcount-1 do
      if not (C in [Col_Description,Col_Description2]) then
        Grid.Cells[C,aRow] := '';
    Grid.GotoCell(Col_Description2, aRow);
  end;
end;

procedure TFormSalesDoc.GridValidateEntry(Sender: TObject; aCol, aRow: integer;
  const OldValue: string; var NewValue: string);
begin
  if Grid.IsRowEmpty(aRow) then
    exit;
  if ActiveControl = BtnCancel then
  begin
    Grid.CancelRow(Grid.Row);
    exit;
  end;
  // do not validate subtotal line
  if SubTotalLevel(aRow) = 0 then
  begin
    case ACol of
      Col_Description: ValidProduct(aRow, OldValue, NewValue);
      Col_Quantity: ValidQuantity(ARow, OldValue, NewValue);
      Col_Unit: ValidUnit(aRow, OldValue, NewValue);
      Col_Description2: ValidAdditionalText(aRow, OldValue, NewValue);
      Col_UnitPrice: ValidUnitPrice(aRow, OldValue, NewValue);
      Col_Account: ValidAccount(aRow, OldValue, NewValue);
      Col_Warehouse: ValidWareHouse(aRow, OldValue, NewValue);
    end;
    SpecificValidate(aCol, aRow, OldValue, NewValue);
  end;
  SetModified(Modified or (OldValue <> NewValue));
  TotalUptodate := TotalUptodate and ((OldValue = NewValue) or not
    (ACol in [Col_Quantity, Col_UnitPrice]));
end;

//----------------------------------------------------------------------------
//  Compute all subtotal rows
//----------------------------------------------------------------------------
procedure TFormSalesDoc.RecomputeSubtotals;

var
  R: integer;

begin
  for R := 1 to Grid.RowCount - 1 do
    if SubtotalLevel(R) > 0 then
      ComputeSubTotal(R);
end;

//----------------------------------------------------------------------------
//   Check if the quantity is valid
//   Negative values are accepted
//----------------------------------------------------------------------------
procedure TFormSalesDoc.ValidQuantity(const Arow: integer; const OldValue: string;
  var NewValue: string);

var
  Quantity, TotalPrice: integer;

begin
  if Grid.Cells[Col_Description,aRow] = '' then
    begin
    Grid.Cells[Col_Unit,aRow] := '';
    Grid.Cells[Col_UnitPrice,aRow] := '';
    exit;
    end;
  try
    Quantity := StrToInt(NewValue);
  except
    Grid.Col := Col_Quantity;
    AbortMessage('InvalidNumericQuantity', [aRow], '');
  end;
  NewValue := IntToStr(Quantity);
  DisplayGridUnitName(aRow);
  // recompute total price, taxes and payment
  if NewValue <> OldValue then
  begin
    TotalPrice := Quantity * DecodeAmount(Grid.Cells[Col_UnitPrice, aRow]);
    Grid.Cells[Col_Price, aRow] := FormatAmount(TotalPrice);
    TObjTaxes(Grid.Objects[Col_Taxes, aRow]).ComputeTotalTaxes(TotalPrice);
    TotalUptodate := False;
  end;
  // recompute subtotals
  RecomputeSubtotals;
end;

//------------------------------------------------------------------------
//   Check unit as non empty and starting with an existing unit name
//------------------------------------------------------------------------
procedure TFormSalesDoc.ValidUnit(const Arow: integer; const OldValue: string;
  var NewValue: string);

var
  I: integer;
  Singular, Plural, Test: string;
  ProductId, ProductUnitId, NewUnitId: TId;

begin
  if NewValue = '' then
  begin
    Grid.Col := Col_Unit;
    AbortMessage('UnitRequired', [aRow]);
  end;
  Test := uppercase(NewValue);
  for i := 0 to UnitList.Count - 1 do
  begin
    Singular := TObjUnit(UnitList.Objects[I]).Singular;
    Plural := TObjUnit(UnitList.Objects[I]).Plural;
    if (Test = uppercase(copy(Singular, 1, Length(Test)))) or
      (Test = uppercase(copy(Plural, 1, Length(Test)))) then
    begin
      // OK, unit was found
      if Abs(StrToIntDef(Grid.Cells[Col_Quantity, aRow], 0)) < 2 then
        NewValue := Singular
      else
        NewValue := Plural;

      if Grid.Objects[Col_unit, aRow] <> nil then
        Grid.Objects[Col_unit, aRow].Free;

      NewUnitId := TObjUnit(UnitList.Objects[I]).Id;
      Grid.Objects[Col_unit, aRow] :=
        TObjUnit.Create(NewUnitId, Singular, Plural,
        TObjUnit(UnitList.Objects[I]).DecimalNumber);

      ProductId := TobjId(Grid.Objects[Col_Description, aRow]).Id;
      ProductUnitId := Datamodule1.Db.SelectSqlInteger(
        'SELECT SalesUnitId FROM Products WHERE Id = ' + IdSql(ProductId));
      if NewUnitId = ProductUnitId then
      begin
        // back to original product unit
        GetProductTariff(ProductId, aRow);
        TotalUptodate := False;
      end
      else
      begin
        // not the unit of the product : unitprice is erased
        Grid.Cells[Col_UnitPrice, aRow] := '';
        ComputeRowPrice(aRow);
      end;
      SetDefaultSale(aRow);
      exit;
    end;

  end;
  AbortMessage('UnknownUnit', [aRow], '');
end;

procedure TFormSalesDoc.SetDefaultSale(const aRow: integer);

var
  Base: integer;

begin
  if Grid.Cells[Col_Price, aRow] = '' then
  begin
    // no price => no tax and no account
    Grid.Cells[Col_Taxes, aRow] := '';
    TObjTaxes(Grid.Objects[Col_Taxes, aRow]).Clear;
    Grid.Cells[Col_Account, Grid.Row] := '';
    TObjId(Grid.Objects[Col_Account, Grid.Row]).Id := 0;
  end
  else
  begin
    if Grid.Cells[Col_Taxes, aRow] = '' then
    begin
      // Display and store default taxes
      Base := DecodeAmount(Grid.Cells[Col_Price, aRow]);
      InitTaxes(TObjTaxes(Grid.Objects[Col_Taxes, aRow]), Base);
      Grid.Cells[Col_Taxes, aRow] := TObjTaxes(Grid.Objects[Col_Taxes, Grid.Row]).List;
    end;
    if Grid.Cells[Col_Account, aRow] = '' then
    begin
      // Display and store default account code
      TObjId(Grid.Objects[Col_Account, Grid.Row]).Id := DefaultAccountId;
      Grid.Cells[Col_Account, Grid.Row] := DefaultAccountCodeName;
    end;
  end;
end;

procedure TFormSalesDoc.Validadditionaltext(const Arow: integer;
  const OldValue: string; var NewValue: string);

begin
  // nothing
end;

procedure TFormSalesDoc.ValidAccount(const aRow: integer; const OldValue: string;
  var NewValue: string);

var
  Id: TId;

begin
  if NewValue = '' then
  begin
    Grid.Col := Col_Account;
    AbortMessage('SalesAccountRequired', [aRow], '');
  end;
  // Check normal account
  Id := TObjId(Grid.Objects[Col_Account, aRow]).Id;
  if Datamodule1.Db.SelectSqlInteger( //-
    'SELECT Header ' + //-
    'FROM Accounts ' + //-
    'WHERE Id = ' + IdSql(Id)) <> Header_regular then
  begin
    Grid.Col := Col_Account;
    AbortMessage('CantChooseThisAccount', [aRow], '');
  end;

end;

// -----------------------------------------------------------------------------
// recompute total price and taxes for a line
// -----------------------------------------------------------------------------
procedure TFormSalesDoc.ComputeRowPrice(const aRow: integer);

var
  UnitPrice, TotalPrice: TAmount;

begin
  UnitPrice := DecodeAmount(Grid.Cells[Col_UnitPrice, aRow]);
  TotalPrice := StrToIntDef(Grid.Cells[Col_Quantity, aRow], 0) * UnitPrice;
  Grid.Cells[Col_Price, aRow] := FormatAmount(TotalPrice);
  TObjTaxes(Grid.Objects[Col_Taxes, aRow]).ComputeTotalTaxes(TotalPrice);
  TotalUptodate := False;
end;

procedure TFormSalesDoc.ValidUnitPrice(const aRow: integer;
  const OldValue: string; var NewValue: string);

var
  Amount: TAmount;

begin
  if Trim(NewValue) = '' then
  begin
    Grid.Col := Col_UnitPrice;
    AbortMessage('PriceRequired', [aRow], '');
  end;

  try
    Amount := DecodeAmount(NewValue);
  except
    Grid.Col := Col_UnitPrice;
    AbortMessage('InvalidPrice', [aRow], '');
  end;

  NewValue := FormatAmount(Amount);
  ComputeRowPrice(aRow);
  SetDefaultSale(aRow);
  RecomputeSubtotals;
end;

procedure TFormSalesDoc.ValidWarehouse(const Arow: integer;
  const OldValue: string; var NewValue: string);
var
  Query: TGQuery;
begin
  if Trim(NewValue) <> '' then
  begin
    // find the first warehouse containing the characters entered
    Query := TGQuery.Create(DataModule1.Db,
      'SELECT Id, Name FROM WareHouses WHERE Name LIKE ''%' + NewValue + '%'' ORDER BY Name');
    try
      Query.Open;
      if Query.EOF then
        AbortMessage('UnknownWareHouse', [aRow], '');
      // Warehouse was found
      NewValue := Query.Fields[1].AsString;
      TObjId(Grid.Objects[Col_Warehouse, aRow]).Id := Query.Fields[0].AsInteger;
    finally
      Query.Free;
    end;
  end;
end;

procedure TFormSalesDoc.Translate;

begin
  inherited Translate;
  FrameReportSalesDoc.SetLayoutId(FrameReportSalesDoc.EditLayout.Id);
  // for translation of tax groups
  ComputeTaxes;
end;

{
//------------------------------------------------------------------------------
// Find the last form already created with the same Id
//------------------------------------------------------------------------------
class function TFormSalesDoc.FindSameFormOrCreate(const aFormClass: TComponentClass;
  const aId: TId): TFormSalesDoc;

var
  I: integer;
  FormNumber: integer;
  PrevLeft, PrevTop: integer;

begin
  Result := nil;
  FormNumber := 0;
  PrevLeft := 0;
  PrevTop := 0;
  for I := 0 to Screen.FormCount - 1 do
  begin
    if (Screen.Forms[I] is aFormClass) then
    begin
      Inc(FormNumber);
      if PrevLeft < Screen.Forms[I].Left then
        PrevLeft := Screen.Forms[I].Left;
      if PrevTop < Screen.Forms[I].Top then
        PrevTop := Screen.Forms[I].Top;
      if (aId <> 0) and (TFormSalesDoc(Screen.Forms[I]).DocId = aId) then
      begin
        Result := TFormSalesDoc(Screen.Forms[I]);
      end;
    end;
  end;

  if Result = nil then
  begin
    // new form
    Inc(FormNumber);
    Application.CreateForm(aFormClass, Result);
    // first form is positioned after inifileparam
    // other forms are positioned relative to the previous one
    if FormNumber > 1 then
    begin
      Result.Left := PrevLeft + 40;
      Result.Top := PrevTop + 40;
    end;
  end;

end;
   }
procedure SumTax(const aTotalTaxes: TObjTaxes; const aTax: TTax);

var
  L, T: integer;

begin
  L := Length(aTotalTaxes.Taxes);
  for T := 0 to L - 1 do
  begin
    if aTotalTaxes.Taxes[T].TaxId = aTax.TaxId then
    begin
      aTotalTaxes.Taxes[T].Amount += aTax.Amount;
      exit;
    end;
  end;
  // not found : add
  SetLength(aTotalTaxes.Taxes, L + 1);
  aTotalTaxes.Taxes[L].GroupId := aTax.GroupId;
  aTotalTaxes.Taxes[L].TaxId := aTax.TaxId;
  aTotalTaxes.Taxes[L].Code := aTax.Code;
  aTotalTaxes.Taxes[L].Name := aTax.Name;
  aTotalTaxes.Taxes[L].AccountId := aTax.AccountId;
  aTotalTaxes.Taxes[L].Amount := aTax.Amount;
end;

//-----------------------------------------------------------------------
// Computes total for each tax
// Displays grid
//-----------------------------------------------------------------------
procedure TFormSalesDoc.ComputeTaxes;

var
  TotalBeforeTaxes, TotalTaxes, TotalGroup: TAmount;
  R, T: integer;
  ObjTaxes, ObjTaxesTotal: TObjTaxes;
  PrevGroup: string;

begin
  GridTaxes.DeleteAllRows;
  ObjTaxesTotal := TObjTaxes.Create;
  try
    TotalBeforeTaxes := 0;
    TotalTaxes := 0;
    for R := 1 to Grid.RowCount - 1 do
    begin
      if SubtotalLevel(R) = 0 then
      begin
        TotalBeforeTaxes += DecodeAmount(Grid.Cells[Col_Price, R]);
        if Assigned(Grid.Objects[Col_Taxes, R]) then
        begin
          ObjTaxes := TObjTaxes(Grid.Objects[Col_Taxes, R]);
          for T := 0 to Length(ObjTaxes.Taxes) - 1 do
            if ObjTaxes.Taxes[T].TaxId > 0 then
              SumTax(ObjTaxesTotal, ObjTaxes.Taxes[T]);
        end;
      end;
    end;

    GridTaxes.BeginUpdate;
    try
      // Memo Tax Account Id and Display Tax grid
      for T := 0 to Length(ObjTaxesTotal.Taxes) - 1 do
      begin
        GridTaxes.AddRow;
        GridTaxes.Objects[0, T + 1] := TObjId.Create(ObjTaxesTotal.Taxes[T].AccountId);
        GridTaxes.Cells[Col_Taxes_Group, T + 1] :=
          Format('%3d', [ObjTaxesTotal.Taxes[T].GroupId]);
        GridTaxes.Cells[Col_Taxes_Name, T + 1] := ObjTaxesTotal.Taxes[T].Name;
        GridTaxes.Cells[Col_Taxes_Amount, T + 1] :=
          FormatAmount(ObjTaxesTotal.Taxes[T].Amount);
        TotalTaxes += ObjTaxesTotal.Taxes[T].Amount;
      end;

      // sort against 1st col (group)
      GridTaxes.SortColRow(True, 0);

      // Total before taxes
      GridTaxes.InsertColRow(False, 1);
      GridTaxes.Cells[Col_Taxes_Group, 1] := '';
      GridTaxes.Cells[Col_Taxes_Name, 1] :=
        TranslateMessage(ClassName, 'TotalBeforeTaxes', []);
      GridTaxes.Cells[Col_Taxes_Amount, 1] := FormatAmount(TotalBeforeTaxes);

      // insert subtotals
      PrevGroup := '';
      TotalGroup := 0;
      R := 2;
      while R < GridTaxes.RowCount do
      begin
        if (PrevGroup <> '') and (GridTaxes.Cells[Col_Taxes_Group, R] <> PrevGroup) then
        begin
          GridTaxes.InsertColRow(False, R);
          GridTaxes.Cells[Col_Taxes_Group, R] := '';
          GridTaxes.Cells[Col_Taxes_Name, R] :=
            TranslateMessage(ClassName, 'TotalTax',
            [TFormTaxes.LibTaxGroup(StrToInt(PrevGroup))]);
          GridTaxes.Cells[Col_Taxes_Amount, R] := formatamount(TotalGroup);
          R += 1;
          TotalGroup := 0;
        end;
        TotalGroup += DecodeAmount(GridTaxes.Cells[Col_Taxes_Amount, R]);
        PrevGroup := GridTaxes.Cells[Col_Taxes_Group, R];
        R += 1;
      end;
      // last subtotal
      if PrevGroup <> '' then
      begin
        GridTaxes.AddRow;
        R := GridTaxes.RowCount - 1;
        GridTaxes.Cells[Col_Taxes_Group, R] := '';
        GridTaxes.Cells[Col_Taxes_Name, R] :=
          TranslateMessage(ClassName, 'TotalTax',
          [TFormTaxes.LibTaxGroup(StrToInt(PrevGroup))]);
        GridTaxes.Cells[Col_Taxes_Amount, R] := formatamount(TotalGroup);
      end;
      // grand total
      TotalAfterTaxes := TotalBeforeTaxes + TotalTaxes;
      if TotalAfterTaxes <> TotalBeforeTaxes then
      begin
        GridTaxes.AddRow;
        R += 1;
        GridTaxes.Cells[Col_Taxes_Group, R] := '';
        GridTaxes.Cells[Col_Taxes_Name, R] :=
          TranslateMessage(ClassName, 'TotalAfterTaxes', []);
        GridTaxes.Cells[Col_Taxes_Amount, R] :=
          FormatAmount(TotalBeforeTaxes + TotalTaxes);
      end;
    finally
      GridTaxes.EndUpdate;
    end;
    EditTotalAmount.Text := FormatAmount(TotalAfterTaxes);
    GridTaxes.SetColDefaultSize;
  finally
    ObjTaxesTotal.Free;
  end;
end;

//---------------------------------------------------------------------------
//  Compute new dues amounts with existing percents
//---------------------------------------------------------------------------
procedure TFormSalesDoc.ComputePayments;

var
  R: integer;
  Percent: integer;

begin
  EditTotalAmount.Text := FormatAmount(TotalAfterTaxes);
  for R := GridDues.FixedRows to GridDues.RowCount - 1 do
  begin
    Percent := DecodePercent(GridDues.Cells[Col_Due_Percent, R]);
    GridDues.Cells[Col_Due_Amount, R] :=
      FormatAmount(AmountByRate(TotalAfterTaxes, Percent));
  end;
end;

//---------------------------------------------------------------------------
//  Initial reading when an invoice is loaded
//  Read stored amounts, compute percents, display recorded payments
//---------------------------------------------------------------------------
procedure TFormSalesDoc.DisplayDues(const aNewCreditNote: boolean);

var
  Query: TGQuery;
  R: integer;
  Amount: integer;
  Payment: boolean;

begin
  Payment := False;
  GridDues.DeleteAllRows;

  ComputeTaxes;

  if not (SalesDocReadOnly or aNewCreditNote) and (TotalAfterTaxes = 0) then
  begin
    GridDues.AddRow;
    TotalUptodate := True;
    exit;
  end;

  EditPaymentMode.Visible := TotalAfterTaxes > 0;
  GridDues.OnColRowInserted := nil;

  if aNewCreditNote then
  begin
    // only one row, readonly at 100%
    GridDues.AddRow;
    GridDues.Cells[Col_Due_Date, 1] := DateToStr(EditDate.Date);
    GridDues.Cells[Col_Due_Percent, 1] := FormatPercent(10000);
    GridDues.Cells[Col_Due_Amount, 1] := FormatAmount(TotalAfterTaxes);
    exit;
  end;

  // add rows found
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT SDD.DueDate, SDD.Amount,MAX(M.MoveDate),                      ' + //-
    '       SDD.Amount+COALESCE(SUM(ML.Amount),0)                         ' + //-
    'FROM SalesDocsDues SDD                                               ' + //-
    'LEFT OUTER JOIN CustomerDuesPayments CDP ON CDP.SalesDocDueId=SDD.Id ' + //-
    'LEFT OUTER JOIN MoveLines ML ON ML.MoveLineId = CDP.MoveLineId       ' + //-
    'LEFT OUTER JOIN Moves M ON M.Id = ML.MoveNumber                      ' + //-
    'WHERE SDD.DocId = ' + IdSql(DocId) + '                               ' + //-
    'GROUP BY SDD.DueDate,SDD.Amount,SDD.Id                               ' + //-
    'ORDER BY SDD.DueDate                                                 ');
  try
    if Query.Eof then
      begin
      // for newcopy
      DisplayDefaultPaymentTerms(EditPaymentMode.Id);
      ComputePayments;
      end
    else
    begin
      R := 0;
      while not Query.EOF do
      begin
        Inc(R);
        GridDues.AddRow;
        GridDues.Cells[Col_Due_Date, R] := Query.Fields[0].AsString;
        Amount := Query.Fields[1].AsInteger;
        GridDues.Cells[Col_Due_Percent, R] :=
          FormatPercent(PercentOf(TotalAfterTaxes, Amount));
        GridDues.Cells[Col_Due_Amount, R] := FormatAmount(Amount);
        GridDues.Cells[Col_Due_Payment, R] := Query.Fields[2].AsString;
        GridDues.Cells[Col_Due_RemainingAmount, R] :=
          FormatAmount(Query.Fields[3].AsInteger);
        Payment := Payment or (GridDues.Cells[Col_Due_Payment, R] <> '');
        Query.Next;
      end;
    end;
  finally
    Query.Free;
    GridDues.OnColRowInserted := @GridDuesColRowInserted;
  end;
  ToggleNewDuesAllowed((TotalAfterTaxes > 0) and
    (TotalDueAmount(0) < TotalAfterTaxes));
  TotalUptodate := True;
  Editpaymentmode.Enabled := not Payment;
end;

procedure TFormSalesDoc.ComputeTotal;

begin
  if not TotalUptodate then
  begin
    ComputeTaxes;
    ComputePayments;
    TotalUptodate := True;
  end;
end;

procedure TFormSalesDoc.PageControlPageChanged(Sender: TObject);

begin
  if PageControl.ActivePage = TabSheetLines then
  begin
    Grid.Row := 1;
    Grid.Col := Col_Quantity;
  end;

  if PageControl.ActivePage = TabSheetTaxes then
    ComputeTaxes;

  if PageControl.ActivePage = TabSheetPayment then
  begin
    if GridDues.CanFocus then
      ActiveControl := GridDues;
    GridDues.Col := GridDues.FixedCols;
    GridDues.Row := GridDues.FixedRows;
  end;

end;

//----------------------------------------------------------------------------
// Computed field for unit name singular/plural
//----------------------------------------------------------------------------
procedure TFormSalesDoc.QueryDocLinesCalcFields(DataSet: TDataSet);

begin
  if QueryDocLinesQuantity.AsInteger < 2 then
    QueryDocLinesUnit.AsString := QueryDocLinesSingular.AsString
  else
    QueryDocLinesUnit.AsString := QueryDocLinesPlural.AsString;
end;

//----------------------------------------------------------------------------
// Recompute total
//----------------------------------------------------------------------------
procedure TFormSalesDoc.TabSheetLinesExit(Sender: TObject);
begin
  ComputeTotal;
end;

//----------------------------------------------------------------------------
// Load list of units available
//----------------------------------------------------------------------------
procedure TFormSalesDoc.LoadUnitList;

var
  Query: TGQuery;

begin
  if Assigned(UnitList) then
    UnitList.Clear
  else
    UnitList := TStringList.Create;
  Query := TGQuery.Create(DataModule1.Db, 'SELECT Id, Singular,Plural FROM Units');
  try
    while not Query.EOF do
    begin
      UnitList.AddObject('', TObjUnit.Create(Query.Fields[0].AsInteger,
        Query.Fields[1].AsString, Query.Fields[2].AsString, 0));
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

//----------------------------------------------------------------------------------------
//  Insert a tax for the Sales doc line
//----------------------------------------------------------------------------------------
procedure TFormSalesDoc.InsertLineTax(const aRowId, Ataxid: TId; aAmount: TAmount);

begin
  DataModule1.Db.InsertSql('SalesDocsLinesTaxes',
    'LineId,TaxId,Amount',
    IntToStr(aRowId) + ',' + IdSql(aTaxId) + ',' + IntToStr(aAmount),
    'Id');
end;

//----------------------------------------------------------------------------------------
//  Insert an invoice row
//----------------------------------------------------------------------------------------
procedure TFormSalesDoc.InsertLine(const aSalesDocId, aRow: integer);

var
  ObjTaxes: TObjTaxes;
  I: integer;
  UnitPrice, Base: integer;
  AccountId: integer;
  WarehouseId: integer;
  Quantity: string;
  Id: TId;
  Level: integer;

begin
  Level := SubtotalLevel(aRow);
  if Level = 0 then
  begin
    // normal line
    UnitPrice := DecodeAmount(Grid.Cells[Col_UnitPrice, aRow]);
    Base := DecodeAmount(Grid.Cells[Col_Price, aRow]);
    AccountId := TObjId(Grid.Objects[Col_Account, aRow]).Id;
    WarehouseId := TObjId(Grid.Objects[Col_Warehouse, aRow]).Id;
  end
  else
  begin
    // subtotal line
    UnitPrice := DecodeAmount(Grid.Cells[Col_Price, aRow]);
    Base := 0;
    AccountId := 0;
    WarehouseId := 0;
  end;
  Quantity := ifthen(Grid.Cells[Col_Quantity, aRow] = '', 'NULL',
    Grid.Cells[Col_Quantity, aRow]);
  Id := DataModule1.Db.InsertSql('SalesDocsLines',   //-
    'DocId,OrderNum,RowType,Quantity,Unitid,                     ' + //-
    'ProductId,Description,Description2,                         ' + //-
    'AccountId,WarehouseId,UnitPrice                             ',  //-
    IdSql(DocId) + ',                                            ' + //-
    IntToStr(aRow) + ',                                          ' + //-
    IntToStr(Level) + ',                                         ' +
    //- Subtotal level
    Quantity + ',                                                ' + //-
    IdSql(TObjUnit(Grid.Objects[Col_Unit, aRow]).Id) + ',        ' + //-
    IdSql(TObjUnit(Grid.Objects[Col_Description, aRow]).Id) + ', ' + //- Product Id
    StringSql(Grid.Cells[Col_Description, aRow]) + ',            ' + //-
    //- Free comment
    StringSql(Grid.Cells[Col_Description2, aRow]) + ',           ' +
    IdSql(AccountId) + ',                                        ' + //-
    IdSql(WarehouseId) + ',                                      ' + //-
    IntToStr(UnitPrice), 'Id');

  TObjId(Grid.Objects[Col_Quantity, aRow]).Id := Id;
  if Base <> 0 then
  begin
    // store taxes
    ObjTaxes := TObjTaxes(Grid.Objects[Col_Taxes, aRow]);
    for I := 0 to Length(ObjTaxes.Taxes) - 1 do
      if ObjTaxes.Taxes[I].TaxId > 0 then
        InsertLineTax(Id, ObjTaxes.Taxes[I].TaxId, ObjTaxes.Taxes[I].Amount);
  end;
end;

//----------------------------------------------------------------------------------------
//  Insert Sales Doc rows
//----------------------------------------------------------------------------------------
procedure TFormSalesDoc.InsertLines(const aSalesDocId: TId);

var
  R: integer;

begin
  // delete all children rows (Cascading for LinesTaxes)
  DataModule1.Db.ExecSql(
    'DELETE FROM SalesDocsLines            ' + //-
    'WHERE DocId = ' + IdSql(aSalesDocId));

  // recording new or updated lines
  for R := 1 to Grid.RowCount - 1 do
    if not Grid.IsRowEmpty(R) then
      InsertLine(aSalesDocId, R);

end;

//----------------------------------------------------------------------------------------
//  Insert invoice's dues
//----------------------------------------------------------------------------------------
procedure TFormSalesDoc.InsertDues(const aDocId: TId);

var
  R: integer;
  Total: integer;

begin
  Total := TotalDueAmount(-1);
  if Total <> TotalAfterTaxes then
  begin
    if Abs(Total - TotalAfterTaxes) <= 1 then
    begin
      // adjust last due
      R := GridDues.RowCount - 1;
      while (R > 1) and (GridDues.Cells[Col_Taxes_Group, R] = '') do
        Dec(R);
      GridDues.Cells[Col_Due_Amount, R] :=
        FormatAmount(DecodeAmount(GridDues.Cells[Col_Taxes_Amount, R]) +
        TotalAfterTaxes - Total);
    end;

    // second check
    if Total <> TotalAfterTaxes then
      AbortMessage('TotalDueNotEqualTotalPrice', []);
  end;

  // store dues
  Datamodule1.Db.ExecSql( //-
    'DELETE FROM SalesDocsDues  ' + //-
    'WHERE DocId = ' + IdSql(aDocId));
  for R := GridDues.FixedRows to GridDues.RowCount - 1 do
    if not GridDues.IsRowEmpty(R) then
    begin
      DataModule1.Db.InsertSql('SalesDocsDues', 'DocId,DueDate,Amount',
        IdSql(aDocId) + ',' + DateSql(
        StrToDate(GridDues.Cells[Col_Taxes_Group, R])) + ',' +
        IntToStr(DecodeAmount(GridDues.Cells[Col_Due_Amount, R])),
        'Id');
    end;
end;

//----------------------------------------------------------------------------------------
// Find a new document code when 0
// Encode the document code
//----------------------------------------------------------------------------------------
procedure TFormSalesDoc.GenerateDocumentCode(const aCancellationDoc: boolean;
  var aDocumentNumber: integer);

var
  Encoding: string;
  Query: TGQuery;

begin
  Query := TGQuery.Create(Datamodule1.Db, //-
    'SELECT ' + NextNumberField(aCancellationDoc) + ', ' +
    EncodingField(aCancellationDoc) + ' FROM Company');
  try
    Assert(not Query.EOF);
    if aDocumentNumber = 0 then
    begin
      aDocumentNumber := Query.Fields[0].AsInteger;
      Datamodule1.Db.ExecSql(
        'UPDATE Company SET ' + NextNumberField(aCancellationDoc) +
        '=' + IntToStr(aDocumentNumber + 1));
    end;
    Encoding := Query.Fields[1].AsString;
    EditCode.Text := MakeInvoiceCode(aDocumentNumber, EditDate.Date, Encoding);
  finally
    Query.Free;
  end;
end;

//------------------------------------------------------------------------------
// Common code to check all SalesDocs
//------------------------------------------------------------------------------
procedure TFormSalesDoc.CheckSalesDoc;

begin
  // check
  Assert(not SalesDocReadOnly);

  if EditDate.Date = 0 then
  begin
    ActiveControl := EditDate;
    ErrorMessage('SalesDocDateRequired', [], '');
    Abort;
  end;

  if EditCustomer.Id = 0 then
  begin
    ActiveControl := EditCustomer;
    AbortMessage('CustomerRequired', [], '');
  end;

  if EditSalesCategory.Id = 0 then
  begin
    PageControl.ActivePage := TabSheetInvoice;
    ActiveControl := EditSalesCategory;
    AbortMessage('SalesCategoryRequired', [], '');
  end;

  if not AddressEdiCodeValid(EditDeliveryEDICode.Text) then
    begin
    PageControl.ActivePage := TabSheetDelivery;
    EditDeliveryEDICode.SetFocus;
    AbortMessage('InvalidAddressEDICode', [EDIItmSep] );
    end;

  if EditTariff.Id = 0 then
  begin
    PageControl.ActivePage := TabSheetInvoice;
    ActiveControl := EditTariff;
    AbortMessage('TariffRequired', [], '');
  end;

  if EditPaymentMode.Id = 0 then
  begin
    PageControl.ActivePage := TabSheetPayment;
    ActiveControl := EditPaymentMode;
    AbortMessage('PaymentModeRequired', [], '');
  end;

  Grid.ValidateGrid;
  GridDues.ValidateGrid;
  ComputeTotal;
end;

//------------------------------------------------------------------------------
// Common code to save all SalesDocs
//------------------------------------------------------------------------------
procedure TFormSalesDoc.SaveSalesDoc(const aValidate: boolean);

var
  SqlInvoiceNumber: string;
  CustomerAccountId : TId;

begin
  CheckSalesDoc;

  if aValidate and (ConfirmationMessage('ValidateInvoice', [], HelpKeyword) =
    mrNo) then
    Abort;

  // Find and format sequential number
  if aValidate then
  begin
    GenerateDocumentCode(CancellationDocument, SalesDocNumber);
    SqlInvoiceNumber := IntToStr(SalesDocNumber);
  end
  else
    SqlInvoiceNumber := 'NULL';

  // Get CustomerAccountId
  CustomerAccountId := Datamodule1.Db.SelectSqlInteger
     ('SELECT AccountId FROM Customers WHERE Id='+IdSQL(EditCustomer.Id) );

  // Save data
  if DocId = 0 then
  begin
    // insert new sale doc
    DocId := DataModule1.Db.InsertSql('SalesDocs',
      'DocType,DocDate,DocNumber,DocCode,CustomerId,CustomerName,           ' + //-
      'CustomerAccountId,InvoiceContactName,InvoiceAddress1,InvoiceAddress2,' + //-
      'InvoiceCity,InvoicePostCode,InvoiceCountryId,InvoiceEdiCode,         ' + //-
      'TariffId,CategoryId,PaymentModeId,AreaId,DeliveryContactName,        ' + //-
      'DeliveryAddressId,DeliveryAddress1,DeliveryAddress2,DeliveryCity,    ' + //-
      'DeliveryPostCode,DeliveryCountryId,LayoutId,Validated,               ' + //-
      'DeliveryEDICode,ExternalReference,EdiChrono,EdiDate                  ', //-
      SalesDocTypeSql(SalesDocType) + ',                                    ' + //-
      DateSql(EditDate.Date) + ',                                           ' + //-
      SqlInvoiceNumber + ',                                                 ' + //-
      StringSql(EditCode.Text) + ',                                         ' + //-
      IdSql(EditCustomer.Id) + ',                                           ' + //-
      StringSql(EditCustomer.Text) + ',                                     ' + //-
      IdSql(CustomerAccountId)+ ',                                          ' + //-
      StringSql(EditInvoiceContact.Text) + ',                               ' + //-
      StringSql(EditInvoiceAddress1.Text) + ',                              ' + //-
      StringSql(EditInvoiceAddress2.Text) + ',                              ' + //-
      StringSql(EditInvoiceCity.Text) + ',                                  ' + //-
      StringSql(EditInvoicePostCode.Text) + ',                              ' + //-
      IdSql(EditInvoiceCountry.Id) + ',                                     ' + //-
      'NULL,                                                                ' + //-
      IdSql(EditTariff.Id) + ',                                             ' + //-
      IdSql(EditSalesCategory.Id) + ',                                      ' + //-
      IdSql(EditPaymentMode.Id) + ',                                        ' + //-
      IdSql(EditArea.Id) + ',                                               ' + //-
      StringSql(EditDeliveryContact.Text) + ',                              ' + //-
      IdSql(EditDeliveryAddress1.Id)+ ',                                    ' + //-
      StringSql(EditDeliveryAddress1.Text) + ',                             ' + //-
      StringSql(EditDeliveryAddress2.Text) + ',                             ' + //-
      StringSql(EditDeliveryCity.Text) + ',                                 ' + //-
      StringSql(EditDeliveryPostCode.Text) + ',                             ' + //-
      IdSql(EditDeliveryCountry.Id) + ',                                    ' + //-
      IdSql(FrameReportSalesDoc.EditLayout.Id) + ',                         ' + //-
      BoolSql(aValidate) + ',                                               ' + //-
      StringSql(EditDeliveryEDICode.Text) + ',                              ' + //-
      StringSql(EditExternalReference.Text) + ',NULL,NULL                   ',
      'Id');
  end
  else
  begin
    // update sale doc
    Datamodule1.Db.ExecSql('UPDATE SalesDocs SET                         ' + //-
      'DocDate = ' + DateSql(EditDate.Date) + ',                         ' + //-
      'DocNumber = ' + SqlInvoiceNumber + ',                             ' + //-
      'DocCode = ' + StringSql(EditCode.Text) + ',                       ' + //-
      'CustomerId = ' + IdSql(EditCustomer.Id) + ',                      ' + //-
      'CustomerName = ' + StringSql(EditCustomer.Text) + ',              ' + //-
      'InvoiceContactName = ' + StringSql(EditInvoiceContact.Text) + ',  ' + //-
      'InvoiceAddress1 = ' + StringSql(EditInvoiceAddress1.Text) + ',    ' + //-
      'InvoiceAddress2 = ' + StringSql(EditInvoiceAddress2.Text) + ',    ' + //-
      'InvoiceCity = ' + StringSql(EditInvoiceCity.Text) + ',            ' + //-
      'InvoicePostCode = ' + StringSql(EditInvoicePostCode.Text) + ',    ' + //-
      'InvoiceCountryId = ' + IdSql(EditInvoiceCountry.Id) + ',          ' + //-
      'TariffId = ' + IdSql(EditTariff.Id) + ',                          ' + //-
      'CategoryId = ' + IdSql(EditSalesCategory.Id) + ',                 ' + //-
      'PaymentModeId = ' + IdSql(EditPaymentMode.Id) + ',                ' + //-
      'AreaId = ' + IdSql(EditArea.Id) + ',                              ' + //-
      'DeliveryContactName = ' + StringSql(EditDeliveryContact.Text) + ',' + //-
      'DeliveryAddress1 = ' + StringSql(EditDeliveryAddress1.Text) + ',  ' + //-
      'DeliveryAddress2 = ' + StringSql(EditDeliveryAddress2.Text) + ',  ' + //-
      'DeliveryCity = ' + StringSql(EditDeliveryCity.Text) + ',          ' + //-
      'DeliveryPostCode = ' + StringSql(EditDeliveryPostCode.Text) + ',  ' + //-
      'DeliveryCountryId = ' + IdSql(EditDeliveryCountry.Id) + ',        ' + //-
      'LayoutId = ' + IdSql(FrameReportSalesDoc.EditLayout.Id) + ',      ' + //-
      'Validated = ' + BoolSql(aValidate) + ',                           ' + //-
      'DeliveryEDICode = ' + StringSql(EditDeliveryEDICode.Text)+',      ' + //-
      'ExternalReference = ' + StringSql(EditExternalReference.Text)+'   ' + //-
      'WHERE Id = ' + IdSql(DocId));
  end;
  InsertLines(DocId);
  InsertDues(DocId);
  EditCode.Visible := aValidate;
end;

procedure TFormSalesDoc.BtnSelectDeliveryAddressClick(Sender: TObject);
var
  Id: TId;
begin
  Id := EditDeliveryAddress1.Id;
  if TFormCustomerAddresses.Select(EditCustomer.Id, Id) then
    DisplayDeliveryAddress(Id);
end;

//------------------------------------------------------------------------------
// Returns level of subtotal (>=1) or O if the line is not a subtotal
//------------------------------------------------------------------------------
function TFormSalesDoc.SubtotalLevel(const aRow: integer): integer;

begin
  if Assigned(Grid.Objects[Col_Description2, aRow]) then
    Result := TObjId(Grid.Objects[Col_Description2, aRow]).Id
  else
    Result := 0;
end;

function TFormSalesDoc.SpecificLineFields: string;
begin
  Result := '';
end;

function TFormSalesDoc.SpecificLineJoin: string;
begin
  Result := '';
end;

procedure TFormSalesDoc.DisplaySpecificCells(const aQuery: TGQuery;
  const aRow: integer);
begin
  // Nothing to do
end;

procedure TFormSalesDoc.SpecificValidate(const aCol, aRow: integer;
  const OldValue: string; var NewValue: string);
begin
  // Nothing to do
end;

//------------------------------------------------------------------------------
// find level of new subtotal : number of existing subtotal lines immediately before
//------------------------------------------------------------------------------
function TFormSalesDoc.NewSubTotalLevel(const aRow: integer): integer;

var
  R: integer;

begin
  R := Grid.Row;
  while (R > 1) and (SubtotalLevel(R - 1) > 0) do
    Dec(R);
  Result := Grid.Row - R + 1;
end;
//------------------------------------------------------------------------------
// Compute a subtotal line
// sum of subtotal of level-1 above, stopping before the 1st subtotal of >= level
//------------------------------------------------------------------------------
procedure TFormSalesDoc.ComputeSubTotal(const aRow: integer);

var
  R: integer;
  Level: integer;
  SubTotal: TAmount;

begin
  SubTotal := 0;
  Level := SubtotalLevel(aRow);
  Assert(Level > 0);
  R := aRow - 1;
  while (R > 0) and (SubtotalLevel(R) < Level) do
  begin
    if SubtotalLevel(R) = Level - 1 then
      SubTotal += DecodeAmount(Grid.Cells[Col_Price, R]);
    Dec(R);
  end;
  Grid.Cells[Col_Price, aRow] := FormatAmount(Subtotal);
end;

//------------------------------------------------------------------------------
// New subtotal row
//------------------------------------------------------------------------------
procedure TFormSalesDoc.BtnSubTotalClick(Sender: TObject);

var
  Level: integer;

begin
  Assert(Grid.Row > 1);
  // if not in an empty row, insert a row before
  if (trim(Grid.Cells[Col_Description, Grid.row]) <> '') or
    (SubtotalLevel(Grid.row) > 0) then
    Grid.NewRowBefore(Grid.Row);
  // fill the new row with subtotal informations
  Level := NewSubTotalLevel(Grid.Row);
  Grid.Cells[Col_Description, Grid.Row] := SubtotalDescription(Level);
  Grid.Objects[Col_Description2, Grid.Row] := TObjId.Create(Level);
  RecomputeSubTotals;
  if Grid.Row = Grid.RowCount - 1 then
    // add a newline
    Grid.AddRow;
  SetModified(True);
  BtnSubTotal.Visible := False;
end;

procedure TFormSalesDoc.Update_stock(const aFieldName: string);
var
  QueryProducts: TGQuery;
begin
  // update Qty_delivered for each product and warehouse
  QueryProducts := TGQuery.Create(Datamodule1.Db,
    'SELECT ps.id, sdl.productid, sdl.warehouseid,            ' + //-
    '       ROUND(SUM((sdl.quantity*1000)/p.coeffstocksales)) ' + //-
    'FROM SalesDocsLines sdl                                  ' + //-
    'JOIN Products p ON p.Id = sdl.productid                  ' + //-
    'LEFT JOIN ProductsStocks ps                              ' + //-
    '       ON ps.productid = sdl.productid                   ' + //-
    '      AND ps.warehouseid = sdl.warehouseid               ' + //-
    'WHERE sdl.docid = ' + IdSql(DocId) + '                   ' + //-
    '  AND sdl.productid IS NOT NULL                          ' + //-
    '  AND sdl.warehouseid IS NOT NULL                        ' + //-
    '  AND p.stockManaged = 1                                 ' + //-
    'GROUP BY sdl.ProductId, sdl.warehouseid                  ');
  try
    while not QueryProducts.EOF do
    begin
      if QueryProducts.Fields[0].IsNull then
        Datamodule1.Db.InsertSql('ProductsStocks',
          'ProductId,WarehouseId,' + aFieldName,
          IdSql(QueryProducts.Fields[1].AsInteger) + ',' +
          IdSql(QueryProducts.Fields[2].AsInteger) + ',' +
          QueryProducts.Fields[3].AsString)
      else
        Datamodule1.Db.ExecSql(
          'UPDATE ProductsStocks                                                                          '
          + //-
          'SET ' + aFieldName + ' = COALESCE(' + aFieldName + ',0) + ' +
          QueryProducts.Fields[3].AsString + ' ' + //-
          'WHERE id = ' + IdSql(QueryProducts.Fields[0].AsInteger) +
          '                                    ');
      QueryProducts.Next;
    end;
  finally
    QueryProducts.Free;
  end;
end;

//------------------------------------------------------------------------------
// Check and validate the document
//------------------------------------------------------------------------------
procedure TFormSalesDoc.BtnValidateClick(Sender: TObject);

begin
  if not SalesDocReadOnly then
  begin
    assert(not validated);
    try
      SaveSalesDoc(True);
      PreparePrint;
      Validated := True;
      Datamodule1.Db.Commit;
      SalesDocReadOnly := True;
      SetModified(False);
      // It would be useful to show the printed document
      // But this doesn't display it on foreground
      // FrameReportSalesDoc.BringToFront;
      // FrameReportSalesDoc.Preview;
      // If someone knows why, he is welcome !
    except
      Validated := False;
      Datamodule1.Db.Rollback;
      raise;
    end;
  end;
end;

procedure TFormSalesDoc.Close(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

//------------------------------------------------------------------------------
// Click "Save" button
//------------------------------------------------------------------------------
procedure TFormSalesDoc.BtnSaveClick(Sender: TObject);

begin
  Assert(Modified);
  try
    SaveSalesDoc(Validated);
    Datamodule1.Db.Commit;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
  SetModified(False);
end;

//------------------------------------------------------------------------------
//  After a row was deleted, deletes subtotal valued to 0
//------------------------------------------------------------------------------
procedure TFormSalesDoc.DeleteUnusedSubTotals;

var
  R: integer;

begin
  for R := Grid.RowCount - 1 downto 1 do
    if (SubtotalLevel(Grid.Row) > 0) and (Grid.Cells[Col_Price, Grid.Row] =
      FormatAmount(0)) then
      Grid.DeleteRow(Grid.Row);
end;

//------------------------------------------------------------------------------
//  Delete a line and recompute totals
//------------------------------------------------------------------------------
procedure TFormSalesDoc.BtnDeleteLineClick(Sender: TObject);

begin
  Grid.DeleteRow(Grid.Row);
  if SubtotalLevel(Grid.Row) > 0 then
    ComputeSubTotal(Grid.Row);
  RecomputeSubtotals;
  DeleteUnusedSubTotals;
  Grid.SetFocus;
end;

procedure TFormSalesDoc.BtnCancelClick(Sender: TObject);
begin
  Close(Sender);
end;

procedure TFormSalesDoc.BtnInsertLineClick(Sender: TObject);

begin
  Grid.NewRowAfter(Grid.Row);
  Grid.SetFocus;
end;

procedure TFormSalesDoc.PreparePrint;

var
  Decimals: string;

begin
  if FrameReportSalesDoc.EditLayout.Id = 0 then
    AbortMessage('PleaseLoadOrDefineLayout', [], '');
  TFormCompany.OpenQuery;
  QueryDoc.Active := False;
  QueryDocLines.Active := False;
  Decimals := '/' + IntToStr(DecimalMultiplicator);
  QueryDocLines.Sql.Text :=
    'SELECT                                                 ' + //-
    'sdl.Quantity,                                          ' + //-
    'U.Singular,                                            ' + //-
    'U.Plural,                                              ' + //-
    'sdl.Description,                                       ' + //-
    'sdl.Description2,                                      ' + //-
    'sdl.UnitPrice' + Decimals + ' as UnitPrice,            ' + //-
    'CASE sdl.RowType                                       ' + //-
    '  WHEN 0 THEN (sdl.UnitPrice*sdl.Quantity)' + Decimals + //-
    '  ELSE NULL                                            ' + //-
    '  END as Price,                                        ' + //-
    'sdl.Id,                                                ' + //-
    'sdl.RowType                                            ' + //-
    SpecificLineFields + '                                  ' + //-
    'FROM SalesDocsLines sdl                                ' + //-
    'LEFT OUTER JOIN Units U ON U.Id=sdl.UnitId             ' + //-
    SpecificLineJoin + '                                    ' + //-
    'WHERE sdl.DocId = ' + IdSql(DocId);
  QueryDoc.Sql.Text :=
    'SELECT                                                       ' + //-
    'sd.Id,                                                       ' + //-
    'sd.DocDate,                                                  ' + //-
    'sd.DocCode,                                                  ' + //-
    'sd.CustomerName,                                             ' + //-
    'sd.InvoiceContactName,                                       ' + //-
    'sd.InvoiceAddress1,                                          ' + //-
    'sd.InvoiceAddress2,                                          ' + //-
    'sd.InvoiceCity,                                              ' + //-
    'sd.InvoicePostCode,                                          ' + //-
    'sd.CustomerAccountId,                                        ' + //-
    'IC.CountryName as InvoiceCountryName,                        ' + //-
    'T.Name as TariffName,                                        ' + //-
    'C.Name as CategoryName,                                      ' + //-
    'P.Name as PaymentModeName,                                   ' + //-
    'P.InvoiceText,                                               ' + //-
    'sd.DeliveryContactName,                                      ' + //-
    'sd.DeliveryAddress1,                                         ' + //-
    'sd.DeliveryAddress2,                                         ' + //-
    'sd.DeliveryCity,                                             ' + //-
    'sd.DeliveryPostCode,                                         ' + //-
    'DC.CountryName as DeliveryCountryName,                       ' + //-
    'A.Name as AreaName,                                          ' + //-
    'sd.ExternalReference                                         ' + //-
    'FROM SalesDocs sd                                           ' + //-
    'LEFT OUTER JOIN Countries IC                                 ' + //-
    '             ON IC.CountryCode=sd.InvoiceCountryCode         ' + //-
    '         AND IC.UserLanguage=' + StringSql(GetCurrentLanguage) + //-
    'LEFT OUTER JOIN Countries DC                                 ' + //-
    '          ON DC.CountryCode=sd.DeliveryCountryCode           ' + //-
    '         AND DC.UserLanguage=' + StringSql(GetCurrentLanguage) + //-
    'LEFT OUTER JOIN Areas A                                      ' + //-
    '             ON A.Id=sd.AreaId                               ' + //-
    'LEFT OUTER JOIN Tariffs T                                    ' + //-
    '             ON T.Id=sd.TariffId                             ' + //-
    'LEFT OUTER JOIN SalesCategories C                            ' + //-
    '             ON C.Id=sd.CategoryId                           ' + //-
    'LEFT OUTER JOIN PaymentModes P                               ' + //-
    '             ON P.Id=sd.PaymentModeId                        ' + //-
    'WHERE sd.Id = ' + IdSql(DocId);
  QueryDocLines.Active := True;
  QueryDoc.Active := True;
  Assert(not QueryDoc.EOF);
  Assert(not QueryDocLines.EOF);
end;

//-------------------------------------------------------------------------
//   Invoice preview
//-------------------------------------------------------------------------
procedure TFormSalesDoc.BtnPreviewClick(Sender: TObject);

var
  DocId_save: TId;

begin
  if FrameReportSalesDoc.EditLayout.Id = 0 then
    AbortMessage('PleaseLoadOrDefineLayout', [], '');
  // start a transaction to be rollbacked after preview
  DocId_save := DocId;
  try
    if Modified then
      SaveSalesDoc(Validated);
    PreparePrint;
    FrameReportSalesDoc.Preview(@ReportStringReplace);
  finally
    DocId := DocId_save;
    Datamodule1.Db.Rollback;
  end;
end;

//-------------------------------------------------------------------------
//   Select an area
//-------------------------------------------------------------------------
procedure TFormSalesDoc.Editareabuttonclick(Sender: TObject);

begin
  TFormAreas.Select(EditArea);
end;

//-------------------------------------------------------------------------
//   Select a customer
//-------------------------------------------------------------------------
procedure TFormSalesDoc.EditCustomerButtonClick(Sender: TObject);

var
  CustomerRecord: TCustomerRecord;

begin
  if TFormCustomers.Select(EditCustomer.Id, CustomerRecord) then
  begin
    if CustomerRecord.LockedAccount then
      AbortMessage('CustomerWithLockedAccount', [CustomerRecord.Name]);
    DisplayCustomer(CustomerRecord);
  end;
end;

//-------------------------------------------------------------------------
//   Display invoicing address
//-------------------------------------------------------------------------
procedure TFormSalesDoc.DisplayInvoiceAddress(const aId: TId);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT CA.Address1, CA.Address2, CA.City, CA.PostCode,        ' + //-
    '       C.CountryCodeId, C.CountryName                         ' + //-
    'FROM CustomerAddresses CA                                     ' + //-
    'LEFT OUTER JOIN CountryCodes CC                               ' + //-
    '             ON CC.Id = CA.CountryId                          ' + //-
    'LEFT OUTER JOIN Countries C                                   ' + //-
    '   ON C.CountryCodeId = CC.Id                                 ' + //-
    '  AND C.UserLanguage = ' +  StringSql(GetCurrentLanguage) + ' ' + //-
    'WHERE CA.Id = ' + IdSql(aId));
  EditInvoiceAddress1.Text := Query.Fields[0].AsString;
  EditInvoiceAddress2.Text := Query.Fields[1].AsString;
  EditInvoiceCity.Text := Query.Fields[2].AsString;
  EditInvoicePostCode.Text := Query.Fields[3].AsString;
  TFormCountries.Display(EditInvoiceCountry, Query.Fields[4].AsInteger);
  EditInvoiceAddress1.Id := aId;
end;

//-------------------------------------------------------------------------
//   Display delivery address
//-------------------------------------------------------------------------
procedure TFormSalesDoc.DisplayDeliveryAddress(const aId: TId);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT CA.Address1, CA.Address2, CA.City, CA.PostCode, C.CountryCodeId, ' +
    '       C.CountryName,A.Id, A.Name,SC.Id,SC.Name,CA.EdiCode              ' +
    'FROM CustomerAddresses CA                                               ' +
    'LEFT OUTER JOIN CountryCodes CC                               ' + //-
    '             ON CC.Id = CA.CountryId                          ' + //-
    'LEFT OUTER JOIN Countries C                                   ' + //-
    '   ON C.CountryCodeId = CC.Id                                 ' + //-
    '  AND C.UserLanguage = ' +  StringSql(GetCurrentLanguage) + ' ' + //-
    'LEFT OUTER JOIN Areas A ON A.Id = CA.AreaId                             ' +
    'LEFT OUTER JOIN SalesCategories SC ON SC.Id=CA.SalesCategoryId          ' +
    'WHERE CA.Id = ' + IdSql(aId));
  try
    EditDeliveryAddress1.Text := Query.Fields[0].AsString;
    EditDeliveryAddress2.Text := Query.Fields[1].AsString;
    EditDeliveryCity.Text := Query.Fields[2].AsString;
    EditDeliveryPostCode.Text := Query.Fields[3].AsString;
    TFormCountries.Display(EditDeliveryCountry, Query.Fields[4].AsInteger);
    EditArea.Id := Query.Fields[6].AsInteger;
    EditArea.Text := Query.Fields[7].AsString;
    if not Query.Fields[8].IsNull then
    begin
      EditSalesCategory.Id := Query.Fields[8].AsInteger;
      EditSalesCategory.Text := Query.Fields[9].AsString;
    end;
    EditDeliveryAddress1.Id := aId;
    EditDeliveryEDICode.Text := Query.Fields[10].AsString;
  finally
    Query.Free;
  end;
end;

procedure TFormSalesDoc.DisplayInvoiceContact(const aContactId: TId);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT CTT.Name, CT.FirstName, CT.MiddleName, CT.LastName ' + //-
    'FROM CustomerContacts CC                                  ' + //-
    'INNER JOIN Contacts CT ON CT.Id=CC.ContactId              ' + //-
    'LEFT OUTER JOIN ContactTitles CTT                         ' + //-
    '             ON CTT.Id = CT.ContactTitleId                ' +
    'WHERE CC.ContactId = ' + IdSql(aContactId));
  try
    EditInvoiceContact.Text :=
      TrimLeft(Query.Fields[0].AsString + ' ') +
      TrimLeft(Query.Fields[1].AsString + ' ') +
      TrimLeft(Query.Fields[2].AsString + ' ') + Query.Fields[3].AsString;
    EditDeliveryAddress1.Id := aContactId;
  finally
    Query.Free;
  end;
end;

procedure TFormSalesDoc.DisplayDeliveryContact(const aContactId: TId);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT CTT.Name, CT.FirstName, CT.MiddleName, CT.LastName ' + //-
    'FROM CustomerContacts CC                                  ' + //-
    'INNER JOIN Contacts CT ON CT.Id = CC.ContactId            ' + //-
    'LEFT OUTER JOIN ContactTitles CTT                         ' + //-
    '             ON CTT.Id = CT.ContactTitleId                ' + //-
    'WHERE CC.ContactId = ' + IdSql(aContactId));
  try
    EditDeliveryContact.Text :=
      TrimLeft(Query.Fields[0].AsString + ' ') +
      TrimLeft(Query.Fields[1].AsString + ' ') +
      TrimLeft(Query.Fields[2].AsString + ' ') + //-
      Query.Fields[3].AsString;
    EditDeliveryContact.Id := aContactId;
  finally
    Query.Free;
  end;
end;

//-----------------------------------------------------------------------------
//  Fill the grid of payment and compute dues dates
//-----------------------------------------------------------------------------
procedure TFormSalesDoc.DisplayDefaultPaymentTerms(const aId: TId);

var
  Query: TGQuery;
  R: integer;
  Delay: integer;
  D, M, Y: word;
  Date: TDateTime;

begin
  GridDues.OnColRowInserted := nil;
  GridDues.DeleteAllRows;
  try
    Query := TGQuery.Create(DataModule1.Db,
      'SELECT PM.Name, PM.InvoiceText, PMD.Percent, PMD.DelayInDays, PMD.PaymentDay ' +
      'FROM PaymentModes PM ' +
      'INNER JOIN PaymentModesDues PMD ON PMD.PaymentModeId = PM.Id ' +
      'WHERE PM.Id = ' + IdSql(aId));
    try
      if Query.EOF then
      begin
        // No payment mode selected or found : default
        GridDues.AddRow;
        GridDues.Cells[Col_Due_Date, 1] := DateToStr(EditDate.Date);
        GridDues.Cells[Col_Due_Percent, 1] := FormatPercent(10000);
        GridDues.Cells[Col_Due_Payment, 1] := '';
      end
      else
      begin
        R := 0;
        EditPaymentMode.Id := aId;
        EditPaymentMode.Text := Query.Fields[0].AsString;
        while not Query.EOF do
        begin
          GridDues.AddRow;
          Inc(R);
          // compute due date
          Delay := Query.Fields[3].AsInteger;
          Date := EditDate.Date + Delay;
          if Query.Fields[4].AsInteger in [1..27] then
          begin
            // shift to payment day
            DecodeDate(Date, Y, M, D);
            Delay := Query.Fields[4].AsInteger - D;
            Date := Date + Delay;
          end;
          if Query.Fields[4].AsInteger > 27 then
          begin
            // shift to end of month (I.E day before begin of next month)
            DecodeDate(Date, Y, M, D);
            if M < 12 then
              Inc(M)
            else
            begin
              M := 1;
              Inc(Y);
            end;
            Date := EncodeDate(Y, M, 1) - 1;
          end;
          GridDues.Cells[Col_Due_Date, R] := DateToStr(Date);
          GridDues.Cells[Col_Due_Percent, R] := FormatPercent(Query.Fields[2].AsInteger);
          GridDues.Cells[Col_Due_Payment, R] := '';
          Query.Next;
        end;
      end;
    finally
      Query.Free;
    end;
  finally
    GridDues.OnColRowInserted := @GridDuesColRowInserted;
  end;
  GridDues.SetColDefaultSize;
end;


class procedure TFormSalesDoc.SetSalesCategoryDefaults
  (const aSalesCategoryId, aJournalId: TId; var aDefaultAccountId: TId;
  var aDefaultAccountCodeName: string; var aObjDefaultTaxes: TObjTaxes;
  out aLayoutId: TId);

var
  Query: TGQuery;
  Tax: TTax;
  TG: integer;
  Required: boolean;
  L: integer;

begin
  aLayoutId := 0;
  aDefaultAccountId := 0;
  aDefaultAccountCodeName := EmptyString;

  // Find default account
  Query := TGQuery.Create(nil);
  Query.Connection := Datamodule1.Db;
  if aSalesCategoryId > 0 then
  begin
    Query.Create(Datamodule1.Db,
      'SELECT AC.Id,AC.Account,RL.Id,AC.Name                            ' + //-
      'FROM SalesCategories SC                                          ' + //-
      'LEFT OUTER JOIN Accounts AC ON AC.Id = SC.DefaultSalesAccountId  ' + //-
      'LEFT OUTER JOIN ReportLayouts RL ON RL.Id=SC.' + LayoutIdField + '   ' + //-
      'WHERE SC.Id = ' + IdSql(aSalesCategoryId));
    try
      aDefaultAccountId := Query.Fields[0].AsInteger;
      aDefaultAccountCodeName :=
        Query.Fields[1].AsString + ' ' + Query.Fields[3].AsString;
      if aLayoutId = 0 then
        aLayoutId := Query.Fields[2].AsInteger;
    finally
      Query.Free;
    end;
  end;

  // find applicable taxes and default tax for each group
  L := 0;
  if not assigned(aObjDefaultTaxes) then
    aObjDefaultTaxes := TObjTaxes.Create;
  aObjDefaultTaxes.Clear;
  for TG := low(TaxGroupsLibs) to high(TaxGroupsLibs) do
  begin
    if Datamodule1.Db.ExistingQuery('SELECT 1 FROM Taxes WHERE GroupId = ' +
      IntToStr(TG)) then
    begin
      Inc(L);
      SetLength(aObjDefaultTaxes.Taxes, L);
      GetDefaultTax(aSalesCategoryId, TG, Required, Tax);
      aObjDefaultTaxes.Taxes[L - 1].Required := Required;
      aObjDefaultTaxes.Taxes[L - 1].GroupId := TG;
      aObjDefaultTaxes.Taxes[L - 1].TaxId := Tax.TaxId;
      aObjDefaultTaxes.Taxes[L - 1].Code := Tax.Code;
      aObjDefaultTaxes.Taxes[L - 1].Name := Tax.Name;
      aObjDefaultTaxes.Taxes[L - 1].Rate := Tax.Rate;
      aObjDefaultTaxes.Taxes[L - 1].AccountId := Tax.AccountId;
      aObjDefaultTaxes.Taxes[L - 1].Amount := 0;
    end;
  end;
end;

procedure TFormSalesDoc.DisplayCustomer(const aCustomerRecord: TCustomerRecord);

var
  CustomerLayoutId, LayoutId: TId;

begin
  EditCustomer.Id := aCustomerRecord.Id;
  EditCustomer.Text := aCustomerRecord.Name;
  EditSalesCategory.Id := aCustomerRecord.SalesCategoryId;
  EditSalesCategory.Text := aCustomerRecord.SalesCategoryName;
  DisplayInvoiceAddress(aCustomerRecord.MainAddressid);
  DisplayInvoiceContact(aCustomerRecord.MainContactId);
  DisplayDeliveryAddress(aCustomerRecord.MainDeliveryAddressid);
  DisplayDeliveryContact(aCustomerRecord.MainDeliveryContactId);
  LayoutId := 0;
  SetSalesCategoryDefaults(EditSalesCategory.Id, JournalId, DefaultAccountId,
    DefaultAccountCodeName, ObjDefaultTaxes, LayoutId);
  EditTariff.Id := aCustomerRecord.TariffId;
  EditTariff.Text := aCustomerRecord.TariffName;
  DisplayDefaultPaymentTerms(aCustomerRecord.PaymentModeId);
  ComputePayments;
  CustomerLayoutId := GetCustomerLayoutId(aCustomerRecord);
  if CustomerLayoutId > 0 then
    LayoutId := CustomerLayoutId;
  FrameReportSalesDoc.SetLayoutId(LayoutId);
end;

procedure TFormSalesDoc.EditCustomerChange(Sender: TObject);
begin
  SetModified(True);
  PageControl.Visible := (EditDate.Date > 0) and (EditCustomer.Id <> 0);
end;

procedure TFormSalesDoc.BtnSelectDeliveryContactClick(Sender: TObject);

begin
  if TFormCustomerContacts.Select(EditCustomer.Id, EditDeliveryContact) then
    DisplayDeliveryContact(EditDeliveryContact.Id);
end;

procedure TFormSalesDoc.EditDeliveryCountryButtonClick(Sender: TObject);
begin
  TFormCountries.Select(EditDeliveryCountry);
end;

procedure TFormSalesDoc.BtnSelectInvoiceAddressClick(Sender: TObject);

var
  Id: TId;

begin
  Id := EditInvoiceAddress1.Id;
  if TFormCustomerAddresses.Select(EditCustomer.Id, Id) then
    DisplayInvoiceAddress(Id);
end;

procedure TFormSalesDoc.BtnSelectInvoiceContactClick(Sender: TObject);

begin
  if TFormCustomerContacts.Select(EditCustomer.Id, EditInvoiceContact) then
    DisplayInvoiceContact(EditInvoiceContact.Id);
end;

procedure TFormSalesDoc.EditInvoiceCountryButtonClick(Sender: TObject);

begin
  TFormCountries.Select(EditInvoiceCountry);
end;

procedure TFormSalesDoc.EditChange(Sender: TObject);
begin
  SetModified(True);
end;

procedure TFormSalesDoc.EditSalesCategoryButtonClick(Sender: TObject);
begin
  TFormSalesCategories.Select(EditSalesCategory);
end;

procedure TFormSalesDoc.EditTariffChange(Sender: TObject);

var
  Row: integer;
  ProductId: TId;
  Recomputed: boolean;

begin
  SetModified(True);

  // Tariff changed, recompute price and taxes
  Recomputed := False;
  for Row := 1 to Grid.RowCount - 1 do
  begin
    if not Grid.IsRowEmpty(Row) then
    begin
      ProductId := TObjId(Grid.Objects[Col_Description, Row]).Id;
      GetProductTariff(ProductId, Row);
      if Grid.Cells[Col_Price, Row] <> '' then
      begin
        TObjTaxes(Grid.Objects[Col_Taxes, Row]).ComputeTotalTaxes(
          DecodeAmount(Grid.Cells[Col_Price, Row]));
        Grid.Cells[Col_Taxes, Row] := TObjTaxes(Grid.Objects[Col_Taxes, Row]).List;
        Recomputed := True;
      end;
    end;
  end;
  if Recomputed then
  begin
    ComputeTaxes;
    ComputePayments;
  end;
end;

procedure TFormSalesDoc.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  // workaround for bug 34930
  Grid.Options := Grid.Options - [goAlwaysShowEditor];
  GridDues.Options := GridDues.Options - [goAlwaysShowEditor];
end;

procedure TFormSalesDoc.EditSalesCategoryChange(Sender: TObject);

var
  Row: integer;
  ProductId: TId;
  Recomputed: boolean;

begin
  SetModified(True);
  Recomputed := False;

  // Sales Category changed, recompute dependent tax amounts
  for Row := 1 to Grid.RowCount - 1 do
  begin
    if not Grid.IsRowEmpty(Row) then
    begin
      ProductId := TObjId(Grid.Objects[Col_Description, Row]).Id;
      GetProductAccount(ProductId, Row);
      GetProductTaxes(ProductId, Row);
      if Grid.Cells[Col_Price, Row] <> '' then
      begin
        TObjTaxes(Grid.Objects[Col_Taxes, Row]).ComputeTotalTaxes(
          DecodeAmount(Grid.Cells[Col_Price, Row]));
        Grid.Cells[Col_Taxes, Row] := TObjTaxes(Grid.Objects[Col_Taxes, Row]).List;
        Recomputed := True;
      end;
    end;
  end;

  if Recomputed then
  begin
    ComputeTaxes;
    ComputePayments;
  end;

end;

procedure TFormSalesDoc.EditPaymentModeButtonClick(Sender: TObject);

begin
  if TFormPaymentModes.Select(EditPaymentMode) then
  begin
    DisplayDefaultPaymentTerms(EditPaymentMode.Id);
    ComputePayments;
  end;
end;

procedure TFormSalesDoc.EditTariffButtonClick(Sender: TObject);
begin
  TFormTariffs.Select(EditTariff);
end;

//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormSalesDoc.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormSalesDoc.FormCreate(Sender: TObject);

begin
  QueryDoc.Active := False;
  QueryDocLines.Active := False;

  // bug with frames  in Lazarus 0.9.30 (assignments are not read from dfm)
  FrameReportSalesDoc.Report.OnGetValue := @ReportGetValue;
  FrameReportSalesDoc.Report.OnBeginBand := @ReportBeginBand;
  FrameReportSalesDoc.Report.Dataset := DBDataset;
  FrameReportSalesDoc.Report.DataType := dtDataSet;
  FrameReportSalesDoc.InitDefinitionsAndLayouts('SalesDoc');

  FrameReportSalesDoc.Editlayout.OnChange := @EditLayoutChange;
  FrameReportSalesDoc.Editlayout.OnButtonClick :=
    @FrameReportSalesDoc.BtnSelectLayoutClick;

  ObjDefaultTaxes := TObjTaxes.Create;
end;

//--------------------------------------------------------------------------------
//   Warehouse button is clicked
//--------------------------------------------------------------------------------
procedure TFormSalesDoc.GridSelectWareHouse(const aId: TId);

var
  ProductId, Id: TId;

begin
  Id := aId;
  ProductId := TObjProduct(Grid.Objects[Col_Description, Grid.Row]).Id;
  if TFormProductStocks.Select(ProductId, Id) then
  begin
    // write the warehouse name and store id in object
    Grid.Cells[Col_WareHouse, Grid.Row] := FormProductStocks.QueryName.AsString;
    TObjId(Grid.Objects[Col_WareHouse, Grid.Row]).Id := Id;
    // Goto next cell
    Grid.SetFocus;
    Grid.Col := col_unit + 1;
  end;
end;

class procedure TFormSalesDoc.SetSalesCategoryDefaults(const aSalesCategoryId: TId; out
  aDefaultAccountId: TId; out aDefaultAccountCodeName: string; out
  aObjDefaultTaxes: TObjTaxes; out aLayoutId: TId);

var
  Query: TGQuery;
  Tax: TTax;
  TG: integer;
  Required: boolean;
  L: integer;

begin
  aLayoutId := 0;
  aDefaultAccountId := 0;
  aDefaultAccountCodeName := EmptyString;

  // Find default account
  Query := TGQuery.Create(nil);
  Query.Connection := Datamodule1.Db;
  if aSalesCategoryId > 0 then
  begin
    Query.Create(Datamodule1.Db,
      'SELECT AC.Id,AC.Account,RL.Id,AC.Name                            ' + //-
      'FROM SalesCategories SC                                          ' + //-
      'LEFT OUTER JOIN Accounts AC ON AC.Id = SC.DefaultSalesAccountId  ' + //-
      'LEFT OUTER JOIN ReportLayouts RL ON RL.Id=SC.' + LayoutIdField + '   ' + //-
      'WHERE SC.Id = ' + IdSql(aSalesCategoryId));
    try
      aDefaultAccountId := Query.Fields[0].AsInteger;
      aDefaultAccountCodeName :=
        Query.Fields[1].AsString + ' ' + Query.Fields[3].AsString;
      if aLayoutId = 0 then
        aLayoutId := Query.Fields[2].AsInteger;
    finally
      Query.Free;
    end;
  end;

  // find applicable taxes and default tax for each group
  L := 0;
  aObjDefaultTaxes := TObjTaxes.Create;
  aObjDefaultTaxes.Clear;
  for TG := low(TaxGroupsLibs) to high(TaxGroupsLibs) do
  begin
    if Datamodule1.Db.ExistingQuery('SELECT 1 FROM Taxes WHERE GroupId = ' +
      IntToStr(TG)) then
    begin
      Inc(L);
      SetLength(aObjDefaultTaxes.Taxes, L);
      GetDefaultTax(aSalesCategoryId, TG, Required, Tax);
      aObjDefaultTaxes.Taxes[L - 1].Required := Required;
      aObjDefaultTaxes.Taxes[L - 1].GroupId := TG;
      aObjDefaultTaxes.Taxes[L - 1].TaxId := Tax.TaxId;
      aObjDefaultTaxes.Taxes[L - 1].Code := Tax.Code;
      aObjDefaultTaxes.Taxes[L - 1].Name := Tax.Name;
      aObjDefaultTaxes.Taxes[L - 1].Rate := Tax.Rate;
      aObjDefaultTaxes.Taxes[L - 1].AccountId := Tax.AccountId;
      aObjDefaultTaxes.Taxes[L - 1].Amount := 0;
    end;
  end;

end;

{ TObjUnit }
constructor TObjUnit.Create(const aId: TId; aSingular: string;
  aPlural: string; aDecimalNumber: integer);
begin
  inherited Create(aId);
  Singular := aSingular;
  Plural := aPlural;
  DecimalNumber := aDecimalNumber;
end;

{ TObjProduct }
constructor TObjProduct.Create(const aId: TId; aStockManaged: boolean);
begin
  inherited Create(aId);
  StockManaged := aStockManaged;
end;

procedure TObjProduct.Clear;
begin
  Id := 0; // todo, : replace with inherited clear;
  Stockmanaged := false;
end;




end.
