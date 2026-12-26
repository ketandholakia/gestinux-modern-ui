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
unit gmenu;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Menus, LResources;

type

{ TGPopupMenu }

TGPopupMenu = class(TPopupMenu)
  protected
    procedure Loaded; override ;
  public
    procedure Translate ;
  end ;


TGMainMenu = class(TMainMenu)
  protected
    procedure Loaded; override ;
  public
    procedure Translate ;
  end ;

procedure TranslateMenuItem(const aMenuItem: TMenuItem; const aFormClassName: string);

procedure Register;

implementation

uses
  GTranslations,
  GTranslationsBase,
  Forms ;

procedure Register;

begin
  RegisterComponents('Gestinux',[TGMainMenu,TGPopupMenu]);
end;

procedure TranslateMenuItem(const aMenuItem: TMenuItem; const aFormClassName: string);

var
  M: integer;

begin
  aMenuItem.Caption := TranslateText(aFormClassName, aMenuItem.Name +'.Caption', aMenuItem.Caption );
  aMenuItem.Hint := TranslateText(aFormClassName, aMenuItem.Name +'.Hint', '');
  for M := 0 to aMenuItem.Count - 1 do
    TranslateMenuItem(aMenuItem.Items[M], aFormClassName);
end;

{ TGPopupMenu }

procedure TGPopupMenu.Loaded;
begin
  inherited Loaded;
  Translate ;
end;

procedure TGPopupMenu.Translate;

var
  M: integer;

begin
for M := 0 to Items.Count - 1 do
  TranslateMenuItem(Items[M], TCustomForm(Owner).ClassName );
end;

{ TGMenu }
procedure TGMainMenu.Loaded;

begin
  inherited Loaded;
  Translate ;
end;

procedure TGMainMenu.Translate;

var
  M: integer;

begin
  for M := 0 to Items.Count - 1 do
    TranslateMenuItem(Items[M], TCustomForm(Owner).ClassName );
end;

initialization
  // resource file for component image
  {$I lrs/gmenu.lrs}

end.

