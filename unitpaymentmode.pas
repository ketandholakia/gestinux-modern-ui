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

unit UnitPaymentMode;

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
  Grids,
  GCommon,
  GDbConnection,
  GEdit,
  GGrid,
  GForm,
  GMemo,
  GButton,
  GPanel;

type

  { TFormPaymentMode }

  TFormPaymentMode = class(TGForm)
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditInvoiceText: TGMemo;
    EditName: TGEdit;
    Grid: TGGrid;
    PanelBottom: TGPanel;
    PanelEntry: TGEntryPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormShow(Sender: TObject);
    procedure GridColRowInserted(Sender: TObject; IsColumn: boolean;
      sIndex, tIndex: integer);
    procedure GridGetCellSelectable(Sender: TObject; ACol, ARow: integer;
      var Value: boolean);
    procedure GridGetEditText(Sender: TObject; ACol, ARow: integer;
      var Value: string);
    procedure GridGetRowEmpty(Sender: TObject; ARow: integer; var Value: boolean);
    procedure GridSetEditText(Sender: TObject; ACol, ARow: integer;
      const Value: string);
    procedure GridValidateEntry(Sender: TObject; aCol, aRow: integer;
      const OldValue: string; var NewValue: string);
  private
    procedure ToggleNewDuesAllowed(aAllowed: boolean);
    function TotalPercent(const aExceptedRow: integer): integer;
    procedure ValidDelay(const aRow: integer; var NewValue: string);
    procedure ValidPaymentDay(const aRow: integer; var NewValue: string);
    procedure ValidPercent(const aRow: integer; var NewValue: string);
    { private Declarations }
  public
    { public Declarations }
    Modified: boolean;
    DefaultSalesAccountId: TId;
    InvoiceLayoutId: TId;
    procedure Display(const aId: TId; const aWithLock: TWithLock);
    procedure SetModified(const aState: boolean);
    class function Launch(const aId: TId): TId;
  end;

var
  FormPaymentMode: TFormPaymentMode;

implementation

{$R *.lfm}

uses
  GTranslations,
  GDbConnectionBase,
  UnitDatamodule;

const
  Col_Percent = 0;
  Col_DelayInDays = 1;
  Col_PaymentDay = 2;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormPaymentMode.Launch(const aId: TId): TId;

begin
  if FormPaymentMode = nil then
    Application.CreateForm(TFormPaymentMode, FormPaymentMode);
  FormPaymentMode.Display(aId, WITH_LOCK);
  FormPaymentMode.ActiveControl := FormPaymentMode.EditName;
  if FormPaymentMode.ShowModal = mrOk then
    Result := FormPaymentMode.PanelEntry.Id
  else
    Result := 0;
end;

{ TFormPaymentMode }
procedure TFormPaymentMode.BtnSaveClick(Sender: TObject);

var
  R: integer;
  Delay, PaymentDay: string;
  Total: TPercent;

begin
  ModalResult := mrNone;

  // Check
  if EditName.Text = '' then
    AbortMessage('NameRequired', [], HelpKeyWord);

  Grid.ValidateGrid;

  // Total must be 100 %
  Total := 0;
  for R := 1 to Grid.RowCount - 1 do
    Total += DecodePercent(Grid.cells[Col_Percent, R]);

  if Total <> 10000 then
    AbortMessage('TotalPercentMustBe100', [FormatPercent(10000),
      FormatPercent(Total)]);

  // Save
  PanelEntry.SaveToTable;
  Datamodule1.Db.ExecSql('DELETE FROM PaymentModesDues ' + //-
    'WHERE PaymentModeId = ' + IdSql(PanelEntry.Id));
  R := 0;
  for R := 1 to Grid.RowCount - 1 do
    if Grid.Cells[Col_Percent, R] <> '' then
    begin
      PaymentDay := trim(Grid.Cells[Col_PaymentDay, R]);
      if PaymentDay = '' then
        PaymentDay := '0';
      Delay := Grid.Cells[Col_DelayInDays, R];
      if Delay = '' then
        Delay := '0';
      Datamodule1.Db.InsertSql('PaymentModesDues',
        'PaymentModeId,Percent,DelayInDays,PaymentDay',
        IdSql(PanelEntry.Id) + ',' + IntToStr(
        DecodePercent(Grid.Cells[Col_Percent, R])) + ',' + Delay +
        ',' + PaymentDay,
        'Id');
    end;

  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormPaymentMode.EditChange(Sender: TObject);

begin
  SetModified(True);
end;

procedure TFormPaymentMode.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  // workaround for bug 34930
  Grid.Options := Grid.Options - [goAlwaysShowEditor];
end;

//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormPaymentMode.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormPaymentMode.FormShow(Sender: TObject);
begin
  // workaround for bug 34930
  Grid.Options := Grid.Options + [goAlwaysShowEditor];
end;

function TFormPaymentMode.TotalPercent(const aExceptedRow: integer): integer;

var
  R: integer;

begin
  Result := 0;
  for R := Grid.FixedRows to Grid.RowCount - 1 do
    if (R <> aExceptedRow) and (Grid.Cells[Col_Percent, R] <> '') then
      Result += DecodePercent(Grid.Cells[Col_Percent, R]);
end;

procedure TFormPaymentMode.ValidDelay(const aRow: integer; var NewValue: string);

var
  R, D: integer;

begin
  if NewValue <> '' then
  begin
    try
      D := StrToInt(NewValue);
    except
      AbortMessage('DelayIsInvalid', [aRow]);
    end;

    NewValue := IntToStr(D);
    if (D < 0) or (D > 180) then
      AbortMessage('DelayIsInvalid', [aRow]);
  end
  else
    D := 0;

  NewValue := IntToStr(D);

  for R := Grid.FixedRows to Grid.RowCount - 1 do
    if (R <> aRow) and (Grid.Cells[Col_DelayInDays, R] = NewValue) then
      AbortMessage('DelayIsAlreadyPresent', [R]);

  Grid.InvalidateCell(Col_PaymentDay, aRow);
end;


procedure TFormPaymentMode.GridColRowInserted(Sender: TObject;
  IsColumn: boolean; sIndex, tIndex: integer);

begin
  Assert(not IsColumn);
  Grid.Cells[Col_Percent, sIndex] := FormatPercent(10000 - TotalPercent(sIndex));
end;

procedure TFormPaymentMode.GridGetCellSelectable(Sender: TObject;
  ACol, ARow: integer; var Value: boolean);
begin
  Value := (aCol <> Col_PaymentDay) or (Grid.Cells[Col_DelayInDays, ARow] <> '0');
end;

procedure TFormPaymentMode.GridGetEditText(Sender: TObject;
  ACol, ARow: integer; var Value: string);

begin
  ToggleNewDuesAllowed(TotalPercent(0) < 10000);
end;

procedure TFormPaymentMode.GridGetRowEmpty(Sender: TObject; ARow: integer;
  var Value: boolean);
begin
  // no percent entered
  Value := (Grid.Cells[Col_Percent, ARow] = '');
end;

procedure TFormPaymentMode.ToggleNewDuesAllowed(aAllowed: boolean);

begin
  if aAllowed then
  begin
    Grid.GOptions := Grid.GOptions + [ggoInsertRow];
    Grid.Options := Grid.Options + [goAutoAddRows];
  end
  else
  begin
    Grid.GOptions := Grid.GOptions - [ggoInsertRow];
    Grid.Options := Grid.Options - [goAutoAddRows];
  end;
end;


procedure TFormPaymentMode.GridSetEditText(Sender: TObject;
  ACol, ARow: integer; const Value: string);

var
  NValue: string;
  Percent: TPercent;

begin
  if aCol = Col_Percent then
  begin
    // Percent modified
    if Value = '' then
    begin
      // percent will be computed : can't add or insert rows
      ToggleNewDuesAllowed(False);
    end
    else
    begin
      NValue := TrimRight(stringReplace(Value, '%', '', [rfReplaceAll]));
      try
        Percent := DecodeAmount(NValue);
        ToggleNewDuesAllowed(Percent + TotalPercent(aRow) < 10000);
      except
      end;
    end;
  end;
end;

//----------------------------------------------------------------------------
//  Validates %
//----------------------------------------------------------------------------
procedure TFormPaymentMode.ValidPercent(const aRow: integer; var NewValue: string);

var
  Percent: integer;

begin
  if NewValue = '' then
    // compute remaining
    Percent := 10000 - TotalPercent(aRow)
  else
  begin
    Percent := DecodePercent(NewValue);
    if Percent + TotalPercent(aRow) > 10000 then
      AbortMessage('DuePercentTotalMustBe100', [], '');
  end;
  NewValue := FormatPercent(Percent);
end;

//----------------------------------------------------------------------------
//  Validates Days
//----------------------------------------------------------------------------
procedure TFormPaymentMode.ValidPaymentDay(const aRow: integer; var NewValue: string);

var
  Day: integer;

begin
  if NewValue = '' then
    // no payment day
    exit
  else
  begin
    try
      Day := StrToInt(NewValue);
    except
      AbortMessage('EnterDayOfMonth', []);
    end;

    if not (Day in [1..31]) then
      AbortMessage('EnterDayOfMonth', []);

    if Day in [28..30] then
      NewValue := '31';

  end;
end;

procedure TFormPaymentMode.GridValidateEntry(Sender: TObject;
  aCol, aRow: integer; const OldValue: string; var NewValue: string);
begin
  if Grid.IsRowEmpty(aRow) then
    exit;

  if ActiveControl = BtnCancel then
  begin
    Grid.CancelRow(Grid.Row);
    exit;
  end;

  case aCol of
    Col_Percent: ValidPercent(aRow, NewValue);
    Col_DelayInDays: ValidDelay(aRow, NewValue);
    Col_PaymentDay: ValidPaymentDay(aRow, NewValue);
  end;

  if OldValue <> NewValue then
    SetModified(True);

end;

procedure TFormPaymentMode.Display(const aId: TId; const aWithLock: TWithLock);

var
  Query: TGQuery;
  R: integer;

begin
  Grid.DeleteAllRows;
  R := 0;
  if aId = 0 then
    Grid.AddRow;

  PanelEntry.ReadFromQuery(aId,
    'SELECT PM.Name, PM.InvoiceText ' + //-
    'FROM PaymentModes PM           ' + //-
    'WHERE PM.Id = ' + IdSql(aId), aWithLock);

  if aId > 0 then
  begin
    // Fill table of dues
    Query := TGQuery.Create(DataModule1.Db, //-
      'SELECT PMD.Percent,PMD.DelayInDays,PMD.PaymentDay ' + //-
      'FROM PaymentModesDues PMD                         ' + //-
      'WHERE PMD.PaymentModeId =' + IdSql(aId) + '       ' + //-
      'ORDER BY PMD.PaymentModeId, PMD.DelayInDays');

    while not Query.EOF do
    begin
      Inc(R);
      Grid.AddRow;
      Grid.Cells[Col_Percent, R] := FormatPercent(Query.Fields[0].AsInteger);
      Grid.Cells[Col_DelayInDays, R] := Query.Fields[1].AsString;
      if Query.Fields[2].AsInteger = 0 then
        Grid.Cells[Col_PaymentDay, R] := ''
      else
        Grid.Cells[Col_PaymentDay, R] := Query.Fields[2].AsString;
      Query.Next;
    end;
    Grid.SetColDefaultSize;
  end;

  Grid.Row := 1;
  Grid.Col := Col_Percent;
  ToggleNewDuesAllowed(TotalPercent(0) < 10000);
  SetModified(False);
end;

procedure TFormPaymentMode.SetModified(const aState: boolean);

begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

end.







