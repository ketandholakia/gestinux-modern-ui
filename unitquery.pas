//**********************************************************//
//    Copyright (c) 2010-2022 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitQuery;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  Fileutil,
  SynHighlighterSQL,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  Buttons,
  GCommon,
  GForm,
  GPanel,
  GButton,
  GMemo,
  GEdit;

type

  { TFormQuery }

  TFormQuery = class(TGForm)
    BtnSave: TGButton;
    EditSqlCode: TGMemo;
    EditName: TGEdit;
    GEntryPanel1: TGEntryPanel;
    PanelSqlBottom: TGPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    { private Declarations }
    FId: TId;
    FDistribution: boolean;
    FReportType: string;
    procedure Display;
  public
    { public Declarations }
    Modified: boolean;
    procedure SetModified(const aState: boolean);
    class function Launch(const aReportType: string; const aId: TId): TId;
  end;

var
  FormQuery: TFormQuery;

implementation

uses
  GDbConnection,
  GDbConnectionBase,
  UnitDatamodule;

{$R *.lfm}

procedure TFormQuery.BtnSaveClick(Sender: TObject);

var
  Query2: TGQuery;

begin
  ModalResult := mrNone;
  //--------- Check
  if trim(EditName.Text) = EmptyString then
    AbortMessage('NameRequired', []);

  if trim(EditSqlCode.Text) = EmptyString then
    AbortMessage('SqlCodeRequired', []);

  if FDistribution and (FId <> 0) then
  begin
    if (EditName.Text = Datamodule1.Db.SelectSql( //--
      'SELECT Name          ' + //-
      'FROM Queries         ' + //-
      'WHERE Id= ' + IdSql(FId))) then
      AbortMessage('DistributionCantBeModified', []);
    // Force creation of a new query
    FId := 0;
  end;

  if Datamodule1.Db.ExistingQuery( //--
    'SELECT 1          ' + //-
    'FROM Queries         ' + //-
    'WHERE Name = ' + StringSql(trim(EditName.Text)) + //-
    '  AND Id <> ' + IdSql(FId)) then
    AbortMessage('QueryNameAlreadyExists', []);

  //--------- Save
  try
    if FId = 0 then
      FId := DataModule1.Db.InsertSql('Queries',
        'Name,SqlCode,ReportType,Distribution', StringSql(Trim(EditName.Text)) +
        ',' + StringSql(Trim(EditSqlCode.Text)) + ',' +
        StringSql(FReportType) + ',' + BoolSql(False), 'Id')
    else
      DataModule1.Db.ExecSql(//-
        'UPDATE Queries SET                                   ' + //-
        '   Name = ' + StringSql(Trim(EditName.Text)) + ',    ' +
        '   SqlCode = ' + StringSql(Trim(EditSqlCode.Text)) + //-
        'WHERE Id = ' + IntToStr(FId));

    // update SqlCode
    Query2 := TGQuery.Create(Self);
    try
      Query2.Connection := Datamodule1.Db;
      Query2.Sql.Text := 'UPDATE Queries SET SqlCode = :SqlCode WHERE Id = :Id';
      StringsToParam(EditSqlCode.Lines, Query2.Params[0]);
      Query2.Params[1].AsInteger := FId;
      Query2.ExecSql;
    finally
      Query2.Free;
    end;
    Datamodule1.Db.Commit;
    SetModified(False);
    ModalResult := mrOk;
  except
    Datamodule1.Db.Rollback;
    raise;
  end;
end;

procedure TFormQuery.EditChange(Sender: TObject);
begin
  SetModified(True);
end;

procedure TFormQuery.FormShow(Sender: TObject);
begin
  EditName.SetFocus;
end;

procedure TFormQuery.Display;

var
  Query: TGQuery;

begin
  if FId = 0 then
  begin
    EditName.Clear;
    EditSqlCode.Clear;
  end
  else
  begin
    Query := TGQuery.Create(DataModule1.Db,
      'SELECT Name, SqlCode, ReportType, Distribution ' + //-
      'FROM Queries                                   ' + //-
      'WHERE Id = ' + IntToStr(FId), WITH_LOCK);
    EditName.Text := Query.Fields[0].AsString;
    FieldToStrings(Query.Fields[1], EditSqlCode.Lines);
    FReportType := Query.Fields[2].AsString;
    FDistribution := Query.Fields[3].AsBoolean;
  end;
  SetModified(False);
end;

procedure TFormQuery.SetModified(const aState: boolean);

begin
  BtnSave.Enabled := aState;
  Modified := aState;
end;

class function TFormQuery.Launch(const aReportType: string; const aId: TId): TId;

begin
  if not Assigned(FormQuery) then
    Application.CreateForm(TFormQuery, FormQuery);
  FormQuery.FId := aId;
  FormQuery.Display;
  FormQuery.FReportType := aReportType;
  Result := FormQuery.ShowModal;
end;

end.


