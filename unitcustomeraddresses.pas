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
unit UnitCustomerAddresses;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  db,
  FileUtil,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  Grids,
  GForm,
  DBGrids,
  DBCtrls,
  Buttons,
  Gcommon,
  GDbConnection,
  GDbGrid,
  GNavButtons,
  GEditButton,
  GPanel ;

type

  { TFormCustomerAddresses }

  TFormCustomerAddresses = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Grid: TGDBGrid;
    PanelHaut: TGPanel;
    Query: TGQuery;
    QueryAddress1: TStringField;
    QueryAddress2: TStringField;
    QueryAreaId: TLongintField;
    QueryAreaName: TStringField;
    QueryCity: TStringField;
    QueryCountryId: TLongintField;
    QueryCountryName: TStringField;
    QueryCustomerId: TLongintField;
    QueryId: TLongintField;
    QueryMainAddress: TBooleanField;
    QueryMainAddressId: TLongintField;
    QueryMainDeliveryAddress: TBooleanField;
    QueryMainDeliveryAddressId: TLongintField;
    QueryPostCode: TStringField;
    procedure FormShow(Sender: TObject);
    procedure GridPrepareCanvas(sender: TObject; DataCol: Integer;
      Column: TColumn; AState: TGridDrawState);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure ReturnKey; override;
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure QueryCalcFields(DataSet: TDataSet);
  private
    CustomerId : TId;
  public
    class function Select(const aCustomerId: TId; var aId: TId): boolean; overload;
    class function Select(const aCustomerId: TId; var aEditButton: TGEditButton): boolean;
  end;

var
  FormCustomerAddresses: TFormCustomerAddresses;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  GDbConnectionBase,
  UnitDataModule,
  UnitCustomerAddress;

// -----------------------------------------------------------------------------------------
//   Select an address
// -----------------------------------------------------------------------------------------
class function TFormCustomerAddresses.Select ( const aCustomerId : TId; var aId : TId ) : boolean ;

begin
  if FormCustomerAddresses = nil then
    Application.CreateForm(TFormCustomerAddresses, FormCustomerAddresses);

  FormCustomerAddresses.Grid.Multiselect := false;
  FormCustomerAddresses.CustomerId := aCustomerId ;
  ReplaceWhereClause ( FormCustomerAddresses.Query, 'CA.CustomerId = '+IdSql(aCustomerId)+' AND '+
                                                    'CN.UserLanguage='+StringSql(GetCurrentLanguage) );
  FormCustomerAddresses.Grid.OpenQuery;
  if aId > 0 then
    FormCustomerAddresses.Query.Locate('Id', aId, [] );

  FormCustomerAddresses.ModalResult := mrCancel ;
  Result := FormCustomerAddresses.ShowModal = mrOk ;

  if Result then
    aId := FormCustomerAddresses.QueryId.AsInteger ;
end;

class function TFormCustomerAddresses.Select(const aCustomerId: TId;
  var aEditButton: TGEditButton): boolean;

var
  Id : TId ;

begin
  Id := aEditButton.Id ;
  result := TFormCustomerAddresses.Select(aCustomerId, Id);
  if result then
    aEditButton.Id := Id ;
end;

// -----------------------------------------------------------------------------------------
//  Specific style for main addresses
// -----------------------------------------------------------------------------------------
procedure TFormCustomerAddresses.GridPrepareCanvas(sender: TObject;
  DataCol: Integer; Column: TColumn; AState: TGridDrawState);

begin
  if Query.FieldByName('Id').AsInteger = Query.FieldByName('MainAddressId').AsInteger then
    Grid.Canvas.Font.Style := Grid.Canvas.Font.Style + [fsBold]
  else
    Grid.Canvas.Font.Style := Grid.Canvas.Font.Style - [fsBold];

  if Query.FieldByName('Id').AsInteger = Query.FieldByName('MainDeliveryAddressId').AsInteger then
    Grid.Canvas.Font.Style := Grid.Canvas.Font.Style + [fsItalic]
  else
    Grid.Canvas.Font.Style := Grid.Canvas.Font.Style - [fsItalic];
end;

procedure TFormCustomerAddresses.FormShow(Sender: TObject);
begin
    Grid.SetFocus ;
end;

//----------------------------------------------------------------------------
// Add an address
//----------------------------------------------------------------------------
procedure TFormCustomerAddresses.NavButtonsClickAdd(Sender: TObject);
begin
  TFormCustomerAddress.Launch (CustomerId, 0);
  Grid.OpenQuery ;
end;

// -----------------------------------------------------------------------------------------
// Close and return the selected CustomerAddress
// -----------------------------------------------------------------------------------------
procedure TFormCustomerAddresses.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//----------------------------------------------------------------------------
// When RETURN, close to accept selection
//----------------------------------------------------------------------------
procedure TFormCustomerAddresses.ReturnKey;

begin
  ModalResult := mrOk ;
end;

//----------------------------------------------------------------------------
// Delete an address
//----------------------------------------------------------------------------
procedure TFormCustomerAddresses.NavButtonsClickDelete(Sender: TObject);

var
  MainAddressId,  MainDeliveryAddressId : TId ;

begin
  MainAddressId := Query.FieldByName('MainAddressId').AsInteger;
  MainDeliveryAddressId := Query.FieldByName('MainDeliveryAddressId').AsInteger ;
  DeleteAddress ( Self, Query.FieldByName('CustomerId').AsInteger, Query.FieldByName('Id').AsInteger, MainAddressId,  MainDeliveryAddressId );
  Grid.OpenQuery ;
end;

//----------------------------------------------------------------------------
// Edit an address
//----------------------------------------------------------------------------
procedure TFormCustomerAddresses.NavButtonsClickEdit(Sender: TObject);

begin
  TFormCustomerAddress.Launch (CustomerId, Query.FieldByName('Id').AsInteger );
  Grid.OpenQuery ;
end;

procedure TFormCustomerAddresses.QueryCalcFields(DataSet: TDataSet);
begin
  DataSet.FieldByName('MainAddress').Value := DataSet.FieldByName('Id').Value=DataSet.FieldByName('MainAddressId').Value;
  DataSet.FieldByName('MainDeliveryAddress').Value := DataSet.FieldByName('Id').Value=DataSet.FieldByName('MainDeliveryAddressId').Value;
end;

end.
