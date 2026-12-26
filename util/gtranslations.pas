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
unit GTranslations;

{$mode objfpc}{$H+}

interface

uses Forms, Controls, SysUtils, IniFiles, Dialogs, Menus, Classes, ExtCtrls, DBCtrls, PackageIntf, MacroIntf, MacroDefIntf ;

procedure TranslateControl(const Control: TControl; const aFormClassName: string);
procedure TranslateWinControl(const Control: TWinControl; const FormName: string);
procedure Register;


implementation

uses GMessage,
     GCommon,
     GDbGrid,
     GEdit,
     GLabel,
     GButton,
     GGrid,
     GPageControl,
     GNavbuttons,
     GMenu,
     GFrame,
     LazUTF8,
     GTranslationsBase
     {$ifdef Windows}, windows {$endif}
     ;

var
  CurrentLanguage: string;
  FCurrentOrientation : TLanguageOrientation;
  ReferenceLanguage : string ;
  ReferenceOrientation: TLanguageOrientation;
  TranslatedLanguage :string ;
  FTranslatedOrientation: TLanguageOrientation;
  LanguageFile, LanguageFile_util : TFileName ;
  InifileLanguage: TLangIniFile;

  // List of all available languages
  LanguageList : TStringList ;

  // Index of current language in this list
  LanguageListIndex : Integer ;


procedure TranslateControl(const Control: TControl; const aFormClassName: string);

begin
  Control.Caption := TranslateText(aFormClassName, Control.Name + '.Caption', Control.Caption);
  Control.Hint    := TranslateText(aFormClassName, Control.Name + '.Hint', Control.Hint);
end;

procedure TranslateWinControl(const Control: TWinControl; const FormName: string);

var
  C: integer;

begin
  if (Control.PopupMenu <> nil) and (Control.PopupMenu is TGPopupMenu) then
    TGPopupMenu(Control.PopupMenu).Translate ;

  for C := 0 to Control.ControlCount - 1 do
  begin
    if Control.Controls[C] is TGFrame then
      // We call the Frame Translate procedure if existing, to provide generic translations
      // if translation is defined in a Form section for frames's components,
      //generic translations will be overriden
      TGFrame(Control.Controls[C]).Translate ;

    // translate TGLabel controls
    if Control.Controls[C] is TGLabel then
      TGLabel(Control.Controls[C]).Translate ;

    // translate descendants of TCustomGLabel controls
    if Control.Controls[C] is TCustomGLabelEdit then
      TCustomGLabelEdit(Control.Controls[C]).Translate ;

    // translate descendants of TCustomGButton
    if Control.Controls[C] is TCustomGButton then
      TCustomGButton(Control.Controls[C]).Translate ;

    // translate descendants of TCustomGSpeedButton
    if Control.Controls[C] is TCustomGSpeedButton then
      TCustomGSpeedButton(Control.Controls[C]).Translate ;

    // translate descendants of TGGrid
    if Control.Controls[C] is TGGrid then
      TGGrid(Control.Controls[C]).Translate ;

    // translate descendants of TGDbGrid
    if Control.Controls[C] is TGDbGrid then
      TGDbGrid(Control.Controls[C]).Translate ;

    // translate descendants of TGNavButtons
    if Control.Controls[C] is TGNavButtons then
      TGNavButtons(Control.Controls[C]).Translate ;

    // translate descendants of TGPageControl
    if Control.Controls[C] is TGPageControl then
      TGPageControl(Control.Controls[C]).Translate ;

    if Control.Controls[C] is TCustomPanel then
      // translate included controls
      TranslateWinControl(TWinControl(Control.Controls[C]), FormName);

  end;
end;

//----------------------------------------------------------------------------------------------
//  This is executed when the Package is installed (Unit must be registered)
//  It is used to pass the macro value in the Execution Parameters, only when developing in Lazarus EDI
//  This way Gestinux or any other project using Gestinux_util will use the correct language files
//----------------------------------------------------------------------------------------------
procedure Register;

var
  pkg: TIDEPackage;

begin
  Pkg:=PackageEditingInterface.FindPackageWithName('gestinux_base');
  if Pkg <> nil then
    IDEMacros.Add(TTransferMacro.Create('GESTINUX_UTIL',ExcludeTrailingPathDelimiter(Pkg.DirectoryExpanded),'',nil,[]));
end;

end.
