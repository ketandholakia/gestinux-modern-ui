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
unit UnitAbout;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  Sysutils,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  StdCtrls,
  ExtCtrls,
  GButton,
  GForm,
  GLabel,
  GPanel,
  GMemo,
  UnitAboutBase;

// ---------------------------------------------------------------------------------------------------
// The version is stored in the file "version.inc"
// and the svn revision is stored in "revision.inc"
// These files are read by InnoSetup on Windows, or by the linux scripts used to build packages
//
// Version must be : X.Y-alpha-Z, or X.Y-beta-Z, or X.Y-rc[-Z], or X.Y-stable[-Z]
//
// X = major release
// Y = minor release
// Z = only bugs corrections or installation changes, no enhancements, no database changes
// -----------------------------------------------------------------------------------------

type

  { TFormAbout }

  TFormAbout = class(TGForm)
    BtnHelp: TGButton;
    BtnCheckVersion: TGButton;
    GPanel1: TGPanel;
    Image1: Timage;
    Label1: TLabel;
    Image2: Timage;
    LabelVersion: TLabel;
    LabelAbout: TGLabel;
    LabelCanCheckVersion: TGLabel;
    LabelCompiler: TLabel;
    PanelImages: TGPanel;
    PanelBottom: TGPanel;
    procedure BtnCheckVersionclick(Sender: Tobject);
    procedure BtnHelpClick(Sender: Tobject);
    procedure FormShow(Sender: TObject);
    procedure Image2Click(Sender: TObject);
  private
    { private Declarations }
  public
    { public Declarations }
    procedure Translate; override;
    class procedure Launch;
  end;

var
  FormAbout: TFormAbout;

implementation

{$R *.lfm}

uses
  LCLIntf,
  GTranslationsBase,
  GCommon ;

//-------------------------------------------------------------------------------
//  Display the about form
//-------------------------------------------------------------------------------
class procedure TFormAbout.Launch;

begin
  if FormAbout = nil then
    Application.CreateForm(TFormAbout, FormAbout);
  FormAbout.ShowModal;
end;
//-------------------------------------------------------------------------------
//  Shows the Wiki page with release notes
//  TODO : call a script to check if version is uptodate
//-------------------------------------------------------------------------------
procedure TFormAbout.BtnCheckVersionclick(Sender: Tobject);

begin
  DisplayHelp('CurrentVersion');
End;

//-------------------------------------------------------------------------------
//  Shows the wiki main page
//-------------------------------------------------------------------------------
procedure TFormAbout.BtnHelpClick(Sender: Tobject);
begin
  DisplayHelp(HELP_MAIN_PAGE);
End;

procedure TFormAbout.FormShow(Sender: TObject);
begin
  Translate ;
end;

// todo : Move to Util
function DirLanguage : string ;

var
  lang : string;

begin
  lang := copy(GetCurrentLanguage, 1, 2);
  if lang = 'en' then
    result := ''
  else
    result := '/'+lang ;
end;

procedure TFormAbout.Image2Click(Sender: TObject);

begin
  OpenUrl('http://gestinux.net/mediawiki/index.php?title=Lazarus'+DirLanguage);
end;

procedure TFormAbout.Translate;

var
  OldDateFormat : string ;
  DateNum : tdatetime ;
  DateStr : string ;
  RevisionInfo : string ;

begin
  inherited Translate;
  OldDateFormat := DefaultFormatSettings.ShortDateFormat ;
  try
    try
      DefaultFormatSettings.ShortDateFormat := 'yyyy/mm/dd';
      DateNum := StrToDate ( {$I %DATE%} );
    finally
      DefaultFormatSettings.ShortDateFormat := OldDateFormat ;
    end;
    DateStr := DateToStr(DateNum)
  except
    DateStr := {$I %DATE%};
  end;
  if Revision = '?' then
    // revision was read from an include file meaningless and existing by default
    RevisionInfo := ''
  else
    // revision was read from an include file generated in build scripts after svn export
    RevisionInfo := Format(TranslateText(ClassName,'SvnRevision', 'Svn Rev. '+Revision), [Revision] )+' ';
  LabelVersion.Caption := Format(TranslateText(ClassName,'VersionUsed', 'You are using version '+Version), [Version] );
  LabelCompiler.Caption := RevisionInfo+Format(TranslateText(ClassName,'ProgramCompiled'), [ DateStr,{$I %TIME%}] ) +' '+
                           Format(TranslateText(ClassName,'CompilerVersion'), [{$I %FPCVERSION%}] )+' '+
                           Format(TranslateText(ClassName,'CompilerTarget'), [{$I %FPCTARGET%}] );

end;

end.

