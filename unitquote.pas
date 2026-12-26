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


// ------------------------------------------------------------------------
// This form can be non modal and multiple
// ------------------------------------------------------------------------

unit UnitQuote;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  FileUtil,
  LR_Class,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ComCtrls,
  DB,
  GCommon,
  GForm,
  GDbConnection,
  GDbConnectionBase,
  GTranslationsBase,
  GPageControl,
  GEdit,
  GEditbutton,
  GButton,
  GGrid,
  GDateEdit,
  GLabel,
  UnitSalesDoc,
  UnitDatamodule,
  UnitCustomers,
  UnitSalesDocsBase,
  {%H-}UnitFrameReport,
  Grids;

{==============================================================

This form inherits from FormSalesDoc and must contain only
Quote specific code

==============================================================}
type
  { TFormQuote }
  TFormQuote = class(TFormSalesDoc)
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnValidateClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    procedure InsertQuoteRow(const aRow: integer);
    procedure InsertQuoteRows(const aSalesDocId: TId);
  protected
    procedure Display(const aSalesDocId: TId; const aWithLock: TWithLock;
      const aNewCreditNote: boolean); override;
    procedure SaveSalesDoc(const aValidate: boolean); override;
    procedure ReportGetValue(const ParName: string; var ParValue: variant); override;
    function ReportStringReplace(const aLrf: string): string; override;
    function SalesDocType: TSalesDocType; override;
    function NextNumberField(aCancellationDoc: boolean): string; override;
    function EncodingField(aCancellationDoc: boolean): string; override;
    class function LayoutIdField: string; override;
    function GetCustomerLayoutId(const aCustomerRecord: TCustomerRecord): TId;
      override;
    function SpecificLineFields: string; override;
    function SpecificLineJoin: string; override;
    procedure DisplaySpecificCells(const aQuery: TGQuery; const aRow: integer); override;
    procedure SpecificValidate(const aCol, aRow: integer;
      const OldValue: string; var NewValue: string); override;
  public
    class function Launch(const aSalesDocId: TId;
      const aNewCreditNote: boolean = False; const aNewCopy: boolean = False): TId;
  end;

implementation

{$R *.lfm}

uses
  GMessage,
  UnitQuotes;

const
  Col_DeliveryDate = Col_last_generic + 1;

var
  FormQuote: TFormQuote;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class function TFormQuote.Launch(const aSalesDocId: TId;
  const aNewCreditNote: boolean = False; const aNewCopy: boolean = False): TId;

begin
  Assert(not aNewCreditNote);

  if not Assigned(FormQuote) then
    Application.CreateForm(TFormQuote, FormQuote);

  FormQuote.PageControl.ActivePage := FormQuote.TabSheetInvoice;
  FormQuote.CancellationDocument := False;
  if aNewCopy then
  begin
    FormQuote.Display(aSalesDocId, WITHOUT_LOCK, False);
    FormQuote.DocId := 0;
    FormQuote.SetModified(True);
    DataModule1.Db.Rollback;
  end
  else
    FormQuote.Display(aSalesDocId, WITH_LOCK, False);

  if FormQuote.ShowModal = mrOk then
    Result := FormQuote.DocId
  else
    Result := 0;

end;

//----------------------------------------------------------------------------------------
//  Insert an quote row
//----------------------------------------------------------------------------------------
procedure TFormQuote.InsertQuoteRow(const aRow: integer);

var
  DeliveryDateSql: string;

begin
  if Grid.Cells[Col_DeliveryDate, aRow] = '' then
    DeliveryDateSql := 'NULL'
  else
    DeliveryDateSql := DateSql(GStrToDate(Grid.Cells[Col_DeliveryDate, aRow]));

  DataModule1.Db.InsertSql('QuotesLines',           //-
    'DocLineId,DeliveryDate,OrderNum',
    // Id in SalesDocsLines for direct reference
    // OrderNum kept for descending compatibility
    IdSql(TObjId(Grid.Objects[Col_Quantity, aRow]).Id) + ',' + //-
    DeliveryDateSql + ',                                   ' + //-
    IntToStr(aRow)   ) ;
end;


//----------------------------------------------------------------------------------------
//  Save quote's rows
//----------------------------------------------------------------------------------------
procedure TFormQuote.InsertQuoteRows(const aSalesDocId: TId);

var
  R: integer;

begin
  // delete all children rows
  DataModule1.Db.ExecSql(
    'DELETE FROM QuotesLines                   ' + //-
    'WHERE DocLineId IN (                      ' + //-
    '     SELECT Id FROM SalesDocsLines        ' + '     WHERE DocId = ' +
    IdSql(aSalesDocId) + ');');

  // recording new or updated lines
  for R := 1 to Grid.RowCount - 1 do
    if not Grid.IsRowEmpty(R) then
      InsertQuoteRow(R);

end;

procedure TFormQuote.SaveSalesDoc(const aValidate: boolean);

begin
  // common save (DocId is assigned)
  inherited;
  // specific save
  InsertQuoteRows(DocId);
  if aValidate then
  begin
    // update the managed stock (only when warehouse is specified)
    Update_stock('qty_quoted');
  end;
end;


//----------------------------------------------------------------------------
//   Save data and send a message to refresh forms displaying the same data
//----------------------------------------------------------------------------
procedure TFormQuote.BtnSaveClick(Sender: TObject);
begin
  inherited;
  Send_RefreshGrid_Message(FormQuotes, DocId);
end;

procedure TFormQuote.BtnValidateClick(Sender: TObject);
begin
  inherited;
  Send_RefreshGrid_Message(FormQuotes, DocId);
end;

procedure TFormQuote.FormCreate(Sender: TObject);
begin
  inherited;
  // Hide inherited columns
  GridDues.Columns[Col_Due_Payment].Visible := False;
  GridDues.Columns[Col_Due_RemainingAmount].Visible := False;
  // Add specific column
  Grid.AddColumn('DeliveryDate');
end;
//--------------------------------------------------------------------------------
// Display a Quote
//--------------------------------------------------------------------------------
procedure TFormQuote.Display(const aSalesDocId: TId; const aWithLock: TWithLock;
  const aNewCreditNote: boolean);

begin
  inherited Display(aSalesDocId, aWithLock, aNewCreditNote);
  EnableEntry(SalesDocReadOnly, False);
end;

procedure TFormQuote.ReportGetValue(const ParName: string; var ParValue: variant);

begin
  inherited;
  if ParName = 'Title' then
    ParValue := TranslateMessage(ClassName, 'Quote.Print', []);
end;

//------------------------------------------------------------------------------
//  Change the Lrf on the fly
//------------------------------------------------------------------------------
function TFormQuote.ReportStringReplace(const aLrf: string): string;

begin
  //  This is to use the same lrf reports for all SalesDocs
  Result := StringReplace(aLrf, 'FormSalesDoc.', 'FormQuote.',
    [rfReplaceAll, rfIgnoreCase]);
end;

function TFormQuote.SalesDocType: TSalesDocType;
begin
  Result := Quote;
end;

function TFormQuote.NextNumberField(aCancellationDoc: boolean): string;
begin
  Result := 'NextQuoteNumber';
end;

function TFormQuote.EncodingField(aCancellationDoc: boolean): string;
begin
  Result := 'QuoteEncoding';
end;

class function TFormQuote.LayoutIdField: string;
begin
  Result := 'QuoteLayoutId';
end;

function TFormQuote.GetCustomerLayoutId(const aCustomerRecord: TCustomerRecord): TId;
begin
  Result := aCustomerRecord.QuotesLayoutId;
end;

function TFormQuote.SpecificLineFields: string;
begin
  Result := ', QL.DeliveryDate';
end;

function TFormQuote.SpecificLineJoin: string;
begin
  Result := 'LEFT JOIN QuotesLines QL ON QL.DocLineId = sdl.Id';
end;

procedure TFormQuote.DisplaySpecificCells(const aQuery: TGQuery; const aRow: integer);

var
  DeliveryDate: TdateTime;

begin
  DeliveryDate := aQuery.FieldByName('DeliveryDate').AsDateTime;
  if DeliveryDate = 0 then
    Grid.Cells[Col_DeliveryDate, aRow] := ''
  else
    Grid.Cells[Col_DeliveryDate, aRow] := DateToStr(DeliveryDate);
end;
//------------------------------------------------------------------------------
// Implémentation of validation for specific column(s)
//------------------------------------------------------------------------------
procedure TFormQuote.SpecificValidate(const aCol, aRow: integer;
  const OldValue: string; var NewValue: string);
var
  vDate: TDateTime;
begin
  if aCol = Col_DeliveryDate then
  begin
    if (Trim(NewValue) <> '') and not TryStrToDate(NewValue, vDate) then
    begin
      Grid.Row := aRow;
      Grid.Col := aCol;
      AbortMessage('InvalidDeliveryDate', [NewValue]);
    end;
    SetModified(Modified or (OldValue <> NewValue));
  end;
end;

end.
