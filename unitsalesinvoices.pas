//**********************************************************//
//    Copyright (c) 2010-2016 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitSalesInvoices;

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
  GNavButtons,
  GDbgrid,
  GDbconnection,
  GButton,
  UnitSalesDocs,
  UnitSalesDocCopy,
  UnitSalesDocsBase,
  UnitMenu,
  DBGrids,
  Grids;

type

  { TFormSalesInvoices }
  TFormSalesInvoices = class(TFormSalesDocs)
    QueryDocCode: TStringField;
    procedure BtnCopyClick(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure GridPrepareCanvas(sender: TObject; DataCol: Integer;
      Column: TColumn; AState: TGridDrawState);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
  private
    procedure IssueCreditNote;
  protected
    function SalesDocType: TSalesDocType; override;
    function SalesDocKeyName : string; override;
    procedure ReturnKey; override;
  public
    { public declarations }
    class procedure Launch(const aFilter: string = '');
  end;

var
  FormSalesInvoices: TFormSalesInvoices;

implementation

{$R *.lfm}

uses UnitDataModule, UnitSalesInvoice;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure TFormSalesInvoices.Launch(const aFilter: string);
begin
  if FormSalesInvoices = nil then
    Application.CreateForm(TFormSalesInvoices, FormSalesInvoices);
  FormSalesInvoices.SelectMode := False;
  FormSalesInvoices.DefineQuery(aFilter);
  FormSalesInvoices.Grid.OpenQuery;

  // Try to open in tab if FormMenu is available, otherwise use modal
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(TFormSalesInvoices, 'Sales Invoices')
  else
    FormSalesInvoices.ShowModal;
end;

procedure TFormSalesInvoices.BtnCopyClick(Sender: TObject);
begin
Assert( QueryId.AsInteger > 0);
TFormSalesDocCopy.Launch(Self, QueryId.AsInteger, SalesInvoice, False);
end;

//----------------------------------------------------------------------------
// Double-click on a line
//----------------------------------------------------------------------------
procedure TFormSalesInvoices.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

procedure TFormSalesInvoices.GridPrepareCanvas(sender: TObject;
  DataCol: Integer; Column: TColumn; AState: TGridDrawState);
begin
  if QueryTotalWOTaxes.AsInteger > 0 then
    Grid.Canvas.Font.Color := clBlack
  else
    Grid.Canvas.Font.Color := clRed ;
end;

//----------------------------------------------------------------------------
//  When Return, select the current line
//----------------------------------------------------------------------------
procedure TFormSalesInvoices.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormSalesInvoices.NavButtonsClickAdd(Sender: TObject);
begin
    Grid.OpenQuery(TFormSalesInvoice.Launch(Self, 0));
end;

//----------------------------------------------------------------------------
//   Copy the invoice to a credit note
//---------------------------------------------------------------------------
procedure TFormSalesInvoices.IssueCreditNote ;

begin
  if ConfirmationMessage('ValidatedInvoice', [] ) <> mrYes then
    exit ;

  // Open a form with empty document
  Grid.OpenQuery(TFormSalesInvoice.Launch(Self, QueryId.AsInteger, true) );
end;

function TFormSalesInvoices.SalesDocType: TSalesDocType;

begin
  result := SalesInvoice;
end;

function TFormSalesInvoices.SalesDocKeyName: string;
begin
  result := 'SalesInvoice';
end;

//------------------------------------------------------------------------------
//  When the delete button is clicked. Don't use the inherited event handler.
//------------------------------------------------------------------------------
procedure TFormSalesInvoices.NavButtonsClickDelete(Sender: TObject);

var
  QuestionLabel : string;

begin
  if QueryValidated.AsInteger = 1 then
    if QueryTotalWOTaxes.AsInteger > 0 then
      IssueCreditNote
    else
      AbortMessage ('ValidatedCreditNote', [] )
  else
    begin
      // Get confirmation
      if QueryTotalWOTaxes.AsInteger > 0  then
        QuestionLabel := 'Delete'+SalesDocKeyName
      else
        QuestionLabel := 'DeleteCreditNote';
      if ConfirmationMessage(QuestionLabel, [], '') = mrNo then
        exit;
      // Delete document
      try
        DataModule1.Db.ExecSql('DELETE FROM SalesDocs WHERE Id = ' + QueryId.AsString);
        DataModule1.Db.Commit;
      except
        DataModule1.Db.Rollback;
        raise;
      end;
      Grid.OpenQuery;
   end;
end;

procedure TFormSalesInvoices.NavButtonsClickEdit(Sender: TObject);
begin
  Grid.OpenQuery(TFormSalesInvoice.Launch(Self, Query.FieldByName('Id').AsInteger));
end;

end.

