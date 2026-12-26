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

unit UnitContactTitles;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes, SysUtils, DB, FileUtil, LResources, Forms, Controls, Graphics,
  Dialogs, ExtCtrls, Buttons, DBCtrls, GCommon, GNavbuttons, gdbgrid,
  gdbconnection, gedit, GEditButton, GForm, GPanel, UnitImportCommon;

type

  { TFormContactTitles }

  TFormContactTitles = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    Panel1: TGPanel;
    QueryId: TLongintField;
    QueryName: TStringField;
    procedure ReturnKey; override;
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
  public
    SelectMode: boolean;
    class procedure Launch;
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
    class function Select(const aEdit: TGEditButton; var aId: TId): boolean;
  end;

var
  FormContactTitles: TFormContactTitles;

implementation

{$R *.lfm}

uses
  lcltype,
  GTranslations,
  UnitDatamodule,
  UnitContactTitle,
  UnitImport,
  UnitContactTitlesBase;

// -----------------------------------------------------------------------------------------
//  When a Key is pressed
// -----------------------------------------------------------------------------------------
procedure TFormContactTitles.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormContactTitles.FormShow(Sender: TObject);
begin
  Grid.SetFocus;
end;

//-------------------------------------------------------------------------------------------
//  Add a record
//-------------------------------------------------------------------------------------------
procedure TFormContactTitles.NavButtonsClickAdd(Sender: TObject);

begin
  Grid.OpenQuery(TFormContactTitle.Launch(0));
end;

//-------------------------------------------------------------------------------------------
//  Delete the record
//-------------------------------------------------------------------------------------------
procedure TFormContactTitles.NavButtonsClickDelete(Sender: TObject);

begin
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM Contacts WHERE ContactTitleId = ' +
    QueryId.AsString) then
    AbortMessage('ContactTitleReferencedByContact', []);

  if ConfirmationMessage('ConfirmDeleteContactTitle', []) = mrYes then
  begin
    DataModule1.Db.ExecSql('DELETE From ContactTitles WHERE Id = ' +
      Query.Fields[0].AsString);
    Datamodule1.Db.Commit;
    Grid.OpenQuery;
  end;
end;

//-------------------------------------------------------------------------------------------
//  Edit the record
//-------------------------------------------------------------------------------------------
procedure TFormContactTitles.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormContactTitle.Launch(Query.Fields[0].AsInteger));
end;

//-------------------------------------------------------------------------------------------
//  DblClick in the grid
//-------------------------------------------------------------------------------------------
procedure TFormContactTitles.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

//-------------------------------------------------------------------------------------------
//  To show the form
//-------------------------------------------------------------------------------------------
class procedure TFormContactTitles.Launch;

begin
  if FormContactTitles = nil then
    Application.CreateForm(TFormContactTitles, FormContactTitles);

  FormContactTitles.SelectMode := False;
  FormContactTitles.Grid.OpenQuery;
  FormContactTitles.ModalResult := mrCancel;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormContactTitles)
  else
    FormContactTitles.ShowModal;
end;

//-------------------------------------------------------------------------------------------
//  Select a record
//-------------------------------------------------------------------------------------------
class function TFormContactTitles.Select(const aEdit: TGEditButton;
  var aId: TId): boolean;

begin
  if FormContactTitles = nil then
    Application.CreateForm(TFormContactTitles, FormContactTitles);
  FormContactTitles.Grid.MultiSelect := False;
  FormContactTitles.SelectMode := True;
  FormContactTitles.Grid.OpenQuery;
  if aId > 0 then
    FormContactTitles.Query.Locate('Id', aId, []);
  FormContactTitles.ModalResult := mrCancel;
  Result := FormContactTitles.ShowModal = mrOk;
  if Result then
  begin
    aId := FormContactTitles.QueryId.AsInteger;
    aEdit.Text := FormContactTitles.QueryName.AsString;
  end;
end;

//------------------------------------------------------------------------
//  Call to import
//------------------------------------------------------------------------
class function TFormContactTitles.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitContactTitlesBase.ImportDefinition, aParamFileName);
end;

end.
