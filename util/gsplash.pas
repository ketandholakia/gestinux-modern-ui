//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
//                                                          //
// The source code of gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit GSplash;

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
  StdCtrls;

type

  { TFormSplash }

  TFormSplash = class(TForm)
    LabelInfo: TLabel;
    procedure Formcreate(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FInitialCaption: string;
    procedure Display(const aSection, aMessageid: string;
      const aParams: array of const);
  public
  end;

procedure SplashShow(const aOwner: TForm; const aSection, aMessageId: string;
  const aParams: array of const);
procedure SplashClose;

var
  FormSplash: TFormSplash;

implementation

uses
  LclType,
  GTranslationsBase,
  GMessage;

{$R *.lfm}

procedure Tformsplash.Formcreate(Sender: TObject);

begin
  if not (csDesigning in ComponentState) then
    InitTranslations;
end;

// TODO : This is not working ???
procedure TFormSplash.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);

begin
  if Key = VK_ESCAPE then
    begin
    if DisplayMessage ( Self, ClassName, 'AbortProcess', [], mtConfirmation, '' ) = mrYes then
      Abort;
    end;
end;

procedure TFormSplash.Display(const aSection, aMessageId: string;
  const aParams: array of const);

begin
  ShowOnTop;
  LabelInfo.Caption := Format(TranslateText(aSection, aMessageId), aParams);
  Application.ProcessMessages;
  ShowOnTop;
end;

procedure SplashShow(const aOwner: TForm; const aSection, aMessageId: string;
  const aParams: array of const);

begin
  if Assigned(FormSplash) then
    SplashClose;
  if not Assigned(FormSplash) then
  begin
    FormSplash := TFormSplash.Create(aOwner);
    FormSplash.Parent := aOwner;
    FormSplash.FormStyle:= fsSplash;
  end;
  if Assigned(FormSplash.Parent) then
    begin
    // the splash form overlays it's parent
    FormSplash.Top := 0;
    FormSplash.Left := 0;
    FormSplash.Width := FormSplash.Parent.Width;
    FormSplash.Height := FormSplash.Parent.Height;
    FormSplash.Caption := TranslateText(FormSplash.ClassName, 'Caption');
    FormSplash.FInitialCaption := FormSplash.Parent.Caption;
    FormSplash.Parent.Caption := FormSplash.Caption;
    end;
  FormSplash.Color := clRed ;
  FormSplash.Display(aSection, aMessageId, aParams);
end;

procedure SplashClose;

begin
  if Assigned(FormSplash) then
  begin
    if Assigned(FormSplash.Parent) then
      FormSplash.Parent.Caption := FormSplash.FInitialCaption;
    FormSplash.Free;
    FormSplash := nil;
  end;
end;

end.
