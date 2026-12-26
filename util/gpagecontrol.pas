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
unit GPageControl;

{$mode objfpc}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, ExtCtrls, ComCtrls, GLabel ;

type
  { TGPageControl }
  TGPageControl = class(TPageControl)
  private
    { Private declarations }
  protected
    { Protected declarations }
  public
    { Public declarations }
    procedure Translate ;
    constructor Create(AOwner: TComponent); override;
  published
    property ActivePage stored false ;
  end;

procedure Register;

implementation

uses gtranslations ;

procedure Register;
begin
  RegisterComponents('Gestinux',[TGPageControl]);
end;

{ TGPageControl }

//------------------------------------------------------------------------------
// Translate the caption of each tabsheet, and all controles in each tabsheet
//------------------------------------------------------------------------------
procedure TGPageControl.Translate;

var
  P : integer ;

begin
  for P := 0 To PageCount-1 do
  begin
    TranslateControl ( Page[P], Owner.ClassName );
    TranslateWinControl(Page[P], Owner.ClassName );
  end;
end;

//------------------------------------------------------------------------------
// Create component
//------------------------------------------------------------------------------
constructor TGPageControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  // default alignment
  Align := alTop ;
end;

initialization
  // resource file for components images
  {$I lrs/gpagecontrol.lrs}

end.
