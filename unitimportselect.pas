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
unit UnitImportSelect;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  gcombobox, gbutton, gform;

type

  { TFormImportSelect }

  TFormImportSelect = class(TGForm)
    BtnOk: TGButton;
    EditImportData: TGComboBox;
    procedure BtnOkClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    { private declarations }
  public
    { public declarations }
  end;

var
  FormImportSelect: TFormImportSelect;

implementation

{$R *.lfm}

uses
  UnitImports,
  GTranslationsBase;

{ TFormImportSelect }

procedure TFormImportSelect.BtnOkClick(Sender: TObject);
begin
  ModalResult := mrNone;
  if EditImportData.ItemIndex < 0 then
    AbortMessage('SelectDataToBeImported', []);
  ModalResult := mrOk;
end;

// Fill Combobox
procedure TFormImportSelect.FormCreate(Sender: TObject);

var
  I: integer;

begin
  EditImportData.ClearItems;
  for I := low(ImportsAvailable) to high(ImportsAvailable) do
    EditImportData.Items.Add(TranslateText('TForm' + ImportsAvailable[I],
      'ItemNamePlural', ImportsAvailable[I]));
end;

end.
