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

unit UnitUnit;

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

  { TFormUnit }

  TFormUnit = class(TGForm)
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditPlural: TGEdit;
    EditSingular: TGEdit;
    EntryPanel: TGEntryPanel;
    EditCode: TGEdit;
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
  FormUnit: TFormUnit;

implementation

{$R *.lfm}

uses
  GTranslations,
  GDbConnectionBase,
  unitdatamodule;

//-----------------------------------------------------------------------------
//   Create the form and show
//-----------------------------------------------------------------------------
class function TFormUnit.Launch(const aId: TId): TId;

begin
  if FormUnit = nil then
    Application.CreateForm(TFormUnit, FormUnit);
  FormUnit.Display(aId, WITH_LOCK);
  if FormUnit.ShowModal = mrOk then
    Result := FormUnit.EntryPanel.Id
  else
    Result := 0;
end;

{ TFormUnit }
procedure TFormUnit.BtnSaveClick(Sender: TObject);

begin
  ModalResult := mrNone;

  // Check
  if EditSingular.Text = '' then
    AbortMessage('SingularNameRequired', [], HelpKeyWord);
  if EditPlural.Text = '' then
    AbortMessage('PluralNameRequired', [], HelpKeyWord);

  // Save
  EntryPanel.SaveToTable;
  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormUnit.EditChange(Sender: TObject);

begin
  SetModified(True);
end;
//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormUnit.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormUnit.FormShow(Sender: TObject);
begin
  EditSingular.SetFocus;
end;

procedure TFormUnit.Display(const aId: TId; const aWithLock: TWithLock);

begin
  EntryPanel.ReadFromQuery(aId, //-
    'SELECT Singular,Plural,Code ' + //-
    'FROM Units                  ' + //-
    'WHERE Id = ' + IdSql(aId));
  SetModified(False);
  ActiveControl := EditSingular;
end;

procedure TFormUnit.SetModified(const aState: boolean);
begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

end.
