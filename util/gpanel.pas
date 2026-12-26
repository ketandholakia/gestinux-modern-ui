//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit GPanel;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  LResources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  GDbConnection,
  GDbConnectionBase,
  GCommon,
  GLabel,
  GTable,
  gtheme;

type

  { TCustomGPanel }

  TCustomGPanel = class(TCustomPanel)
  public
    constructor Create(TheOwner: TComponent); override;
  end;

  //----------------------------------------------------------------------------
  //  This panel is designed to contain TGxxxx components
  //  linked by their names to Db fields   Editxxxx -> xxxx field
  //  belonging to only one TGTable
  //----------------------------------------------------------------------------

  { TCustomGEntryPanel }

  TCustomGEntryPanel = class(TCustomGPanel)
  private
    FTable: TGTable;
    FId: TId;
    FParentIdFieldName:string;
    FParentId:TId;
    FEditControls: Array of TCustomGLabelEdit;
    procedure ProcessControl(const aControl: TControl);
    procedure SetParentId(AValue: TId);
  protected
    procedure Loaded; override;
  public
    constructor Create(TheOwner: TComponent); override;
    property Table: TGTable read FTable write FTable;
    property Id : TId read FId write FId ;
    property ParentIdFieldName : string read FParentIdFieldName write FParentIdFieldName;
    property ParentId : TId read FParentId write SetParentId;
    procedure SaveToTable ;
    procedure ReadFromQuery(const aId: TId; const aSql: string; const aWithLock : TWithLock = WITH_LOCK);
    function GetId : TId ; deprecated 'use TGEntryPanel.Id instead' ;
  end;

  TGPanel = class(TCustomGPanel)
  published
    property Align;
    property AutoSize;
    property Enabled;
    property PopupMenu;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnEnter;
    property OnExit;
    property OnResize;
  end;

  TGEntryPanel = class(TCustomGEntryPanel)
  published
    property Align default alClient;
    property AutoSize default True;
    property Enabled;
    property PopupMenu;
    property Table;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnEnter;
    property OnExit;
    property OnResize;
    property ParentIdFieldName;
  end;

procedure Register;

implementation

uses
  DB,
  GEdit,
  GCheckBox,
  GCombobox,
  GDateEdit,
  GEditButton,
  GColorEdit,
  GSpinEdit,
  GImage,
  GMessage ;

procedure Register;

begin
  RegisterComponents('Gestinux', [TGPanel, TGEntryPanel]);
end;

{ TCustomGPanel }

constructor TCustomGPanel.Create(TheOwner: TComponent);

begin
  inherited Create(TheOwner);
  ControlStyle := ControlStyle - [csSetCaption];
  // Fixed properties
  Caption := '';
  Color := clThemeSurface;
  BevelOuter := bvNone;
end;

{ TCustomGEntryPanel }

constructor TCustomGEntryPanel.Create(TheOwner: TComponent);

begin
  inherited Create(TheOwner);
  Align := alClient;
end;
//-------------------------------------------------------------------------
// ParentId can be set only on new items and when ParentIdFieldName is set
//-------------------------------------------------------------------------
procedure TCustomGEntryPanel.SetParentId(AValue: TId);
begin
  if (FParentId <> AValue) and (FId=0) then
    begin
    Assert( FParentIdFieldName <> '', 'ParentIdFieldName is not set');
    FParentId:=AValue;
    end;
end;

procedure TCustomGEntryPanel.ProcessControl ( const aControl : TControl );

var
  I, N : integer;
  GCtrl : TCustomGLabelEdit;

begin
  if aControl is TCustomGLabelEdit then
    begin
    if not TCustomGLabelEdit(aControl).NoDbLink then
      begin
      // add this Edit
      N := Length(FEditControls)+1;
      SetLength(FEditControls,N);
      GCtrl := TCustomGLabelEdit(aControl);
      FEditControls[N-1] := GCtrl;
      end;
    end
  else begin
    if aControl is TWinControl then
      // recursive search for next control
      for I := 0 to TWinControl(aControl).ControlCount - 1 do
          ProcessControl ( TWinControl(aControl).Controls[I] );
    end;
end;

procedure TCustomGEntryPanel.Loaded;
var
  I : integer;
begin
  inherited Loaded;
  SetLength(FEditControls,0);
  // for each Control contained
  for I := 0 to ControlCount - 1 do
      ProcessControl ( Controls[I] );
end;

//-----------------------------------------------------------------------
// Saves all fields to the table
//-----------------------------------------------------------------------
procedure TCustomGEntryPanel.SaveToTable;

var
  Fields, Sql: string;
  I, F: integer;
  Query: TGQuery;

begin
  // build SQL
  if FId = 0 then
  begin
    Sql := '';
    Fields := '';
    if ParentIdFieldName <> '' then
      begin
      Sql += IdSql(ParentId)+',';
      Fields += ParentIdFieldName+',';
      end;
    // Field list
    for I := 0 to Length(FEditControls) - 1 do
      if not FEditControls[I].ReadOnly then
        Fields += FEditControls[I].FieldName + ',';
    Fields := copy(Fields, 1, Length(Fields) - 1);
    // Value list
    for I := 0 to Length(FEditControls) - 1 do
      if not FEditControls[I].ReadOnly then
        Sql += ':p'+inttostr(I)+',';
    Sql := copy(Sql, 1, Length(Sql) - 1);
    Sql := 'INSERT INTO '+Table.TableName+'('+Fields+') VALUES ('+Sql+')';
  end
  else
  begin
    Sql := 'UPDATE ' + Table.TableName + ' SET ';
    for I := 0 to Length(FEditControls) - 1 do
      if not FEditControls[I].ReadOnly then
        Sql += TCustomGLabelEdit(FEditControls[I]).FieldName + '= :p'+inttostr(i)+',';
    Sql := copy(Sql, 1, Length(Sql) - 1) + ' WHERE Id = ' + IdSql(FId);
  end;
  Query := TGQuery.Create(Self);
  try
    Query.Connection := Table.Connection;
    Query.Sql.Text := Sql;
    // assign parameter values
    F := 0;
    For i := 0 to Length(FEditControls) - 1 do
      if not FEditControls[I].ReadOnly then
        begin
        TCustomGLabelEdit(FEditControls[i]).AssignSQLParam ( Query.Params[F] );
        inc(F);
        end;
    Query.ExecSql;
  finally
    Query.Free;
  end;
  // get Id after creation
  if FId = 0 then
    FId := TGDbConnection(Table.Connection).LastInsertedId(Table.TableName, 'Id');
end;

//-----------------------------------------------------------------------
// Read all fields from a Sql query
// aId = 0 => new empty form, else read from table
//-----------------------------------------------------------------------
procedure TCustomGEntryPanel.ReadFromQuery(const aId: TId; const aSql: string; const aWithLock : TWithLock = WITH_LOCK );

var
  Query: TGQuery;
  I: integer;

begin
  if aId = 0 then
    for I := 0 to Length(FEditControls) - 1 do
      TCustomGLabelEdit(FEditControls[I]).Clear
  else
  begin
    Assert( Assigned(Table), 'No table for panel '+ Name );
    Query := TGQuery.Create(TGDbConnection(Table.Connection), aSql, aWithLock );
    for I := 0 to Length(FEditControls) - 1 do
      begin
      Assert( assigned(FEditControls[I]) and (FEditControls[I] is TCustomGLabelEdit) );
      TCustomGLabelEdit(FEditControls[I]).Display(Query);
      end;
  end;
  FId := aId;
end;

function TCustomGEntryPanel.GetId: TId;
begin
  result := FId ;
end;

initialization
  // resource file for component images
  {$I lrs/gpanel.lrs}

end.
