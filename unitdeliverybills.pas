//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitDeliveryBills;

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
  GForm,
  GCommon,
  GNavButtons,
  GDbgrid,
  GDbConnection,
  GDbConnectionBase,
  GButton,
  UnitSalesDocs,
  UnitSalesDocCopy,
  UnitSalesDocsBase;

type

  { TFormDeliveryBills }
  TFormDeliveryBills = class(TFormSalesDocs)
    procedure BtnCopyClick(Sender: TObject);
    procedure DatasourceSalesDocsDataChange(Sender: TObject; Field: TField);
    procedure GridDblClick(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
  private
    { private declarations }
    procedure DeleteDeliveryBill;
  protected
    function SalesDocType: TSalesDocType; override;
    function SalesDocKeyName : string; override;
    procedure ExportEdiFactDocument(const aId: TId; const aTest : boolean ); override;
  public
    { public declarations }
    class procedure Launch(const aFilter: string = '');
    procedure ReturnKey; override;
  end;

var
  FormDeliveryBills: TFormDeliveryBills;

implementation

{$R *.lfm}

uses
  GMessage,
  UnitDataModule,
  UnitDeliveryBill,
  UnitEdI;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class procedure TFormDeliveryBills.Launch(const aFilter: string);

begin
  if FormDeliveryBills = nil then
    Application.CreateForm(TFormDeliveryBills, FormDeliveryBills);

  FormDeliveryBills.SelectMode := False;
  FormDeliveryBills.DefineQuery( aFilter);
  FormDeliveryBills.Grid.OpenQuery;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormDeliveryBills)
  else
    FormDeliveryBills.ShowModal;
end;

{==============================================================

This form inherits from FormSalesDoc and must contain only
specific code for DeliveryBills

==============================================================}

procedure TFormDeliveryBills.BtnCopyClick(Sender: TObject);
begin
  Assert(QueryId.AsInteger > 0 );
  TFormSalesDocCopy.Launch(Self, QueryId.AsInteger, DeliveryBill, False);
end;


procedure TFormDeliveryBills.ExportEdiFactDocument ( const aId : TId; const aTest : boolean );

var
  FullCompanyName, Address1, Address2, City, PostCode, CountryCode : string;
  Chrono : Integer;
  ExportDirectory : string;
  CompanyCode, SellerCode : string;
  DefaultCurrency : string;
  RowAmount, TaxAmount, RowTaxAmount : TAmount;
  TotalQuantity, TotalRows : integer;
  TaxRate : TPercent;
  QueryDN : TGQuery;
  RowId : TId;
  Contenu : TStringList;
  FileName:TFileName;
  Validated:Boolean;
  DocCode:string;
begin
  TotalQuantity := 0;
  TotalRows := 0;
  DefaultEDISeparators;
  GetEDIHeaderData ( ExportDirectory, FullCompanyName, Address1, Address2, City, PostCode, CountryCode, Chrono, CompanyCode, SellerCode, DefaultCurrency );
  Contenu := TStringList.Create;
  try
    // Read Delivery bill data
    QueryDN := TGQuery.Create ( Datamodule1.Db,
                             'SELECT SD.Id AS DocId,SD.DocCode,                            ' + //-
                             '  SD.CustomerName,SD.InvoiceAddress1,SD.InvoiceAddress2,     ' + //-
                             '  SD.InvoiceCity,SD.InvoicePostCode,SD.DocDate,SD.Validated, ' + //-
                             '  CCI.Code AS InvoiceCountryCode,                            ' + //-
                             '  SD.DeliveryContactName,SD.DeliveryAddress1,                ' + //-
                             '  SD.DeliveryAddress2,SD.DeliveryCity,SD.DeliveryPostCode,   ' + //-
                             '  CCD.Code As DeliveryCountryCode,SDL.Id AS RowId,           ' + //-
                             '  SDL.OrderNum,SDL.Quantity,SDL.UnitPrice,                   ' + //-
                             '  P.Code AS ProductCode, SDL.Description,SDL.Description2,   ' + //-
                             '  T.Code AS TaxCode,T.Rate AS TaxRate,U.Singular AS Unit,    ' + //-
                             '  C.RecipientEdiCode as RecipientEdiCode,                    ' + //-
                             '  C.CustomerEdiCode as InvoiceEdiCode,                       ' + //-
                             '  SD.DeliveryEdiCode, U.Code AS UnitCode                     ' + //-
                             'FROM SalesDocs SD                                            ' + //-
                             'JOIN Customers C ON C.Id = SD.CustomerId                     ' + //-
                             'JOIN SalesDocsLines SDL ON SDL.DocId = SD.Id                 ' + //-
                             'JOIN SalesDocsLinesTaxes SDLT ON SDLT.LineId=SDL.Id          ' + //-
                             'JOIN Taxes T ON T.Id = SDLT.TaxId                            ' + //-
                             'LEFT JOIN Products P ON P.Id = SDL.ProductId                 ' + //-
                             'LEFT JOIN Units U ON U.Id = SDL.UnitId                       ' + //-
                             'LEFT JOIN CountryCodes CCI ON CCI.Id = SD.InvoiceCountryId   ' + //-
                             'LEFT JOIN CountryCodes CCD ON CCD.Id = SD.DeliveryCountryId  ' + //-
                             'LEFT JOIN CustomerAddresses CA ON CA.Id=SD.DeliveryAddressId ' + //-
                             'WHERE SD.DocType = 3                                         ' + //-
                             '  AND SD.Id = ' + IdSql(aId)+'                               ' + //-
                             'ORDER BY SDL.OrderNum,SDLT.Id                                ');
    try
      Validated := QueryDN.FieldByName('Validated').AsInteger = 1;
      if Validated then
        DocCode := QueryDN.FieldByName('DocCode').AsString
      else
        DocCode := 'DN'+Format( '%.6d', [QueryDN.FieldByName('DocId').AsInteger] );
      // Header of message
      edi_addline ( Contenu, 'UNA:+.? ');
      edi_addline ( Contenu, 'UNB'+EDICmpSep+'UNOC:3'+EDICmpSep+CompanyCode+EDICmpSep+QueryDN.FieldByName('RecipientEdiCode').AsString+EDICmpSep+edi_date(Now)+EDIItmSep+edi_time(Now)+EDICmpSep+IntToStr(Chrono) );
      edi_addline ( Contenu, 'UNH'+EDICmpSep+IntToStr(Chrono)+EDICmpSep+'DESADV'+EDIItmSep+'D'+EDIItmSep+'96A'+EDIItmSep+'UN'+EDIItmSep+'EAN008' );
      edi_addline ( Contenu, 'BGM'+EDICmpSep+'270'+EDICmpSep+DocCode+EDICmpSep+'9' );
      edi_addline ( Contenu,'DTM'+EDICmpSep+'4'+EDIItmSep+edi_date(QueryDN.FieldByName('DocDate').AsDateTime)+EDIItmSep+'102' );

      // supplier or seller (current company)
      edi_addline ( Contenu, edifactD96A_nad ( 'SE',
                                               SellerCode,
                                               FullCompanyName,
                                               Address1,
                                               Address2,
                                               City,
                                               PostCode,
                                               CountryCode ) );

      // customer (buyer)
      edi_addline ( Contenu, edifactD96A_nad ( 'BY',
                                               QueryDN.FieldByName('InvoiceEdiCode').AsString,
                                               QueryDN.FieldByName('CustomerName').AsString,
                                               QueryDN.FieldByName('InvoiceAddress1').AsString,
                                               QueryDN.FieldByName('InvoiceAddress2').AsString,
                                               QueryDN.FieldByName('InvoiceCity').AsString,
                                               QueryDN.FieldByName('InvoicePostCode').AsString,
                                               QueryDN.FieldByName('InvoiceCountryCode').AsString) );

      // delivery address (consignee)
      edi_addline ( Contenu, edifactD96A_nad ( 'DP',
                                               QueryDN.FieldByName('DeliveryEdiCode').AsString,
                                               QueryDN.FieldByName('DeliveryContactName').AsString,
                                               QueryDN.FieldByName('DeliveryAddress1').AsString,
                                               QueryDN.FieldByName('DeliveryAddress2').AsString,
                                               QueryDN.FieldByName('DeliveryCity').AsString,
                                               QueryDN.FieldByName('DeliveryPostCode').AsString,
                                               QueryDN.FieldByName('DeliveryCountryCode').AsString) );
      // only one group of shipment
      edi_addline ( Contenu, 'CPS+1' );
      // Delivery bill rows
      Repeat
        RowAmount := QueryDN.FieldByName('UnitPrice').AsInteger * QueryDN.FieldByName('Quantity').AsInteger;
        if QueryDN.FieldByName('ProductCode').IsNull then
          begin
          // Row is a comment, output free text
          edi_addline ( Contenu, 'FTX'+EDICmpSep+'ZZZ'+EDICmpSep+Edi_splitted_str(QueryDN.FieldByName('Description').AsString,70,4)  );
          if QueryDN.FieldByName('Description2').AsString <> '' then
            edi_addline ( Contenu, 'FTX'+EDICmpSep+'ZZZ'+EDICmpSep+Edi_splitted_str(QueryDN.FieldByName('Description2').AsString,70,4)  );
          QueryDN.Next;
          end
        else
          begin
          edi_addline ( Contenu, 'LIN'+EDICmpSep+edi_int(QueryDN.FieldByName('OrderNum').AsInteger)+EDICmpSep+'1'+EDICmpSep+edi_str(QueryDN.FieldByName('ProductCode').AsString,35)+EDIItmSep+'MF' );
          edi_addline ( Contenu, 'IMD'+EDICmpSep+'F'+EDICmpSep+'8'+EDICmpSep+EDIItmSep+EDIItmSep+EDIItmSep+edi_splitted_str(QueryDN.FieldByName('Description').AsString,35, 2)  );
          if QueryDN.FieldByName('Description2').AsString <> '' then
            edi_addline ( Contenu, 'IMD'+EDICmpSep+'F'+EDICmpSep+'11'+EDICmpSep+EDIItmSep+EDIItmSep+EDIItmSep+edi_splitted_str(QueryDN.FieldByName('Description2').AsString,35, 2)  );
          edi_addline ( Contenu, 'QTY'+EDICmpSep+'21'+EDIItmSep+edi_int(QueryDN.FieldByName('Quantity').AsInteger)+EDIItmSep+
                              edi_str(QueryDN.FieldByName('UnitCode').AsString,3) );
          edi_addline ( Contenu, 'MOA'+EDICmpSep+'203'+EDIItmSep+edi_amount(RowAmount)+EDIItmSep+DefaultCurrency );
          TotalQuantity += QueryDN.FieldByName('Quantity').AsInteger;
          TotalRows += 1;
          RowId := QueryDN.FieldByName('RowId').AsInteger;
          RowTaxAmount := 0;
          Repeat
            TaxRate := QueryDN.FieldByName('TaxRate').AsInteger;
            if TaxRate > 0 then
              begin
              TaxAmount := (RowAmount * TaxRate) div 10000;
              RowTaxAmount += TaxAmount;
              RowAmount += TaxAmount;
              end;
            QueryDN.Next;
          until QueryDN.Eof or (QueryDN.FieldByName('RowId').AsInteger <> RowId);
          if TaxAmount > 0 then
            edi_addline ( Contenu, 'MOA'+EDICmpSep+'124'+EDIItmSep+edi_amount(TaxAmount)+EDIItmSep+DefaultCurrency );
          end;
      Until QueryDN.Eof;
      // Control total
      edi_addline ( Contenu, 'CNT'+EDICmpSep+'1'+EDIItmSep+edi_int(TotalQuantity) );
      edi_addline ( Contenu, 'CNT'+EDICmpSep+'2'+EDIItmSep+edi_int(TotalRows) );
      // End of message
      edi_addline ( Contenu, 'UNT'+EDICmpSep+inttostr(Contenu.Count-1)+EDICmpSep+edi_int(Chrono) );
      edi_addline ( Contenu, 'UNZ'+EDICmpSep+'1'+EDICmpSep+edi_int(Chrono) );
    finally
      QueryDN.Free;
    end;
  finally
    FileName := ChangeFileExt(IntToStr(Chrono),'.dat');
    FileName := IncludeTrailingPathDelimiter(ExportDirectory) + IncludeTrailingPathDelimiter('DESADV') + FileName;
    ForceDirectories(ExtractFilePath(FileName));
    if not aTest then
      begin
      if FileExists(FileName) then
         AbortMessage ('EdiExportFileAlreadyExists', [FileName] );
      // update chrono into document and increment chrono
      DataModule1.Db.ExecSql ( 'UPDATE SalesDocs SET EdiChrono = '+IntToStr(Chrono)+', EdiDate='+DateSql(Now)+' WHERE Id = '+IdSql(aId) );
      DataModule1.Db.ExecSql ( 'UPDATE Company SET EdiChrono = EdiChrono+1');
      end;
    Contenu.SaveToFile (FileName);
    if not aTest then
      DataModule1.Db.Commit;
    Contenu.Free;
    end;
end;

procedure TFormDeliveryBills.DatasourceSalesDocsDataChange(Sender: TObject;
  Field: TField);
begin
  BtnCopy.Enabled := QueryId.AsInteger > 0;
  BtnEdiExport.Enabled := BtnCopy.Enabled;
end;

//----------------------------------------------------------------------------
// Double-click on a line
//----------------------------------------------------------------------------
procedure TFormDeliveryBills.GridDblClick(Sender: TObject);
begin
  ReturnKey;
end;

//----------------------------------------------------------------------------
//  When Return, select the current line
//----------------------------------------------------------------------------
procedure TFormDeliveryBills.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormDeliveryBills.NavButtonsClickAdd(Sender: TObject);
begin
  TFormDeliveryBill.Launch(0);
end;

//----------------------------------------------------------------------------
//   Delete a DeliveryBill if not validated
//---------------------------------------------------------------------------
procedure TFormDeliveryBills.DeleteDeliveryBill;

begin
  if ConfirmationMessage('DeleteDeliveryBill', [], '') = mrNo then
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

function TFormDeliveryBills.SalesDocType: TSalesDocType;

begin
  result := DeliveryBill;
end;

function TFormDeliveryBills.SalesDocKeyName: string;
begin
  result := 'DeliveryBill';
end;

procedure TFormDeliveryBills.NavButtonsClickEdit(Sender: TObject);

begin
  TFormDeliveryBill.Launch(Query.FieldByName('Id').AsInteger);
end;


end.

