//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitCoeffStock;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  GCommon,
  GEdit,
  GEditButton,
  GLabel,
  GDbConnection;

type

{ TCoeffStock }

 TCoeffStock = class
  private
    FSalesUnitPlural, FStockUnitPlural, FSalesUnitSingular, FStockUnitSingular : string;
    FCoeffStockSales : integer;
    FCoeffStockSalesShown : boolean;
    FFormClassName : string;
    FEditCoeffStockSales : TGEdit;
    FEditSalesUnit, FEditStockUnit : TGEditButton;
    FLabelCoeffStockSales : TGLabel;
  public
    constructor Create( const aFormClassName : string;
                        const aEditCoeffStockSales : TGEdit;
                        const aEditSalesUnit, aEditStockUnit : TGEditButton;
                        const aLabelCoeffStockSales : TGLabel);
    procedure Init;
    procedure ChangeCoeff;
    procedure InvertEditCoeffStockSales;
    procedure UpdateLabelCoeffStockSales;
    procedure DbToDisplay(const aQuery: TGQuery; const aFieldName: string);
    function EntryToSql(const aText: string): string;
    procedure MajUnitSales ( const aSingular, aPlural : string );
    procedure MajUnitStock ( const aSingular, aPlural : string );
    end ;



implementation

uses
  strUtils,
  GTranslationsBase,
  GDbConnectionBase,
  UnitDataModule;

procedure  TCoeffStock.UpdateLabelCoeffStockSales ;

var
  BaseUnit: string;
  N : integer;
begin
  // always
  if FCoeffStockSalesShown then
    FEditCoeffStockSales.Caption := TranslateText( 'TFormProduct', 'EditCoeffStockSales.Caption', 'Coeff. Stock->Sales')
  else
    FEditCoeffStockSales.Caption := TranslateText( 'TFormProduct', 'EditCoeffSalesStock.Caption', 'Coeff. Sales->Stock');

  // only when units and coeff are valid
  if (FEditSalesUnit.Text <> '') and (FEditStockUnit.Text <> '') and (FEditCoeffStockSales.Text <> '') then
  begin
    try
      N := DecodeDecimal(FEditCoeffStockSales.Text,3);
    except
      N := 0;
    end;
    if N > 1000 then
      // plural
      BaseUnit := ifthen( FCoeffStockSalesShown, FSalesUnitPlural, FStockUnitPlural)
    else
      BaseUnit := ifthen( FCoeffStockSalesShown, FSalesUnitSingular, FStockUnitSingular);
    if FCoeffStockSalesShown then
      FLabelCoeffStockSales.Caption := Format(TranslateText('TFormProduct', 'LabelCoeffStockSales.Caption', '1 %0:s [stock] = %1:s %2:s [sales]'), [FStockUnitSingular, FEditCoeffStockSales.Text, BaseUnit])
    else
      FLabelCoeffStockSales.Caption := Format(TranslateText('TFormProduct', 'LabelCoeffSalesStock.Caption', '1 %0:s [sales] = %1:s %2:s [stock]'), [FSalesUnitSingular, FEditCoeffStockSales.Text, BaseUnit]);
    end
  else
    FLabelCoeffStockSales.Caption := '';
end;

procedure TCoeffStock.DbToDisplay
  (const aQuery: TGQuery;
   const aFieldName: string);
var
  OnChange : TNotifyEvent;
begin
  OnChange := FEditCoeffStockSales.OnChange;
  FEditCoeffStockSales.OnChange := nil;
  try
    FEditCoeffStockSales.Text := FormatDecimal(aQuery.FieldByName(aFieldName).AsInteger, 3);
    // save original value
    FCoeffStockSales := DecodeDecimal ( FEditCoeffStockSales.Text, 3);
  finally
    FEditCoeffStockSales.OnChange := OnChange;
  end;
end;

function TCoeffStock.EntryToSql(const aText: string): string;
begin
  Result := IntToStr(FCoeffStockSales);
end;

procedure TCoeffStock.MajUnitSales(const aSingular, aPlural : string);
begin
  FSalesUnitSingular:= aSingular;
  FSalesUnitPlural:= aPlural;
end;

procedure TCoeffStock.MajUnitStock(const aSingular, aPlural : string);
begin
  FStockUnitSingular:= aSingular;
  FStockUnitPlural:= aPlural;
end;

procedure  TCoeffStock.InvertEditCoeffStockSales;
var
  StrCoeff:string;
  Coeff:integer;
  OnChangeCoeff:TNotifyEvent;
begin
  FCoeffStockSalesShown := not FCoeffStockSalesShown;
  if FCoeffStockSalesShown then
    StrCoeff := FormatDecimal(FCoeffStockSales,3)
  else
    begin
    if FCoeffStockSales > 0 then
      begin
      Coeff := 1000000 Div FCoeffStockSales;
      StrCoeff := FormatDecimal(Coeff,3);
      end
    else
      StrCoeff := '';
    end;
  OnChangeCoeff:= FEditCoeffStockSales.OnChange;
  FEditCoeffStockSales.OnChange := nil;
  try
    FEditCoeffStockSales.Text := StrCoeff;
  finally
    FEditCoeffStockSales.OnChange := OnChangeCoeff;
  end;
end ;

constructor TCoeffStock.Create(const aFormClassName: string;
  const aEditCoeffStockSales: TGEdit; const aEditSalesUnit,
  aEditStockUnit: TGEditButton; const aLabelCoeffStockSales: TGLabel);
begin
  FFormClassName := aFormClassName;
  FEditCoeffStockSales := aEditCoeffStockSales;
  FEditSalesUnit := aEditSalesUnit;
  FEditStockUnit := aEditStockUnit;
  FLabelCoeffStockSales := aLabelCoeffStockSales;
end;

procedure TCoeffStock.Init ;
var
  Query : TGQuery;
begin
  Query := TGQuery.Create ( Datamodule1.Db, //-
    'SELECT Singular, Plural            ' + //-
    'FROM Units                         ' + //-
    'WHERE Id = ' + IdSql(FEditSalesUnit.Id), WITHOUT_LOCK);
  try
    FSalesUnitSingular := Query.Fields[0].AsString;
    FSalesUnitPlural   := Query.Fields[1].AsString;
  finally
    Query.Free;
  end;
  Query := TGQuery.Create ( Datamodule1.Db, //-
    'SELECT Singular, Plural            ' + //-
    'FROM Units                         ' + //-
    'WHERE Id = ' + IdSql(FEditStockUnit.Id), WITHOUT_LOCK);
  try
    FStockUnitSingular := Query.Fields[0].AsString;
    FStockUnitPlural   := Query.Fields[1].AsString;
  finally
    Query.Free;
  end;
  FCoeffStockSalesShown := TRUE;
  FEditSalesUnit.Text := FSalesUnitPlural;
  FEditStockUnit.Text := FStockUnitPlural;
end;

procedure TCoeffStock.ChangeCoeff ;
var
  Coeff:integer;
begin
  // update saved value
  Coeff := DecodeDecimal(FEditCoeffStockSales.Text,3);
  if (Coeff > 0) and not FCoeffStockSalesShown then
    FCoeffStockSales := 1000000 Div Coeff
  else
    FCoeffStockSales := Coeff;
  UpdateLabelCoeffStockSales;
end;

end.

