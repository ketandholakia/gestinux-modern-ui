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

unit UnitJournal;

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
  GEditButton,
  GDateEdit,
  GCheckBox,
  GComboBox,
  GForm,
  GButton,
  GPanel;

type

  { TFormJournal }

  TFormJournal = class(TGForm)
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditCloseDate: TGDateEdit;
    EditCode: TGEdit;
    EditJournalClass: TGComboBox;
    EditLinkedAccount: TGEditButton;
    EditManualEntry: TGCheckBox;
    EditName: TGEdit;
    PanelBottom: TGPanel;
    PanelEntry: TGEntryPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditJournalClassChange(Sender: TObject);
    procedure EditLinkedAccountButtonClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormShow(Sender: TObject);
  private
    procedure Display( const aId : TId);
  public
    Modified: boolean;
    procedure SetModified(const aState: boolean);
    procedure Translate; override;
    class function Launch(const aId: TId): TId;
  end;

var
  FormJournal: TFormJournal;

implementation

{$R *.lfm}

uses
   GTranslations,
   GDbConnectionBase,
   UnitDatamodule,
   UnitAccounts,
   UnitJournals;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormJournal.Launch(const aId: TId): TId;

begin
  if FormJournal = nil then
    Application.CreateForm(TFormJournal, FormJournal);
  FormJournal.Display(aId);
  if FormJournal.ShowModal = mrOk then
    Result := FormJournal.PanelEntry.Id
  else
    Result := 0;
end;

{ TFormJournal }

//-----------------------------------------------------------------------------
// Check valid fields and insert or update
//-----------------------------------------------------------------------------

procedure TFormJournal.BtnSaveClick(Sender: TObject);

begin
  ModalResult := mrNone;

  // Check
  if EditCode.Text = '' then
    AbortMessage('JournalCodeRequired', [], 'Journals');

  if EditCode.Text = '' then
    AbortMessage('JournalNameRequired', [], 'Journals');

  // Journal class
  if EditJournalClass.ItemIndex < 0 then
    AbortMessage('JournalClassRequired', [], 'Journals');

  // Valid close date
  if EditCloseDate.Text <> '' then
    try
      GStrToDate(EditCloseDate.Text);
    except
      AbortMessage('InvalidCloseDate', [EditCloseDate.Text], 'Journals');
    end;

  PanelEntry.SaveToTable;
  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

//-------------------------------------------------------------------------------------
//  Linked account is visible only for Cash or Sales Journals
//-------------------------------------------------------------------------------------
procedure TFormJournal.EditJournalClassChange(Sender: TObject);

var
  C: integer;

begin
  C := StrtoIntDef(EditJournalClass.ItemIndexCode, -1);
  EditLinkedAccount.Visible := (C in [Journal_cash, Journal_sales]);
  EditChange(Self);
end;

//-------------------------------------------------------------------------------------
//  Select a linked account
//-------------------------------------------------------------------------------------
procedure TFormJournal.EditLinkedAccountButtonClick(Sender: TObject);

begin
  TFormAccounts.Select(EditLinkedAccount);
end;

procedure TFormJournal.EditChange(Sender: TObject);

begin
  SetModified(True);
end;
//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormJournal.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormJournal.FormShow(Sender: TObject);

begin
  if EditCode.ReadOnly then
    EditName.SetFocus
  else
    EditCode.SetFocus;
end;

//-----------------------------------------------------------------------------
// Clear or Display fields values
//-----------------------------------------------------------------------------
procedure TFormJournal.Display(const aId: TId);

begin
  PanelEntry.ReadFromQuery(aId, //-
    'SELECT J.Code, J.Name, J.ManualEntry, J.CloseDate,            ' + //-
    '       J.JournalClass,                                        ' + //-
    '       AC.Id as LinkedAccountId, AC.Name as LinkedAccountText ' + //-
    'FROM Journals J                                               ' + //-
    'LEFT JOIN Accounts AC ON AC.Id=J.LinkedAccountId              ' + //-
    'WHERE J.Id = ' + IdSql(aId));
  if aId=0 then
    EditManualEntry.Checked := True ;
  EditJournalClassChange(Self);
  SetModified(False);
end;

procedure TFormJournal.Translate;

var
  I: word;
  P: integer;

begin
  inherited Translate;
  // fill EditJournalClass PickList
  P := EditJournalClass.ItemIndex;
  EditJournalClass.ClearItems;
  for I := Low(JournalClass) to High(JournalClass) do
    EditJournalClass.AddItem(LibClassJournal(JournalClass[I]),
      IntToStr(JournalClass[I]));
  EditJournalClass.ItemIndex := P;
end;

procedure TFormJournal.SetModified(const aState: boolean);
begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

end.
