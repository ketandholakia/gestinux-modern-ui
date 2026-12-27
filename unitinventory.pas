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

unit UnitInventory;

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
  ComCtrls,
  Buttons,
  GCommon,
  GForm,
  GPanel,
  GFileEdit,
  GDateTimeEdit,
  GEdit,
  GSpinEdit,
  GCheckBox,
  GButton,
  GRadioGroup,
  GEditButton,
  UnitMenu;

type

  { TFormInventory }

  TFormInventory = class(TGForm)
    EditProductCode: TGEdit;
    EditQtyChecked: TGSpinEdit;
    BtnOk: TGButton;
    EditWarehouse: TGEditButton;
    EditRestart: TGCheckBox;
    PanelBas: TGPanel;
    StatusBar: TStatusBar;
    procedure BtnOkClick(Sender: TObject);
    procedure EditProductCodeChange(Sender: TObject);
    procedure EditRestartChange(Sender: TObject);
    procedure EditWarehouseButtonClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    class function Launch: word;
  private
    procedure Check(out aProductId, aProductStockId: TId; out aQty: integer);
    procedure Save(const aProductId, aProductStockId: TId; const aQty: integer);
  public
    procedure Translate; override;
  end;

var
  FormInventory: TFormInventory;

implementation

uses
  UnitDataModule,
  GTranslationsBase,
  GDbConnection,
  GDbConnectionBase,
  UnitWarehouses,
  UnitCompanyBase;

{$R *.lfm}

var
  EntryMode: word;
  ProductCodeLength: word;

class function TFormInventory.Launch: word;
begin
  if not Assigned(FormInventory) then
    Application.CreateForm(TFormInventory, FormInventory);
  FormInventory.ActiveControl := FormInventory.EditWarehouse;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormInventory)
  else
    FormInventory.ShowModal;
  Result := mrOk;
end;

procedure TFormInventory.Check(out aProductId, aProductStockId: TId;
  out aQty: integer);
var
  Query: TGQuery;
begin
  ModalResult := mrNone;
  // check product and existing stock
  if EditWarehouse.Id = 0 then
    AbortMessage('WareHouseRequired', []);
  if EditProductCode.Text = '' then
    AbortMessage('ProductCodeRequired', []);
  Query := TGQuery.Create(DataModule1.Db,//-
    'SELECT p.stockmanaged, p.id AS productid,             ' + //-
    '       ps.id AS productstockid, ps.qty_checked        ' + //-
    'FROM Products p                                       ' + //-
    'LEFT JOIN ProductsStocks ps                           ' + //-
    '  ON ps.productId = p.id                              ' + //-
    ' AND ps.warehouseid = ' + IdSql(EditWarehouse.Id) + ' ' + //-
    'WHERE p.code = ' + StringSql(Trim(EditProductCode.Text)));
  try
    if Query.EOF then
      AbortMessage('UnknownProductCode', []);
    if Query.RecordCount > 1 then
      AbortMessage('DuplicatedProductCode', []);
    if Query.Fields[0].AsInteger = 0 then
      AbortMessage('StockNotManaged', []);
    aProductId := Query.Fields[1].AsInteger;
    aProductStockId := Query.Fields[2].AsInteger;
    aQty := Query.Fields[3].AsInteger;
  finally
    Query.Free;
  end;
end;

procedure TFormInventory.Save(const aProductId, aProductStockId : TId;
  const aQty: integer);
begin
  try
    if aProductStockId = 0 then
      Datamodule1.Db.InsertSql( 'ProductsStocks', //-
        'ProductId,WarehouseId,Qty_checked,Date_checked,' +
        'Qty_delivered,Qty_ordered,Qty_quoted',
        IdSql(aProductId) + ',' + IdSql(EditWarehouse.Id) + ',' +
        IntToStr(aQty) + ', NOW(), 0,0,0')
    else
      Datamodule1.Db.ExecSql( //-
         'UPDATE ProductsStocks                         ' + //-
        '   SET Qty_checked = ' + IntToStr(aQty) + ',   ' + //-
        '       Date_checked = ' + DateTimeSql(Now) + ',' + //-
        '       Qty_quoted = 0,                         ' + //-
        '       Qty_ordered = 0,                        ' + //-
        '       Qty_delivered = 0                       ' + //-
        'WHERE Id = ' + IdSql(aProductStockId) + ';     ');
    Datamodule1.Db.Commit;
    StatusBar.SimpleText := TranslateMessage( ClassName, 'StatusBarText', [EditProductCode.Text,aQty] );
    EditProductCode.Clear;
    EditRestart.Clear;
    EditQtyChecked.Clear;
    EditProductCode.SetFocus;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;

procedure TFormInventory.Translate;
begin
  inherited Translate;
  if EntryMode = StockEntryModeScanAll then
    Caption := TranslateMessage(ClassName, 'StockEntryModeScanAll', [])
  else
    Caption := TranslateMessage(ClassName, 'StockEntryModeQuantity', []);
  EditProductCode.Hint := TranslateMessage(ClassName, 'EditProductCode.HintWithLength',
    [ProductCodeLength]);
end;

procedure TFormInventory.EditProductCodeChange(Sender: TObject);
var
  ProductId, ProductStockId: TId;
  Qty_actuelle: integer;
begin
  if Length(Trim(EditProductCode.Text)) = ProductCodeLength then
  begin
    if EntryMode = StockEntryModeScanAll then
    begin
      Check(ProductId, ProductStockId, Qty_actuelle);
      if EditRestart.Checked then
        Qty_actuelle := 0
      else
        Qty_actuelle := Qty_actuelle + 1;
      Save(ProductId, ProductStockId, Qty_actuelle);
    end
    else
      EditQtyChecked.SetFocus;
  end;
end;

procedure TFormInventory.EditRestartChange(Sender: TObject);
begin
  EditProductCode.SetFocus;
end;

procedure TFormInventory.EditWarehouseButtonClick(Sender: TObject);
var
  Id: integer;
begin
  Id := EditWarehouse.Id;
  if TFormWarehouses.Select(EditWarehouse, Id) then
  begin
    EditWarehouse.Id := Id;
    EditProductCode.SetFocus;
  end;
end;

procedure TFormInventory.BtnOkClick(Sender: TObject);
var
  ProductId, ProductStockId: TId;
  Qty_ignoree: integer;
begin
  Check(ProductId, ProductStockId, Qty_ignoree);
  Save(ProductId, ProductStockId, EditQtyChecked.Value);
end;

procedure TFormInventory.FormShow(Sender: TObject);
var
  Query: TGQuery;
begin
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT StockEntryMode, ProductCodeLength FROM Company');
  try
    EntryMode := Query.FieldByName('StockEntryMode').AsInteger;
    ProductCodeLength := Query.FieldByName('ProductCodeLength').AsInteger;
    EditProductCode.Hint := TranslateMessage(ClassName,
      'EditProductCode.HintWithLength', [ProductCodeLength]);
  finally
    Query.Free;
  end;
  if EntryMode = StockEntryModeScanAll then
  begin
    // barcode entry without quantity
    EditProductCode.MaxLength := ProductCodeLength;
    EditQtyChecked.Visible := False;
    EditRestart.Visible := True;
    PanelBas.Visible := False;
  end
  else
  begin
    // barcode or keyboard entry, quantity entry and OK button
    EditProductCode.MaxLength := DataModule1.TableProductsCode.Size;
    EditQtyChecked.Visible := True;
    EditRestart.Visible := False;
    PanelBas.Visible := True;
  end;
  Translate;
end;

end.
