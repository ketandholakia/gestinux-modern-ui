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

unit UnitWarehouses;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes, SysUtils, DB, FileUtil, LResources, Forms, Controls, Graphics,
  Dialogs, ExtCtrls, Buttons, DBCtrls, GCommon, GNavbuttons, gdbgrid,
  gdbconnection, gedit, GEditButton, GForm, GPanel, UnitImportCommon;

type

  { TFormWarehouses }

  TFormWarehouses = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    Panel1: TGPanel;
    QueryId: TLongintField;
    QueryName: TStringField;
    procedure ReturnKey; override;
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
  public
    SelectMode: boolean;
    class procedure Launch;
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
    class function Select(const aEdit: TGEditButton; var aId: TId): boolean; overload;
    class function Select(var aId: TId): boolean; overload;
  end;

var
  FormWarehouses: TFormWarehouses;

implementation

{$R *.lfm}

uses
  lcltype,
  GTranslations,
  Unitdatamodule,
  UnitWarehouse,
  UnitImport,
  UnitWarehousesBase;

// -----------------------------------------------------------------------------------------
//  When a Key is pressed
// -----------------------------------------------------------------------------------------
procedure TFormWarehouses.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormWarehouses.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Add a record
//-------------------------------------------------------------------------------------------
procedure TFormWarehouses.NavButtonsClickAdd(Sender: TObject);

begin
  Grid.OpenQuery(TFormWarehouse.Launch(0));
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormWarehouses.NavButtonsClickDelete(Sender: TObject);

begin
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM ProductsStocks WHERE WarehouseId = ' +
    QueryId.AsString) then
    AbortMessage('WarehouseReferencedByStock', []);

  if ConfirmationMessage('ConfirmDeleteWarehouse', []) = mrYes then
  begin
    DataModule1.Db.ExecSql('DELETE From Warehouses WHERE Id = ' +
      Query.Fields[0].AsString);
    Datamodule1.Db.Commit;
    Grid.OpenQuery;
  end;
end;

//-------------------------------------------------------------------------------------------
//  Edit the record
//-------------------------------------------------------------------------------------------
procedure TFormWarehouses.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormWarehouse.Launch(Query.Fields[0].AsInteger));
end;

//-------------------------------------------------------------------------------------------
//  DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormWarehouses.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//-------------------------------------------------------------------------------------------
//  To show the form
//-------------------------------------------------------------------------------------------
class procedure TFormWarehouses.Launch;

begin
  if FormWarehouses = nil then
    Application.CreateForm(TFormWarehouses, FormWarehouses);

  FormWarehouses.SelectMode := False;
  FormWarehouses.Grid.OpenQuery;
  FormWarehouses.ModalResult := mrCancel;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormWarehouses)
  else
    FormWarehouses.ShowModal;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormWarehouses.Select(var aId: TId): boolean; overload;

begin
  if FormWarehouses = nil then
    Application.CreateForm(TFormWarehouses, FormWarehouses);
  FormWarehouses.Grid.MultiSelect := False;
  FormWarehouses.SelectMode := True;
  FormWarehouses.Grid.OpenQuery;
  if aId > 0 then
    FormWarehouses.Query.Locate('Id', aId, []);
  FormWarehouses.ModalResult := mrCancel;
  Result := FormWarehouses.ShowModal = mrOk;
  if Result then
    aId := FormWarehouses.QueryId.AsInteger;
end;

class function TFormWarehouses.Select(const aEdit: TGEditButton; var aId: TId): boolean; overload;

begin
  Result := Select( aId );
  if Result then
    aEdit.Text := FormWarehouses.QueryName.AsString;
end;

//------------------------------------------------------------------------
//  Call to import
//------------------------------------------------------------------------
class function TFormWarehouses.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitWarehousesBase.ImportDefinition, aParamFileName);
end;

end.
