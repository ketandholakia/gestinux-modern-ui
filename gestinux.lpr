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
program gestinux;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX} {$IFDEF UseCThreads}
  cthreads,
  {$ENDIF} {$ENDIF}
  Forms,
  Dialogs,
  Interfaces, // this includes the LCL widgetset
  GTranslationsBase,
  GCommon,
  GCommonGui,
  gestinux_util,
  UnitAboutBase,
  UnitMenu,
  UnitDataModule,
  SysUtils,
  FileUtil;

{$R *.res}
var
  dir : string ;

begin
  RequireDerivedFormResource:=True;
  if pos(Version,'-stable') > 0 then
    // only for stable compiled versions
  Application.Title:='gestinux-test';
  Application.Title:='gestinux-test';
  Application.Initialize;
  // Note : this MUST be in the project code,
  // because the directives do not apply to packages
  // even when they are re-compiled by lazbuild
  {$IFDEF DEBIAN}
  // This is for compiled Debian (not executed in EDI)
  // The directive '-dDEBIAN' must be added for Debian (including Ubuntu)
  // because locations below are required by Debian policy
  dir := '/usr/share/'+Application.Title+DirectorySeparator;
  {$ELSE}
  // Otherwise (in EDI on any platform, and in Windows or OSX installed executable)
  // The language and reports directory are in a subdirectory below the main executable
  dir := FileUtil.ProgramDirectory;
  {$ENDIF}
  DIR_REPORTS := dir + 'reports'+ DirectorySeparator;
  DIR_IMPORTS := dir + 'imports'+ DirectorySeparator;
  DIR_LANGUAGES := dir + 'languages'+ DirectorySeparator;
  // In EDI, to access to the gestinux language file, you must add
  // -u ${GESTINUX_UTIL} as the second parameter of the Execution Parameters
  if Application.HasOption('u', 'gestinux_util') then
    begin
    DIR_LANG_UTIL := Application.GetOptionValue('u', 'gestinux_util')+DirectorySeparator+'languages' + DirectorySeparator;
    if not DirectoryExists(DIR_LANG_UTIL) then
      ShowMessage ( 'Invalid value for parameter -u in run parameters.');
    end
  else
    DIR_LANG_UTIL := DIR_LANGUAGES;
  InitCommon;
  InitTranslations ;
  Application.CreateForm(TDatamodule1, Datamodule1);
  Application.CreateForm(TFormmenu, Formmenu);
  Application.OnException := @FormMenu.CustomExceptionHandler ;
  Application.Run;
end.
