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
unit UnitCompany;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes,
  SysUtils,
  DB,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ComCtrls,
  Grids,
  GCommon,
  GDbConnection,
  GDbConnectionBase,
  GLabel,
  GEditButton,
  Gedit,
  GSpinEdit,
  GButton,
  GPageControl,
  GForm,
  GPanel,
  GGrid,
  GMemo,
  GCheckBox,
  GFileEdit,
  GFolderEdit,
  GComboBox;

const
  Col_DocumentType = 0;
  Col_Encoding = 1;
  Col_NextNumber = 2;
  Col_Result = 3;

  Row_quote = 1;
  Row_order = 2;
  Row_deliveryBill = 3;
  Row_invoice = 4;
  Row_credit_note = 5;
  Row_max = Row_credit_note;


type

  { TFormCompany }

  TFormCompany = class(TGForm)
    BtnCancel: TGButton;
    BtnSave: TGButton;
    EditAddress1: TGEdit;
    EditAddress2: TGEdit;
    EditCity: TGEdit;
    EditCountry: TGEditButton;
    EditDefaultCurrency: TGEdit;
    EditEDIChrono: TGSpinEdit;
    EditEDICompanyCode: TGEdit;
    EditEDIExportFolder: TGFolderEdit;
    EditEDIImportErrorFolder: TGFolderEdit;
    EditEDIImportToProcessFolder: TGFolderEdit;
    EditEDIImportProcessedFolder: TGFolderEdit;
    EditEDISellerCode: TGEdit;
    EditEmail: TGEdit;
    EditFiscalIdentification1: TGEdit;
    EditFiscalIdentification2: TGEdit;
    EditFullCompanyName: TGEdit;
    EditPhone: TGEdit;
    EditPostCode: TGEdit;
    EditProductCodeLength: TGSpinEdit;
    EditReconciliationRegulCreditAccount: TGEditButton;
    EditReconciliationRegulDebitAccount: TGEditButton;
    EditReconciliationRegulJournal: TGEditButton;
    EditReconciliationRegulMax: TGEdit;
    EditStockEntryMode: TGComboBox;
    EntryPanelEDI: TGEntryPanel;
    EntryPanelAccounting: TGEntryPanel;
    EntryPanelStock: TGEntryPanel;
    LabelCurrencies: TGLabel;
    GridEncoding: TGGrid;
    LabelReconciliationRegularisation: TGLabel;
    MemoInformations: TGMemo;
    PageControl: TGPageControl;
    PanelNumbering: TGEntryPanel;
    EntryPanelAddress: TGEntryPanel;
    PanelBottom: TGPanel;
    Query: TGQuery;
    QueryAddress: TStringField;
    QueryAddress1: TStringField;
    QueryAddress2: TStringField;
    QueryAddressCityPostCode: TStringField;
    QueryAddressPostCodeCity: TStringField;
    QueryCity: TStringField;
    QueryCountryCode: TStringField;
    QueryCountryName: TStringField;
    QueryEmail: TStringField;
    QueryFiscalIdentification1: TStringField;
    QueryFiscalIdentification2: TStringField;
    QueryFullCompanyName: TStringField;
    QueryPhone: TStringField;
    QueryPostCode: TStringField;
    TabSheetStock: TTabSheet;
    TabSheetEDI: TTabSheet;
    TabSheetAccounting: TTabSheet;
    TabSheetInformations: TTabSheet;
    TabSheetNumbering: TTabSheet;
    TabSheetAddress: TTabSheet;
    procedure BtnSaveClick(Sender: TObject);
    procedure Btnselectcountryclick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure EditReconciliationRegulDebitAccountButtonClick(Sender: TObject);
    procedure EditReconciliationRegulJournalButtonClick(Sender: TObject);
    procedure EditReconciliationRegulMaxDbToDisplay(const aQuery: TGQuery;
      const aFieldName: string);
    function EditReconciliationRegulMaxEntryToSql(const aText: string): string;
    procedure FormClosequery(Sender: TObject; var Canclose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure GridEncodingGetCellEditable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
    procedure GridEncodingGetRowDeletable(Sender: TObject; ARow: integer;
      var Value: boolean);
    procedure GridEncodingValidateEntry(Sender: TObject; aCol, aRow: integer;
      const OldValue: string; var NewValue: string);
    procedure QueryCalcFields(DataSet: TDataSet);
  private
    procedure DisplayDocumentEncoding(const aQuery: TGQuery;
      const aRow, aEncodingFieldNumber, aNextNumberFieldNumber: integer);
    function MakeSequentialCode(const aRow: integer;
      const aDate: TDateTime): string;
  public
    Modified: boolean;
    class procedure Launch;
    procedure Display(const aWithLock: TWithLock);
    class procedure OpenQuery;
    class function SelectField(const aFieldName: string): string;
    procedure SetModified(const aState: boolean);
    procedure Translate; override;
  end;

var
  FormCompany: TFormCompany;

function MakeInvoiceCode(const aNumber: integer; const aDate: TDateTime;
  const aEncoding: string): string;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  UnitDataModule,
  UnitCountries,
  UnitJournals,
  UnitAccounts,
  UnitEdi,
  UnitCompanyBase;

//-----------------------------------------------------------------------------
//  Initialization before creating FormCompany
//  Done this way to avoid displaying form if anything is wrong
//-----------------------------------------------------------------------------
class procedure TFormCompany.Launch;

begin
  if FormCompany = nil then
    Application.CreateForm(TFormCompany, FormCompany);
  FormCompany.Display(WITH_LOCK);
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormCompany)
  else
    FormCompany.ShowModal;
end;

//-------------------------------------------------------------------------------
//  To make data available from table company
//-------------------------------------------------------------------------------
class procedure TFormCompany.OpenQuery;

begin
  if FormCompany = nil then
    Application.CreateForm(TFormCompany, FormCompany);
  if not FormCompany.Query.Active then
    FormCompany.Query.Open;
end;

//-------------------------------------------------------------------------------
//  Read data from table company
//-------------------------------------------------------------------------------
class function TFormCompany.SelectField(const aFieldName: string): string;

begin
  TFormCompany.OpenQuery;
  Result := FormCompany.Query.FieldByName(aFieldName).AsString;
end;

//-------------------------------------------------------------------------------
//  Format a date numeric part
//-------------------------------------------------------------------------------
function FormatDateNum(const aWidth: string; const aValue, aMaxWidth: word): string;

var
  NumWidth: integer;

begin
  NumWidth := StrToIntDef(aWidth, 2);
  if NumWidth > aMaxWidth then
    NumWidth := aMaxWidth
  else if NumWidth < 2 then
    NumWidth := 2;
  Result := stringreplace(RightStr(format('%' + IntToStr(NumWidth) + 'D', [aValue]),
    NumWidth), ' ', '0', [rfReplaceAll]);
end;

//------------------------------------------------------------------------------
//  Make a string based on invoice number and date parts
//------------------------------------------------------------------------------
function MakeInvoiceCode(const aNumber: integer; const aDate: TDateTime;
  const aEncoding: string): string;

var
  dd, mm, yy: word;
  p: integer;
  code: string;
  Width, placeholder: string;

begin
  if aNumber = 0 then
  begin
    Result := '';
    exit;
  end;

  DecodeDate(aDate, yy, mm, dd);
  code := aEncoding; // remaining to parse
  if code = '' then
    code := '%5n'; // default
  Result := '';
  repeat
    p := Pos('%', code);
    if P = 0 then
    begin
      // no more placeholder
      Result += code;
      exit;
    end;
    if P > 1 then
      Result += copy(code, 1, P - 1);
    code := copy(code, P + 1, length(code) - P);
    if code = '' then
      exit;
    if Code[1] = '%' then
    begin
      // two % sign, converted into one
      Result += Result + '%';
      code := copy(code, 3, length(code) - 2);
      continue;
    end;
    Width := '';
    P := 1;
    // get number of digits
    while (code <> '') and (code[1] in ['0'..'9']) do
    begin
      Width += code[1];
      code := copy(code, 2, length(code) - 1);
    end;
    if code = '' then
    begin
      Result += Width;
      exit;
    end;
    placeholder := code[1];
    code := copy(code, 2, length(code) - 1);
    case placeholder[1] of
      'n': Result += stringreplace(format('%' + Width + 'D', [aNumber]),
          ' ', '0', [rfReplaceAll]);
      'm': Result += FormatDateNum(Width, mm, 2);
      'y': Result += FormatDateNum(Width, yy, 4);
      else
        Result += '%' + Width + placeholder; // not substitued
    end;
  until False;
end;

{ TFormCompany }

function TFormCompany.MakeSequentialCode(const aRow: integer;
  const aDate: TDateTime): string;

var
  NextNumber: integer;

begin
  if TryStrToInt(GridEncoding.Cells[Col_NextNumber, aRow], NextNumber) then
    Result := MakeInvoiceCode(NextNumber, aDate, GridEncoding.Cells[Col_Encoding, aRow])
  else
    Result := '?';
end;


procedure TFormCompany.GridEncodingGetCellEditable(Sender: TObject;
  ACol, ARow: integer; var Value: boolean);
begin
  Value := aCol in [Col_Encoding, Col_NextNumber];
end;

procedure TFormCompany.GridEncodingGetRowDeletable(Sender: TObject;
  ARow: integer; var Value: boolean);
begin
  Value := False;
end;

procedure TFormCompany.GridEncodingValidateEntry(Sender: TObject;
  aCol, aRow: integer; const OldValue: string; var NewValue: string);
var
  Number: integer;
begin
  case aCol of
    Col_Encoding:
    begin
      if trim(NewValue) = '' then
        AbortMessage('InvalidDocumentEncoding',
          [GridEncoding.Cells[Col_DocumentType, aRow]]);
    end;
    Col_NextNumber:
    begin
      if not TryStrToInt(NewValue, Number) then
        AbortMessage('InvalidDocumentNumber',
          [GridEncoding.Cells[Col_DocumentType, aRow]]);
      NewValue := IntToStr(Number);
    end;
  end;
  SetModified(Modified or (NewValue <> OldValue));
  GridEncoding.Cells[Col_Result, aRow] := MakeSequentialCode(aRow, Now);
  GridEncoding.AutoSizeColumns;
end;

procedure TFormCompany.QueryCalcFields(DataSet: TDataSet);

begin
  QueryAddress.Value :=
    Dataset.FieldByName('Address1').AsString + ' ' +
    Dataset.FieldByName('Address2').AsString;
  QueryAddressPostCodeCity.Value :=
    Dataset.FieldByName('Address').AsString + ' ' +
    Dataset.FieldByName('PostCode').AsString + ' ' +
    Dataset.FieldByName('City').AsString;
  QueryAddressCityPostCode.Value :=
    Dataset.FieldByName('Address').AsString + ' ' +
    Dataset.FieldByName('City').AsString + ' ' +
    Dataset.FieldByName('PostCode').AsString;
end;

procedure TFormCompany.DisplayDocumentEncoding(const aQuery: TGQuery;
  const aRow, aEncodingFieldNumber, aNextNumberFieldNumber: integer);

begin
  GridEncoding.Cells[Col_Encoding, aRow] := aQuery.Fields[aEncodingFieldNumber].AsString;
  GridEncoding.Cells[Col_NextNumber, aRow] :=
    aQuery.Fields[aNextNumberFieldNumber].AsString;
  GridEncoding.Cells[Col_Result, aRow] := MakeSequentialCode(aRow, Now);
end;

procedure TFormCompany.Display(const aWithLock: TWithLock);
var
  QueryDisp: TGQuery;
  Id: TId;
begin
  // Numbering and Informations
  QueryDisp := TGQuery.Create(DataModule1.Db,
    'SELECT CY.Id,CY.QuoteEncoding,CY.NextQuoteNumber,  ' + //-
    'CY.InvoiceEncoding,CY.NextInvoiceNumber,           ' + //-
    'CY.CreditNoteEncoding,CY.NextCreditNoteNumber,     ' + //-
    'CY.OrderEncoding,CY.NextOrderNumber,               ' + //-
    'CY.DeliveryBillEncoding,CY.NextDeliveryBillNumber  ' + //-
    'FROM Company CY                                    ', aWithLock);
  try
    Id := QueryDisp.Fields[0].AsInteger;
    DisplayDocumentEncoding(QueryDisp, Row_quote, 1, 2);
    DisplayDocumentEncoding(QueryDisp, Row_invoice, 3, 4);
    DisplayDocumentEncoding(QueryDisp, Row_credit_note, 5, 6);
    DisplayDocumentEncoding(QueryDisp, Row_order, 7, 8);
    DisplayDocumentEncoding(QueryDisp, Row_deliveryBill, 9, 10);
    GridEncoding.AutoSizeColumns;
  finally
    QueryDisp.Free;
  end;
  // Address
  EntryPanelAddress.ReadFromQuery(Id,
    'SELECT CY.FullCompanyName,CY.Address1,CY.Address2,CY.City,CY.PostCode,' + //-
    'CY.FiscalIdentification1,CY.FiscalIdentification2,CY.Email,CY.Phone,  ' + //-
    'CY.CountryId, '''' AS CountryText                                     ' + //-
    'FROM Company CY                                                       ');
  TFormCountries.Display(EditCountry, EditCountry.Id);
  // Accounting
  EntryPanelAccounting.ReadFromQuery(Id,                                       //-
    'SELECT J.Id AS ReconciliationRegulJournalId,                               ' + //-
    '  CONCAT(J.Code,'' '',J.Name) AS ReconciliationRegulJournalText,           ' + //-
    '  AD.Id AS ReconciliationRegulDebitAccountId,                              ' + //-
    '  CONCAT(AD.Account,'' '',AD.Name) AS ReconciliationRegulDebitAccountText, ' + //-
    '  AC.Id AS ReconciliationRegulCreditAccountId,                             ' + //-
    '  CONCAT(AC.Account,'' '',AC.Name) AS ReconciliationRegulCreditAccountText,' + //-
    '  ReconciliationRegulMax, DefaultCurrency                                  ' + //-
    'FROM Company CY                                                            ' + //-
    'LEFT JOIN Journals J ON J.Id=CY.ReconciliationRegulJournalId               ' + //-
    'LEFT JOIN Accounts AD ON AD.Id=CY.ReconciliationRegulDebitAccountId        ' + //-
    'LEFT JOIN Accounts AC ON AC.Id=CY.ReconciliationRegulCreditAccountId       ');
  // EDI
  EntryPanelEDI.ReadFromQuery(Id,
    'SELECT CY.EdiChrono,     ' + //-
    '       CY.EdiCompanyCode,' + //-
    '       CY.EdiSellerCode  ' + //-
    'FROM Company CY          ');
  // Stock
  EntryPanelStock.ReadFromQuery(Id,
    'SELECT COALESCE(CY.StockEntryMode,0) AS StockEntryMode,       ' + //-
    '       COALESCE(CY.ProductCodeLength,13) AS ProductCodeLength ' + //-
    'FROM Company CY                                               ');
  // get locally saved folder
  EditEDIExportFolder.FolderName :=
    IniFileParam.ReadString(CurrentConfiguration, 'EDIExportFolder', '');
  EditEDIImportToProcessFolder.FolderName :=
    IniFileParam.ReadString(CurrentConfiguration, 'EDIImportFolder', '');
  EditEDIImportProcessedFolder.FolderName :=
    IniFileParam.ReadString(CurrentConfiguration, 'EDIImportProcessedFolder', '');
  EditEDIImportErrorFolder.FolderName :=
    IniFileParam.ReadString(CurrentConfiguration, 'EDIImportErrorFolder', '');
  SetModified(False);
end;

procedure TFormCompany.SetModified(const aState: boolean);

begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

procedure TFormCompany.Translate;

begin
  inherited Translate;
  TFormCountries.Display(EditCountry, EditCountry.Id);
  while GridEncoding.RowCount <= Row_max do
    GridEncoding.AddRow;
  GridEncoding.Cells[Col_DocumentType, Row_quote] :=
    TranslateText(ClassName, 'QuoteEncoding');
  GridEncoding.Cells[Col_DocumentType, Row_order] :=
    TranslateText(ClassName, 'OrderEncoding');
  GridEncoding.Cells[Col_DocumentType, Row_deliveryBill] :=
    TranslateText(ClassName, 'DeliveryBillEncoding');
  GridEncoding.Cells[Col_DocumentType, Row_invoice] :=
    TranslateText(ClassName, 'InvoiceEncoding');
  GridEncoding.Cells[Col_DocumentType, Row_credit_note] :=
    TranslateText(ClassName, 'CreditNoteEncoding');
  GridEncoding.AutoSizeColumns;
end;

procedure TFormCompany.Btnselectcountryclick(Sender: TObject);

begin
  TFormCountries.Select(EditCountry);
end;

procedure TFormCompany.BtnSaveClick(Sender: TObject);
var
  ReconciliationRegulMax: TAmount;
begin
  DefaultEDISeparators;
  ModalResult := mrNone;
  // Check
  GridEncoding.ValidateGrid;

  if EditReconciliationRegulMax.Text = '' then
    ReconciliationRegulMax := 0
  else
  begin
    try
      ReconciliationRegulMax := DecodeAmount(EditReconciliationRegulMax.Text);
    except
      PageControl.ActivePage := TabSheetAccounting;
      EditReconciliationRegulMax.SetFocus;
      AbortMessage('InvalidReconciliationRegulMax', []);
    end;
    if ReconciliationRegulMax <= 0 then
    begin
      PageControl.ActivePage := TabSheetAccounting;
      EditReconciliationRegulMax.SetFocus;
      AbortMessage('InvalidReconciliationRegulMax', []);
    end;
  end;

  if (Length(Trim(EditDefaultCurrency.Text)) <> 0) and
    (Length(Trim(EditDefaultCurrency.Text)) <> 3) then
  begin
    PageControl.ActivePage := TabSheetAccounting;
    EditDefaultCurrency.SetFocus;
    AbortMessage('InvalidDefaultCurrency', []);
  end;

  if (EditEDICompanyCode.Text <> '') and not UnbEdiCodeValid(
    EditEDICompanyCode.Text) then
  begin
    PageControl.ActivePage := TabSheetEDI;
    EditEDICompanyCode.SetFocus;
    AbortMessage('InvalidEDICompanyCode', [EDIItmSep]);
  end;

  if (EditEDISellerCode.Text <> '') and not AddressEdiCodeValid(
    EditEDISellerCode.Text) then
  begin
    PageControl.ActivePage := TabSheetEDI;
    EditEDISellerCode.SetFocus;
    AbortMessage('InvalidEDISellerCode', [EDIItmSep]);
  end;

  if (EditEDIExportFolder.FolderName <> '') and not
    DirectoryExists(EditEDIExportFolder.FolderName) then
  begin
    PageControl.ActivePage := TabSheetEDI;
    EditEDIExportFolder.SetFocus;
    AbortMessage('InvalidEDIExportFolder', []);
  end;

  if (EditEDIImportToProcessFolder.FolderName <> '') and not
    DirectoryExists(EditEDIImportToProcessFolder.FolderName) then
  begin
    PageControl.ActivePage := TabSheetEDI;
    EditEDIImportToProcessFolder.SetFocus;
    AbortMessage('InvalidEDIImportToProcessFolder', []);
  end;

  if (EditEDIImportProcessedFolder.FolderName <> '') and not
    DirectoryExists(EditEDIImportProcessedFolder.FolderName) then
  begin
    PageControl.ActivePage := TabSheetEDI;
    EditEDIImportProcessedFolder.SetFocus;
    AbortMessage('InvalidEDIImportProcessedFolder', []);
  end;

  if (EditEDIImportErrorFolder.FolderName <> '') and not
    DirectoryExists(EditEDIImportErrorFolder.FolderName) then
  begin
    PageControl.ActivePage := TabSheetEDI;
    EditEDIImportErrorFolder.SetFocus;
    AbortMessage('InvalidEDIImportErrorFolder', []);
  end;

  if (EditProductCodeLength.Value < 0) or (EditProductCodeLength.Value >
    ProductCodeLengthMax) then
  begin
    PageControl.ActivePage := TabSheetStock;
    EditProductCodeLength.SetFocus;
    AbortMessage('InvalidEditProductCodeLength', []);
  end;

  // Save
  EntryPanelAddress.SaveToTable;
  Datamodule1.Db.ExecSql(
    'UPDATE Company SET ' + 'QuoteEncoding=' +
    StringSql(GridEncoding.Cells[Col_Encoding, Row_quote]) + ',             ' + //-
    'NextQuoteNumber=' + GridEncoding.Cells[Col_NextNumber, Row_quote] +
    ',                     ' + //-
    'OrderEncoding=' + StringSql(GridEncoding.Cells[Col_Encoding, Row_order]) +
    ',             ' + //-
    'NextOrderNumber=' + GridEncoding.Cells[Col_NextNumber, Row_order] +
    ',                     ' + //-
    'DeliveryBillEncoding=' + StringSql(
    GridEncoding.Cells[Col_Encoding, Row_deliveryBill]) + ',' + //-
    'NextDeliveryBillNumber=' + GridEncoding.Cells[Col_NextNumber, Row_deliveryBill] +
    ',       ' + //-
    'InvoiceEncoding=' + StringSql(GridEncoding.Cells[Col_Encoding, Row_invoice]) +
    ',         ' + //-
    'NextInvoiceNumber=' + GridEncoding.Cells[Col_NextNumber, Row_invoice] +
    ',                 ' + //-
    'CreditNoteEncoding=' + StringSql(GridEncoding.Cells[Col_Encoding,
    Row_credit_note]) + ',  ' + //-
    'NextCreditNoteNumber=' + GridEncoding.Cells[Col_NextNumber, Row_credit_note]);
  EntryPanelAccounting.SaveToTable;
  EntryPanelEDI.SaveToTable;
  EntryPanelStock.SaveToTable;
  // Save locally the filename
  IniFileParam.WriteString(CurrentConfiguration, 'EDIExportFolder',
    EditEDIExportFolder.FolderName);
  IniFileParam.WriteString(CurrentConfiguration, 'EDIImportFolder',
    EditEDIImportToProcessFolder.FolderName);
  IniFileParam.WriteString(CurrentConfiguration, 'EDIImportProcessedFolder',
    EditEDIImportProcessedFolder.FolderName);
  IniFileParam.WriteString(CurrentConfiguration, 'EDIImportErrorFolder',
    EditEDIImportErrorFolder.FolderName);

  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormCompany.EditChange(Sender: TObject);
begin
  SetModified(True);
end;

procedure TFormCompany.EditReconciliationRegulDebitAccountButtonClick(Sender: TObject);
begin
  Assert(Sender is TGEditButton);
  TFormAccounts.Select(TGEditButton(Sender));
end;

procedure TFormCompany.EditReconciliationRegulJournalButtonClick(Sender: TObject);
begin
  TFormJournals.Select(EditReconciliationRegulJournal, 'JournalClass=9');
end;

procedure TFormCompany.EditReconciliationRegulMaxDbToDisplay(const aQuery: TGQuery;
  const aFieldName: string);
begin
  if AQuery.FieldByName(aFieldName).AsInteger = 0 then
    EditReconciliationRegulMax.Clear
  else
    EditReconciliationRegulMax.Text :=
      FormatAmount(AQuery.FieldByName(aFieldName).AsInteger);
end;

function TFormCompany.EditReconciliationRegulMaxEntryToSql(const aText: string): string;
begin
  Result := IntToStr(DecodeAmount(EditReconciliationRegulMax.Text));
end;

//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormCompany.FormClosequery(Sender: TObject; var Canclose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

//--------------------------------------------------------------------------
//  Fill EditStockEntryMode
//--------------------------------------------------------------------------
procedure TFormCompany.FormCreate(Sender: TObject);
begin
  EditStockEntryMode.ClearItems;
  EditStockEntryMode.AddItem('', IntToStr(StockEntryModeQuantity));
  EditStockEntryMode.AddItem('', IntToStr(StockEntryModeScanAll));
  EditStockEntryMode.Translate;
end;


end.
