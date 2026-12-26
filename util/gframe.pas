unit GFrame;

{$mode objfpc}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs;

type

  { TCustomGFrame }

  TGFrame = class(TFrame)
  private
    { Private declarations }
  protected
    { Protected declarations }
  public
    { Public declarations }
    procedure Translate ; virtual ;
  published
    { Published declarations }
  end;

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('Gestinux',[TGFrame]);
end;

{ TCustomGFrame }

procedure TGFrame.Translate;
begin
  // nothing todo here, this is a placeholder for inherited Frame
end;

end.
