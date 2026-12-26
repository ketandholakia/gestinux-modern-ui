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
unit gmessage;

{$mode objfpc}{$H+}

interface

uses
  Classes, Sysutils, Fileutil, Lresources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, Buttons, ExtCtrls, Menus, ClipBrd, GEdit, GForm, GButton, variants ;

type
  { TFormMessage }
  TFormMessage = class(TGForm)
    BtnHelp: TGButton;
    BtnCopy: TGButton;
    BtnNo: TGButton;
    BtnOk: TGButton;
    BtnYes: TGButton;
    LabelMessageId: TLabel;
    LabelMessage: TMemo;
    PanelBottom: TPanel;
    procedure BtnHelpClick(Sender: Tobject);
    procedure BtnCopyClick(Sender: Tobject);
    procedure FormCreate(Sender: TObject);
    procedure Translate ; override ;
  private
    TranslatedMessage : array[1..2] of string ;
    TranslatedLanguage : array[1..2] of string ;
    function Display_Message(const aSection, aMessageId: string;
      const aParams: array of const; const aMsgType: TMsgDlgType;
      const aHelpPage: string): word; overload;
  public
  end;

var
  FormMessage: TFormMessage;
  HelpUrl : string ;

function DisplayMessage (const aOwner : TWinControl; const aSection, aMessageId : string; const aParams : array of const; const aMsgType : TMsgDlgType; const aHelpPage : string ): word ;

implementation

uses
  GCommon,
  GTranslations,
  GTranslationsBase;

{$R *.lfm}

//-------------------------------------------------------------------
//  Creates a Form for a message, owned by a parent form
//  Translate and display any kind of message
//  Frees the Form
//-------------------------------------------------------------------
function DisplayMessage (const aOwner : TWinControl; const aSection, aMessageId : string; const aParams : array of const; const aMsgType : TMsgDlgType; const aHelpPage : string ): word ;

begin
  FormMessage := TFormMessage.Create(aOwner);
  try
    if aOwner = nil then
      // this should be avoided as much as possible
      FormMessage.Position:= poMainFormCenter
    else
      FormMessage.Position:= poOwnerFormCenter;
    result := FormMessage.Display_Message (aSection, aMessageId, aParams, aMsgType, aHelpPage );
  finally
    FormMessage.Free ;
  end;
end;

//-------------------------------------------------------------------
//  Display a translated message
//-------------------------------------------------------------------
function Tformmessage.Display_Message (const aSection, aMessageId : string; const aParams : array of const; const aMsgType : TMsgDlgType; const aHelpPage : string ): word ;

begin
  // When dynamic translation is enabled, we store the message in the 2 languages
  // to be able to toggle language (in Translate procedure)
  //
  // Not found simpler way
  // how to store the array of const and call this procedure with another language
  TranslatedMessage[1] := Format(TranslateText(aSection, aMessageId), aParams);
  TranslatedLanguage[1] := GetCurrentLanguage;
  if GetLanguageFile = '' then
  begin
    TranslatedMessage[2] := TranslatedMessage[1];
    TranslatedLanguage[2] := TranslatedLanguage[1];
  end
  else
  begin
   ToggleTranslation ;
   TranslatedMessage[2] :=  Format(TranslateText(aSection, aMessageId), aParams);
   TranslatedLanguage[2] := GetCurrentLanguage;
   ToggleTranslation ;
  end;
  LabelMessage.Caption := TranslatedMessage[1];

  Case aMsgType of
    mtWarning : Caption:=TranslateText(ClassName, 'Warning');
    mtError : Caption:=TranslateText(ClassName, 'Error');
    mtInformation : Caption:=TranslateText(ClassName, 'Information');
    mtConfirmation : Caption:=TranslateText(ClassName, 'Confirmation');
  end;
  BtnNo.Visible := (aMsgType = mtConfirmation);
  BtnYes.Visible := FormMessage.BtnNo.Visible ;
  BtnOk.Visible := not FormMessage.BtnNo.Visible ;
  if aHelpPage = '' then
    HelpKeyword := HELP_MAIN_PAGE
  else
    HelpKeyword := aHelpPage ;

  result := ShowModal ;
end;

procedure Tformmessage.BtnHelpClick(Sender: Tobject);
begin
  DisplayHelp(HelpKeyWord);
End;

procedure Tformmessage.BtnCopyClick(Sender: Tobject);

begin
  ClipBoard.AsText := LabelMessage.Text ;
End;

procedure TFormMessage.FormCreate(Sender: TObject);
begin
  IsUtilForm := true ;
end;

procedure TFormMessage.Translate;

begin
  inherited Translate;
  // show the message
  if TranslatedLanguage[1] = GetCurrentLanguage then
    LabelMessage.Caption := TranslatedMessage[1]
  else
    LabelMessage.Caption := TranslatedMessage[2]
end;

end.

