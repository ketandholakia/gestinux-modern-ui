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
unit UnitArea;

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
  GButton,
  GSpinEdit,
  GPanel;

type

  { TFormArea }

  TFormArea = class(TGForm)
    BtnCancel: TGButton;
    BtnOk: TGButton;
    EditDeliveryId: TGSpinEdit;
    EditName: TGEdit;
    PanelBottom: TGPanel;
    PanelEntry: TGEntryPanel;
    procedure Btnokclick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormShow(Sender: TObject);
  private
    procedure Display(const aId: TId; const aWithLock: TWithLock);
    procedure SetModified(const aState: boolean);
    { private Declarations }
  public
    { public Declarations }
    Modified: boolean;
    class function Launch(const aParentId, aId: TId): word;
  end;

var
  FormArea: TFormArea;

implementation

{$R *.lfm}

uses
  GTranslations,
  GDbConnectionBase,
  UnitDataModule;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormArea.Launch(const aParentId, aId: TId): word;

begin
  if FormArea = nil then
    Application.CreateForm(TFormArea, FormArea);
  FormArea.PanelEntry.ParentId := aParentId;
  FormArea.Display(aId, WITH_LOCK);
  FormArea.ModalResult := mrNone;
  Result := FormArea.ShowModal;
end;

procedure TFormArea.Display(const aId: TId; const aWithLock: TWithLock);

begin
  PanelEntry.ReadFromQuery(aId, //-
    'SELECT Name, DeliveryId ' + //-
    'FROM Areas              ' + //-
    'WHERE Id = ' + IdSql(aId));
  SetModified(False);
end;

procedure TFormArea.SetModified(const aState: boolean);

begin
  BtnOk.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

procedure TFormArea.BtnOkclick(Sender: TObject);

var
  DupId: TId;

begin
  ModalResult := mrNone;
  if Trim(EditName.Text) = '' then
    AbortMessage('NameRequired', [], HelpKeyWord);
  // check unique name
  DupId := Datamodule1.Db.SelectSqlInteger('SELECT Id FROM Areas WHERE Name = ' +
    StringSql(Trim(EditName.Text)));
  if (DupId <> 0) and (DupId <> PanelEntry.Id) then
    AbortMessage('NodeAlreadyExists', []);
  // save
  PanelEntry.SaveToTable;
  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormArea.EditChange(Sender: TObject);
begin
  SetModified(True);
end;
//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormArea.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormArea.FormShow(Sender: TObject);
begin
  EditName.SetFocus;
end;

end.
