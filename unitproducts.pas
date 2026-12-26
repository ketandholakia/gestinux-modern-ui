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
unit UnitProducts;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes, SysUtils, DB, Fileutil, Lresources, Forms, Controls, Graphics,
  Dialogs,
  ExtCtrls,
  DBCtrls,
  Buttons,
  GDbgrid,
  GDbconnection,
  GDbconnectionBase,
  GNavbuttons,
  GForm,
  GCommon,
  UnitImport,
  UnitImportCommon,
  GPanel, gbutton, DBGrids;

type
  TProductRecord = record
    Id: TId;
    Name: string;
    GroupId: integer;
    GroupName: string;
    PublicDescription: string;
    InternalNotes: string;
    SalesUnitId: TId;
    SalesUnitSingular: string;
    SalesUnitPlural: string;
    StockManaged:boolean;
  end;


type
  { TFormProducts }
  TFormProducts = class(TGForm)
    Datasource: TDatasource;
    btnUpdateStock: TGButton;
    pnl_nav: TGPanel;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    PanelTop: TGPanel;
    QueryCode: TStringField;
    QueryGroupId: TLongintField;
    QueryGroupName: TStringField;
    QueryId: TLongintField;
    QueryInternalNotes: TMemoField;
    QueryName: TStringField;
    QueryPublicDescription: TMemoField;
    QuerySalesUnitId: TLongintField;
    QuerySalesUnitPlural: TStringField;
    QuerySalesUnitSingular: TStringField;
    QueryStockmanaged: TSmallintField;
    QueryUpdateDate: TDateTimeField;
    procedure Btndeleteclick(Sender: TObject);
    procedure Btneditclick(Sender: TObject);
    procedure BtnNewClick(Sender: TObject);
    procedure btnUpdateStockClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Griddblclick(Sender: TObject);
    procedure ReturnKey; override;
  public
    SelectMode: boolean;
    class procedure Launch;
    class function Select(const aId: integer; out aProductRecord: TProductRecord;
      const aFilter: string = ''): boolean;
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
  end;

var
  FormProducts: TFormProducts;

implementation

{$R *.lfm}

uses
  LCLType,
  gtranslations,
  UnitDataModule,
  UnitProduct,
  UnitTaxes,
  UnitProductsBase;

//-------------------------------------------------------------------------------------------
//  Return Key or DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormProducts.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    BtnEditClick(nil);
end;

procedure TFormProducts.BtnNewClick(Sender: TObject);

begin
  TFormProduct.Launch(0);
  Grid.OpenQuery;
end;

procedure TFormProducts.btnUpdateStockClick(Sender: TObject);
var
  PsQuery : TGQuery;
  FieldName : string;
begin
  if ConfirmationMessage('ConfirmStockUpdate', [] ) <> mrYes then
    exit;
  // initialization
  DataModule1.Db.ExecSql( 'UPDATE productsstocks      ' + //-
                          'SET qty_quoted = NULL,     ' + //-
                          '    qty_ordered = NULL,    ' + //-
                          '    qty_delivered = NULL   ' );
  // for each productid, warehouseid, doctype
  // and sales documents validated after the date of stock inventory
  // sum the quantities converted to stock unit
  PsQuery := TGQuery.Create( datamodule1.Db,
            'SELECT ps.id, sd.doctype,                                ' + //-
            '       ROUND(SUM((sdl.quantity*1000)/p.coeffstocksales)) ' + //-
            'FROM salesdocsLines sdl                                  ' + //-
            'JOIN salesdocs sd ON sd.id = sdl.docid                   ' + //-
            'JOIN products p ON p.Id = sdl.productid                  ' + //-
            'JOIN productsstocks ps                                   ' + //-
            '       ON ps.productid = sdl.productid                   ' + //-
            '      AND ps.warehouseid = sdl.warehouseid               ' + //-
            'WHERE sdl.productid IS NOT NULL                          ' + //-
            '  AND sdl.warehouseid IS NOT NULL                        ' + //-
            '  AND p.stockManaged = 1                                 ' + //-
            '  AND sd.doctype in (1,2,3)                              ' + //-
            '  AND sd.validated = 1                                   ' + //-
            '  AND sd.updatedate > ps.date_checked                    ' + //-
            'GROUP BY sd.doctype, ps.id                               ' );
  try
    while not psQuery.Eof do
      begin
      if not PsQuery.Fields[2].IsNull then
        begin
        case PsQuery.Fields[1].AsInteger of
          1 : FieldName := 'qty_quoted';
          2 : FieldName := 'qty_ordered';
          3 : FieldName := 'qty_delivered';
          else AbortMessage('InvalidDocType', [PsQuery.Fields[1].AsInteger] );
        end;
        DataModule1.Db.ExecSql( 'UPDATE productsstocks                         ' + //-
                                'SET '+FieldName+'='+ PsQuery.Fields[2].AsString + //-
                                ' WHERE Id = '+IdSql(PsQuery.Fields[0].AsInteger) );
        end;
      PsQuery.Next;
      end;
  finally
    PsQuery.Free;
  end;
  DataModule1.Db.Commit;
  InformationMessage ( 'StockUpdated', [] );
end;

procedure TFormProducts.FormShow(Sender: TObject);

begin
  Grid.SetFocus;
end;

procedure TFormProducts.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//---------------------------------------------------------------------------
//  Edit current record
//---------------------------------------------------------------------------
procedure TFormProducts.BtnEditClick(Sender: TObject);

begin
  TFormProduct.Launch(Query.FieldByName('Id').AsInteger);
  Grid.OpenQuery;
end;

//---------------------------------------------------------------------------
//  Delete current record
//---------------------------------------------------------------------------
procedure TFormProducts.BtnDeleteClick(Sender: TObject);

begin
  // Check no invoice for this Product
  if Datamodule1.Db.ExistingQuery( //-
      'SELECT 1 FROM SalesDocsLines ' + //-
      'WHERE ProductId =' + Query.FieldByName('Id').AsString) then
    AbortMessage('ProductInvoiced', []);

  if ConfirmationMessage('ConfirmDeleteProduct', []) <> mrYes then
    abort;

  Datamodule1.Db.ExecSql('DELETE FROM Products WHERE Id = ' +
    Query.FieldByName('Id').AsString);
  Datamodule1.Db.Commit;
  Grid.OpenQuery;
end;



//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure TFormProducts.Launch;

begin
  if FormProducts = nil then
    Application.CreateForm(TFormProducts, FormProducts);

  FormProducts.SelectMode := False;
  FormProducts.NavButtons.BtnSelect := False;
  FormProducts.Grid.OpenQuery;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormProducts)
  else
    FormProducts.ShowModal;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormProducts.Select(const aId: integer;
  out aProductRecord: TProductRecord; const aFilter: string = ''): boolean;

var
  R: word;

begin
  if FormProducts = nil then
    Application.CreateForm(TFormProducts, FormProducts);

  FormProducts.Grid.MultiSelect := False;
  FormProducts.SelectMode := True;
  FormProducts.NavButtons.BtnSelect := True;
  FormProducts.NavButtons.BtnNone := False;
  ReplaceWhereClause(FormProducts.Query, aFilter);

  FormProducts.Grid.OpenQuery;
  if aId > 0 then
    FormProducts.Query.Locate('Id', aId, []);

  FormProducts.ModalResult := mrCancel;
  R := FormProducts.ShowModal;

  Result := R = mrOk;

  if R = mrOk then
  begin
    aProductRecord.Id := FormProducts.QueryId.AsInteger;
    aProductRecord.Name := FormProducts.QueryName.AsString;
    aProductRecord.PublicDescription := FormProducts.QueryPublicDescription.AsString;
    aProductRecord.InternalNotes := FormProducts.QueryInternalNotes.AsString;
    aProductRecord.GroupId := FormProducts.QueryGroupId.AsInteger;
    aProductRecord.GroupName := FormProducts.QueryGroupName.AsString;
    aProductRecord.StockManaged := FormProducts.QueryStockManaged.AsInteger = 1;
    aProductRecord.SalesUnitId := FormProducts.QuerySalesUnitId.AsInteger;
    aProductRecord.SalesUnitSingular := FormProducts.QuerySalesUnitSingular.AsString;
    aProductRecord.SalesUnitPlural := FormProducts.QuerySalesUnitPlural.AsString;
  end;

end;

//------------------------------------------------------------------------
//  Import Products
//------------------------------------------------------------------------
class function TFormProducts.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := False;
  TFormImport.Launch(aChained, @UnitProductsBase.ImportDefinition, aParamFileName);
end;

end.




