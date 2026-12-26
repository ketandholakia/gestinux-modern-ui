//**********************************************************//
//    Copyright (c) 2010-2022 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

unit UnitUnits;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DB, FileUtil, LResources, Forms, Controls, Graphics,
  Dialogs, ExtCtrls, Buttons, DBCtrls, gnavbuttons, gdbgrid,
  gdbconnection, gcommon, gedit, GEditButton, GForm, GPanel,
  UnitUnitsBase;

type

  { TFormUnits }

  TFormUnits = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    Panel1: TGPanel;
    QueryCode: TStringField;
    QueryId: TLongintField;
    QueryPlural: TStringField;
    QuerySingular: TStringField;
    procedure ReturnKey; override;
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
  public
    SelectMode: boolean;
    class function Launch(const aSelectMode: boolean = False): boolean;
    class function Select(const aPlural: boolean; var aId: TId;
      out aText: string): boolean; overload;
    class function Select(const aEdit: TGEditButton): boolean; overload;
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
  end;

var
  FormUnits: TFormUnits;

implementation

{$R *.lfm}

uses gtranslations, Unitdatamodule, UnitUnit, UnitImport, lcltype;

// -----------------------------------------------------------------------------------------
//  When a Key is pressed
// -----------------------------------------------------------------------------------------
procedure TFormUnits.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormUnits.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Add a record
//-------------------------------------------------------------------------------------------
procedure TFormUnits.NavButtonsClickAdd(Sender: TObject);

begin
  Grid.OpenQuery(TFormUnit.Launch(0));
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormUnits.NavButtonsClickDelete(Sender: TObject);

begin
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM SalesDocsLines WHERE UnitId = ' +
    Query.Fields[0].AsString) then
    AbortMessage('UnitReferencedInSalesDocLine', [], '');

  if ConfirmationMessage('ConfirmDeleteUnit', []) = mrYes then
  begin
    DataModule1.Db.ExecSql('DELETE From Units WHERE Id = ' + Query.Fields[0].AsString);
    DataModule1.Db.Commit;
    Grid.OpenQuery;
  end;
end;

//-------------------------------------------------------------------------------------------
//  Edit the record
//-------------------------------------------------------------------------------------------
procedure TFormUnits.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormUnit.Launch(Query.Fields[0].AsInteger));
end;

//-------------------------------------------------------------------------------------------
//  DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormUnits.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//-------------------------------------------------------------------------------------------
//  To show the form
//-------------------------------------------------------------------------------------------
class function TFormUnits.Launch(const aSelectMode: boolean = False): boolean;

begin
  if FormUnits = nil then
    Application.CreateForm(TFormUnits, FormUnits);

  FormUnits.SelectMode := aSelectMode;
  FormUnits.Grid.OpenQuery;
  FormUnits.ModalResult := mrCancel;
  Result := FormUnits.ShowModal = mrOk;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormUnits.Select(const aPlural: boolean; var aId: TId;
  out aText: string): boolean;

begin
  if FormUnits = nil then
    Application.CreateForm(TFormUnits, FormUnits);
  FormUnits.Grid.MultiSelect := False;
  FormUnits.SelectMode := True;
  FormUnits.Grid.OpenQuery;
  if aId > 0 then
    FormUnits.Query.Locate('Id', aId, []);
  FormUnits.ModalResult := mrCancel;
  Result := FormUnits.ShowModal = mrOk;
  if Result then
  begin
    aId := FormUnits.QueryId.AsInteger;
    if aPlural then
      aText := FormUnits.QueryPlural.AsString
    else
      aText := FormUnits.QuerySingular.AsString;
  end;
end;

class function TFormUnits.Select(const aEdit: TGEditButton): boolean;

var
  Id: TId;
  TheText: string;

begin
  Id := aEdit.Id;
  Result := TFormUnits.Select(False, Id, TheText);
  if Result then
  begin
    aEdit.Id := Id;
    aEdit.Text := TheText;
  end;
end;

//------------------------------------------------------------------------
//  Call to import
//------------------------------------------------------------------------
class function TFormUnits.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitUnitsBase.ImportDefinition, aParamFileName);
end;


end.
