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
unit UnitQuotes;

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
  GNavButtons,
  GDbgrid,
  GDbconnection,
  GButton,
  UnitSalesDocs,
  UnitSalesDocCopy,
  UnitSalesDocsBase;

type

  { TFormQuotes }

  TFormQuotes = class(TFormSalesDocs)
    procedure BtnCopyClick(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
  protected
    function SalesDocType : TSalesDocType; override;
    function SalesDocKeyName : string; override;
    procedure ReturnKey; override;
  public
    class procedure Launch(const aFilter: string = '');
  end;

var
  FormQuotes: TFormQuotes;

implementation

{$R *.lfm}

uses UnitDataModule, UnitQuote;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure TFormQuotes.Launch(const aFilter: string);

begin
  if FormQuotes = nil then
    Application.CreateForm(TFormQuotes, FormQuotes);
  FormQuotes.SelectMode := False;
  FormQuotes.DefineQuery( aFilter);
  FormQuotes.Grid.OpenQuery;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormQuotes)
  else
    FormQuotes.ShowModal;
end;

{==============================================================

This form inherits from FormSalesDoc and must contain only
specific code for Quotes

==============================================================}
procedure TFormQuotes.BtnCopyClick(Sender: TObject);
begin
  Assert(QueryId.AsInteger > 0);
  TFormSalesDocCopy.Launch(Self, QueryId.AsInteger, Quote, False);
end;

procedure TFormQuotes.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

//----------------------------------------------------------------------------
// Double-click on a line
//----------------------------------------------------------------------------
procedure TFormQuotes.GridDblClick(Sender: TObject);
begin
  ReturnKey;
end;

procedure TFormQuotes.NavButtonsClickAdd(Sender: TObject);
begin
  TFormQuote.Launch(0);
end;

procedure TFormQuotes.NavButtonsClickEdit(Sender: TObject);
begin
  TFormQuote.Launch(Query.FieldByName('Id').AsInteger);
end;

function TFormQuotes.SalesDocType: TSalesDocType;

begin
  result := Quote;
end;

function TFormQuotes.SalesDocKeyName: string;
begin
  result := 'Quote';
end;

end.

