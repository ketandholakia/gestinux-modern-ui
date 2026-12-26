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
unit UnitCustomerContact;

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
  GEditButton,
  GCheckBox,
  GButton,
  GForm,
  GPanel;

type

  { TFormCustomerContact }

  TFormCustomerContact = class(TGForm)
    BtnOk: TGButton;
    BtnSelectTitle: TGButton;
    BtnCancel: TGButton;
    EditContactTitle: TGEditButton;
    EditEMail: TGEdit;
    EditFax: TGEdit;
    EditFirstName: TGEdit;
    EditContactFunction: TGEdit;
    EditLastName: TGEdit;
    EditMainContact: TGCheckBox;
    EditMainDeliveryContact: TGCheckBox;
    EditMiddleName: TGEdit;
    EditMobilePhone: TGEdit;
    EditPhone: TGEdit;
    EntryPanel: TGEntryPanel;
    PanelBottom: TGPanel;
    PanelContact: TGPanel;
    PanelmainContacts: TGPanel;
    procedure BtnOkClick(Sender: TObject);
    procedure EditMainChange(Sender: TObject);
    procedure Save;
    procedure EditContactChange(Sender: TObject);
    procedure EditContactTitleButtonClick(Sender: TObject);
    procedure Formclosequery(Sender: TObject; var Canclose: boolean);
  private
    procedure SetModified(const State: boolean);
  public
    { public Declarations }
    CustomerId: TId;
    MainContactId: TId;
    MainDeliveryContactId: TId;
    Modified: boolean;
    procedure Display(const aCustomerId, aContactId: TId);
    class function Launch(const aCustomerId, aContactId: TId): boolean;
  end;

var
  FormCustomerContact: TFormCustomerContact;

procedure DeleteContact(const aParentForm: TGForm;
  const aCustomerId, aContactId, aMainCustomerContactId,
  aMainDeliveryCustomerContactId: TId);

implementation

{$R *.lfm}

uses LCLType,
  Variants,
  GDbConnection,
  GDbConnectionBase,
  GTranslations,
  UnitDataModule,
  UnitContactTitles,
  GMessage;

//----------------------------------------------------------------------------
//   Create the form and show
//----------------------------------------------------------------------------
class function TFormCustomerContact.Launch(const aCustomerId, aContactId: TId): boolean;

begin
  if FormCustomerContact = nil then
    Application.CreateForm(TFormCustomerContact, FormCustomerContact);
  FormCustomerContact.Display(aCustomerId, aContactId);
  FormCustomerContact.ActiveControl := FormCustomerContact.EditContactTitle;
  Result := FormCustomerContact.ShowModal = mrYes;
end;

//-----------------------------------------------------------------------------------------------------------------------------
//   Contact deletion called from UnitCustomer and UnitCustomerContacts
//-----------------------------------------------------------------------------------------------------------------------------
procedure DeleteContact(const aParentForm: TGForm;
  const aCustomerId, aContactId, aMainCustomerContactId,
  aMainDeliveryCustomerContactId: TId);

var
  NewMainContactId, NewMainDeliveryContactId: TId;

begin
  NewMainContactId := 0;
  if aMainCustomerContactId = aContactId then
  begin
    if DataModule1.Db.SelectSqlInteger(
      'SELECT COUNT(*) FROM CustomerContacts WHERE CustomerId = ' +
      IdSql(aCustomerId)) <> 2 then
    begin
      // If more than 2 Contact, must set one as main before deleting
      DisplayMessage(aParentForm, 'TFormCustomer', 'MustSetMainContactBefore',
        [], mtWarning, '');
      Abort;
    end;
    // Only 2 contacts, the other one is the new main
    NewMainContactId := DataModule1.Db.SelectSqlInteger(
      'SELECT ContactId                               ' + //-
      'FROM CustomerContacts                          ' + //-
      'WHERE CustomerId = ' + IdSql(aCustomerId) + '  ' + //-
      ' AND ContactId <> ' + IdSql(aMainCustomerContactId));
  end;

  NewMainDeliveryContactId := 0;
  if aMainDeliveryCustomerContactId = aContactId then
  begin
    if DataModule1.Db.SelectSqlInteger(
      'SELECT COUNT(*) FROM CustomerContacts WHERE CustomerId = ' +
      IdSql(aCustomerId)) <> 2 then
    begin
      // If more than 2 Contact, must set one as main before deleting
      DisplayMessage(aParentForm, 'TFormCustomer', 'MustSetMainDeliveryContactBefore',
        [], mtWarning, '');
      Abort;
    end;
    // Only 2 contacts, the other one is the new main
    NewMainDeliveryContactId :=
      DataModule1.Db.SelectSqlInteger(
      'SELECT ContactId                              ' + //-
      'FROM CustomerContacts                         ' + //-
      'WHERE CustomerId = ' + IdSql(aCustomerId) + ' ' + //-
      '  AND ContactId <> ' + IdSql(aMainDeliveryCustomerContactId));
  end;

  if DisplayMessage(aParentForm, 'TFormCustomer', 'ConfirmDeleteContact',
    [], mtConfirmation, '') <> mrYes then
    Abort;

  try
    if (NewMainContactId <> 0) and (aMainCustomerContactId <> NewMainContactId) then
    begin
      DataModule1.Db.ExecSql('UPDATE Customers SET' + ' MainContactId = ' +
        IdSql(NewMainContactId) + ' WHERE Id = ' + IdSql(aCustomerId));
    end;
    if (NewMainDeliveryContactId <> 0) and (aMainDeliveryCustomerContactId <>
      NewMainDeliveryContactId) then
    begin
      DataModule1.Db.ExecSql('UPDATE Customers SET' + ' MainDeliveryContactId = ' +
        IdSql(NewMainDeliveryContactId) + ' WHERE Id = ' + IdSql(aCustomerId));
    end;
    // delete relation
    Datamodule1.Db.ExecSql( //-
      'DELETE FROM CustomerContacts            ' + //-
      'WHERE CustomerId = ' + IdSql(aCustomerId) + //-
      '      AND ContactId = ' + IdSql(aContactId));

    if not Datamodule1.Db.ExistingQuery( //-
      'SELECT 1 FROM CustomerContacts            ' + //-
      'WHERE ContactId = ' + IdSql(aContactId)) then
      // delete contact if not related to any customer
      Datamodule1.Db.ExecSql( //-
        'DELETE FROM Contacts                    ' + //-
        'WHERE Id = ' + IdSql(aContactId));

    Datamodule1.Db.Commit;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;

//=============================================================================================================================
// TFormCustomerContact
//=============================================================================================================================

procedure TFormCustomerContact.Save;

var
  NewContact: boolean;

begin
  NewContact := EntryPanel.Id = 0;
  try
    // Save Contact
    EntryPanel.SaveToTable;
    if NewContact then
      // Link new contact to customer
      Datamodule1.Db.InsertSql('CustomerContacts', 'ContactId,CustomerId',
        IdSql(EntryPanel.Id) + ',' + IdSql(CustomerId));
    // Update Main Contact
    if EditMainContact.Checked and (MainContactId <> EntryPanel.Id) then
      DataModule1.Db.ExecSql( //-
        'UPDATE Customers SET                     ' + //-
        '  MainContactId = ' + IdSql(EntryPanel.Id) + //-
        ' WHERE Id = ' + IdSql(CustomerId));
    // Update Main Delivery Contact
    if EditMainDeliveryContact.Checked and
      (MainDeliveryContactId <> EntryPanel.Id) then
      DataModule1.Db.ExecSql( //-
        'UPDATE Customers SET                             ' + //-
        '  MainDeliveryContactId = ' + IdSql(EntryPanel.Id) + //-
        ' WHERE Id = ' + IdSql(CustomerId));
    Datamodule1.Db.Commit;
    SetModified(False);
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;

procedure TFormCustomerContact.BtnOkClick(Sender: TObject);

begin
  Assert(Modified);
  Save;
  SetModified(False);
end;

// See UnitCustomerAddress.Display and EditMainChange for explanations
procedure TFormCustomerContact.EditMainChange(Sender: TObject);

var
  Checkbox : TGCheckbox ;

begin
  Checkbox := TGCheckbox(Sender);
  if Checkbox.Tag = 1 then
    begin
    Checkbox.Tag := 0;
    Checkbox.Checked := true;
    Checkbox.Tag := 1;
    end
  else
    EditContactChange(Self);
end;

//------------------------------------------------------------------------------------
//   Display Contact selected
//------------------------------------------------------------------------------------
procedure TFormCustomerContact.Display(const aCustomerId, aContactId: TId);

var
  Query: TGQuery;

begin
  // Standard EntryPanel for Contact
  EntryPanel.ReadFromQuery(aContactId, //-
    'SELECT CTT.Id as ContactTitleId, CTT.Name as ContactTitleText,     ' + //-
    '       CT.FirstName, CT.MiddleName,CT.LastName, CT.ContactFunction,' + //-
    '       CT.Email, CT.Phone, CT.Fax, CT.MobilePhone                  ' + //-
    'FROM Contacts CT                                                   ' + //-
    'LEFT OUTER JOIN ContactTitles CTT ON CTT.Id=CT.ContactTitleId      ' + //-
    'WHERE CT.Id = ' + IdSql(aContactId));

  // Get current main contacts
  Query := TGQuery.Create(DataModule1.Db, //-
    'SELECT C.MainContactId, C.MainDeliveryContactId   ' + //-
    'FROM Customers C                                  ' + //-
    'WHERE C.Id = ' + IdSql(aCustomerId));
  try
    MainContactId := Query.Fields[0].AsInteger;
    MainDeliveryContactId := Query.Fields[1].AsInteger;
  finally
    Query.Free;
  end;

  // check if the edited contact is the main one
  // or check by default if there is no main contact for the customer

  // see EditMainChange event
  EditMainContact.Tag := 0; // can check
  EditMainContact.Checked := (aContactId = MainContactId) or (MainContactId = 0);
  EditMainContact.Tag := Ord(EditMainContact.Checked);  // can't check if already checked

  EditMainDeliveryContact.Tag := 0; // can check
  EditMainDeliveryContact.Checked :=
    (aContactId = MainDeliveryContactId) or (MainDeliveryContactId = 0);
  EditMainDeliveryContact.Tag := Ord(EditMainDeliveryContact.Checked);  // can't check if checked
  //
  CustomerId := aCustomerId;
  SetModified(False);
end;

procedure TFormCustomerContact.EditContactChange(Sender: TObject);
begin
  SetModified(True);
end;

procedure TFormCustomerContact.EditContactTitleButtonClick(Sender: TObject);

var
  Id: TId;

begin
  Id := EditContactTitle.Id ;
  TFormContactTitles.Select(EditContactTitle, Id);
  EditContactTitle.Id := Id;
end;

procedure TFormCustomerContact.FormClosequery(Sender: TObject; var Canclose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  CanClose := True;
end;

procedure TFormCustomerContact.SetModified(const State: boolean);

begin
  if Modified <> State then
  begin
    Modified := State;
    BtnOk.Enabled := Modified;
    BtnCancel.Enabled := Modified;
  end;
end;

end.
