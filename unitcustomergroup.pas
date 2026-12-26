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
unit UnitCustomerGroup;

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
  GCommon,
  GDbConnection,
  GEdit,
  GForm,
  GColorEdit,
  GButton,
  GPanel;

type

  { TFormCustomerGroup }

  TFormCustomerGroup = class(TGForm)
    BtnCancel: TGButton;
    BtnOk: TGButton;
    EditColor: TGColorEdit;
    EditName: TGEdit;
    PanelBottom: TGPanel;
    PanelEntry: TGEntryPanel;
    procedure BtnOkClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormShow(Sender: TObject);
  private
    procedure Display(const aId: TId; const aWithLock: TWithLock);
    procedure SetModified(const aState: boolean);
    { private Declarations }
  public
    Modified: boolean;
    class function Launch(const aParentId, aId: TId): word;
  end;

var
  FormCustomerGroup: TFormCustomerGroup;

implementation

{$R *.lfm}

uses
  GTranslations,
  GDbConnectionBase,
  UnitDataModule;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormCustomerGroup.Launch(const aParentId, aId: TId): word;

begin
  if FormCustomerGroup = nil then
    Application.CreateForm(TFormCustomerGroup, FormCustomerGroup);
  FormCustomerGroup.PanelEntry.ParentId := aParentId;
  FormCustomerGroup.Display(aId, WITH_LOCK);
  FormCustomerGroup.ActiveControl := FormCustomerGroup.EditName;
  FormCustomerGroup.ModalResult := mrNone;
  Result := FormCustomerGroup.ShowModal;
end;

procedure TFormCustomerGroup.BtnOkClick(Sender: TObject);

var
  DupId: TId;

begin
  ModalResult := mrNone;
  if Trim(EditName.Text) = '' then
    AbortMessage('NameRequired', [], HelpKeyWord);
  // check unique name
  DupId := Datamodule1.Db.SelectSqlInteger(
    'SELECT Id FROM CustomerGroups WHERE Name = ' + StringSql(Trim(EditName.Text)));
  if (DupId <> 0) and (DupId <> PanelEntry.Id) then
    AbortMessage('NodeAlreadyExists', []);
  // Save
  PanelEntry.SaveToTable;
  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormCustomerGroup.SetModified(const aState: boolean);

begin
  BtnOk.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

procedure TFormCustomerGroup.Display(const aId: TId; const aWithLock: TWithLock);

begin
  PanelEntry.ReadFromQuery(aId,
    'SELECT Name, Color  ' + //-
    'FROM CustomerGroups ' +//-
    'WHERE Id = ' + IdSql(aId));
  SetModified(False);
end;

procedure TFormCustomerGroup.EditChange(Sender: TObject);
begin
  SetModified(True);
end;

//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormCustomerGroup.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormCustomerGroup.FormShow(Sender: TObject);

begin
  EditName.SetFocus;
end;

end.
