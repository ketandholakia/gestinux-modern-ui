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
unit UnitSalesDocLinesTaxes;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  Fileutil,
  Lresources,
  Forms, Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  Buttons,
  Grids,
  GCommon,
  GGrid,
  GForm,
  GButton,
  GPanel,
  UnitSalesDocsBase;

const
  Col_Group = 0;
  Col_TaxName = 1;
  Col_TaxCode = 2;
  Col_Rate = 3;
  Col_Amount = 4;

type
  TFormSalesDocLinesTaxes = class(TGForm)
    BtnDelete: TGButton;
    BtnOk: TGButton;
    Grid: TGGrid;
    PanelBottom: TGPanel;
    procedure BtnDeleteClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormShow(Sender: TObject);
    procedure GridColRowInserted(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure GridEditButtonClick(Sender: TObject);
    procedure GridSelection(Sender: TObject; Acol, Arow: integer);
  private
    FModified: boolean;
  public
    BaseAmount: integer;
    procedure DisplayTaxes(const aTaxes: TTaxes; const aBase: integer);
    procedure SetModified(const State: boolean);
    class function Launch: boolean;
  end;

var
  FormSalesDocLinesTaxes: TFormSalesDocLinesTaxes;

implementation

{$R *.lfm}

uses  GTranslations, UnitDataModule, UnitTaxes;

class function TFormSalesDocLinesTaxes.Launch: boolean;

begin
  Result := FormSalesDocLinesTaxes.ShowModal = mrOk;
end;

procedure TFormSalesDocLinesTaxes.GridEditButtonClick(Sender: TObject);

var
  Id, AccountId: TId;
  Rate, TaxAmount: integer;
  TaxCode, TaxName: string;

begin
  Assert(Grid.Col = Col_TaxName);
  Id := TObjId(Grid.Objects[Col_TaxName, Grid.Row]).Id;
  // Select a tax in the group
  if TFormTaxes.Select(Id, TaxCode, TaxName, Rate, AccountId,
    'GroupId=' + IntToStr(TObjId(Grid.Objects[Col_Group, Grid.Row]).Id)) then
  begin
    SetModified(TObjId(Grid.Objects[Col_TaxName, Grid.Row]).Id <> Id);
    TObjId(Grid.Objects[Col_TaxName, Grid.Row]).Id := Id;
    Grid.Cells[col_TaxCode, Grid.Row] := TaxCode;
    Grid.Cells[col_TaxName, Grid.Row] := TaxName;
    TObjId(Grid.Objects[Col_Rate, Grid.Row]).Id := AccountId;
    Grid.Cells[Col_Rate, Grid.Row] := FormatPercent(Rate);
    TaxAmount := AmountByRate(BaseAmount, Rate);
    Grid.Cells[Col_Amount, Grid.Row] := FormatAmount(TaxAmount);
    GridSelection(Sender, Grid.Col, Grid.Row);
  end;
end;

procedure TFormSalesDocLinesTaxes.DisplayTaxes(const aTaxes: TTaxes;
  const aBase: integer);

var
  I: integer;

begin
  ModalResult := mrNone;
  SetModified(False);
  BaseAmount := aBase;

  // display tax lines
  Grid.DeleteAllRows;
  BtnDelete.Enabled := False;
  BtnOk.Enabled := False;
  for I := 1 to Length(aTaxes) do
  begin
    Grid.AddRow;
    TObjId(Grid.Objects[Col_Group, I]).Id := aTaxes[I - 1].GroupId;
    Grid.Cells[Col_Group, I] := TFormTaxes.LibTaxGroup(aTaxes[I - 1].GroupId);
    if aTaxes[I - 1].TaxId = 0 then
    begin
      Grid.Cells[Col_TaxCode, I] := '';
      Grid.Cells[Col_TaxName, I] := '';
      Grid.Cells[Col_Rate, I] := '';
      Grid.Cells[Col_Amount, I] := '';
    end
    else
    begin
      Grid.Cells[Col_TaxCode, I] := aTaxes[I - 1].Code;
      Grid.Cells[Col_TaxName, I] := aTaxes[I - 1].Name;
      Grid.Cells[Col_Rate, I] := FormatPercent(aTaxes[I - 1].Rate);
      Grid.Cells[Col_Amount, I] := FormatAmount(aTaxes[I - 1].Amount);
      TObjId(Grid.Objects[Col_TaxName, I]).Id := aTaxes[I - 1].TaxId;
      TObjId(Grid.Objects[Col_Rate, I]).Id := aTaxes[I - 1].AccountId;
      if aTaxes[I - 1].Required then
        TObjId(Grid.Objects[Col_TaxCode, I]).Id := 1;
    end;
  end;
  Grid.SetColDefaultSize;
end;

procedure TFormSalesDocLinesTaxes.BtnDeleteClick(Sender: TObject);

begin
  Grid.Cells[Col_TaxName, Grid.Row] := '';
  TObjId(Grid.Objects[Col_TaxName, Grid.Row]).Id := 0;
  Grid.Cells[Col_Rate, Grid.Row] := '';
  TObjId(Grid.Objects[Col_Rate, Grid.Row]).Id := 0;
  Grid.Cells[Col_Amount, Grid.Row] := '';
  GridSelection(Sender, Grid.Col, Grid.Row);
  SetModified(True);
end;

procedure TFormSalesDocLinesTaxes.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  // workaround for bug 34930
  Grid.Options := Grid.Options - [goAlwaysShowEditor];
end;

procedure TFormSalesDocLinesTaxes.FormShow(Sender: TObject);
begin
  // workaround for bug 34930
  Grid.Options := Grid.Options + [goAlwaysShowEditor];
end;

procedure TFormSalesDocLinesTaxes.GridColRowInserted(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);
begin
  Assert(not IsColumn);
  Grid.Objects[Col_Group, sIndex] := TObjId.Create(0);
  Grid.Objects[Col_Rate, sIndex] := TObjId.Create(0);
  Grid.Objects[Col_TaxName, sIndex] := TObjId.Create(0);
  Grid.Objects[Col_TaxCode, sIndex] := TObjId.Create(0);
end;

//----------------------------------------------------------------------------------------
//  Tax can be deleted only when not required
//----------------------------------------------------------------------------------------
procedure TFormSalesDocLinesTaxes.GridSelection(Sender: TObject; Acol, Arow: integer);

begin
  if ARow < Grid.RowCount then
    BtnDelete.Enabled := (Grid.Cells[Col_TaxName, ARow] <> '') and
      (TObjId(Grid.Objects[Col_TaxCode, ARow]).Id = 0);
end;

procedure TFormSalesDocLinesTaxes.SetModified(const State: boolean);

begin
  if FModified <> State then
  begin
    FModified := State;
    BtnOk.Enabled := FModified;
  end;
end;
(*
{ TObjTaxes }
constructor Tobjtaxes.Create;
begin
  inherited Create;
  SetLength(Taxes, 0);
end;

function Tobjtaxes.List: string;

var
  I: integer;

begin
  Result := '';
  for I := 0 to Length(Taxes) - 1 do
  begin
    if Taxes[I].TaxId > 0 then
    begin
      if Result <> '' then
        Result += '; ';
      Result += Taxes[I].Code;
    end;
  end;
end;

procedure TObjTaxes.Clear;

begin
  SetLength(Taxes, 0);
end;

//--------------------------------------------------------------------------
//  Compute all taxes amounts
//--------------------------------------------------------------------------
procedure TObjTaxes.ComputeTotalTaxes(const aBase: integer);

var
  I: integer;
  NewBase: integer;

begin
  NewBase := aBase;
  for I := 0 to Length(Taxes) - 1 do
  begin
    Taxes[I].Amount := AmountByRate(NewBase, Taxes[I].Rate);
    NewBase += Taxes[I].Amount;
  end;
end;
*)

end.
