//**********************************************************//
//    Copyright (c) 2010-2021 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit GDbidentification;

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
  Buttons,
  GForm,
  GEdit,
  GCheckBox,
  GButton,
  GLabel,
  GPanel;

const
  Salt = 19;

function Crypt_Password(const Pass: string): string;

type

  { TFormIdentification }

  TFormIdentification = class(TGForm)
    BtnCancel: TGButton;
    BtnOk: TGButton;
    EditPassword: TGEdit;
    EditStorePassword: TGCheckBox;
    EditShowPassword: TGCheckBox;
    EditUserName: TGEdit;
    PanelEntry: TGPanel;
    GPanelBottom: TGPanel;
    LabelInformation: TGLabel;
    procedure BtnOkClick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure EditPasswordChange(Sender: TObject);
    procedure EditShowPasswordChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    FSection : string;
    FDatabaseName: string; // informational, to display appropriate message
    FHostName: string; // informational, to display appropriate message
    procedure ReadUserAndPass ( const aSection : string );
    procedure DisplayInformationMessage;
    procedure SetDatabaseName(const aSection, aDatabaseName, aHostName: string);
    procedure SaveUserAndPass ( const aSection : string );
  protected
    procedure Translate; override;
  public
    class procedure Init(const aSection, aDatabaseName, aHostName : string);
    function Databasename : string;
  end;

var
  FormIdentification: TFormIdentification;

implementation

uses
    GCommon
  , GDatabase
  , GTranslationsBase;

{$R *.lfm}

procedure TFormIdentification.FormCreate(Sender: TObject);
begin
  IsUtilForm := true ;
end;

//-----------------------------------------------------------------
// Mark username or password changed
//----------------------------------------------------------------
procedure TFormIdentification.EditChange(Sender: TObject);

begin
  Tag := 1;
end;

procedure TFormIdentification.BtnOkClick(Sender: TObject);
begin
  SaveUserAndPass(FSection);
end;

//------------------------------------------------------------------------------
// Password can be optionnaly shown only after it was cleared by user.
// Not after reading from config
//------------------------------------------------------------------------------
procedure TFormIdentification.EditPasswordChange(Sender: TObject);

begin
  // EditShowPassword.Enabled doesn't work here ???
  EditShowPassword.Visible := EditShowPassword.Visible or (EditPassword.Text = '');
  EditChange(Sender);
end;

//------------------------------------------------------------------------------
//  Password visible or not
//------------------------------------------------------------------------------
procedure TFormIdentification.EditShowPasswordChange(Sender: TObject);
begin
  EditPassword.Password:= not EditShowPassword.Checked;
end;

//-----------------------------------------------------------------
// Display information message
//----------------------------------------------------------------
procedure TFormIdentification.DisplayInformationMessage;
begin
  if FDatabaseName = '' then
    LabelInformation.Caption :=
      TranslateMessage('TFormDatabase', 'ConnectingToServer', [FHostName])
  else
    LabelInformation.Caption :=
      TranslateMessage('TFormDatabase', 'ConnectingToDatabase', [FDatabaseName, FHostName]);
end;

procedure TFormIdentification.FormShow(Sender: TObject);

begin
  EditShowPassword.Checked := false;
  EditUserName.SetFocus;
end;

procedure TFormIdentification.SetDatabaseName(const aSection, aDatabaseName, aHostName: string);

begin
  FSection := aSection;
  FDatabaseName := aDatabaseName;
  FHostName := aHostName;
  DisplayInformationMessage;
end;

procedure TFormIdentification.Translate;

begin
  inherited Translate;
  DisplayInformationMessage;
end;

//-----------------------------------------------------------------
// Decode Hexadecimal
//----------------------------------------------------------------
function HexToDec(Str: string): integer;
var
  i, M: integer;
begin
  Result := 0;
  M := 1;
  Str := AnsiUpperCase(Str);
  for i := Length(Str) downto 1 do
  begin
    case Str[i] of
      '1'..'9': Result := Result + (Ord(Str[i]) - Ord('0')) * M;
      'A'..'F': Result := Result + (Ord(Str[i]) - Ord('A') + 10) * M;
    end;
    M := M shl 4;
  end;
end;

//-----------------------------------------------------------------
// Decrypt password string
//-----------------------------------------------------------------
function Decrypt_Password(const CryptedPass: string): string;

var
  Temp: string;
  I: integer;

begin
  Result := '';
  for I := 0 to (length(CryptedPass) div 2) - 1 do
  begin
    Temp := copy(CryptedPass, 2 * I + 1, 2);
    Result += Chr(HexToDec(Temp));
  end;
  Result := copy(Decrypt(Result, Salt), 4, Length(Result) - 6);
end;

//-----------------------------------------------------------------
// Crypt password string
// Converted to Hexadecimal to avoid issues with Character sets
// We must store the exact password to send it to the db server
// Obviously, whoever find this source can find the passwords stored
//-----------------------------------------------------------------
function Crypt_Password(const Pass: string): string;

var
  Temp: string;
  I, V: integer;

begin
  Result := '';
  Temp := Encrypt('123' + Pass + '456', Salt);
  for i := 1 to length(Temp) do
  begin
    V := Ord(Temp[I]);
    Result := Result + Format('%2x', [V]);
  end;
end;

//-----------------------------------------------------------------
// Read username and password from inifile
//-----------------------------------------------------------------
procedure TFormIdentification.ReadUserAndPass(const aSection: string);

var
  PassLu: string;

begin
  EditUsername.Text := InifileParam.ReadString(aSection, 'Username', '');
  PassLu := InifileParam.ReadString(aSection, 'Password', '');
  EditStorePassword.Checked := InifileParam.ValueExists(aSection, 'Password');
  EditPassword.Text := Decrypt_Password(PassLu);
  // EditShowPassword.Enabled doesn't work here ???
  EditShowPassword.Checked := false;
  EditShowPassword.Visible := false;
  Tag := 0;
end;

//-----------------------------------------------------------------
// Write username and password to inifile
//-----------------------------------------------------------------

procedure TFormIdentification.SaveUserAndPass( const aSection : string );

begin
  InifileParam.WriteString(aSection, 'Username', EditUsername.Text);
  if FormIdentification.EditStorePassword.Checked then
    InifileParam.WriteString(aSection, 'Password', Crypt_Password(EditPassword.Text))
  else
    InifileParam.DeleteKey(aSection, 'Password');
  Tag := 0;
end;

//-----------------------------------------------------------------
// Create form, read identification parameters but do not show
//-----------------------------------------------------------------
class procedure TFormIdentification.Init(const aSection, aDatabaseName, aHostName : string );
begin
  if FormIdentification = nil then
  begin
    Application.CreateForm(TFormIdentification, FormIdentification);
    FormIdentification.FSection := '?';
  end;
  if aSection <> FormIdentification.FSection then
  begin
    FormIdentification.ReadUserAndPass(aSection);
    if (FormIdentification.EditPassword.Text = '') and (aDatabaseName <> '') then
      // specific database password not found, looking for a saved server password
      FormIdentification.ReadUserAndPass('Server ' + aHostName);
  end;
  FormIdentification.SetDatabaseName(aSection, aDatabaseName, aHostName );
end;

function TFormIdentification.Databasename: string;
begin
  Result := FDatabasename;
end;

end.
