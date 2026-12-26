//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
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

unit UnitOrder;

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
  Dialogs,
  ComCtrls,
  DB,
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
  UnitSalesDocsBase,
  UnitFrameReport // not used but required when loading project = ??
  ;

{==============================================================

This form inherits from FormSalesDoc and must contain only
Order specific code

==============================================================}
type
  { TFormOrder }
  TFormOrder = class(TFormSalesDoc)
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnValidateClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure GridColRowInserted(Sender: TObject; IsColumn: Boolean; sIndex,
      tIndex: Integer);
    procedure GridGetCellEditable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
    procedure GridSetCheckBoxState(Sender: TObject; ACol, ARow: integer;
      const Value: TCheckboxState);
  private
    procedure InsertOrderRow(const aRow: integer);
    procedure InsertOrderRows(const aDocId: TId);
  protected
    procedure Display(const aSalesDocId: TId; const aWithLock: TWithLock;
      const aNewCreditNote: boolean); override;
    procedure SaveSalesDoc(const aValidate: boolean); override;
    procedure ReportGetValue(const ParName: string; var ParValue: variant); override;
    function ReportStringReplace(const aLrf: string): string; override;
    function SalesDocType: TSalesDocType; override;
    function NextNumberField(aCancellationDoc: boolean): string; override;
    function EncodingField(aCancellationDoc: boolean): string; override;
    class function LayoutIdField: string; override;
    function GetCustomerLayoutId(const aCustomerRecord: TCustomerRecord): TId; override;
    function SpecificLineFields: string; override;
    function SpecificLineJoin: string; override;
    procedure DisplaySpecificCells(const aQuery: TGQuery; const aRow: integer); override;
    procedure SpecificValidate(const aCol, aRow: integer;const OldValue: string; var NewValue: string); override;
  public
    class function Launch(const aSalesDocId: TId; const aNewCopy: boolean = False): TId;
  end;

implementation

{$R *.lfm}


uses
  GMessage,
  UnitOrders;

const
  Col_DeliveryDate = Col_last_generic + 1;
  Col_DeliveryClosed = Col_DeliveryDate + 1;

{ TFormOrder }
var
  FormOrder: TFormOrder;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class function TFormOrder.Launch(const aSalesDocId: TId;
  const aNewCopy: boolean = False): TId;

begin
  if not Assigned(FormOrder) then
    Application.CreateForm(TFormOrder, FormOrder);

  FormOrder.PageControl.ActivePage := FormOrder.TabSheetInvoice;
  FormOrder.CancellationDocument := False;
  if aNewCopy then
  begin
    FormOrder.Display(aSalesDocId, WITHOUT_LOCK, False);
    FormOrder.DocId := 0;
    FormOrder.SetModified(True);
    DataModule1.Db.Rollback;
  end
  else
    FormOrder.Display(aSalesDocId, WITH_LOCK, False);

  if FormOrder.ShowModal = mrOk then
    Result := FormOrder.DocId
  else
    Result := 0;
end;


//----------------------------------------------------------------------------------------
//  Insert an order's row
//----------------------------------------------------------------------------------------
procedure TFormOrder.InsertOrderRow(const aRow: integer);

var
  DeliveryDateSql: string;

begin
  if Grid.Cells[Col_DeliveryDate, aRow] = '' then
    DeliveryDateSql := 'NULL'
  else
    DeliveryDateSql := DateSql(GStrToDate(Grid.Cells[Col_DeliveryDate, aRow]));
  DataModule1.Db.InsertSql(
    'OrdersLines                                                 ',  //-
    'DocLineId,DeliveryDate,DeliveryClosed                       ',  //-
    IdSql(TObjId(Grid.Objects[Col_Quantity, aRow]).Id) + ',      ' +
    //- Id in SalesDocsLines
    DeliveryDateSql + ',                                         ' + //-
    BoolSql(Grid.Cells[Col_DeliveryClosed, aRow] = '1'), 'Id');
end;

//----------------------------------------------------------------------------------------
//  Save orders rows
//----------------------------------------------------------------------------------------
procedure TFormOrder.InsertOrderRows(const aDocId: TId);

var
  R: integer;

begin
  // delete all child rows
  DataModule1.Db.ExecSql(
    'DELETE FROM OrdersLines                        ' + //-
    'WHERE DocLineId IN                             ' + //-
    '         ( SELECT Id FROM SalesDocsLines SDL   ' + //-
    '           WHERE SDL.DocId = ' + IdSql(aDocId) + ')');

  // recording new or updated lines
  for R := 1 to Grid.RowCount - 1 do
    if not Grid.IsRowEmpty(R) then
      InsertOrderRow(R);
end;

procedure TFormOrder.SaveSalesDoc(const aValidate: boolean);

begin
  // common save  (DocId is assigned)
  inherited;

  // for specific fields in OrdersLines
  // TODO : better with Update
  InsertOrderRows(DocId);

  if aValidate then
    begin
    // update the managed stock (only when warehouse is specified)
    Update_stock ('qty_ordered');
    end;

end;


//----------------------------------------------------------------------------
//   Save data and send a message to refresh forms displaying the same data
//----------------------------------------------------------------------------
procedure TFormOrder.BtnSaveClick(Sender: TObject);
begin
  inherited;
  Send_RefreshGrid_Message(FormOrders, DocId);
end;

procedure TFormOrder.BtnValidateClick(Sender: TObject);
begin
  inherited;
  Send_RefreshGrid_Message(FormOrders, DocId);
end;

procedure TFormOrder.FormCreate(Sender: TObject);
var
  Col : TGridColumn;
begin
  inherited;
  // the inherited columns of GridDues for payment are not shown for Orders
  GridDues.Columns[Col_Due_Payment].Visible := False;
  GridDues.Columns[Col_Due_RemainingAmount].Visible := False;

  // Add specific columns
  Grid.AddColumn('DeliveryDate');
  Grid.AddColumn('DeliveryClosed');

  Col := Grid.columns[Col_DeliveryClosed];
  Col.ButtonStyle:= cbsCheckboxColumn;
end;

procedure TFormOrder.GridColRowInserted(Sender: TObject; IsColumn: Boolean;
  sIndex, tIndex: Integer);
begin
  inherited  GridColRowInserted(Sender, IsColumn, sIndex, tIndex );
  if not IsColumn then
    Grid.Cells[Col_DeliveryClosed,sIndex] := '0';
end;

//------------------------------------------------------------------------------
procedure TFormOrder.GridGetCellEditable(Sender: TObject; ACol, ARow: integer;
  var Value: boolean);
begin
  inherited;
  if ACol in [Col_DeliveryDate,Col_DeliveryClosed] then
    Value := (SubtotalLevel(aRow) = 0) and (TObjProduct(Grid.Objects[Col_Description,aRow]).Id > 0);
end;

//------------------------------------------------------------------------------
// Column DeliveryClosed is checked. Set Modified and set the value
//------------------------------------------------------------------------------
procedure TFormOrder.GridSetCheckBoxState(Sender: TObject; ACol, ARow: integer;
  const Value: TCheckboxState);

begin
  Assert(aCol = Col_DeliveryClosed);
  Assert(Value <> cbGrayed);
  Grid.Cells[aCol, aRow] := IntToStr(Ord(Value));
  SetModified(True);
end;

procedure TFormOrder.Display(const aSalesDocId: TId; const aWithLock: TWithLock;
  const aNewCreditNote: boolean);

begin
  inherited Display(aSalesDocId, aWithLock, aNewCreditNote);
  EnableEntry(SalesDocReadOnly, False);
end;

procedure TFormOrder.ReportGetValue(const ParName: string; var ParValue: variant);

begin
  inherited;
  if ParName = 'Title' then
    ParValue := TranslateMessage(ClassName, 'Order.Print', []);
end;

//------------------------------------------------------------------------------
//  Change the Lrf on the fly
//------------------------------------------------------------------------------
function TFormOrder.ReportStringReplace(const aLrf: string): string;

begin
  //  This is to use the same lrf reports for all SalesDocs
  Result := StringReplace(aLrf, 'FormSalesDoc.', 'FormOrder.',
    [rfReplaceAll, rfIgnoreCase]);
end;

function TFormOrder.SalesDocType: TSalesDocType;
begin
  Result := Order;
end;

function TFormOrder.NextNumberField(aCancellationDoc: boolean): string;
begin
  Result := 'NextOrderNumber';
end;

function TFormOrder.EncodingField(aCancellationDoc: boolean): string;
begin
  Result := 'OrderEncoding';
end;

class function TFormOrder.LayoutIdField: string;
begin
  Result := 'OrderLayoutId';
end;

function TFormOrder.GetCustomerLayoutId(const aCustomerRecord: TCustomerRecord): TId;
begin
  Result := aCustomerRecord.OrdersLayoutId;
end;

function TFormOrder.SpecificLineFields: string;
begin
  Result := ', sol.DeliveryDate, COALESCE(sol.DeliveryClosed) as DeliveryClosed';
end;

function TFormOrder.SpecificLineJoin: string;
begin
  Result := 'LEFT JOIN OrdersLines sol ON sol.DocLineId = sdl.Id';
end;

procedure TFormOrder.DisplaySpecificCells(const aQuery: TGQuery; const aRow: integer);

var
  DeliveryDate: TdateTime;

begin
  DeliveryDate := aQuery.FieldByName('DeliveryDate').AsDateTime;
  if DeliveryDate = 0 then
    Grid.Cells[Col_DeliveryDate, aRow] := ''
  else
    Grid.Cells[Col_DeliveryDate, aRow] := DateToStr(DeliveryDate);
  Grid.Cells[Col_DeliveryClosed, aRow] :=
    BoolSql(aQuery.FieldByName('DeliveryClosed').AsBoolean);
end;

//------------------------------------------------------------------------------
// Implémentation of validation for specific column(s)
//------------------------------------------------------------------------------
procedure TFormOrder.SpecificValidate(const aCol, aRow: integer;
  const OldValue: string; var NewValue: string);
var
  vDate : TDateTime;
begin
  if aCol = Col_DeliveryDate then
    begin
    if (Trim(NewValue) <> '') and not TryStrToDate(NewValue, vDate) then
      begin
      Grid.Row := aRow;
      Grid.Col := aCol;
      AbortMessage('InvalidDeliveryDate', [NewValue] );
      end;
    SetModified(Modified or (OldValue <> NewValue));
    end ;
end;

end.
