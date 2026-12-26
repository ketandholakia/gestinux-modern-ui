//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitAccountingTemplates;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DB, FileUtil, LResources, Forms, Controls, Graphics,
  Dialogs, ExtCtrls, DBCtrls, UnitDataModule, Buttons, gdbgrid, gnavbuttons,
  gdbconnection, GEdit, GForm, GPanel;

type

  { TFormAccountingTemplates }

  TFormAccountingTemplates = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    PanelTop: TGPanel;
    QueryId: TLongintField;
    QueryJournalClass: TSmallintField;
    QueryJournalId: TLongintField;
    QueryJournalName: TStringField;
    QueryLanguage: TStringField;
    QueryMoveText: TStringField;
    QueryTemplateName: TStringField;
    procedure ReturnKey; override;
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure QueryJournalClassGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
    procedure QueryLanguageGetText(Sender: TField; var aText: string;
      DisplayText: boolean);

  public
    SelectMode: boolean;
    class function Launch: boolean;
  end;

var
  FormAccountingTemplates: TFormAccountingTemplates;

implementation

{$R *.lfm}

uses
  GCommon,
  GTranslationsBase,
  UnitAccountingTemplate,
  UnitJournals;

//-------------------------------------------------------------------------------------------
// Manage table
//-------------------------------------------------------------------------------------------
class function TFormAccountingTemplates.Launch: boolean;

begin
  if FormAccountingTemplates = nil then
    Application.CreateForm(TFormAccountingTemplates, FormAccountingTemplates);

  FormAccountingTemplates.SelectMode := False;
  FormAccountingTemplates.Query.Filtered := False;
  FormAccountingTemplates.Grid.OpenQuery;
  FormAccountingTemplates.ModalResult := mrCancel;
  Result := FormAccountingTemplates.ShowModal = mrOk;
end;

//----------------------------------------------------------------
//  Close when a row is double-clicked
//----------------------------------------------------------------
procedure TFormAccountingTemplates.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

procedure TFormAccountingTemplates.QueryJournalClassGetText(Sender: TField;
  var aText: string; DisplayText: boolean);

begin
  aText := LibClassJournal(QueryJournalClass.AsInteger);
end;

procedure TFormAccountingTemplates.QueryLanguageGetText(Sender: TField;
  var aText: string; DisplayText: boolean);

begin
  aText := GetLanguageText(QueryLanguage.AsString);
end;

//-------------------------------------------------------------------------------------------
//  Return Key or DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormAccountingTemplates.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormAccountingTemplates.NavButtonsClickAdd(Sender: TObject);
begin
  Grid.OpenQuery(TFormAccountingTemplate.Launch(0));
end;

procedure TFormAccountingTemplates.NavButtonsClickDelete(Sender: TObject);

begin
  if ConfirmationMessage('DeleteAccountingTemplate', []) <> mrYes then
    Abort;
  DataModule1.Db.ExecSql('DELETE FROM MoveTemplates WHERE Id=' + QueryId.AsString);
  DataModule1.Db.Commit;
  Grid.OpenQuery;
end;

procedure TFormAccountingTemplates.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormAccountingTemplate.Launch(Query.Fields[0].AsInteger));
end;

end.
