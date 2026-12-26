//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

unit UnitTax;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  Buttons,
  GCommon,
  GDbConnection,
  GEdit,
  GEditButton,
  GCheckBox,
  GComboBox,
  GLabel,
  GButton,
  GForm,
  GPanel;

type
  { TFormTax }
  TFormTax = class(TGForm)
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditCode: TGEdit;
    EditGroupId: TGComboBox;
    EditName: TGEdit;
    EditRate: TGEdit;
    EditSalesAccount: TGEditButton;
    EditSalesDefault: TGCheckBox;
    EditSalesPaidAccount: TGEditButton;
    EditTax: TGEdit;
    PanelBottom: TGPanel;
    PanelEntry: TGEntryPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditRateDbToDisplay(const aQuery: TGQuery; const aFieldName: string);
    function EditRateEntryToSql(const aText: string): string;
    procedure EditSalesAccountClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure EditSalesPaidAccountButtonClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure Translate; override;
  private
    procedure Display(const aId: TId; const aWithLock: TWithLock);
  public
    GroupId: integer;
    Modified: boolean;
    procedure SetModified(const aState: boolean);
    class function Launch(const aId: TId): TId;
  end;

var
  FormTax: TFormTax;

implementation

{$R *.lfm}

uses
  Gtranslations,
  GDbConnectionBase,
  unitdatamodule,
  unitaccounts,
  unittaxes;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormTax.Launch(const aId: TId): TId;

begin
  if FormTax = nil then
    Application.CreateForm(TFormTax, FormTax);
  FormTax.Display(aId, WITH_LOCK);
  if FormTax.ShowModal = mrOk then
    Result := FormTax.PanelEntry.Id
  else
    Result := 0;
end;

//----------------------------------------------------------------------------
//  Save or update data
//----------------------------------------------------------------------------
procedure TFormTax.BtnSaveClick(Sender: TObject);

var
  Rate: integer;
  DupId: integer;

begin
  ModalResult := mrNone;

  // Check
  if EditGroupId.ItemIndex < 0 then
    AbortMessage('TaxGroupRequired', [], HelpKeyword);

  if Trim(EditName.Text) = '' then
    AbortMessage('TaxNameRequired', [], HelpKeyword);

  if Trim(EditRate.Text) = '' then
    AbortMessage('TaxRateRequired', [], HelpKeyword);

  try
    Rate := DecodePercent(EditRate.Text);
  except
    AbortMessage('InvalidTaxRate', [], HelpKeyword);
  end;

  if Rate <= 0 then
    AbortMessage('InvalidTaxRate', [], HelpKeyword);

  if EditSalesAccount.Id = 0 then
    AbortMessage('TaxSalesAccountRequired', [], HelpKeyword);

  if EditSalesPaidAccount.Id = EditSalesAccount.Id then
    AbortMessage('TaxSalesPaidAccountMustBeDifferent', [], HelpKeyword);

  // check unique name
  DupId := Datamodule1.Db.SelectSqlInteger('SELECT Id FROM Taxes WHERE Name = ' +
    StringSql(Trim(EditName.Text)));
  if (DupId <> 0) and (DupId <> PanelEntry.Id) then
    AbortMessage('NameAlreadyExists', []);

  if Trim(EditCode.Text) <> '' then
  begin
    // check unique code
    DupId := Datamodule1.Db.SelectSqlInteger(
      'SELECT Id FROM Taxes WHERE Code = ' + StringSql(Trim(EditCode.Text)));
    if (DupId <> 0) and (DupId <> PanelEntry.Id) then
      AbortMessage('CodeAlreadyExists', []);
  end;

  // Save
  PanelEntry.SaveToTable;

  // Only one sales_default must exist in a group
  if EditSalesDefault.Checked then
    DataModule1.Db.ExecSql( //-
      'UPDATE Taxes SET                                      ' + //-
      '    SalesDefault = 0                                  ' + //-
      'WHERE SalesDefault <> 0                               ' + //-
      '  AND GroupId = ' + IntToStr(EditGroupId.ItemIndex + 1) + //-
      '  AND Id <> ' + IdSql(PanelEntry.Id));

  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormTax.EditRateDbToDisplay(const aQuery: TGQuery; const aFieldName: string);

begin
  EditRate.Text := FormatPercent(aQuery.FieldByName(aFieldName).AsInteger);
end;

function TFormTax.EditRateEntryToSql(const aText: string): string;
begin
  Result := IntToStr(DecodePercent(aText));
end;

//----------------------------------------------------------------------------
//  Select an account
//----------------------------------------------------------------------------
procedure TFormTax.EditSalesAccountClick(Sender: TObject);

begin
  TFormAccounts.Select(EditSalesAccount);
end;

//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormTax.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

//----------------------------------------------------------------------------
//  Form is created, fill EditGroupId
//----------------------------------------------------------------------------
procedure TFormTax.FormCreate(Sender: TObject);

var
  i: integer;

begin
  // fill combobox
  EditGroupId.ClearItems;
  for i := low(TaxGroupsLibs) to high(TaxGroupsLibs) do
    EditGroupId.AddItem(TFormTaxes.LibTaxGroup(i), IntToStr(I));

  // temporary, awaiting properties are changed to published (which require reinstall of Gestinux_util)
  EditRate.OnDbToDisplay := @EditRateDbToDisplay;
  EditRate.OnEntryToSql := @EditRateEntryToSql;
end;

procedure TFormTax.Translate;

var
  i: integer;

begin
  inherited Translate;
  for i := 0 to EditGroupId.Items.Count - 1 do
    EditGroupId.Items[I] := TFormTaxes.LibTaxGroup(I + 1);
end;

//----------------------------------------------------------------------------
//  Display data in the form
//----------------------------------------------------------------------------
procedure TFormTax.Display(const aId: TId; const aWithLock: TWithLock);

begin
  PanelEntry.ReadFromQuery(aId, //-
    'SELECT T.GroupId,T.Name,T.Code,T.Rate,T.SalesAccountId,             ' + //-
    '       CONCAT(AC1.Account, '' '', AC1.Name) as SalesAccountText,    ' + //-
    '       T.SalesPaidAccountId,                                        ' + //-
    '       CONCAT(AC2.Account, '' '', AC2.Name) as SalesPaidAccountText,' + //-
    '       T.SalesDefault                                               ' + //-
    'FROM Taxes T                                                        ' + //-
    'LEFT JOIN Accounts AC1 ON AC1.Id = T.SalesAccountId                 ' + //-
    'LEFT JOIN Accounts AC2 ON AC2.Id = T.SalesPaidAccountId             ' + //-
    'WHERE T.Id = ' + IdSql(aId));
  if aId = 0 then
  begin
    ActiveControl := EditGroupId;
    EditRate.ReadOnly := False;
  end
  else
  begin
    ActiveControl := EditName;
    // disable rate change if taxe already used
    EditRate.ReadOnly := DataModule1.Db.ExistingQuery(
      'SELECT 1 FROM SalesDocsLinesTaxes WHERE TaxId = ' + IdSql(aId));
  end;
  SetModified(False);
end;

//----------------------------------------------------------------------------
//  One field was modified
//----------------------------------------------------------------------------
procedure TFormTax.EditChange(Sender: TObject);

begin
  SetModified(True);
end;

procedure TFormTax.EditSalesPaidAccountButtonClick(Sender: TObject);
begin
  TFormAccounts.Select(EditSalesPaidAccount);
end;

//----------------------------------------------------------------------------
//  Data was modified
//----------------------------------------------------------------------------
procedure TFormTax.SetModified(const aState: boolean);

begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

end.









