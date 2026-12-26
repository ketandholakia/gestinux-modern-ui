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

unit UnitTaxes;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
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
  GCommon,
  GNavbuttons,
  GDbconnection,
  GDbgrid,
  GForm,
  GPanel,
  UnitImportCommon;

const
  TaxGroupsLibs: array[1..3] of string = ('Parafiscal1', 'Parafiscal2', 'VAT');

type

  { TFormTaxes }

  TFormTaxes = class(TGForm)
    Datasource: TDatasource;
    DatasourceTaxes: TDatasource;
    NavButtons: TGNavButtons;
    Grid: TGDBGrid;
    Panel1: TGPanel;
    Query: TGQuery;
    QueryCode: TStringField;
    QueryGroupId: TSmallintField;
    QueryId: TLongintField;
    QueryName: TStringField;
    QueryRate: TLongintField;
    QuerySalesAccount: TStringField;
    QuerySalesAccountId: TLongintField;
    QuerySalesDefault: TSmallintField;
    QuerySalesPaidAccount: TStringField;
    QuerySalesPaidAccountId: TLongintField;
    procedure ReturnKey; override;
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure QueryGroupIdGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
    procedure QueryRateGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
  public
    SelectMode: boolean;
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
    class procedure Launch;
    class function Select(var aId: TId; out aCode, aName: string;
      out aRate: integer; out aAccountId: TId; const aFilter: string = '';
      const aNoneAllowed: boolean = False): boolean;
    class function LibTaxGroup(Group: smallint): string;
  end;

var
  FormTaxes: TFormTaxes;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  Unitdatamodule,
  UnitTax,
  UnitImport,
  UnitTaxesBase;

procedure InitQuery;

begin
  FormTaxes.Query.Active := False;
  FormTaxes.Query.Sql.Text :=
    'SELECT T.Id, T.GroupId, T.Name, T.Code, T.Rate, A.Id as SalesAccountId,' + //-
    '       A.Account as SalesAccount, AP.Id as SalesPaidAccountId,         ' + //-
    '       AP.Account as SalesPaidAccount, T.SalesDefault                  ' + //-
    'FROM Taxes T                                                           ' + //-
    'LEFT OUTER JOIN Accounts A ON A.Id = T.SalesAccountId                  ' + //-
    'LEFT OUTER JOIN Accounts AP ON AP.Id = T.SalesPaidAccountId            ' + //-
    'ORDER BY T.GroupId,T.Name';
end;

// ---------------------------------------------------------------------
// Give name to TaxGroup from code
// ---------------------------------------------------------------------
class function TFormTaxes.LibTaxGroup(Group: smallint): string;

begin
  if Group in [low(TaxGroupsLibs)..high(TaxGroupsLibs)] then
    Result := TranslateText('TFormTaxes', TaxGroupsLibs[Group])
  else
    Result := '';
end;

// -----------------------------------------------------------------------------------------
//  When ESC or F1 is pressed
// -----------------------------------------------------------------------------------------
procedure TFormTaxes.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormTaxes.FormShow(Sender: TObject);

begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Add a record
//-------------------------------------------------------------------------------------------
procedure TFormTaxes.NavButtonsClickAdd(Sender: TObject);

begin
  Grid.OpenQuery(TFormTax.Launch(0));
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormTaxes.NavButtonsClickDelete(Sender: TObject);
begin
  if DataModule1.Db.ExistingQuery( //-
    'SELECT 1 FROM SalesDocsLinesTaxes ' + //-
    'WHERE TaxId = ' + QueryId.AsString) then
    AbortMessage('TaxReferencedBySalesDoc', []);

  if ConfirmationMessage('ConfirmDeleteTax', []) <> mrYes then
    abort;

  DataModule1.Db.ExecSql('DELETE From Taxes WHERE Id = ' + QueryId.AsString);
  DataModule1.Db.Commit;
  Grid.OpenQuery;
end;

//-------------------------------------------------------------------------------------------
//  Edit the record
//-------------------------------------------------------------------------------------------
procedure TFormTaxes.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormTax.Launch(Query.Fields[0].AsInteger));
end;


//-------------------------------------------------------------------------------------------
//  Double-click in the grid
//-------------------------------------------------------------------------------------------
procedure TFormTaxes.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//-------------------------------------------------------------------------------------------
//  Display the name of the Tax Group
//-------------------------------------------------------------------------------------------
procedure TFormTaxes.QueryGroupIdGetText(Sender: TField; var aText: string;
  DisplayText: boolean);

begin
  aText := LibTaxGroup(Sender.AsInteger);
end;

//-------------------------------------------------------------------------------------------
//  Display the rate formatted
//-------------------------------------------------------------------------------------------
procedure TFormTaxes.QueryRateGetText(Sender: TField; var aText: string;
  DisplayText: boolean);

begin
  Atext := FormatPercent(Sender.AsInteger);
end;

//-------------------------------------------------------------------------------------------
//  To show the form
//-------------------------------------------------------------------------------------------
class procedure TFormTaxes.Launch;

begin
  if FormTaxes = nil then
    Application.CreateForm(TFormTaxes, FormTaxes);
  InitQuery;
  FormTaxes.SelectMode := False;
  ReplaceWhereClause(FormTaxes.Query, '');
  FormTaxes.Grid.OpenQuery;
  FormTaxes.ModalResult := mrCancel;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormTaxes)
  else
    FormTaxes.ShowModal;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormTaxes.Select(var aId: TId; out aCode, aName: string;
  out aRate: integer; out aAccountId: TId; const aFilter: string = '';
  const aNoneAllowed: boolean = False): boolean;

var
  ret: word;

begin
  if FormTaxes = nil then
    Application.CreateForm(TFormTaxes, FormTaxes);
  InitQuery;
  FormTaxes.Grid.MultiSelect := False;
  FormTaxes.SelectMode := True;
  FormTaxes.NavButtons.BtnSelect := True;
  FormTaxes.NavButtons.BtnNone := aNoneAllowed;
  ReplaceWhereClause(FormTaxes.Query, aFilter);
  FormTaxes.Grid.OpenQuery;
  if aId > 0 then
    FormTaxes.Query.Locate('Id', aId, []);

  FormTaxes.ModalResult := mrCancel;
  ret := FormTaxes.ShowModal;
  case ret of
    mrOk:
    begin
      aId := FormTaxes.QueryId.AsInteger;
      aCode := FormTaxes.QueryCode.AsString;
      aName := FormTaxes.QueryName.AsString;
      aRate := FormTaxes.QueryRate.AsInteger;
      aAccountId := FormTaxes.QuerySalesAccountId.AsInteger;
      Result := True;
    end;
    mrAll:
    begin
      aId := 0;
      aCode := '';
      aName := '';
      aRate := 0;
      aAccountId := 0;
      Result := True;
    end;
    else
      Result := False;
  end;
end;


//------------------------------------------------------------------------
//  Call to import
//------------------------------------------------------------------------
class function TFormTaxes.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitTaxesBase.ImportDefinition, aParamFileName);
end;

end.
