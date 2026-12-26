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

unit UnitAccount;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Fileutil, Lresources, Forms, Controls, Graphics, Dialogs,
  ExtCtrls, Buttons, GCommon, Gedit, GCheckBox, GComboBox, GButton,
  GForm, GDbConnection, GPanel, GEditButton;

type

  { TFormAccount }
  TFormAccount = class(TGForm)
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditAccount: TGEdit;
    EditAnouveau: TGCheckBox;
    EditHeader: TGComboBox;
    EditName: TGEdit;
    EditReconciliation: TGCheckBox;
    PanelBottom: TGPanel;
    PanelEntry: TGEntryPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    procedure Display(const aId: TId);
    { private Declarations }
  public
    { public Declarations }
    Modified: boolean;
    procedure SetModified(const aState: boolean);
    class function Launch(const aId: TId): integer;
  end;

var
  FormAccount: TFormAccount;

function AccountCode(const Account: string): string;

implementation

{$R *.lfm}

uses gtranslations, unitdatamodule;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormAccount.Launch(const aId: TId): integer;

begin
  if FormAccount = nil then
    Application.CreateForm(TFormAccount, FormAccount);
  FormAccount.Display(aId);
  if FormAccount.ShowModal = mrOk then
    Result := FormAccount.PanelEntry.Id
  else
    Result := 0;
end;

// --------------------------------------------------------------------------
// extracts leading account code from a string containing account + name
// --------------------------------------------------------------------------
function AccountCode(const Account: string): string;

var
  i: integer;

begin
  i := 0;
  while (i < length(Account)) and not (Account[i + 1] in ['1'..'9']) do
  begin
    Inc(i);
  end;
  Result := copy(Account, i + 1, length(Account) - i);

  while (i < length(Result)) and not (Result[i + 1] in [' ', '/', ',', ';', '-']) do
  begin
    Inc(i);
  end;
  Result := Uppercase(copy(Result, 1, i));
end;

{ TFormAccount }
procedure TFormAccount.BtnSaveClick(Sender: TObject);

begin
  ModalResult := mrNone;

  //--------- Check

  // Account must start with 3 digits
  if AccountCode(EditAccount.Text) = EmptyString then
    AbortMessage('AccountMustStartWithDigit', [], HelpKeyWord);

  // Name is required
  if EditAccount.Text = '' then
    AbortMessage('AccountNameRequired', [], HelpKeyWord);

  if EditName.Text = '' then
    AbortMessage('AccountNameRequired', [], HelpKeyWord);

  // Save
  PanelEntry.SaveToTable;
  DataModule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormAccount.EditChange(Sender: TObject);

begin
  SetModified(True);
end;

procedure TFormAccount.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormAccount.FormCreate(Sender: TObject);

begin
  EditHeader.SetDefaultCodes;
end;

procedure TFormAccount.FormShow(Sender: TObject);
begin
  if EditAccount.ReadOnly then
    EditName.SetFocus
  else
    EditAccount.SetFocus;
end;

procedure TFormAccount.Display(const aId: TId);

begin
  PanelEntry.ReadFromQuery(aId, //-
    'SELECT Account,Name,Reconciliation,Header,ANouveau ' + //-
    'FROM Accounts                                      ' + //-
    'WHERE Id = ' + IntToStr(aId));
  // TODO : set a default value/item index in TGComboBox
  if EditHeader.ItemIndex < 0 then
    EditHeader.ItemIndex := 0;
  EditAccount.ReadOnly := aId <> 0;
  SetModified(False);
end;

procedure TFormAccount.SetModified(const aState: boolean);
begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

end.
