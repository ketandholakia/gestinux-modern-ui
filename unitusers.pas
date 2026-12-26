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
unit UnitUsers;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Fileutil, Lresources, Forms, Controls, Graphics, Dialogs,
  Buttons, GCommon, GForm, GLabel, GEdit, GPanel, GButton,
  GDbConnection, GCheckbox;

type

  { TFormUsers }

  TFormUsers = class(TGForm)
    BtnOk: TGButton;
    BtnHelp: TGButton;
    EditNewPassword: TGEdit;
    EditNewPasswordAgain: TGEdit;
    EditOldPassword: TGEdit;
    EditShowPasswords: TGCheckBox;
    GPanel1: TGPanel;
    LabelChangePassword: TGLabel;
    PanelBottom: TGPanel;
    procedure BtnHelpClick(Sender: TObject);
    procedure BtnOkClick(Sender: TObject);
    procedure BtnOkEnabled(Sender: TObject);
    procedure EditShowPasswordsChange(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    { private declarations }
  public
    { public declarations }
    class function Launch: word; 
  end;

var
  FormUsers: TFormUsers;

implementation

uses UnitDatamodule, GDbIdentification ;

{$R *.lfm}

procedure TFormUsers.BtnOkClick(Sender: TObject);

var
  OldPassword : string ;

begin
  // check password entered
  if EditNewPassword.Text <> EditNewPasswordAgain.Text then
    AbortMessage ('PasswordsAreDifferent', [] );
  if EditNewPassword.Text = EditOldPassword.Text then
    AbortMessage ('OldAndNewPasswordsAreIdentical', [] );

  // check old password
  OldPassword := Datamodule1.Db.Password ;
  Datamodule1.Db.Connected := false ;
  Datamodule1.Db.Password:= EditOldPassword.Text;
  try
    Datamodule1.Db.Connected := true ;
  except
    ErrorMessage ( 'WrongOldPassword', [] );
    // reconnect with previous password
    Datamodule1.Db.Password := OldPassword;
    Datamodule1.Db.Connected := true ;
    exit ;
    end;

  Datamodule1.Db.Change_Password(EditNewPassword.Text);
  InformationMessage ('PasswordChanged', [] );

  // save password if previously saved
  if IniFileParam.ReadString (CurrentConfiguration, 'Password', '') <> '' then
    InifileParam.WriteString(CurrentConfiguration, 'Password', Crypt_Password(EditNewPassword.Text) );

  ModalResult := mrOk;
end;

procedure TFormUsers.BtnHelpClick(Sender: TObject);

begin
  DisplayHelp(HelpKeyWord);
end;

procedure TFormUsers.BtnOkEnabled(Sender: TObject);
begin
  BtnOk.Enabled := Datamodule1.Db.Connected;
end;

procedure TFormUsers.EditShowPasswordsChange(Sender: TObject);
begin
EditOldPassword.password := not EditShowPasswords.Checked ;
EditNewPassword.password := not EditShowPasswords.Checked ;
EditNewPasswordAgain.password := not EditShowPasswords.Checked ;
end;

procedure TFormUsers.FormShow(Sender: TObject);

begin
  EditOldPassword.Clear ;
  EditNewPassword.Clear ;
  EditNewPasswordAgain.Clear ;
  EditShowPasswords.Checked := false ;
  BtnOk.Enabled := false ;
  BtnOk.ModalResult := mrNone;
  EditOldPassWord.SetFocus ;
end;

class function TFormUsers.Launch: word;

begin
  if not Assigned(FormUsers) then
    Application.CreateForm(TFormUsers, FormUsers);
  Result := FormUsers.ShowModal;
end;

end.

