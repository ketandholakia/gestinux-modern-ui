//**********************************************************//
//    Copyright (c) 2010-2018 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//


// ------------------------------------------------------------------------
// This form can be non modal and multiple
// ------------------------------------------------------------------------

unit UnitDeliveryBill;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  FileUtil,
  LR_Class,
  LResources,
  Forms,
  Controls,
  Graphics,
  ComCtrls,
  StdCtrls,
  Grids,
  GCommon,
  GForm,
  GDbConnection,
  GDbConnectionBase,
  GTranslationsBase,
  GPageControl,
  GEdit,
  GEditbutton,
  GButton,
  GGrid,
  GDateEdit,
  GLabel,
  UnitSalesDoc,
  UnitDatamodule,
  UnitCustomers,
  UnitSalesDocsBase;

{==============================================================

This form inherits from FormSalesDoc and must contain only
DeliveryBill specific code

==============================================================}
type
  { TFormDeliveryBill }
  TFormDeliveryBill = class(TFormSalesDoc)
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnValidateClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure GridSetCheckBoxState(Sender: TObject; ACol, ARow: integer;
      const Value: TCheckboxState);
    procedure GridColRowInserted(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
  private
    procedure Check_warehouses;
  protected
    Default_warehouseName : string;
    procedure Display(const aSalesDocId: TId; const aWithLock: TWithLock; const aNewCreditNote: boolean); override;
    function ReportStringReplace(const aLrf: string): string; override;
    function SalesDocType: TSalesDocType; override;
    function NextNumberField(aCancellationDoc: boolean): string; override;
    function EncodingField(aCancellationDoc: boolean): string; override;
    class function LayoutIdField: string; override;
    function GetCustomerLayoutId(const aCustomerRecord: TCustomerRecord): TId; override;
    procedure ReportGetValue(const ParName: string; var ParValue: variant); override;
    procedure SaveSalesDoc(const aValidate: boolean); override;
    procedure ValidWarehouse(const Arow: integer; const OldValue: string; var NewValue: string); override;
  public
    class function Launch(const aSalesDocId: TId; const aNewCopy: boolean = False): TId;
  end;

implementation

{$R *.lfm}
uses
  GMessage,
  UnitDeliveryBills;

{ TFormDeliveryBill }
var
  FormDeliveryBill: TFormDeliveryBill;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class function TFormDeliveryBill.Launch(const aSalesDocId: TId;
  const aNewCopy: boolean = False): TId;

begin
  if not Assigned(FormDeliveryBill) then
    Application.CreateForm(TFormDeliveryBill, FormDeliveryBill);

  FormDeliveryBill.PageControl.ActivePage := FormDeliveryBill.TabSheetInvoice;
  FormDeliveryBill.CancellationDocument := False;
  if aNewCopy then
  begin
    FormDeliveryBill.Display(aSalesDocId, WITHOUT_LOCK, False);
    FormDeliveryBill.DocId := 0;
    FormDeliveryBill.SetModified(True);
    DataModule1.Db.Rollback;
  end
  else
    FormDeliveryBill.Display(aSalesDocId, WITH_LOCK, False);

  if FormDeliveryBill.ShowModal = mrOk then
    Result := FormDeliveryBill.DocId
  else
    Result := 0;
end;

//----------------------------------------------------------------------------
procedure TFormDeliveryBill.Check_warehouses;
var
  I : integer;
  ObjProduct : TObjProduct;
  ObjWareHouse : TObjId;
begin
for I := 1 to Grid.Rowcount-1 do
  begin
  ObjProduct := TObjProduct(Grid.Objects[Col_Description,I]);
  ObjWareHouse := TObjId(Grid.Objects[Col_Warehouse,I]);
  if ObjProduct.StockManaged then
    begin
    if not Datamodule1.Db.ExistingQuery('SELECT 1 FROM WareHouses') then
      AbortMessage('OneWarehouseMustBeCreated', [] );
    if ObjWarehouse.Id = 0 then
      begin
      Grid.Row := I;
      Grid.Col := Col_Warehouse;
      AbortMessage('WarehouseRequired', [] );
      end;
    end;
  end;
end;
//------------------------------------------------------------------------------
procedure TFormDeliveryBill.ValidWarehouse(const Arow: integer; const OldValue: string; var NewValue: string);
var
  ProductId : TId;
  WarehouseId : TId;
  qty_available, qty_delivered, total_delivered, r : integer;
begin
// set a default warehouse when stock is managed
if TObjProduct(Grid.Objects[Col_Description,aRow]).StockManaged and (Trim(NewValue) = '') then
  NewValue := Default_warehouseName;
// common part setting WarehouseId
inherited;
if TObjProduct(Grid.Objects[Col_Description,aRow]).StockManaged then
  begin
  // check warehouse is entered
  if Trim(NewValue) = '' then
    AbortMessage ('WarehouseRequired', []);
  // get available stock
  ProductId := TObjProduct(Grid.Objects[Col_Description,aRow]).Id;
  WarehouseId := TObjId(Grid.Objects[Col_Warehouse,aRow]).Id;
  qty_available := Datamodule1.Db.SelectSqlInteger(
                   'SELECT Qty_checked-Qty_delivered                                                ' + //-
                   'FROM ProductsStocks                                                             ' + //-
                   'WHERE ProductId='+IdSql(TObjProduct(Grid.Objects[Col_Description,aRow]).Id) + ' ' + //-
                   '  AND WareHouseId = ' + IdSql(TObjId(Grid.Objects[Col_Warehouse,aRow]).Id) );
  // total quantity of same product delivered in this bill
  total_delivered := 0;
  for R := 1 to Grid.Rowcount-1 do
    if     (TObjProduct(Grid.Objects[Col_Description,R]).Id = ProductId)
       and (TObjId(Grid.Objects[Col_Warehouse,R]).Id = WarehouseId) then
      begin
      qty_delivered := strtointdef( Grid.Cells[Col_Quantity,R], 0 );
      total_delivered := total_delivered + qty_delivered;
      end;
  if total_delivered > qty_available then
    // no fatal error at this time, only in validation
    InformationMessage('StockUnavailable', [total_delivered,qty_available] );
  end;
end;

//----------------------------------------------------------------------------
//   Save data and send a message to refresh forms displaying the same data
//----------------------------------------------------------------------------
procedure TFormDeliveryBill.SaveSalesDoc(const aValidate: boolean);

begin
// common save (DocId is assigned)
inherited;

if aValidate then
  begin
  // check warehouses are specified for stockmanaged products
  Check_warehouses;
  // update the managed stock
  Update_stock ('qty_delivered');
  end;
end;

//----------------------------------------------------------------------------
//   Save data and send a message to refresh forms displaying the same data
//----------------------------------------------------------------------------
procedure TFormDeliveryBill.BtnSaveClick(Sender: TObject);
begin
  inherited;
  Send_RefreshGrid_Message(FormDeliveryBills, DocId);
end;

procedure TFormDeliveryBill.BtnValidateClick(Sender: TObject);
begin
  inherited;
  Send_RefreshGrid_Message(FormDeliveryBills, DocId);
end;

procedure TFormDeliveryBill.FormCreate(Sender: TObject);
begin
  inherited;
  // the inherited columns of GridDues for payment are not shown for DeliveryBills
  GridDues.Columns[Col_Due_Payment].Visible := False;
  GridDues.Columns[Col_Due_RemainingAmount].Visible := False;
  Default_warehouseName := '';
end;

procedure TFormDeliveryBill.FormShow(Sender: TObject);
var
  Query : TGQuery;
begin
  inherited;
  // find the default warehouse when it is unique
  Query := TGQuery.Create(Datamodule1.Db, 'SELECT Id, Name FROM Warehouses' );
  try
    if Query.RecordCount = 1 then
      Default_warehouseName := Query.Fields[1].AsString;
  finally
    Query.Free;
  end;
end;

procedure TFormDeliveryBill.GridColRowInserted(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);
begin
  inherited  GridColRowInserted(Sender, IsColumn, sIndex, tIndex);
end;

//------------------------------------------------------------------------------
// Set Modified and set the value
//------------------------------------------------------------------------------
procedure TFormDeliveryBill.GridSetCheckBoxState(Sender: TObject;
  ACol, ARow: integer; const Value: TCheckboxState);

begin
  Assert(Value <> cbGrayed);
  Grid.Cells[aCol, aRow] := IntToStr(Ord(Value));
  SetModified(True);
end;

procedure TFormDeliveryBill.Display(const aSalesDocId: TId;
  const aWithLock: TWithLock; const aNewCreditNote: boolean);

begin
  inherited Display(aSalesDocId, aWithLock, aNewCreditNote);
  EnableEntry(SalesDocReadOnly, False);
end;

procedure TFormDeliveryBill.ReportGetValue(const ParName: string; var ParValue: variant);

begin
  inherited;
  if ParName = 'Title' then
    ParValue := TranslateMessage(ClassName, 'DeliveryBill.Print', []);
end;

//------------------------------------------------------------------------------
//  Change the Lrf on the fly
//------------------------------------------------------------------------------
function TFormDeliveryBill.ReportStringReplace(const aLrf: string): string;

begin
  //  This is to use the same lrf reports for SalesInvoices and DeliveryBills
  Result := StringReplace(aLrf, 'FormSalesDoc.', 'FormDeliveryBill.', [rfReplaceAll, rfIgnoreCase]);
end;

function TFormDeliveryBill.SalesDocType: TSalesDocType;
begin
  Result := DeliveryBill;
end;

function TFormDeliveryBill.NextNumberField(aCancellationDoc: boolean): string;
begin
  Result := 'NextDeliveryBillNumber';
end;

function TFormDeliveryBill.EncodingField(aCancellationDoc: boolean): string;
begin
  Result := 'DeliveryBillEncoding';
end;

class function TFormDeliveryBill.LayoutIdField: string;
begin
  Result := 'DeliveryBillLayoutId';
end;

function TFormDeliveryBill.GetCustomerLayoutId(
  const aCustomerRecord: TCustomerRecord): TId;
begin
  Result := aCustomerRecord.DeliveryBillsLayoutId;
end;

end.
