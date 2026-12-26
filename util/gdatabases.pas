 //**********************************************************//
 //    Copyright (c) 2010-2021 Martin RODOT                  //
 //                                                          //
 // The source code of the gestinux software is distributed  //
 // under the GNU General Public License (GPL)               //
 //                                                          //
 // This software is distributed in the hope that it will be //
 // useful, but without any warranty; without even the       //
 // implied warranty of merchantability or fitness for       //
 // a particular purpose.                                    //
 //**********************************************************//

unit GDatabases;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  FileUtil,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  Buttons,
  DbCtrls,
  StdCtrls,
  GNavbuttons,
  GDbgrid,
  GEdit,
  GEditButton,
  GForm,
  GButton,
  GLabel,
  GPanel,
  GDbConnection;

type

  { TFormDatabases }

  TFormDatabases = class(TGForm)
    BtnSelect: TGButton;
    BtnCreate: TGButton;
    ListBoxDatabases: TListBox;
    PanelBottom: TGPanel;
    LabelSelectADatabase: TGLabel;
    procedure BtnCreateClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure Formkeydown(Sender: Tobject; var Key: Word; Shift: Tshiftstate);
    procedure ListBoxDatabasesDblClick(Sender: TObject);
  public
    procedure FillDatabaseList;
  end;

var
  FormDatabases: TFormDatabases;

implementation

{$R *.lfm}

uses gcommon,
     lcltype,
     GTranslator,
     GTranslationsBase,
     GSplash,
     GDatabase;

// -----------------------------------------------------------------------------------------
//  When a Key is pressed
// -----------------------------------------------------------------------------------------
procedure TFormDatabases.Formkeydown(Sender: Tobject; var Key: Word;
  Shift: Tshiftstate);

begin
  if Key = VK_RETURN then
  begin
    Key := 0 ;
    ListBoxDatabasesDblClick(Sender);
  end;
end;

procedure TFormDatabases.FormCreate(Sender: TObject);

begin
  IsUtilForm := true ;
end;

//-----------------------------------------------------------
// Create the list of existing database to select
//-----------------------------------------------------------
procedure TFormDatabases.FillDatabaseList;
var
  DatabaseList: TStringList;
begin
  DatabaseList := TStringList.Create;
  try
    DatabaseList.AddStrings(FormDatabase.Connection.GetDatabasesList);
    if DataBaseList.Count = 0 then
      AbortMessage('NoDatabaseVisible', []);
    // Make list of existing databases
    FormDatabases.ListBoxDatabases.Items.Clear;
    FormDatabases.ListBoxDatabases.Items.AddStrings(DatabaseList);
    FormDatabases.ListBoxDatabases.Sorted:= True;
    FormDatabases.ListBoxDatabases.ItemIndex :=  FormDatabases.ListBoxDatabases.Items.IndexOf(FormDatabase.EditDatabase.Text);
  finally
    DatabaseList.Free;
  end;
end;

procedure TFormDatabases.BtnCreateClick(Sender: TObject);
var
  Databasename : string;
  I : integer;
begin
  Databasename := InputBox(TranslateMessage(ClassName,'DatabasenameInputTitle', []),
                           TranslateMessage(ClassName,'DatabasenameInputCaption', []),
                           '');
  if Databasename = '' then
    exit;
  I := ListBoxDatabases.Items.IndexOf (Databasename);
  if I >= 0 then
  begin
    ListBoxDatabases.ItemIndex := I;
    AbortMessage('DatabaseAlreadyExists', [Databasename] );
  end;

  // TODO: test reserved names like "MySql"

  SplashShow(Self, 'TFormDatabases', 'CreatingDatabase', [Databasename]);
  try
    FormDatabase.Connection.CreateDatabase(Databasename);
    FormDatabase.TryConnectDatabase(FormDatabase.Connection, Databasename, NeverCheck);
    if Assigned(FormDatabase.ProcCheckDatabase) then
      FormDatabase.ProcCheckDatabase(Self, AlwaysCheck);
    ListBoxDatabases.ItemIndex := ListBoxDatabases.Items.Add(Databasename);
    InformationMessage('DatabaseCreated', [Databasename]);
  except
    On e : exception do
      ErrorMessage('ErrorCreatingDatabase', [Databasename, e.message ]);
  end;

end;

//-------------------------------------------------------------------------------------------
//  DblClick in the list
//-------------------------------------------------------------------------------------------
procedure TFormDatabases.ListBoxDatabasesDblClick(Sender: TObject);
begin
  ModalResult := mrOk ;
end;

end.
