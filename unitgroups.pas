//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitGroups;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, GCommon, ComCtrls ;

type
  TGroupData = class
    Id: TId;
    ParentId: TId;
  end;

function GetNodeId(const Node: TTreeNode): integer;
function GetParentId(const Node: TTreeNode): integer;
function IdSelection ( const FieldName : string; const aId : TId ): string ;

implementation

uses GDbConnectionBase;

function GetNodeId(const Node: TTreeNode): integer;

begin
  if Node = nil then
    Result := 0
  else
    Result := TGroupData(Node.Data).Id;
end;

function GetParentId(const Node: TTreeNode): integer;

begin
  if Node = nil then
    Result := 0
  else
    Result := TGroupData(Node.Data).ParentId;
end;

function IdSelection ( const FieldName : string; const aId : TId ): string ;

begin
  if aId = 0 then
    result := FieldName+' IS NULL'
  else
    result := FieldName+'=' + IdSql(aId);
  result += ' ';
end;

end.

