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

unit UnitPaymentModes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DB, FileUtil, LResources, Forms, Controls, Graphics,
  Dialogs, ExtCtrls, DBCtrls, GCommon, GNavButtons, GDbGrid,
  GDbConnection, GEdit, GEditButton, GForm, UnitImportCommon, GPanel;

type

  { TFormPaymentModes }

  TFormPaymentModes = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    Panel1: TGPanel;
    QueryId: TLongintField;
    QueryInvoiceText: TStringField;
    QueryName: TStringField;
    procedure ReturnKey; override;
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
  public
    SelectMode: boolean;
    class function Launch(const aSelectMode: boolean = False): boolean;
    class function Select(const aEdit: TGEditButton;
      const aAllAllowed: boolean = False): boolean;
    class procedure Display(const aEdit: TGeditButton; const aId: TId);
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
  end;

var
  FormPaymentModes: TFormPaymentModes;

implementation

{$R *.lfm}

uses
  lcltype,
  GTranslations,
  Unitdatamodule,
  UnitPaymentMode,
  UnitImport,
  UnitPaymentModesBase;

// -----------------------------------------------------------------------------------------
//  When a Key is pressed
// -----------------------------------------------------------------------------------------
procedure TFormPaymentModes.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormPaymentModes.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Add a record
//-------------------------------------------------------------------------------------------
procedure TFormPaymentModes.NavButtonsClickAdd(Sender: TObject);

begin
  Grid.OpenQuery(TFormPaymentMode.Launch(0));
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormPaymentModes.NavButtonsClickDelete(Sender: TObject);

begin
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM Customers WHERE PaymentModeId = ' +
    QueryId.AsString) then
    AbortMessage('PaymentModeReferencedByCustomer', []);

  if DataModule1.Db.ExistingQuery( //-
    'SELECT 1 FROM SalesDocs ' + //-
    'WHERE PaymentModeId = ' + QueryId.AsString) then
    AbortMessage('PaymentModeReferencedBySalesDoc', []);

  if ConfirmationMessage('ConfirmDeletePaymentMode', []) <> mrYes then
    exit;

  try
    DataModule1.Db.ExecSql('DELETE From PaymentModesDues WHERE Id = ' +
      QueryId.AsString);
    DataModule1.Db.ExecSql('DELETE From PaymentModes WHERE Id = ' + QueryId.AsString);
    DataModule1.Db.Commit;
  except
    DataModule1.Db.Rollback;
    raise;
  end;

  Grid.OpenQuery;
end;

//-------------------------------------------------------------------------------------------
//  Edit the record
//-------------------------------------------------------------------------------------------
procedure TFormPaymentModes.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormPaymentMode.Launch(Query.Fields[0].AsInteger));
end;

//-------------------------------------------------------------------------------------------
//  DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormPaymentModes.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//-------------------------------------------------------------------------------------------
//  To show the form
//-------------------------------------------------------------------------------------------
class function TFormPaymentModes.Launch(const aSelectMode: boolean = False): boolean;

begin
  if FormPaymentModes = nil then
    Application.CreateForm(TFormPaymentModes, FormPaymentModes);

  FormPaymentModes.SelectMode := aSelectMode;
  FormPaymentModes.NavButtons.BtnSelect := False;
  FormPaymentModes.Grid.OpenQuery;
  FormPaymentModes.ModalResult := mrCancel;
  Result := FormPaymentModes.ShowModal = mrOk;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormPaymentModes.Select(const aEdit: TGEditButton;
  const aAllAllowed: boolean = False): boolean;

var
  M: word;

begin
  if FormPaymentModes = nil then
    Application.CreateForm(TFormPaymentModes, FormPaymentModes);
  FormPaymentModes.Grid.MultiSelect := False;
  FormPaymentModes.SelectMode := True;
  FormPaymentModes.NavButtons.BtnSelect := True;
  FormPaymentModes.NavButtons.BtnNone := aAllAllowed;
  FormPaymentModes.Grid.OpenQuery;
  if aEdit.Id > 0 then
    FormPaymentModes.Query.Locate('Id', aEdit.Id, []);
  M := FormPaymentModes.ShowModal;
  Result := M in [mrOk, mrAll];
  if M = mrOk then
  begin
    aEdit.Id := FormPaymentModes.QueryId.AsInteger;
    aEdit.Text := FormPaymentModes.QueryName.AsString;
  end;
  if M = mrAll then
    aEdit.Clear;
end;

//-------------------------------------------------------------------------------------------
//  Display PaymentMode in a TGEditButton
//-------------------------------------------------------------------------------------------
class procedure TFormPaymentModes.Display(const aEdit: TGeditButton; const aId: TId);

var
  LQuery: TGQuery;

begin
  LQuery := TGQuery.Create(DataModule1.Db, //-
    'SELECT Id, Name   ' + //-
    'FROM PaymentModes ' + //-
    'WHERE Id = ' + IntToStr(aId));
  try
    aEdit.Id := LQuery.Fields[0].AsInteger;
    aEdit.Text := LQuery.Fields[1].AsString;
  finally
    LQuery.Free;
  end;
end;

//------------------------------------------------------------------------
//  Call to import
//------------------------------------------------------------------------
class function TFormPaymentModes.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitPaymentModesBase.ImportDefinition, aParamFileName);
end;

end.
