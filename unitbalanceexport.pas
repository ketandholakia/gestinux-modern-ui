//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitBalanceExport;

{$mode objfpc}{$H+}

interface

uses UnitMenu,
  Classes, SysUtils, Fileutil, Lresources, Forms, Controls, Graphics, Dialogs,
  ExtCtrls, Buttons, Menus, GEdit, GButton, GForm,
  GPagecontrol, GCheckbox, GPanel, gcombobox, glabel, gspinedit, gdateedit;

type

  { TFormBalanceExport }

  TFormBalanceExport = class(TGForm)
    BtnSelectExportFile: TGButton;
    EditExportFileName: TGEdit;
    EditFieldSeparator: TGComboBox;
    EditPeriod: TGPeriodEdit;
    EditRootLength: TGSpinEdit;
    EditHeaders: TGCheckBox;
    BtnOk: TGButton;
    PanelBottom: TGPanel;
    PanelExportEntry: TGPanel;
    PanelExportFileName: TGPanel;
    SaveDialogExport: TSaveDialog;
    procedure BtnOkClick(Sender: TObject);
    procedure BtnSelectExportFileClick(Sender: TObject);
  private
    procedure Init;
    function SelectedDelimiter: char;
  public
    class procedure Launch;
  end;

var
  FormBalanceExport: TFormBalanceExport;

implementation

{$R *.lfm}

{ TFormBalanceExport }

uses
  GCommon,
  GTranslationsBase,
  GDbConnection,
  GDbConnectionBase,
  UnitDatamodule,
  UnitAccountingReports;

procedure TFormBalanceExport.Init;

begin
  EditExportFileName.Text := InifileParam.ReadString('FormBalanceExport', 'ExportFileName', '');
end;

//-----------------------------------------------------------------------------
//  Assigns a delimiter depending on the choice in the listbox
//-----------------------------------------------------------------------------
function TFormBalanceExport.SelectedDelimiter: char;

begin
  if Length(EditFieldSeparator.Text) = 1 then
    Result := EditFieldSeparator.Text[1]
  else if EditFieldSeparator.Text = '<TAB>' then
    Result := char(8)
  else
    begin
    result := chr(0);
    AbortMessage ( 'InvalidDelimiter', [EditFieldSeparator.Text] );
    end;
end;

class procedure TFormBalanceExport.Launch;

begin
  if FormBalanceExport = nil then
    Application.CreateForm(TFormBalanceExport, FormBalanceExport);
  FormBalanceExport.Init;
  if Assigned(FormMenu) and Assigned(FormMenu.Navigation) then
    FormMenu.Navigation.TabManager.OpenForm(FormBalanceExport)
  else
    FormBalanceExport.ShowModal;
end;


procedure TFormBalanceExport.BtnOkClick(Sender: TObject);

var
  Sql, WhereClause: string;
  AccountField : string ;
  StartDate, EndDate : TDateTime ;
  FileOut : TextFile ;
  Query : TGQuery ;

begin
  InifileParam.WriteString('FormBalanceExport', 'ExportFileName', EditExportFileName.Text );

  EditPeriod.Validate ;

  WhereClause    := '';

  // start date
  if EditPeriod.StartText <> '' then
  begin
    StartDate := EditPeriod.StartDate ;
    WhereClause    := AddWhereClause(WhereClause, 'M.MoveDate >= ' +DateSql(StartDate) );
  end;

  // end date
  if EditPeriod.EndText <> '' then
  begin
    EndDate := EditPeriod.EndDate ;
    WhereClause    := AddWhereClause(WhereClause, 'M.MoveDate <= ' + DateSql(EndDate) );
  end;

  WhereClause += GetANouveauToExclude(EditPeriod.StartDate,EditPeriod.EndDate);
  AccountField := 'substring(AC.Account,1,'+IntToStr(EditRootLength.Value)+')';

  Sql := 'SELECT '+AccountField+'AS Account, SUM(ML.Amount) ' + //-
    'FROM Moves M                                           ' + //-
    'INNER JOIN MoveLines ML ON ML.MoveNumber=M.MoveNumber  ' + //-
    'INNER JOIN Accounts AC ON AC.Id=ML.AccountId           ' + //-
    WhereClause + '                                         ' + //-
    'GROUP BY '+AccountField+'                              ' + //-
    'HAVING SUM(ML.Amount) <> 0                             ' + //-
    'ORDER BY '+AccountField ;

  Query := TGQuery.Create ( Datamodule1.Db, Sql );
  if Query.Eof then
  begin
    ErrorMessage('NoDataFound', []);
    exit;
  end;

  // open file
  AssignFile ( FileOut, EditExportFileName.Text );
  Rewrite ( FileOut );
  if EditHeaders.Checked then
    writeln ( FileOut, TranslateText(ClassName,'Account') + SelectedDelimiter +
              TranslateText(ClassName,'Debit') + SelectedDelimiter +
              TranslateText(ClassName,'Credit') );

  // export
  while not Query.Eof do
  begin
    write ( FileOut, Query.Fields[0].AsString + SelectedDelimiter );
    if Query.Fields[1].AsInteger > 0 then
      writeln ( FileOut, FormatAmount( Query.Fields[1].AsInteger) + SelectedDelimiter  )
    else
      writeln ( FileOut, SelectedDelimiter + FormatAmount( - Query.Fields[1].AsInteger ) );
    Query.Next ;
  end ;
  CloseFile ( FileOut );
  InformationMessage ('ExportCompleted', [] );
end;

//------------------------------------------------------------------------------
// Select export file
//------------------------------------------------------------------------------
procedure TFormBalanceExport.BtnSelectExportFileClick(Sender: TObject);

begin
  SaveDialogExport.Title:= TranslateText ( ClassName, BtnSelectExportFile.Name+'.Hint' );
  SaveDialogExport.Filter := TranslateText ( ClassName, 'ExportFilter');
  SaveDialogExport.FileName := EditExportFileName.Text;

  if EditExportFileName.Text = '' then
    SaveDialogExport.InitialDir := '' // home
  else
    SaveDialogExport.InitialDir := ExtractFileDir(EditExportFileName.Text);

  if SaveDialogExport.Execute then
  begin
    EditExportFileName.Text := SaveDialogExport.FileName;
  end;
end;

end.
