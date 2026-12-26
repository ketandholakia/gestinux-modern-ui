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

unit UnitCountry;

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
  GCommon,
  GDbConnection,
  GEdit,
  GButton,
  GForm,
  GPanel;

const
  EN_US = 'en_US';

type

  { TFormCountry }

  TFormCountry = class(TGForm)
    BtnSave: TGButton;
    BtnCancel: TGButton;
    EditCode: TGEdit;
    EditName: TGEdit;
    EditNameEnglish: TGEdit;
    Panel1: TGPanel;
    PanelBottom: TGPanel;
    procedure BtnSaveClick(Sender: TObject);
    procedure EditCodeChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormShow(Sender: TObject);


  public
    FCountryCodeId, FId: integer;
    Modified: boolean;
    procedure Display(const aCountryCodeId: TId; const aWithLock: TWithLock);
    procedure SetModified(const aState: boolean);
    procedure Translate; override;
    class function Launch(const aCountryCodeId: TId): TId;
  end;

var
  FormCountry: TFormCountry;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  GDbConnectionBase,
  Unitdatamodule;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormCountry.Launch(const aCountryCodeId: TId): TId;
begin
  if FormCountry = nil then
    Application.CreateForm(TFormCountry, FormCountry);
  FormCountry.Display(aCountryCodeId, WITH_LOCK);
  if FormCountry.ShowModal = mrOk then
    Result := FormCountry.FCountryCodeId
  else
    Result := aCountryCodeId;
end;

//-----------------------------------------------------------------------------
//   Insert or update
//-----------------------------------------------------------------------------
procedure TFormCountry.BtnSaveClick(Sender: TObject);

begin
  ModalResult := mrNone;

  // Check
  if Length(EditCode.Text) <> 2 then
    AbortMessage('CountryCodeRequired', [], HelpKeyWord);

  if EditName.Text = '' then
    AbortMessage('CountryNameRequired', [], HelpKeyWord);

  // unique ?
  if (FCountryCodeId = 0) and DataModule1.Db.ExistingQuery(
    'SELECT 1 FROM CountryCodes WHERE Code = ' + StringSql(Trim(EditCode.Text))) then
    AbortMessage('CountryCodeExisting', [], HelpKeyWord);

  if FCountryCodeId = 0 then
  begin
    // create new country code
    FCountryCodeId := DataModule1.Db.InsertSql('CountryCodes', 'Code',
      StringSql(Trim(EditCode.Text)), 'Id');
  end;

  // Save
  if FId = 0 then
    FId := DataModule1.Db.InsertSql('Countries',
      'CountryCodeId,CountryCode,CountryName,UserLanguage',
      IdSql(FCountryCodeId) + ',' + StringSql(Trim(EditCode.Text)) +
      ',' + StringSql(Trim(EditName.Text)) + ',' + StringSql(GetCurrentLanguage), 'Id')
  else
    DataModule1.Db.ExecSql(
      'UPDATE Countries SET ' + 'CountryName = ' + StringSql(Trim(EditName.Text)) +
      ' WHERE Id = ' + IdSql(FId));
  SetModified(False);
  Datamodule1.Db.Commit;
  ModalResult := mrOk;
end;

procedure TFormCountry.EditCodeChange(Sender: TObject);
begin
  SetModified(True);
end;
//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormCountry.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormCountry.FormShow(Sender: TObject);
begin
  EditName.SetFocus;
  EditCode.Enabled := EditCode.Text = EmptyString;
  if EditCode.Text = EmptyString then
    EditCode.SetFocus;
end;

procedure TFormCountry.Translate;
begin
  inherited Translate;
  EditNameEnglish.Visible := GetCurrentLanguage <> EN_US;
end;

procedure TFormCountry.Display(const aCountryCodeId: TId; const aWithLock: TWithLock);

var
  Query: TGQuery;

begin
  if aCountryCodeId = 0 then
  begin
    FId := 0;
    EditCode.Text := '';
    EditName.Text := EmptyString;
    EditNameEnglish.Text := EmptyString;
    EditCode.Enabled := True;
  end
  else
  begin
    Query := TGQuery.Create(DataModule1.Db,
      'SELECT CN.Id, CC.Code,                                      ' + //-
      '       COALESCE(CN.CountryName,CNEN.CountryName),           ' + //-
      '       CNEN.CountryName                                     ' + //-
      'FROM CountryCodes CC                                        ' + //-
      'LEFT JOIN Countries CN                                      ' + //-
      '   ON CN.CountryCodeId = CC.Id                              ' + //-
      '  AND CN.UserLanguage = ' + StringSql(GetCurrentLanguage) +
      'LEFT JOIN Countries CNEN                                    ' + //-
      '   ON CNEN.CountryCodeId = CC.Id                            ' + //-
      '  AND CNEN.UserLanguage = ' + StringSql(EN_US) + '          ' + //-
      'WHERE CC.Id = ' + IdSql(aCountryCodeId) + '                 ', //-
      aWithLock);
    try
      FId := Query.Fields[0].AsInteger;
      EditCode.Text := Query.Fields[1].AsString;
      EditName.Text := Query.Fields[2].AsString;
      EditNameEnglish.Text := Query.Fields[3].AsString;
    finally
      Query.Free;
    end;
  end;
  FCountryCodeId := aCountryCodeId;
  SetModified(False);
end;

procedure TFormCountry.SetModified(const aState: boolean);

begin
  BtnSave.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

end.
