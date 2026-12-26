//**********************************************************//
//    Copyright (c) 2010-2022 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

unit UnitFiscalPeriod;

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
  GDateEdit,
  GCheckBox,
  GButton,
  GForm,
  GPanel,
  GEditButton;

type

  { TFormFiscalPeriod }

  TFormFiscalPeriod = class(TGForm)
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditActive: TGCheckBox;
    EditEndDate: TGDateEdit;
    EditStartDate: TGDateEdit;
    EntryPanel: TGEntryPanel;
    PanelBottom: TGPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormShow(Sender: TObject);
  public
    Modified: boolean;
    procedure Display(const aId: integer; const aWithLock: TWithLock);
    procedure SetModified(const aState: boolean);
    class function Launch(const aId: integer; const aEditMode: boolean): integer;
  end;

var
  FormFiscalPeriod: TFormFiscalPeriod;

implementation

{$R *.lfm}

uses
  GTranslations,
  GDbConnectionBase,
  UnitDatamodule;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormFiscalPeriod.Launch(const aId: integer;
  const aEditMode: boolean): integer;

begin
  if FormFiscalPeriod = nil then
    Application.CreateForm(TFormFiscalPeriod, FormFiscalPeriod);

  if aEditMode then
    FormFiscalPeriod.Display(aId, WITH_LOCK)
  else
    FormFiscalPeriod.Display(aId, WITHOUT_LOCK);

  if FormFiscalPeriod.ShowModal = mrOk then
    Result := FormFiscalPeriod.EntryPanel.Id
  else
    Result := 0;
end;

{ TFormFiscalPeriod }

procedure TFormFiscalPeriod.BtnSaveClick(Sender: TObject);

var
  DateMin, DateMax: TDateTime;

begin
  ModalResult := mrNone;

  // --------------Check ----------------------//
  // End Date must be after Start Date  !
  if EditStartDate.Date > EditEndDate.Date then
    AbortMessage('EndDateBeforeStartDate', [], 'Initial_setup');

  // overlapping FiscalYear  ?
  if Datamodule1.Db.ExistingQuery( //-
    'SELECT 1 FROM FiscalYears                                                 ' +
    'WHERE (Id <> ' + IntToStr(EntryPanel.Id) + ' )                            ' +
    '  AND ('+DateSql(EditStartDate.Date) + ' BETWEEN StartDate AND EndDate    ' +
    '       OR ' +DateSql(EditEndDate.Date) + ' BETWEEN StartDate AND EndDate) ') then
    AbortMessage('OverlappingPeriods', [''], 'Initial_setup');

  // gap ?
  DateMax := Datamodule1.Db.SelectSqlDate('SELECT MAX(EndDate) FROM FiscalYears');
  if (DateMax > 0) and (EditStartDate.Date > DateMax) and
    (EditStartDate.Date <> DateMax + 1) then
    AbortMessage('GapBeforeStartDate', [''], 'Initial_setup');

  DateMin := Datamodule1.Db.SelectSqlDate(  //-
     'SELECT MIN(StartDate) ' + //-
     'FROM FiscalYears      ' + //-
     'WHERE StartDate > '+DateSql(EditEndDate.Date));
  if (DateMin > 0) and (EditEndDate.Date < DateMin) and
    (EditEndDate.Date <> DateMin - 1) then
    AbortMessage('GapAfterEndDate', [''] );

  // Save
  EntryPanel.SaveToTable;
  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormFiscalPeriod.EditChange(Sender: TObject);

begin
  SetModified(True);
end;
//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormFiscalPeriod.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormFiscalPeriod.FormShow(Sender: TObject);
begin
  if ActiveControl <> nil then
    ActiveControl.SetFocus;
end;

//--------------------------------------------------------------------------
//  Display data on Form
//--------------------------------------------------------------------------
procedure TFormFiscalPeriod.Display(const aId: integer; const aWithLock: TWithLock);

var
  DateMax: TDateTime;
  Y, M, D: word;

begin
  EntryPanel.ReadFromQuery(aId,   //-
      'SELECT StartDate,EndDate,Active        ' + //-
      'FROM FiscalYears FYE                   ' + //-
      'WHERE Id = ' + IdSql(aId) );

  if aId = 0 then
  begin
    // new FiscalYear
    DateMax := Datamodule1.Db.SelectSqlDate('SELECT MAX(EndDate) FROM FiscalYears');
    if DateMax > 0 then
    begin
      // Default to day after last FiscalYear
      EditStartDate.Date := DateMax + 1;
      // Default to one year
      DecodeDate(EditStartDate.Date, Y, M, D);
      EditEndDate.Date := EncodeDate(Y + 1, M, D) - 1;
    end
    else
    begin
      DecodeDate(Now, Y, M, D);
      // Default to 1st of january, previous year
      EditStartDate.Date := EncodeDate(Y - 1, 1, 1);
      EditEndDate.Date := EncodeDate(Y - 1, 12, 31);
    end;
    // Checked by default when no other fiscal period is active
    EditActive.Checked := not Datamodule1.Db.ExistingQuery(
      'SELECT 1 FROM FiscalYears WHERE Active=1');
    SetModified(True);
    EditStartDate.Enabled := True;
    EditEndDate.Enabled := True;
    EditActive.Enabled := True;
    ActiveControl := EditStartDate;
  end
  else
  begin
    // Can change only end date, only if it is the last FiscalYear
    EditStartDate.Enabled := False;
    EditEndDate.Enabled := True;
    EditActive.Enabled := not EditActive.Checked;
    ActiveControl := EditEndDate;
    SetModified(False);
  end;
end;

procedure TFormFiscalPeriod.SetModified(const aState: boolean);

begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

end.
