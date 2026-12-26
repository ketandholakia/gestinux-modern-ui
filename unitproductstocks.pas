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

unit UnitProductStocks;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  FileUtil,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  Buttons,
  DBCtrls,
  DBGrids,
  GCommon,
  GNavbuttons,
  GDbGrid,
  GDbConnection,
  GDbConnectionBase,
  GEdit,
  GEditButton,
  GForm;

type

  { TFormProductStocks }

  TFormProductStocks = class(TGForm)
    Datasource: TDatasource;
    Query: TGQuery;
    Grid: TGDBGrid;
    QueryId: TLongintField;
    QueryLargeintField0: TLargeintField;
    QueryName: TStringField;
    QueryPlural: TStringField;
    Queryqty_available: TLargeintField;
    Queryqty_checked: TLargeintField;
    Queryqty_delivered: TLargeintField;
    Queryqty_ordered: TLargeintField;
    Queryqty_remaining: TLargeintField;
    QuerySingular: TStringField;
    procedure ReturnKey; override;
    procedure FormShow(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
  public
    SelectMode: boolean;
    ProductId: TId;
    class function Select(const aProductId: TId; var aWarehouseId: TId): boolean;
  end;

var
  FormProductStocks: TFormProductStocks;

implementation

{$R *.lfm}

uses gtranslations, Unitdatamodule, lcltype;

// -----------------------------------------------------------------------------------------
//  When a Key is pressed
// -----------------------------------------------------------------------------------------
procedure TFormProductStocks.ReturnKey;

begin
ModalResult := mrOk
end;

procedure TFormProductStocks.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormProductStocks.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormProductStocks.Select(const aProductId : TId; var aWarehouseId: TId): boolean;

begin
  if FormProductStocks = nil then
    Application.CreateForm(TFormProductStocks, FormProductStocks);
  FormProductStocks.Grid.MultiSelect := False;
  FormProductStocks.SelectMode := True;
  FormProductStocks.Query.Close;
  FormProductStocks.Query.Sql.Text :=
     'SELECT 0, wh.Id, wh.Name,                                                                                       ' +//-
     '  ROUND((COALESCE(ps.qty_checked,0))*1000/p.coeffstocksales) as qty_checked,                                    ' +//-
     '  ROUND((COALESCE(ps.qty_ordered,0))*1000/p.coeffstocksales) as qty_ordered,                                    ' +//-
     '  ROUND((COALESCE(ps.qty_checked,0)-COALESCE(ps.qty_ordered,0))*1000/p.coeffstocksales) as qty_available,       ' +//-
     '  ROUND((COALESCE(ps.qty_delivered,0))*1000/p.coeffstocksales) as qty_delivered,                                ' +//-
     '  ROUND((COALESCE(ps.qty_checked,0)-COALESCE(ps.qty_delivered,0))*1000/p.coeffstocksales) as qty_remaining,     ' +//-
     '  u.Singular, u.Plural                                                                                          ' +//-
     'FROM productsstocks ps                                                                                          ' +//-
     'JOIN warehouses wh ON wh.Id = ps.WarehouseId                                                                    ' +//-
     'JOIN products p ON p.id = ps.productid                                                                          ' +//-
     'JOIN units u ON u.id = p.SalesUnitId                                                                            ' +//-
     'WHERE ProductId = '+IdSql(aProductId)+'                                                                         ' +//-
     '  AND ps.qty_checked IS NOT NULL                                                                                ' +//-
     'UNION                                                                                                           ' +//-
     'SELECT 1, 0, '''',                                                                                              ' +//-
     '  SUM(ROUND((COALESCE(ps.qty_checked,0))*1000/p.coeffstocksales)) as qty_checked,                               ' +//-
     '  SUM(ROUND((COALESCE(ps.qty_ordered,0))*1000/p.coeffstocksales)) as qty_ordered,                               ' +//-
     '  SUM(ROUND((COALESCE(ps.qty_checked,0)-COALESCE(ps.qty_ordered,0))*1000/p.coeffstocksales)) as qty_available,  ' +//-
     '  SUM(ROUND((COALESCE(ps.qty_delivered,0))*1000/p.coeffstocksales)) as qty_delivered,                           ' +//-
     '  SUM(ROUND((COALESCE(ps.qty_checked,0)-COALESCE(ps.qty_delivered,0))*1000/p.coeffstocksales)) as qty_remaining,' +//-
     '  u.Singular, u.Plural                                                                                          ' +//-
     'FROM productsstocks ps                                                                                          ' +//-
     'JOIN products p ON p.id = ps.productid                                                                          ' +//-
     'JOIN units u ON u.id = p.SalesUnitId                                                                            ' +//-
     'WHERE ProductId = '+IdSql(aProductId)+'                                                                         ' +//-
     '  AND ps.qty_checked IS NOT NULL                                                                                ' +//-
     'ORDER BY 1, 3                                                                                                   ';
  FormProductStocks.Grid.OpenQuery(aWarehouseId);
  FormProductStocks.ModalResult := mrCancel;
  Result := FormProductStocks.ShowModal = mrOk;
  if Result then
    aWarehouseId := FormProductStocks.QueryId.AsInteger;
end;

end.
