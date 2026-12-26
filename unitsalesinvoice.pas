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
unit UnitSalesInvoice;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  FileUtil,
  LR_Class,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  GCommon,
  GForm,
  GDbConnection,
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
  Grids,
  {%H-}UnitFrameReport;

{==============================================================

This form inherits from FormSalesDoc and must contain only
invoice specific code

==============================================================}
type
  { TFormSalesInvoice }
  TFormSalesInvoice = class(TFormSalesDoc)
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnValidateClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    JournalName: string;
    JournalNameMessageId: string;
    procedure InsertInvoiceRow(const aRow: integer);
    procedure InsertInvoiceRows(const aSalesDocId: TId);
    procedure SearchJournal;
  protected
    procedure CheckSalesDoc; override;
    procedure SaveSalesDoc(const aValidate: boolean); override;
    procedure Display(const aSalesDocId: TId; const aWithLock: TWithLock;
      const aNewCreditNote: boolean); override;
    function ReportStringReplace(const aLrf: string): string; override;
    procedure ReportGetValue(const ParName: string; var ParValue: variant); override;
    function SalesDocType: TSalesDocType; override;
    function NextNumberField(aCancellationDoc: boolean): string; override;
    function EncodingField(aCancellationDoc: boolean): string; override;
    class function LayoutIdField: string; override;
    function GetCustomerLayoutId(const aCustomerRecord: TCustomerRecord): TId; override;
    function SpecificLineFields: string; override;
    function SpecificLineJoin: string; override;
    procedure DisplaySpecificCells(const aQuery: TGQuery; const aRow: integer); override;
  public
    procedure Translate; override;
    class function Launch(const aParentForm: TGForm; const aSalesDocId: TId;
      const aNewCreditNote: boolean = False; const aNewCopy: boolean = False): Tid;
  end;

var
  FormSalesInvoice: TFormSalesInvoice;

implementation

{$R *.lfm}

uses
  GMessage,
  GTranslationsBase,
  GDbConnectionBase,
  UnitAccountsBase,
  UnitSalesInvoices;

const
  Col_Batch = Col_last_generic + 1;

{ TFormSalesInvoice }
class function TFormSalesInvoice.Launch(const aParentForm: TGForm;
  const aSalesDocId: TId; const aNewCreditNote: boolean = False;
  const aNewCopy: boolean = False): Tid;
  //----------------------------------------------------------------------------
  //   Create the form and show
  //----------------------------------------------------------------------------

begin
  Assert((aSalesDocId > 0) or not aNewCreditNote);

  if FormSalesInvoice = nil then
    Application.CreateForm(TFormSalesInvoice, FormSalesInvoice);

  FormSalesInvoice.PageControl.ActivePage := FormSalesInvoice.TabSheetInvoice;
  FormSalesInvoice.CancellationDocument := aNewCreditNote;
  if aNewCopy then
  begin
    FormSalesInvoice.Display(aSalesDocId, WITHOUT_LOCK, False);
    FormSalesInvoice.DocId := 0;
    FormSalesInvoice.SetModified(True);
    DataModule1.Db.Rollback;
  end
  else
    FormSalesInvoice.Display(aSalesDocId, WITH_LOCK, aNewCreditNote);

  if FormSalesInvoice.ShowModal = mrOk then
    Result := FormSalesInvoice.DocId
  else
    Result := 0;
end;

procedure TFormSalesInvoice.FormCreate(Sender: TObject);
var
  Col: TGridColumn;
begin
  inherited;
  JournalName := '';
  JournalNameMessageId := '';

  // Add specific column
  Col := Grid.Columns.Add;
  Col.Title.Caption := 'Batch';
end;

procedure TFormSalesInvoice.BtnSaveClick(Sender: TObject);

begin
  inherited;
  Send_RefreshGrid_Message(FormSalesInvoices, DocId);
end;

//--------------------------------------------------------------------------------------------------
//  Search for the first sales journal available, in an active period and not closed
//  Find corresponding account id for default sales or blank if not entered
//--------------------------------------------------------------------------------------------------
procedure TFormSalesInvoice.SearchJournal;

var
  Query: TGQuery;

begin
  JournalId := 0;
  JournalCode := '';

  if not Datamodule1.Db.ExistingQuery(
    'SELECT 1                                         ' +
    'FROM FiscalYears                                 ' + //-
    'WHERE ANouveauMoveId IS NULL                     ' + //-
    '  AND Active = 1                                 ' + //-
    '  AND ' + DateSql(EditDate.Date) + ' >= StartDate' + //-
    '  AND ' + DateSql(EditDate.Date) + ' <= EndDate  ') then
    AbortMessage('FiscalYearNotOpened', [EditDate.Text]);

  Query := TGQuery.Create(DataModule1.Db,
    'SELECT J.Id, J.Code                                      ' + //-
    'FROM Journals J                                          ' + //-
    'LEFT OUTER JOIN Accounts AC ON AC.Id = J.LinkedAccountId ' + //-
    'WHERE J.JournalClass = 7                                 ' + //-
    '  AND (J.CloseDate IS NULL                               ' + //-
    '       OR EXISTS(SELECT 1 FROM FiscalYears F             ' + //-
    '                 WHERE F.ANouveauMoveId IS NULL          ' + //-
    '                   AND F.StartDate > J.CloseDate ))');
  try
    if Query.EOF then
      AbortMessage('MustDefineSalesJournal', []);
    JournalId := Query.Fields[0].AsInteger;
    JournalCode := Query.Fields[1].AsString;
    // check if there is only one journal
    Query.Next;
    if not Query.EOF then
      if ConfirmationMessage('FirstSalesJournalSelected', [JournalCode]) <> mrYes then
        Abort;
  finally
    Query.Free;
  end;
end;

//--------------------------------------------------------------------------
//  Validate an invoice after finding an accounting journal
//--------------------------------------------------------------------------
procedure TFormSalesInvoice.BtnValidateClick(Sender: TObject);
var
  CustomerAccountId: TId;
begin
  // Find sales journal
  SearchJournal;
  // Check before validation
  Assert(DocId > 0);
  CustomerAccountId := Datamodule1.Db.SelectSqlInteger(
    'SELECT AccountId FROM Customers WHERE Id=' + IdSql(EditCustomer.Id));
  if CustomerAccountId = 0 then
  begin
    // Customer account is now mandatory
    ActiveControl := EditCustomer;
    AbortMessage('CustomerAccountRequired', [], '');
  end;
  // Check if Products Accounts are valid
  if DataModule1.Db.ExistingQuery( //-
    'SELECT 1                                          ' + //-
    'FROM SalesDocsLines SDL                           ' + //-
    'JOIN Accounts ACC ON ACC.Id = SDL.AccountId       ' + //-
    'WHERE SDL.DocId = ' + IdSql(DocId) + '             ' + //-
    '  AND ACC.Header <> ' + IntToStr(Header_regular)) then
  begin
    PageControl.ActivePage := TabSheetLines;
    Grid.Row := 1;
    AbortMessage('RowsHavingInvalidAccounts', []);
  end;
  inherited;
  Send_RefreshGrid_Message(FormSalesInvoices, DocId);
end;

//----------------------------------------------------------------------------------------
//  Insert an invoice row
//----------------------------------------------------------------------------------------
procedure TFormSalesInvoice.InsertInvoiceRow(const aRow: integer);

begin
  DataModule1.Db.InsertSql( 'SalesInvoiceLines',  //-
    'DocLineId, Batch,OrderNum                           ',  //-
    // Id in SalesDocsLines for reference
    IdSql(TObjId(Grid.Objects[Col_Quantity, aRow]).Id) + ',' + //-
    StringSql(Grid.Cells[Col_Batch, aRow]) + ',          ' + //-
    // OrderNum kept for descending compatibility
    IntToStr(aRow)
    );

end;

//----------------------------------------------------------------------------------------
//  Save invoice's rows
//----------------------------------------------------------------------------------------
procedure TFormSalesInvoice.InsertInvoiceRows(const aSalesDocId: TId);

var
  R: integer;

begin
  // delete all children rows
  DataModule1.Db.ExecSql(
    'DELETE FROM SalesInvoiceLines                ' + //-
    'WHERE DocLineId IN (                         ' + //-
    '     SELECT Id FROM SalesDocsLines           ' + '     WHERE DocId = ' +
    IdSql(aSalesDocId) + ');');


  // recording new or updated lines
  for R := 1 to Grid.RowCount - 1 do
    if not Grid.IsRowEmpty(R) then
      InsertInvoiceRow(R);

end;

procedure TFormSalesInvoice.SaveSalesDoc(const aValidate: boolean);

var
  LineNumber, R: integer;
  Amount, Total: integer;
  CustomerAccountId: TId;
  AccountingRecordId: TId;
  Query: TGQuery;

begin
  CustomerAccountId := Datamodule1.Db.SelectSqlInteger(
    'SELECT AccountId FROM Customers WHERE Id=' + IdSql(EditCustomer.Id));

  // Customer Account is not mandatory in Customer table
  if CustomerAccountId = 0 then
  begin
    ActiveControl := EditCustomer;
    AbortMessage('CustomerAccountRequired', [], '');
  end;

  // common save  (DocId is assigned)
  inherited;

  InsertInvoiceRows(DocId);

  // specific for validated invoices
  if aValidate then
  begin
    if DocId <> 0 then
    begin
      AccountingRecordId := DataModule1.Db.SelectSQLInteger(
        'SELECT MoveId                               ' + //-
        'FROM SalesInvoicesMoves                     ' + //-
        'WHERE SalesInvoiceId=' + IdSql(DocId));
      // Delete SalesInvoicesMoves
      Datamodule1.Db.ExecSql(
        'DELETE FROM SalesInvoicesMoves              ' + //-
        'WHERE MoveId = ' + IdSql(AccountingRecordId));
      // Delete existing move, cascading MoveLines
      Datamodule1.Db.ExecSql(
        'DELETE FROM Moves                           ' + //-
        'WHERE Id = ' + IdSql(AccountingRecordId));
    end;

    // record move
    AccountingRecordId := InsertAccountingRecord(EditDate.Date,
      JournalId, TranslateMessage(ClassName, 'CustomerInvoiceAccountingText',
      [EditCode.Text, EditCustomer.Text]));
    LineNumber := 0;
    Total := 0;

    // accounting lines for products
    // in case 2 lines with same product and different SalesAccount, we take each one
    Query := TGQuery.Create(DataModule1.Db,
      'SELECT AccountId, SUM(SDL.UnitPrice*SDL.Quantity) ' + //-
      'FROM SalesDocsLines SDL                           ' + //-
      'WHERE SDL.DocId =' + IdSql(DocId) + '             ' + //-
      'GROUP BY SDL.AccountId                            ');
    try
      while not Query.EOF do
      begin
        Inc(LineNumber);
        Amount := Query.Fields[1].AsInteger;
        InsertAccountingLine(AccountingRecordId, LineNumber,
          Query.Fields[0].AsInteger, -Amount);
        Total += Amount;
        Query.Next;
      end;
    except
      Query.Free;
    end;

    // Lines for each different tax
    for R := 2 to GridTaxes.RowCount - 2 do
    begin
      if GridTaxes.Objects[0, R] <> nil then
      begin
        Inc(LineNumber);
        Amount := DecodeAmount(GridTaxes.Cells[2, R]);
        Total += Amount;
        InsertAccountingLine(AccountingRecordId, LineNumber,
          TObjId(GridTaxes.Objects[0, R]).Id, -Amount);
      end;
    end;

    // Line for customer
    InsertAccountingLine(AccountingRecordId, LineNumber + 1, CustomerAccountId, Total);

    // record Move - Invoice link
    DataModule1.Db.InsertSql('SalesInvoicesMoves', 'MoveId,SalesDocId',
      IdSql(AccountingRecordId) + ',' + IdSql(DocId), '');
  end;
end;

//--------------------------------------------------------------------------------------
// Set Form's caption and ReadOnly property
//--------------------------------------------------------------------------------------
procedure TFormSalesInvoice.Display(const aSalesDocId: TId;
  const aWithLock: TWithLock; const aNewCreditNote: boolean);

begin
  inherited Display(aSalesDocId, aWithLock, aNewCreditNote);

  if aSalesDocId = 0 then
  begin
    Assert(not Validated);
    SalesDocReadOnly := False;
    HelpKeyWord := 'SalesInvoices';
  end
  else
  begin
    if aNewCreditNote then
      SalesDocReadOnly := False
    else
      SalesDocReadOnly := Validated;
  end;
  EnableEntry(SalesDocReadOnly, CancellationDocument);
  if CancellationDocument then
    HelpKeyWord := 'SalesCreditNotes'
  else
    HelpKeyWord := 'SalesInvoices';
end;

procedure TFormSalesInvoice.Translate;
//--------------------------------------------------------------------------------------
// Dynamic translation of form's caption
//--------------------------------------------------------------------------------------
begin
  inherited Translate;
  if CancellationDocument then
    Caption := TranslateMessage(ClassName, 'CreditNoteTitle.Print', [''])
  else
    Caption := TranslateMessage(ClassName, 'SalesInvoiceTitle.Print', ['']);
end;

//--------------------------------------------------------------------------------------
// Check there is an active journal for the invoice date when SalesInvoice is Validated
//--------------------------------------------------------------------------------------
procedure TFormSalesInvoice.CheckSalesDoc;

begin
  inherited CheckSalesDoc;
  if Validated then
    try
      CheckAccountingDate(JournalId, EditDate.Date);
    except
      On E: Exception do
        AbortMessage(E.Message, [], '');
    end;
end;

//------------------------------------------------------------------------------
//  Change the Lrf on the fly
//------------------------------------------------------------------------------
function TFormSalesInvoice.ReportStringReplace(const aLrf: string): string;

begin
  //  This is to use the same lrf reports for all SalesDocs
  Result := StringReplace(aLrf, 'FormSalesDoc.', 'FormSalesInvoice.',
    [rfReplaceAll, rfIgnoreCase]);
end;

procedure TFormSalesInvoice.ReportGetValue(const ParName: string; var ParValue: variant);

var
  Proforma: string;

begin
  inherited;
  if ParName = 'Title' then
  begin
    if Validated then
      Proforma := ''
    else
      Proforma := TranslateText(ClassName, 'ProformaTitle.Print');
    if TotalAfterTaxes < 0 then
      ParValue := TranslateMessage(ClassName, 'CreditNoteTitle.Print', [Proforma])
    else
      ParValue := TranslateMessage(ClassName, 'SalesInvoiceTitle.Print', [Proforma]);
  end;
  // names used in lrf <= 1.1
  if ParName = 'InvoiceNumber' then
    ParValue := TranslateText(ClassName, 'Number.Print', ParValue);
  if ParName = 'InvoiceDate' then
    ParValue := TranslateText(ClassName, 'Date.Print', ParValue);
end;

function TFormSalesInvoice.SalesDocType: TSalesDocType;

begin
  Result := SalesInvoice;
end;

function TFormSalesInvoice.NextNumberField(aCancellationDoc: boolean): string;
begin
  if aCancellationDoc then
    Result := 'NextCreditNoteNumber'
  else
    Result := 'NextInvoiceNumber';
end;

function TFormSalesInvoice.EncodingField(aCancellationDoc: boolean): string;
begin
  if aCancellationDoc then
    Result := 'CreditNoteEncoding'
  else
    Result := 'InvoiceEncoding';
end;

class function TFormSalesInvoice.LayoutIdField: string;
begin
  Result := 'InvoiceLayoutId';
end;

function TFormSalesInvoice.GetCustomerLayoutId(
  const aCustomerRecord: TCustomerRecord): TId;
begin
  Result := aCustomerRecord.SalesInvoicesLayoutId;
end;

function TFormSalesInvoice.SpecificLineFields: string;
begin
  Result := ', SIL.Batch ';
end;

function TFormSalesInvoice.SpecificLineJoin: string;
begin
  Result := 'LEFT JOIN SalesInvoiceLines SIL ON SIL.DocLineId = sdl.Id';
end;

procedure TFormSalesInvoice.DisplaySpecificCells(const aQuery: TGQuery;
  const aRow: integer);

begin
  Grid.Cells[Col_Batch, aRow] := aQuery.FieldByName('Batch').AsString;
end;

end.
