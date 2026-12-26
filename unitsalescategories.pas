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

unit UnitSalesCategories;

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
  GCommon,
  GNavbuttons,
  GDbgrid,
  GDbconnection,
  GEdit,
  GEditButton,
  GForm,
  GPanel,
  UnitImportCommon;

type

  { TFormSalesCategories }

  TFormSalesCategories = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    Panel1: TGPanel;
    QueryAccount: TStringField;
    QueryAccountName: TStringField;
    QueryId: TLongintField;
    QueryInvoiceLayoutName: TStringField;
    QueryName: TStringField;
    QueryQuoteLayoutName: TStringField;
    procedure QueryLayoutNameGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
    procedure ReturnKey; override;
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
  private
    procedure InitQuery;
  public
    SelectMode: boolean;
    class procedure Display(const aEdit: TGeditButton; const aId: TId);
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
    class function Launch(const aSelectMode: boolean = False): boolean;
    class function Select(const aEdit: TGEditButton;
      const aNoneAllowed: boolean = False): boolean;
  end;

var
  FormSalesCategories: TFormSalesCategories;

implementation

{$R *.lfm}

uses lcltype,
  gtranslations,
  unitdatamodule,
  unitSalesCategory,
  UnitImport,
  UnitReportLayouts,
  UnitSalesCategoriesBase;

// -----------------------------------------------------------------------------------------
//  When a Key is pressed
// -----------------------------------------------------------------------------------------
procedure TFormSalesCategories.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

//-------------------------------------------------------------------------------------------
// Display translation of default layout
//-------------------------------------------------------------------------------------------
procedure TFormSalesCategories.QueryLayoutNameGetText(Sender: TField;
  var aText: string; DisplayText: boolean);

begin
  aText := LayoutNameDisplayed(Sender.AsString);
end;

//-------------------------------------------------------------------------------------------

//-------------------------------------------------------------------------------------------
procedure TFormSalesCategories.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Add a record
//-------------------------------------------------------------------------------------------
procedure TFormSalesCategories.NavButtonsClickAdd(Sender: TObject);

begin
  Grid.OpenQuery(TFormSalesCategory.Launch(0));
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormSalesCategories.NavButtonsClickDelete(Sender: TObject);

begin
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM Customers WHERE SalesCategoryId = ' +
    QueryId.AsString) then
    AbortMessage('SalesCategoryReferencedByCustomer', []);

  if DataModule1.Db.ExistingQuery( //-
      'SELECT 1 FROM SalesDocs ' + //-
      'WHERE CategoryId = ' + QueryId.AsString) then
    AbortMessage('SalesCategoryReferencedBySalesDoc', []);

  if ConfirmationMessage('ConfirmDeleteSalesCategory', []) <> mrYes then
    exit;

  try
    DataModule1.Db.ExecSql('DELETE From SalesCategoriesTaxes WHERE SalesCategoryId = ' +
      QueryId.AsString);
    DataModule1.Db.ExecSql('DELETE From SalesCategories WHERE Id = ' +
      QueryId.AsString);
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
procedure TFormSalesCategories.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormSalesCategory.Launch(Query.Fields[0].AsInteger));
end;

//-------------------------------------------------------------------------------------------
//  DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormSalesCategories.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

procedure TFormSalesCategories.InitQuery;

begin
  Query.Active := False;
  Query.Sql.Text :=
    'SELECT SC.Id,SC.Name,AC.Account,AC.Name AS AccountName,' + //-
    'QRL.LayoutName as QuoteLayoutName,IRL.LayoutName as InvoiceLayoutName ' + //-
    'FROM SalesCategories SC                                               ' + //-
    'LEFT OUTER JOIN Accounts AC ON AC.Id=SC.DefaultSalesAccountId         ' + //-
    'LEFT OUTER JOIN ReportLayouts QRL ON QRL.Id = SC.QuoteLayoutId        ' + //-
    'LEFT OUTER JOIN ReportLayouts IRL ON IRL.Id = SC.InvoiceLayoutId      ' + //-
    'ORDER BY SC.Name                                                      ';
end;

//-------------------------------------------------------------------------------------------
//  To show the form
//-------------------------------------------------------------------------------------------
class function TFormSalesCategories.Launch(const aSelectMode: boolean = False): boolean;

begin
  if FormSalesCategories = nil then
    Application.CreateForm(TFormSalesCategories, FormSalesCategories);
  FormSalesCategories.InitQuery;
  FormSalesCategories.SelectMode := aSelectMode;
  FormSalesCategories.Grid.OpenQuery;
  FormSalesCategories.ModalResult := mrCancel;
  Result := FormSalesCategories.ShowModal = mrOk;
end;


//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormSalesCategories.Select(const aEdit: TGEditButton;
  const aNoneAllowed: boolean = False): boolean;

var
  ret: word;

begin
  if FormSalesCategories = nil then
    Application.CreateForm(TFormSalesCategories, FormSalesCategories);
  FormSalesCategories.Grid.MultiSelect := False;
  FormSalesCategories.NavButtons.BtnSelect := True;
  FormSalesCategories.SelectMode := True;
  FormSalesCategories.NavButtons.BtnNone := aNoneAllowed;
  FormSalesCategories.Grid.OpenQuery;
  if aEdit.Id > 0 then
    FormSalesCategories.Query.Locate('Id', aEdit.Id, []);
  FormSalesCategories.ModalResult := mrCancel;
  ret := FormSalesCategories.ShowModal;
  case ret of
    mrOk:
    begin
      aEdit.Id := FormSalesCategories.QueryId.AsInteger;
      aEdit.Text := FormSalesCategories.QueryName.AsString;
    end;
    mrAll: aEdit.Clear;
  end;
  Result := ret in [mrOk, mrAll];
end;

//-------------------------------------------------------------------------------------------
//  Display SalesCategory name in a TGEditButton
//-------------------------------------------------------------------------------------------
class procedure TFormSalesCategories.Display(const aEdit: TGeditButton; const aId: TId);

var
  LQuery: TGQuery;

begin
  LQuery := TGQuery.Create(DataModule1.Db, //-
    'SELECT Id, Name  ' + //-
    'FROM SalesCategories     ' + //-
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
class function TFormSalesCategories.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitSalesCategoriesBase.ImportDefinition, aParamFileName);
end;

end.
