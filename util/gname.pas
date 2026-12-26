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

unit GName;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Fileutil, Lresources, Forms, Controls, Graphics,
  Dialogs, ExtCtrls, Buttons,
  GEdit, GButton, GForm, GPanel;

type

  { TFormName }

  TFormName = class(TGForm)
    BtnSave: TGButton;
    EditName: TGEdit;
    BtnCancel: TGButton;
    PanelBottom: TGPanel;
    procedure EditChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    FSection: string;
    FTitleCaption: string;
    FQuestionName: string;
  public
    { public Declarations }
    Modified: boolean;
    procedure Translate; override;
    class function InputName(const aSection, aTitle, aQuestion, aDefault: string
      ): string;
    procedure SetModified(const aState: boolean);
  end;

var
  FormName: TFormName;

implementation

{$R *.lfm}

uses
  GCommon,
  GTranslations,
  GTranslationsBase;

//-----------------------------------------------------------------------------
//   Create the form to input any string
//-----------------------------------------------------------------------------
class function TFormName.InputName(const aSection, aTitle, aQuestion, aDefault: string): string;

begin
  if FormName = nil then
    Application.CreateForm(TFormName, FormName);
  FormName.FSection := aSection;
  FormName.FTitleCaption := aTitle;
  FormName.FQuestionName := aQuestion;
  FormName.EditName.Text := aDefault;
  FormName.Translate;
  FormName.SetModified(True);
  if FormName.ShowModal = mrOk then
    Result := FormName.EditName.Text
  else
    abort;
end;

procedure TFormName.EditChange(Sender: TObject);

begin
  SetModified(True);
end;

procedure TFormName.FormCreate(Sender: TObject);

begin
  FTitleCaption := '';
  FSection := '';
end;

procedure TFormName.FormShow(Sender: TObject);
begin
  EditName.SetFocus;
end;

procedure TFormName.Translate;

begin
  inherited Translate;
  Caption := TranslateText(FSection, FTitleCaption, FTitleCaption);
  EditName.Caption := TranslateText(FSection, FQuestionName + '.Caption', FQuestionName);
  EditName.Hint := TranslateText(FSection, FQuestionName + '.Hint', '');
end;

procedure TFormName.SetModified(const aState: boolean);
begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

end.
