//**********************************************************//
//    Copyright (c) 2010-2024 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitProductStock;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes,
  SysUtils,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ComCtrls,
  Buttons,
  GCommon,
  GForm,
  GEdit,
  GPanel,
  GButton,
  GDateEdit,
  GDateTimeEdit;

type

  { TFormProductStock }

  TFormProductStock = class(TGForm)
    EditProductName: TGEdit;
    EditQty_checked: TGEdit;
    EditQty_ordered: TGEdit;
    EditQty_delivered: TGEdit;
    EditQty_quoted: TGEdit;
    EditQty_remaining: TGEdit;
    EditWarehouseName: TGEdit;
    EntryPanel: TGEntryPanel;
    BtnSave: TGButton;
    EditDate_checked: TGDateTimeEdit;
    PanelBottom: TGPanel;
    procedure EditChange(Sender: TObject);
    procedure BtnSaveClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    class procedure Launch(const aProductStockId, aProductId, aWarehouseId: TId);
  private
    Modified: boolean;
    FProductId: TId;
    FWarehouseId: TId;
    procedure Display(const aProductStockId, aProductId, aWarehouseId: TId);
    procedure SetModified(const State: boolean);
    procedure UpdateStock;
  public

  end;

var
  FormProductStock: TFormProductStock;

implementation

uses
  GDbconnection,
  GDbconnectionBase,
  UnitDatamodule;

{$R *.lfm}


class procedure TFormProductStock.Launch(
  const aProductStockId, aProductId, aWarehouseId: TId);

begin
  if not Assigned(FormProductStock) then
    Application.CreateForm(TFormProductStock, FormProductStock);
  FormProductStock.Display(aProductStockId, aProductId, aWarehouseId);
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormProductStock)
  else
    FormProductStock.ShowModal;
end;

procedure TFormProductStock.UpdateStock;
var
  PsQuery: TGQuery;
  FieldName: string;
begin
  // initialize
  DataModule1.Db.ExecSql('UPDATE productsstocks                             ' + //-
    '  SET qty_quoted = 0,                             ' + //-
    '      qty_ordered = 0,                            ' + //-
    '      qty_delivered = 0                           ' + //-
    '  WHERE ProductId = ' + IdSql(FProductId) + '       ' + //-
    '    AND Warehouseid = ' + IdSql(FWarehouseId));

  // for the ProductId and WarehouseId, for each doctype
  // and sales documents validated after the date of stock inventory
  // sum the quantities converted to stock unit
  PsQuery := TGQuery.Create(datamodule1.Db,
    'SELECT ps.id, sd.doctype,                                ' + //-
    '       ROUND(SUM((sdl.quantity*1000)/p.coeffstocksales)) ' + //-
    'FROM salesdocsLines sdl                                  ' + //-
    'JOIN salesdocs sd ON sd.id = sdl.docid                   ' + //-
    'JOIN products p ON p.Id = sdl.productid                  ' + //-
    'JOIN productsstocks ps                                   ' + //-
    '       ON ps.productid = sdl.productid                   ' + //-
    '      AND ps.warehouseid = sdl.warehouseid               ' + //-
    'WHERE sdl.productid = ' + IdSql(FProductId) + '          ' + //-
    '  AND sdl.warehouseid = ' + IdSql(FWarehouseId) + '      ' + //-
    '  AND p.stockManaged = 1                                 ' + //-
    '  AND sd.doctype in (1,2,3)                              ' + //-
    '  AND sd.validated = 1                                   ' + //-
    '  AND sd.updatedate > ps.date_checked                    ' + //-
    'GROUP BY sd.doctype, ps.id                               ');
  try
    while not psQuery.EOF do
    begin
      if not PsQuery.Fields[2].IsNull then
      begin
        case PsQuery.Fields[1].AsInteger of
          1: FieldName := 'qty_quoted';
          2: FieldName := 'qty_ordered';
          3: FieldName := 'qty_delivered';
          else
            AbortMessage('InvalidDocType', [PsQuery.Fields[1].AsInteger]);
        end;
        DataModule1.Db.ExecSql('UPDATE productsstocks                         ' + //-
          'SET ' + FieldName + '=' + PsQuery.Fields[2].AsString + //-
          ' WHERE Id = ' + IdSql(PsQuery.Fields[0].AsInteger));
      end;
      PsQuery.Next;
    end;
  finally
    PsQuery.Free;
  end;
end;

procedure TFormProductStock.BtnSaveClick(Sender: TObject);
var
  Qty: integer;
begin
  ModalResult := mrNone;
  if not TryStrToInt(EditQty_Checked.Text, Qty) or (Qty < 0) then
    AbortMessage('Qty_checkedInvalid', []);
  if EditDate_checked.DateTime > Now then
    AbortMessage('Date_checkedAfterCurrentDate', []);
  if EntryPanel.Id = 0 then
  begin
    EntryPanel.Id := Datamodule1.Db.InsertSql ( 'ProductsStocks',
      'ProductId,WarehouseId,Qty_checked,Qty_delivered,'+
      'Qty_ordered,Qty_quoted,Date_checked',
      IdSql(FProductId) + ',' + IdSql(FWarehouseId) + ',0,0,0,0, NULL' );
  end;
  EntryPanel.SaveToTable;
  UpdateStock;
  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormProductStock.FormShow(Sender: TObject);
begin
  EditQty_checked.SetFocus;
end;

procedure TFormProductStock.EditChange(Sender: TObject);
begin
  SetModified(True);
end;

procedure TFormProductStock.Display(
  const aProductStockId, aProductId, aWarehouseId: TId);
var
  Query: TGQuery;
begin
  EntryPanel.ReadFromQuery(aProductStockId,
    'SELECT                                            ' + //-
    '  p.name as productname,                          ' + //-
    '  wh.name as warehousename,                       ' + //-
    '  ps.qty_checked,                                 ' + //-
    '  ps.date_checked                                 ' + //-
    'FROM ProductsStocks ps                            ' + //-
    'JOIN WareHouses wh ON wh.id = ps.warehouseid      ' + //-
    'JOIN Products p ON p.id = ps.productid            ' + //-
    'WHERE ps.id = ' + IdSql(aProductStockId));
  if aProductStockId = 0 then
  begin
    EditProductName.Text := datamodule1.Db.SelectSql(
      'SELECT p.name FROM Products p WHERE p.id = ' + IdSql(aProductId));
    EditWarehouseName.Text :=
      datamodule1.Db.SelectSql('SELECT w.name FROM Warehouses w WHERE w.id = ' +
      IdSql(aWarehouseId));
  end;
  FProductId := aProductId;
  FWarehouseId := aWarehouseId;
  SetModified(False);
  // display global quantities
  Query := TGQuery.Create(DataModule1.Db, //-
    'SELECT                                          ' + //-
    '  ps.qty_quoted AS qty_quoted,                  ' + //-
    '  ps.qty_ordered AS qty_ordered,                ' + //-
    '  ps.qty_delivered AS qty_delivered,            ' + //-
    '  ps.qty_checked - COALESCE(ps.qty_delivered,0) ' + //-
    '   AS qty_remaining                             ' + //-
    'FROM ProductsStocks ps                          ' + //-
    'WHERE ps.productid = ' + IdSql(aProductStockId));
  try
    EditQty_quoted.Text := Query.FieldByName('qty_quoted').AsString;
    EditQty_ordered.Text := Query.FieldByName('qty_ordered').AsString;
    EditQty_delivered.Text := Query.FieldByName('qty_delivered').AsString;
    EditQty_remaining.Text := Query.FieldByName('qty_remaining').AsString;
  finally
    Query.Free;
  end;
end;

procedure TFormProductStock.SetModified(const State: boolean);
begin
  Modified := State;
  BtnSave.Enabled := Modified;
end;

end.
