//**********************************************************//
//    Copyright (c) 2010-2021 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

unit UnitCustomerAddress;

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
  DBCtrls,
  Buttons,
  GCommon,
  GEdit,
  GDbGrid,
  GDbConnection,
  GEditButton,
  GCheckBox,
  GButton,
  GForm,
  GPanel;

type

  { TFormCustomerAddress }

  TFormCustomerAddress = class(TGForm)
    BtnOk: TGButton;
    BtnSelectTitle: TGButton;
    BtnCancel: TGButton;
    EditAddress1: TGEdit;
    EditAddress2: TGEdit;
    EditArea: TGEditButton;
    EditCity: TGEdit;
    EditCountry: TGEditButton;
    EditEdiCode: TGEdit;
    EditMainAddress: TGCheckBox;
    EditMainDeliveryAddress: TGCheckBox;
    EditPostCode: TGEdit;
    EditSalesCategory: TGEditButton;
    PanelBottom: TGPanel;
    PanelTop: TGEntryPanel;
    procedure BtnOkClick(Sender: TObject);
    procedure BtnSaveClick(Sender: TObject);
    procedure Btnselectareaclick(Sender: TObject);
    procedure Btnselectcountryclick(Sender: TObject);
    procedure EditAddressChange(Sender: TObject);
    procedure EditMainChange(Sender: TObject);
    procedure EditSalesCategoryButtonClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var Canclose: boolean);
    procedure FormShow(Sender: TObject);
  private
    procedure SetModified(const State: boolean);
  public
    CustomerId: TId;
    AddressId: TId;
    MainAddressId: TId;
    MainDeliveryAddressId: TId;
    Modified: boolean;
    Confirmed: boolean;
    procedure Display(const aCustomerId, aAddressId: TId);
    procedure Translate; override;
    class function Launch(const aCustomerId, aAddressId: TId): boolean;
  end;

var
  FormCustomerAddress: TFormCustomerAddress;

procedure DeleteAddress(const aParentForm: TGForm; const aCustomerId, aAddressId: TId;
  var aMainAddressId, aMainDeliveryAddressId: TId);


implementation

{$R *.lfm}

uses
  GMessage,
  GTranslationsBase,
  GDbConnectionBase,
  UnitDataModule,
  UnitCountries,
  UnitAreas,
  UnitSalesCategories,
  UnitEdi;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class function TFormCustomerAddress.Launch(const aCustomerId, aAddressId: TId): boolean;

begin
  if FormCustomerAddress = nil then
    Application.CreateForm(TFormCustomerAddress, FormCustomerAddress);
  FormCustomerAddress.Display(aCustomerId, aAddressId);
  FormCustomerAddress.ActiveControl := FormCustomerAddress.EditAddress1;
  FormCustomerAddress.PanelTop.ParentId := aCustomerId;
  Result := FormCustomerAddress.ShowModal = mrYes;
end;

//-----------------------------------------------------------------------------------------------------------------------------
//   Address deletion called from UnitCustomer and UnitCustomerAddresses
//-----------------------------------------------------------------------------------------------------------------------------
procedure DeleteAddress(const aParentForm: TGForm; const aCustomerId, aAddressId: TId;
  var aMainAddressId, aMainDeliveryAddressId: TId);

var
  NewMainAddressId, NewMainDeliveryAddressId: TId;

begin
  NewMainAddressId := 0;
  if aMainAddressId = aAddressId then
  begin
    // If more than 2 addresses, must set one as main before deleting
    if DataModule1.Db.SelectSqlInteger(
      'SELECT COUNT(*) FROM CustomerAddresses WHERE CustomerId = ' +
      IdSql(aCustomerId)) <> 2 then
    begin
      DisplayMessage(aParentForm, 'TFormCustomer', 'MustSetMainAddressBefore',
        [], mtWarning, '');
      Abort;
    end;
    NewMainAddressId := DataModule1.Db.SelectSqlInteger(
      'SELECT Id FROM CustomerAddresses WHERE CustomerId = ' + IdSql(
      aCustomerId) + ' AND Id <> ' + IdSql(aMainAddressId));
  end;

  NewMainDeliveryAddressId := 0;
  if aMainDeliveryAddressId = aAddressId then
  begin
    // If more than 2 addresses, must set one as main before deleting
    if DataModule1.Db.SelectSqlInteger(
      'SELECT COUNT(*) FROM CustomerAddresses WHERE CustomerId = ' +
      IdSql(aCustomerId)) <> 2 then
    begin
      DisplayMessage(aParentForm, 'TFormCustomer', 'MustSetMainAddressBefore',
        [], mtWarning, '');
      Abort;
    end;
    NewMainDeliveryAddressId :=
      DataModule1.Db.SelectSqlInteger(
      'SELECT Id FROM CustomerAddresses WHERE CustomerId = ' +
      IdSql(aCustomerId) + ' AND Id <> ' + IdSql(aMainDeliveryAddressId));
  end;

  if DisplayMessage(aParentForm, 'TFormCustomer', 'ConfirmDeleteAddress',
    [], mtConfirmation, '') <> mrYes then
    Abort;

  try
    Datamodule1.Db.ExecSql('DELETE FROM CustomerAddresses WHERE Id = ' +
      IdSql(aAddressId));
    if (NewMainAddressId <> 0) and (aMainAddressId <> NewMainAddressId) then
    begin
      DataModule1.Db.ExecSql('UPDATE Customers SET' + ' MainAddressId = ' +
        IdSql(NewMainAddressId) + ' WHERE Id = ' + IdSql(aCustomerId));
      aMainAddressId := NewMainAddressId;
    end;
    if (NewMainDeliveryAddressId <> 0) and (aMainDeliveryAddressId <>
      NewMainDeliveryAddressId) then
    begin
      DataModule1.Db.ExecSql('UPDATE Customers SET' + ' MainDeliveryAddressId = ' +
        IdSql(NewMainDeliveryAddressId) + ' WHERE Id = ' + IdSql(aCustomerId));
      aMainDeliveryAddressId := NewMainDeliveryAddressId;
    end;
    DataModule1.Db.Commit;
  except
    DataModule1.Db.Rollback;
    raise;
  end;
end;

//=============================================================================================================================
//  TFormCustomerAddress
//=============================================================================================================================

procedure TFormCustomerAddress.BtnSaveClick(Sender: TObject);

var
  MajCustomer: boolean;
begin
  // Check entries
  if Trim(EditAddress1.Text + EditAddress2.Text + EditCity.Text) = EmptyString then
  begin
    EditAddress1.SetFocus;
    AbortMessage('AddressRequired', []);
  end;

  if (EditEDICode.Text <> '') and not AddressEDICodeValid(EditEDICode.Text) then
  begin
    EditEDICode.SetFocus;
    AbortMessage('InvalidAddressEDICode', [EDIItmSep]);
  end;

  try
    PanelTop.SaveToTable;
    // Update Main address
    AddressId := PanelTop.Id;
    MajCustomer := False;
    if EditMainAddress.Checked and (MainAddressId <> AddressId) then
    begin
      MainAddressId := AddressId;
      MajCustomer := True;
    end;
    // Update Main Delivery address
    if EditMainDeliveryAddress.Checked and (MainDeliveryAddressId <> AddressId) then
    begin
      MainDeliveryAddressId := AddressId;
      MajCustomer := True;
    end;
    if MajCustomer then
      DataModule1.Db.ExecSql( //-
        'UPDATE Customers SET                                           ' + //-
        '  MainAddressId = ' + IdSql(MainAddressId) + ',                ' + //-
        '  MainDeliveryAddressId = ' + IdSql(MainDeliveryAddressId) + ' ' + //-
        'WHERE Id = ' + IdSql(CustomerId));
    DataModule1.Db.Commit;
  except
    DataModule1.Db.Rollback;
    raise;
  end;

end;

procedure TFormCustomerAddress.BtnOkClick(Sender: TObject);

begin
  if Modified then
  begin
    BtnSaveClick(Self);
    Confirmed := True;
    SetModified(False);
  end;
end;

//-------------------------------------------------------------------------
//   Select an area
//-------------------------------------------------------------------------
procedure TFormCustomerAddress.Btnselectareaclick(Sender: TObject);

begin
  TFormAreas.Select(EditArea);
end;

procedure TFormCustomerAddress.Btnselectcountryclick(Sender: TObject);

begin
  TFormCountries.Select(EditCountry);
end;

//------------------------------------------------------------------------------------
//   Display address selected
//------------------------------------------------------------------------------------
procedure TFormCustomerAddress.Display(const aCustomerId, aAddressId: TId);

var
  Query: TGQuery;

begin
  PanelTop.ReadFromQuery(aAddressId,
    'SELECT CA.Address1, CA.Address2, CA.PostCode, CA.City,          ' + //-
    '       CC.Id As CountryId, CAC.CountryName AS CountryText,      ' + //-
    '       A.Id as AreaId, A.Name as AreaText,                      ' + //-
    '       CA.SalesCategoryId, SC.Name AS SalesCategoryText,        ' + //-
    '       CA.EdiCode                                               ' + //-
    'FROM CustomerAddresses CA                                       ' + //-
    'INNER JOIN Customers C ON C.Id = CA.CustomerId                  ' + //-
    'LEFT JOIN CountryCodes CC ON CC.Id=CA.CountryId                 ' + //-
    'LEFT OUTER JOIN Countries CAC ON CAC.CountryCodeId=CA.CountryId ' + //-
    '  AND CAC.UserLanguage=' + StringSql(GetCurrentLanguage) + '    ' + //-
    'LEFT OUTER JOIN Areas A ON A.Id=CA.AreaId                       ' + //-
    'LEFT OUTER JOIN SalesCategories SC ON SC.Id=CA.SalesCategoryId  ' + //-
    'WHERE CA.Id = ' + IdSql(aAddressId));
  CustomerId := aCustomerId;
  AddressId := aAddressId;
  Query := TGQuery.Create(DataModule1.Db,
    'SELECT C.MainAddressId, C.MainDeliveryAddressId ' + //-
    'FROM Customers C                                ' + //-
    'WHERE C.Id=' + IdSql(aCustomerId) + '           ');
  // see EditMainChange event
  EditMainAddress.Tag := 0; // can check
  MainAddressId := Query.Fields[0].AsInteger;
  EditMainAddress.Checked := (AddressId = MainAddressId) or (MainAddressId = 0);
  EditMainAddress.Tag := Ord(EditMainAddress.Checked);  // can't check if already checked

  MainDeliveryAddressId := Query.Fields[1].AsInteger;
  EditMainDeliveryAddress.Tag := 0; // can check
  EditMainDeliveryAddress.Checked :=
    (AddressId = MainDeliveryAddressId) or (MainDeliveryAddressId = 0);
  EditMainDeliveryAddress.Tag := Ord(EditMainDeliveryAddress.Checked);
  // can't check if checked
  SetModified(False);
  ActiveControl := EditAddress1;
  Confirmed := False;
end;

procedure TFormCustomerAddress.Translate;
begin
  inherited;
  TFormCountries.Display(EditCountry, EditCountry.Id);
end;

procedure TFormCustomerAddress.EditAddressChange(Sender: TObject);
begin
  SetModified(True);
end;

// This is a workaround to disable a checked checkbox
// that is a Main address can't be unchecked, only a non-main can be checked
procedure TFormCustomerAddress.EditMainChange(Sender: TObject);

var
  Checkbox: TGCheckbox;

begin
  Checkbox := TGCheckbox(Sender);
  if Checkbox.Tag = 1 then
  begin
    Checkbox.Tag := 0;
    Checkbox.Checked := True;
    Checkbox.Tag := 1;
  end
  else
    EditAddressChange(Self);
end;

procedure TFormCustomerAddress.EditSalesCategoryButtonClick(Sender: TObject);
begin
  TFormSalesCategories.Select(EditSalesCategory, True);
end;

procedure TFormCustomerAddress.FormCloseQuery(Sender: TObject; var Canclose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  CanClose := True;
end;

procedure TFormCustomerAddress.FormShow(Sender: TObject);
begin
  ActiveControl.SetFocus;
end;

procedure TFormCustomerAddress.SetModified(const State: boolean);

begin
  if Modified <> State then
  begin
    Modified := State;
    BtnOk.Enabled := Modified;
    BtnCancel.Enabled := Modified;
  end;
end;

end.













