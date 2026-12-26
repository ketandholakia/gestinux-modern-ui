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

unit UnitTariffs;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DB, FileUtil, LResources, Forms, Controls, Graphics,
  Dialogs, GCommon, GNavButtons, GDbGrid,
  GDbConnection, GEdit, GEditButton, GForm, GPanel, UnitImportCommon;

type

  { TFormTariffs }

  TFormTariffs = class(TGForm)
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
    class function Launch(const aSelectMode: boolean = False): boolean;
    class function Select(const aEdit: TGEditButton): boolean;
    class procedure Display(const aEdit: TGeditButton; const aId: TId);
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
  end;

var
  FormTariffs: TFormTariffs;

implementation

{$R *.lfm}

uses
  lcltype,
  GTranslations,
  unitdatamodule,
  unittariff,
  unitImport,
  UnitTariffsBase;

// -----------------------------------------------------------------------------------------
//  When Return is pressed
// -----------------------------------------------------------------------------------------
procedure TFormTariffs.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormTariffs.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Add a record
//-------------------------------------------------------------------------------------------
procedure TFormTariffs.NavButtonsClickAdd(Sender: TObject);

begin
  Grid.OpenQuery(TFormTariff.Launch(0));
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormTariffs.NavButtonsClickDelete(Sender: TObject);

begin
  if DataModule1.Db.ExistingQuery( //-
     'SELECT 1 FROM Customers ' + //-
     'WHERE TariffId = ' + QueryId.AsString) then
    AbortMessage('TariffReferencedByCustomer', []);

  if DataModule1.Db.ExistingQuery( //-
      'SELECT 1 FROM SalesDocs ' + //-
      'WHERE TariffId = ' + QueryId.AsString) then
    AbortMessage('TariffReferencedBySalesDoc', []);

  if DataModule1.Db.ExistingQuery( //-
     'SELECT 1 FROM ProductTariffs ' + //-
     'WHERE TariffId = ' + QueryId.AsString) then
    begin
    if ConfirmationMessage('TariffReferencedByProduct', []) = mrNo then
      abort;
    end
  else
    if ConfirmationMessage('ConfirmDeleteTariff', []) = mrNo then
      abort;

  DataModule1.Db.ExecSql( //-
    'DELETE From Tariffs WHERE Id = ' + Query.Fields[0].AsString);
  DataModule1.Db.Commit;
  Grid.OpenQuery;
end;

//-------------------------------------------------------------------------------------------
//  Edit the record
//-------------------------------------------------------------------------------------------
procedure TFormTariffs.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormTariff.Launch(Query.Fields[0].AsInteger));
end;

//-------------------------------------------------------------------------------------------
//  DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormTariffs.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//-------------------------------------------------------------------------------------------
//  To show the form
//-------------------------------------------------------------------------------------------
class function TFormTariffs.Launch(const aSelectMode: boolean = False): boolean;

begin
  if FormTariffs = nil then
    Application.CreateForm(TFormTariffs, FormTariffs);

  FormTariffs.SelectMode := aSelectMode;
  FormTariffs.Grid.OpenQuery;
  FormTariffs.ModalResult := mrCancel;
  Result := FormTariffs.ShowModal = mrOk;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormTariffs.Select(const aEdit: TGEditButton): boolean;

begin
  if FormTariffs = nil then
    Application.CreateForm(TFormTariffs, FormTariffs);
  FormTariffs.Grid.MultiSelect := False;
  FormTariffs.SelectMode := True;
  FormTariffs.Grid.OpenQuery;
  if aEdit.Id > 0 then
    FormTariffs.Query.Locate('Id', aEdit.Id, []);
  FormTariffs.ModalResult := mrCancel;
  Result := FormTariffs.ShowModal = mrOk;
  if Result then
  begin
    aEdit.Id := FormTariffs.QueryId.AsInteger;
    aEdit.Text := FormTariffs.QueryName.AsString;
  end;
end;

//-------------------------------------------------------------------------------------------
//  Display Tariff name in a TGEditButton
//-------------------------------------------------------------------------------------------
class procedure TFormTariffs.Display(const aEdit: TGeditButton; const aId: TId);

var
  LQuery: TGQuery;

begin
  LQuery := TGQuery.Create(DataModule1.Db, //-
    'SELECT Id, Name  ' + //-
    'FROM Tariffs     ' + //-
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
class function TFormTariffs.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitTariffsBase.ImportDefinition, aParamFileName);
end;

end.

