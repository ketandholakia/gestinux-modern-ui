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
unit UnitFrameAccountList;

{$mode objfpc}{$H+}

interface

uses
  Classes, Sysutils, Fileutil, Lresources, Forms, Buttons, GEditButton, GFrame ;

type

  { TFrameAccountList }

  TFrameAccountList = class(TGFrame)
    EditAccounts : TGEditButton;
    procedure EditAccountsButtonClick(Sender: Tobject);
    procedure Editaccountschange(Sender: Tobject);
  private
    Codes : TStringList ;
    procedure Displaynames;
  protected
    procedure Loaded; override ;
  public
    constructor Create(TheOwner: TComponent); override;
    procedure Translate ; override ;
    procedure Clear;
    function Items : Tstringlist;
    procedure Readinifile(Section, Value: String);
    procedure Writeinifile(Section, Value: String);
    procedure Readcodes(const Acodes: String);
    function Codesasstring: String;
  end;

implementation

{$R *.lfm}

uses
  GCommon,
  GTranslationsBase,
  UnitDataModule,
  UnitAccounts;

{ TFrameAccountList }


 //-----------------------------------------------------------------------
 // Internal initialization
 //-----------------------------------------------------------------------
constructor TFrameAccountList.Create(Theowner: Tcomponent);

begin
  inherited Create(Theowner);
  Codes := TStringList.Create ;
  Codes.Duplicates:= dupIgnore ;
end;

 //-----------------------------------------------------------------------
 // Returns the list of selected accounts
 //-----------------------------------------------------------------------
function TFrameAccountList.Items : TStringList ;

begin
  result := Codes ;
end;

 //-----------------------------------------------------------------------
 // Clear the list
 //-----------------------------------------------------------------------
procedure TFrameAccountList.Clear;

begin
  EditAccounts.Clear ;
  Codes.Clear ;
end;

 //-----------------------------------------------------------------------
 // Read saved values
 //-----------------------------------------------------------------------

 procedure TFrameAccountList.ReadIniFile ( Section, Value : string );

 begin
  Clear;
  Codes.CommaText := InifileParam.ReadString(Section, Value, '');
  DisplayNames ;
 end;

 //-----------------------------------------------------------------------
 // Display names corresponding to selected codes
 //-----------------------------------------------------------------------
 procedure TFrameAccountList.DisplayNames ;

 begin
   EditAccounts.Text := Codes.CommaText ;
 end;

  //-----------------------------------------------------------------------
 // Dynamic translation
 //-----------------------------------------------------------------------
 procedure TFrameAccountList.Translate;

 begin
   EditAccounts.Caption := TranslateText ( 'TFrameAccountList', 'EditAccounts.Caption', 'Accounts');
   EditAccounts.Hint := TranslateText ( 'TFrameAccountList', 'EditAccounts.Hint', '');
 end;

procedure TFrameAccountList.Loaded;

begin
  inherited Loaded;
  Translate ;
end;

 //-----------------------------------------------------------------------
 // Read saved values
 //-----------------------------------------------------------------------
 procedure TFrameAccountList.WriteIniFile ( Section, Value : string );

 begin
   InifileParam.WriteString(Section, Value, Codes.CommaText );
 end;


 //----------------------------------------------------------------------------------
 //   Btn clicked to select accounts
 //---------------------------------------------------------------------------------
procedure TFrameAccountList.EditAccountsButtonClick(Sender: Tobject);

begin
  if TFormAccounts.Select(Codes) then
    DisplayNames ;
end;

 //----------------------------------------------------------------------------------
 //   Input list of codes from a string
 //----------------------------------------------------------------------------------
 procedure TFrameAccountList.Readcodes (const aCodes: String);

 begin
   Codes.CommaText := aCodes ;
   Displaynames;
 end;

 //----------------------------------------------------------------------------------
 //   Output the list of codes in a string
 //----------------------------------------------------------------------------------
 function TFrameAccountList.CodesAsString: String;

 begin
   result := Codes.CommaText ;
 end;

//-------------------------------------------------------------------------------------
//  When manual edit of the field (to specify account roots unknown in account chart)
//-------------------------------------------------------------------------------------
procedure TFrameAccountList.EditAccountschange(Sender: Tobject);

begin
  Codes.CommaText := EditAccounts.Text ;
end;

end.

