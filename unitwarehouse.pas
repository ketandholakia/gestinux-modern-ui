//**********************************************************//
//    Copyright (c) 2010-2024 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

unit UnitWarehouse;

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
  GButton,
  GForm,
  GPanel;

type

  { TFormWarehouse }

  TFormWarehouse = class(TGForm)
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditName: TGEdit;
    EntryPanel: TGEntryPanel;
    PanelBottom: TGPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormShow(Sender: TObject);

  public
    { public Declarations }
    Modified: boolean;
    procedure Display(const aId: TId; const aWithLock: TWithLock);
    procedure SetModified(const aState: boolean);
    class function Launch(const aId: TId): TId;
  end;

var
  FormWarehouse: TFormWarehouse;

implementation

{$R *.lfm}

uses
  GTranslations,
  GDbConnectionBase,
  UnitDatamodule;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormWarehouse.Launch(const aId: TId): TId;

begin
  if FormWarehouse = nil then
    Application.CreateForm(TFormWarehouse, FormWarehouse);
  FormWarehouse.Display(aId, WITH_LOCK);
  if FormWarehouse.ShowModal = mrOk then
    Result := FormWarehouse.EntryPanel.Id
  else
    Result := 0;
end;

{ TFormWarehouse }
procedure TFormWarehouse.BtnSaveClick(Sender: TObject);
var
  ExistingId:TId;
begin
  ModalResult := mrNone;

  // Check
  if EditName.Text = '' then
    AbortMessage('NameRequired', [], HelpKeyWord);

  ExistingId := Datamodule1.Db.SelectSqlInteger('SELECT Id FROM Warehouses WHERE Name = '+StringSql(EditName.Text));
  if (ExistingId <> 0) and (ExistingId <> FormWarehouse.EntryPanel.Id) then
    AbortMessage('NameAlreadyExists', [], HelpKeyWord);

  // Save
  EntryPanel.SaveToTable;
  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormWarehouse.EditChange(Sender: TObject);

begin
  SetModified(True);
end;
//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormWarehouse.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormWarehouse.FormShow(Sender: TObject);
begin
  EditName.SetFocus;
end;

procedure TFormWarehouse.Display(const aId: TId; const aWithLock: TWithLock);

begin
  EntryPanel.ReadFromQuery(aId, //-
    'SELECT Name          ' + //-
    'FROM Warehouses      ' + //-
    'WHERE Id = ' + IdSql(aId));
  SetModified(False);
end;

procedure TFormWarehouse.SetModified(const aState: boolean);
begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

end.
