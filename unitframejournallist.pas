//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitFrameJournalList;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  Sysutils,
  Fileutil,
  Lresources,
  Forms,
  Buttons,
  GEditButton,
  GFrame;

type

  { TFrameJournalList }

  TFrameJournalList = class(TGFrame)
    Editjournals: TGEditButton;
    procedure EditJournalsButtonClick(Sender: TObject);
  private
    Codes : TStringList ;
    procedure Displaynames;
  protected
    procedure Loaded; override ;
  public
    constructor Create(TheOwner: TComponent); override;
    procedure Translate ; override ;
    function Items : Tstringlist;
    procedure Readinifile(Section, Value: String);
    procedure Writeinifile(Section, Value: String);
    procedure ReadCodes ( const aCodes: String );
    function CodesAsString: String;
  end;

implementation

{$R *.lfm}

uses
  GCommon,
  GTranslationsBase,
  GDbConnectionBase,
  UnitDatamodule,
  UnitJournals;

 //-----------------------------------------------------------------------
 // Internal initialization
 //-----------------------------------------------------------------------
constructor Tframejournallist.Create(Theowner: Tcomponent);

begin
  inherited Create(Theowner);
  Codes := TStringList.Create ;
  Codes.Duplicates:= dupIgnore ;
end;

 //-----------------------------------------------------------------------
 // Returns the list of selected journals
 //-----------------------------------------------------------------------
function Tframejournallist.Items : TStringList ;

begin
  result := Codes ;
end;

 //-----------------------------------------------------------------------
 // Read saved values
 //-----------------------------------------------------------------------

 procedure Tframejournallist.ReadIniFile ( Section, Value : string );

 begin
  Codes.CommaText := InifileParam.ReadString(Section, Value, '');
  DisplayNames ;
 end;

 //-----------------------------------------------------------------------
 // Display names corresponding to selected codes
 //-----------------------------------------------------------------------
 procedure TFrameJournalList.DisplayNames ;

 var
   I,N : integer ;
   JournalName : string ;

 begin
   EditJournals.Clear ;
   N := 0 ;
   for I := 0 to Codes.Count-1 do
   begin
     JournalName := DataModule1.Db.SelectSql('SELECT Name FROM Journals WHERE Code = '+StringSql(Codes[I]));
     if JournalName <> '' then
     begin
       inc(N);
       if N > 1 then
           EditJournals.Text:= EditJournals.Text +', ';
       EditJournals.Text := EditJournals.Text + JournalName ;
     end ;
   end
 end;

 procedure TFrameJournalList.Loaded;
begin
  inherited Loaded;
  Translate ;
end;

 //-----------------------------------------------------------------------
 // Write journal codes in IniFile
 //-----------------------------------------------------------------------
 procedure Tframejournallist.WriteIniFile ( Section, Value : string );

 begin
  InifileParam.WriteString(Section, Value, Codes.CommaText );
 end;

 //----------------------------------------------------------------------------------
 //   Input list of codes from a string
 //----------------------------------------------------------------------------------
 procedure Tframejournallist.Readcodes(const aCodes: String);

 begin
   Codes.CommaText := aCodes ;
   DisplayNames;
 end;

 //----------------------------------------------------------------------------------
 //   Output the list of codes in a string
 //----------------------------------------------------------------------------------
 function Tframejournallist.CodesAsString: String;

 begin
   result := Codes.CommaText ;
 end;

procedure TFrameJournalList.Translate;

begin
  inherited Translate;
  EditJournals.Caption := TranslateText ( 'TFrameJournalList', 'EditJournals.Caption', 'Journals');
  EditJournals.Hint := TranslateText ( 'TFrameJournalList', 'EditJournals.Hint', '');
end;

//----------------------------------------------------------------------------------
//   Button is clicked
//----------------------------------------------------------------------------------
procedure TFrameJournalList.EditJournalsButtonClick(Sender: TObject);
begin
  if TFormJournals.Select(Codes) then
    DisplayNames ;
end;

end.

