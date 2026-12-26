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

unit UnitTariff;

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
  TFormTariff = class(TGForm)
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditName: TGEdit;
    PanelEntry: TGEntryPanel;
    PanelBottom: TGPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormShow(Sender: TObject);

  public
    Modified: boolean;
    procedure Display(const aId: TId; const aWithLock: TWithLock);
    procedure SetModified(const aState: boolean);
    class function Launch(const aId: TId): TId;
  end;

var
  FormTariff: TFormTariff;

implementation

{$R *.lfm}

uses
  GTranslations,
  GDbConnectionBase,
  UnitDatamodule;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormTariff.Launch(const aId: TId): TId;

begin
  if FormTariff = nil then
    Application.CreateForm(TFormTariff, FormTariff);
  FormTariff.Display(aId, WITH_LOCK);
  if FormTariff.ShowModal = mrOk then
    Result := FormTariff.PanelEntry.Id
  else
    Result := 0;
end;

procedure TFormTariff.BtnSaveClick(Sender: TObject);

begin
  ModalResult := mrNone;

  // Check
  if EditName.Text = '' then
    AbortMessage('NameRequired', [], HelpKeyWord);

  // Save
  PanelEntry.SaveToTable;
  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormTariff.EditChange(Sender: TObject);

begin
  SetModified(True);
end;
//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormTariff.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormTariff.FormShow(Sender: TObject);
begin
  EditName.SetFocus;
end;

procedure TFormTariff.Display(const aId: TId; const aWithLock: TWithLock);

begin
  PanelEntry.ReadFromQuery(aId, 'SELECT Name FROM Tariffs WHERE Id = ' + IdSql(aId));
  SetModified(False);
end;

procedure TFormTariff.SetModified(const aState: boolean);
begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

end.
