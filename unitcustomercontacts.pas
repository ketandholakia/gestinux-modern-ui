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
unit UnitCustomerContacts;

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
  DBGrids,
  DBCtrls,
  Buttons,
  Grids,
  GForm,
  GCommon,
  GDbConnection,
  GDbConnectionBase,
  GNavButtons,
  GDbgrid,
  GEditButton,
  GPanel;

type

  { TFormCustomerContacts }

  TFormCustomerContacts = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    PanelHaut: TGPanel;
    QueryContactFunction: TStringField;
    QueryContactId: TLongintField;
    QueryContactTitleId: TLongintField;
    QueryContactTitleName: TStringField;
    QueryCustomerId: TLongintField;
    QueryEmail: TStringField;
    QueryFax: TStringField;
    QueryFirstName: TStringField;
    QueryId: TLongintField;
    QueryLastName: TStringField;
    QueryMainContact: TBooleanField;
    QueryMainContactId: TLongintField;
    QueryMainDeliveryContact: TBooleanField;
    QueryMainDeliveryContactId: TLongintField;
    QueryMiddleName: TStringField;
    QueryMobilePhone: TStringField;
    QueryPhone: TStringField;
    procedure ReturnKey; override;
    procedure FormShow(Sender: TObject);
    procedure GridPrepareCanvas(Sender: TObject; DataCol: integer;
      Column: TColumn; AState: TGridDrawState);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure QueryCalcFields(DataSet: TDataSet);
  private
    CustomerId: TId;
    class function Select(const aCustomerId: TId; var aId: TId): boolean;
  public
    class function Select(const aCustomerId: TId;
      const aEditButton: TGEditButton): boolean;
  end;

var
  FormCustomerContacts: TFormCustomerContacts;

implementation

{$R *.lfm}

uses
  LCLType,
  GTranslations,
  UnitDataModule,
  UnitCustomerContact
  ;

// -----------------------------------------------------------------------------------------
//   Select a contact
// -----------------------------------------------------------------------------------------
class function TFormCustomerContacts.Select(const aCustomerId: TId;
  var aId: TId): boolean;

begin
  if FormCustomerContacts = nil then
    Application.CreateForm(TFormCustomerContacts, FormCustomerContacts);

  FormCustomerContacts.Grid.MultiSelect := False;
  FormCustomerContacts.CustomerId := aCustomerId;
  ReplaceWhereClause(FormCustomerContacts.Query,
    'CC.CustomerId = ' + IdSql(aCustomerId));

  FormCustomerContacts.Grid.OpenQuery;
  if aId > 0 then
    FormCustomerContacts.Query.Locate('Id', aId, []);

  FormCustomerContacts.ModalResult := mrCancel;
  Result := FormCustomerContacts.ShowModal = mrOk;

  if Result then
    aId := FormCustomerContacts.QueryContactId.AsInteger;
end;

//-------------------------------------------------------------------------------------------
//  Selects a contact and returns it's Id in a TGEditButton control
//-------------------------------------------------------------------------------------------
class function TFormCustomerContacts.Select(const aCustomerId: TId;
  const aEditButton: TGEditButton): boolean;

var
  Id: TId;

begin
  Id := aEditButton.Id;
  Result := TFormCustomerContacts.Select(aCustomerId, Id);
  if Result then
    aEditButton.Id := Id;
end;

//-------------------------------------------------------------------------------------------
//  Return Key or DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormCustomerContacts.ReturnKey;
begin
  ModalResult := mrOk;
end;

procedure TFormCustomerContacts.FormShow(Sender: TObject);

begin
  Grid.SetFocus;
end;

// -----------------------------------------------------------------------------------------
//  Specific style for main contacts
// -----------------------------------------------------------------------------------------
procedure TFormCustomerContacts.GridPrepareCanvas(Sender: TObject;
  DataCol: integer; Column: TColumn; AState: TGridDrawState);

begin
  if Query.FieldByName('Id').AsInteger =
    Query.FieldByName('MainContactId').AsInteger then
    Grid.Canvas.Font.Style := Grid.Canvas.Font.Style + [fsBold]
  else
    Grid.Canvas.Font.Style := Grid.Canvas.Font.Style - [fsBold];

  if Query.FieldByName('Id').AsInteger =
    Query.FieldByName('MainDeliveryContactId').AsInteger then
    Grid.Canvas.Font.Style := Grid.Canvas.Font.Style + [fsItalic]
  else
    Grid.Canvas.Font.Style := Grid.Canvas.Font.Style - [fsItalic];
end;

//----------------------------------------------------------------------------
// Add a contact
//----------------------------------------------------------------------------
procedure TFormCustomerContacts.NavButtonsClickAdd(Sender: TObject);

begin
  TFormCustomerContact.Launch(CustomerId, 0);
  Grid.OpenQuery;
end;

//----------------------------------------------------------------------------
// Delete a contact
//----------------------------------------------------------------------------
procedure TFormCustomerContacts.NavButtonsClickDelete(Sender: TObject);

var
  MainContactId, MainDeliveryContactId: TId;

begin
  MainContactId := Query.FieldByName('MainContactId').AsInteger;
  MainDeliveryContactId := Query.FieldByName('MainDeliveryContactId').AsInteger;
  DeleteContact(Self, Query.FieldByName('CustomerId').AsInteger,
    Query.FieldByName('Id').AsInteger, MainContactId, MainDeliveryContactId);
  Grid.OpenQuery;
end;

//----------------------------------------------------------------------------
// Edit a contact
//----------------------------------------------------------------------------
procedure TFormCustomerContacts.NavButtonsClickEdit(Sender: TObject);
begin
  TFormCustomerContact.Launch(CustomerId, Query.FieldByName('Id').AsInteger);
  Grid.OpenQuery;
end;

// -----------------------------------------------------------------------------------------
// Close and return the selected CustomerContact
// -----------------------------------------------------------------------------------------
procedure TFormCustomerContacts.GridDblClick(Sender: TObject);
begin
  ReturnKey;
end;

procedure TFormCustomerContacts.QueryCalcFields(DataSet: TDataSet);
begin
  DataSet.FieldByName('MainContact').Value :=
    DataSet.FieldByName('Id').Value = DataSet.FieldByName('MainContactId').Value;
  DataSet.FieldByName('MainDeliveryContact').Value :=
    DataSet.FieldByName('Id').Value = DataSet.FieldByName('MainDeliveryContactId').Value;
end;

end.
