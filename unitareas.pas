//**********************************************************//
//    Copyright (c) 2010-2022 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitAreas;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Fileutil, Lresources, Forms, Controls, Graphics,
  Dialogs, ExtCtrls, ComCtrls, Buttons, GCommon, GEditButton, GForm,
  GPanel, UnitImportCommon;

type

  { TFormAreas }

  TFormAreas = class(TGForm)
    BtnDelete: TSpeedButton;
    BtnNew: TSpeedButton;
    PanelTop: TGPanel;
    BtnEdit: TSpeedButton;
    Tree: TTreeView;
    procedure BtnDeleteClick(Sender: TObject);
    procedure BtnEditClick(Sender: TObject);
    procedure BtnNewClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure ReturnKey; override;
    procedure TreeDblClick(Sender: TObject);
    procedure TreeMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure TreeMouseMove(Sender: TObject; Shift: TShiftState; X, Y: integer);
    procedure TreeMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure Treeselectionchanged(Sender: TObject);
  private
    procedure CheckNode(const aNode: TTreeNode);
    procedure DeleteNode(const aNode: TTreeNode);
    procedure Init(const Id: TId);
    procedure LoadNode(const ParentNode: TTreeNode; const Id: TId);
    { private Declarations }
  public
    { public Declarations }
    SelectMode: boolean;
    NodeSrc: TTreeNode;
    class function Launch: boolean;
    class function Select(const aEdit: TGEditButton): boolean;
    class function Select(const aEdit: TGEditButton; var aId: TId): boolean;
    class function Select(var aId: TId): boolean;
    class procedure Display(const aEdit: TGeditButton; const aId: TId);
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
  end;

type
  TData = class
    Id: TId;
    ParentId: TId;
    DeliveryId: TId;
  end;

var
  FormAreas: TFormAreas;

implementation

{$R *.lfm}

uses
  GDbConnection,
  GTranslationsBase,
  UnitDataModule,
  UnitArea,
  UnitImport,
  UnitAreasBase;

{ TFormAreas }
function GetNodeId(const Node: TTreeNode): TId;

begin
  if Node = nil then
    Result := 0
  else
    Result := TData(Node.Data).Id;
end;

function GetParentId(const Node: TTreeNode): TId;

begin
  if Node = nil then
    Result := 0
  else
    Result := TData(Node.Data).ParentId;
end;

function GetDeliveryId(const Node: TTreeNode): TId;

begin
  if Node = nil then
    Result := 0
  else
    Result := TData(Node.Data).DeliveryId;
end;

procedure TFormAreas.LoadNode(const ParentNode: TTreeNode; const Id: TId);

var
  Query: TGQuery;
  Data: TData;
  ParentId: TId;
  Node: TTreeNode;

begin
  ParentId := GetNodeId(ParentNode);
  Query := TGQuery.Create(DataModule1.Db, //-//
    'SELECT Id,ParentId,DeliveryId,Name          ' + //-//
    'FROM Areas                                  ' + //-//
    'WHERE ParentId = ' + IntToStr(ParentId) + ' ' + //-//
    'ORDER BY Name');
  try
    while not Query.EOF do
    begin
      Data := TData.Create;
      Data.Id := Query.Fields[0].AsInteger;
      Data.ParentId := Query.Fields[1].AsInteger;
      Data.DeliveryId := Query.Fields[2].AsInteger;
      Node := Tree.Items.AddChildObject(ParentNode, Query.Fields[3].AsString, Data);
      if Data.Id = Id then
        Tree.Selected := Node;
      // recursive call to load childs
      LoadNode(Node, Id);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

//-----------------------------------------------------------------------------
//   Initialization
//-----------------------------------------------------------------------------
procedure TFormAreas.Init(const Id: TId);

var
  Data: TData;
  Node: TTreeNode;

begin
  Tree.Items.Clear;
  // create root node
  Data := TData.Create;
  Data.Id := 0;
  Data.ParentId := 0;
  Data.DeliveryId := 0;
  Node := Tree.Items.AddObject(nil, TranslateText(ClassName, 'Root'), Data);
  HelpKeyWord := 'Areas';
  LoadNode(Node, Id);
  TreeSelectionChanged(nil);
  ModalResult := mrNone;
end;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormAreas.Launch: boolean;

begin
  if FormAreas = nil then
    Application.CreateForm(TFormAreas, FormAreas);
  FormAreas.NodeSrc := nil;
  FormAreas.Init(0);
  FormAreas.SelectMode := False;
  Result := FormAreas.ShowModal = mrOk;
end;

//-----------------------------------------------------------------------------
//   Select an area
//-----------------------------------------------------------------------------
class function TFormAreas.Select(var aId: TId): boolean;

begin
  if FormAreas = nil then
    Application.CreateForm(TFormAreas, FormAreas);
  FormAreas.NodeSrc := nil;
  FormAreas.Init(aId);
  FormAreas.SelectMode := True;
  Result := FormAreas.ShowModal = mrOk;
  if Result then
    aId := TData(FormAreas.Tree.Selected.Data).Id;
end;

//-----------------------------------------------------------------------------
//   Select an area
//-----------------------------------------------------------------------------
class function TFormAreas.Select(const aEdit: TGEditButton; var aId: TId): boolean;

begin
  Result := TFormAreas.Select(aId);
  if Result then
    aEdit.Text := FormAreas.Tree.Selected.Text;
end;

//-----------------------------------------------------------------------------
//   Select an area in a GeditButton
//-----------------------------------------------------------------------------
class function TFormAreas.Select(const aEdit: TGEditButton): boolean;

var
  Id: TId;

begin
  Id := aEdit.Id;
  Result := TFormAreas.Select(Id);
  if Result then
  begin
    aEdit.Id := Id;
    aEdit.Text := FormAreas.Tree.Selected.Text;
  end;
end;

class procedure TFormAreas.Display(const aEdit: TGeditButton; const aId: TId);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db, //-
    'SELECT Id, Name  ' + //-
    'FROM Areas       ' + //-
    'WHERE Id = ' + IntToStr(aId));
  try
    aEdit.Id := Query.Fields[0].AsInteger;
    aEdit.Text := Query.Fields[1].AsString;
  finally
    Query.Free;
  end;

end;

//-----------------------------------------------------------------------------
//   New area
//-----------------------------------------------------------------------------
procedure TFormAreas.BtnNewClick(Sender: TObject);

var
  Data: TData;

begin
  if TFormArea.Launch(GetNodeId(Tree.Selected), 0) <> mrOk then
    exit;

  Data := TData.Create;
  try
    Data.Id := FormArea.PanelEntry.Id;
    Data.ParentId := GetNodeId(Tree.Selected);
    Data.DeliveryId := FormArea.EditDeliveryId.Value;
    Tree.Selected := Tree.Items.AddChildObject(Tree.Selected,
      FormArea.EditName.Text, Data);
  except
    Data.Free;
  end;
end;

// -----------------------------------------------------------------------------------------
//  Select root when opening form
// -----------------------------------------------------------------------------------------
procedure TFormAreas.FormShow(Sender: TObject);
begin
  Tree.Selected := Tree.Items[0];
end;

// -----------------------------------------------------------------------------------------
//  When ESC or F1 is pressed
// -----------------------------------------------------------------------------------------
procedure TFormAreas.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    BtnEditClick(nil);
end;

//---------------------------------------------------------------------------
// Start node edit
//---------------------------------------------------------------------------
procedure TFormAreas.TreeDblClick(Sender: TObject);
begin
  ReturnKey;
end;

//---------------------------------------------------------------------------
// Start drag
//---------------------------------------------------------------------------
procedure TFormAreas.TreeMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  // node is selected
  NodeSrc := Tree.GetNodeAt(X, Y);
  if NodeSrc <> nil then
    Tree.Cursor := crDrag;
end;

//-----------------------------------------------------------------------------
// Highlight target node : doesn't work...
//-----------------------------------------------------------------------------
procedure TFormAreas.TreeMouseMove(Sender: TObject; Shift: TShiftState; X, Y: integer);

var
  Node: TTreeNode;

begin
  Node := Tree.GetNodeAt(X, Y);
  if (NodeSrc <> nil) and (Node <> nil) then
    Node.Focused := True;
end;

//-----------------------------------------------------------------------------
// Drop on a node, inserts dragged node
//-----------------------------------------------------------------------------
procedure TFormAreas.TreeMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);

var
  NodeDest: TTreeNode;

begin
  NodeDest := Tree.GetNodeAt(X, Y);
  if (NodeSrc <> nil) and (NodeDest <> nil) and (NodeSrc <> NodeDest) and
    (NodeDest <> NodeSrc.Parent) then
  begin
    // update database
    Datamodule1.Db.ExecSql('UPDATE Areas Set ' + ' ParentId = ' +
      IntToStr(GetNodeId(NodeDest)) + ' WHERE Id = ' +
      IntToStr(GetNodeId(Tree.Selected)));
    Datamodule1.Db.Commit;
    // add a copy of dragged node
    Tree.Selected := Tree.Items.AddChildObjectFirst(NodeDest, NodeSrc.Text,
      NodeSrc.Data);
    Tree.Selected.ImageIndex := NodeSrc.ImageIndex;
    Tree.Selected.SelectedIndex := NodeSrc.ImageIndex;
    LoadNode(Tree.Selected, GetNodeId(Tree.Selected));
    // delete
    NodeSrc.Delete;
    NodeSrc := nil;
  end;
  Tree.Cursor := crDefault;
end;

//-----------------------------------------------------------------------------
// Edit or Delete is not allowed when root node is selected
//-----------------------------------------------------------------------------
procedure TFormAreas.Treeselectionchanged(Sender: TObject);
begin
  BtnNew.Enabled := Tree.Selected <> nil;
  BtnDelete.Enabled := (Tree.Selected <> nil) and (Tree.Selected.Parent <> nil);
  BtnEdit.Enabled := BtnDelete.Enabled;
end;

procedure TFormAreas.CheckNode(const aNode: TTreeNode);

var
  I: integer;

begin
  // Check childs
  for I := 0 to aNode.Count - 1 do
    CheckNode(aNode.Items[I]);

  // if succeeded, check if node referenced
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM CustomerAddresses WHERE AreaId = ' +
    IntToStr(GetNodeId(aNode))) then
  begin
    Tree.Selected := aNode;
    AbortMessage('AreaReferencedByCustomerAddress', [aNode.Text]);
  end;

end;

procedure TFormAreas.DeleteNode(const aNode: TTreeNode);

var
  I: integer;

begin
  // Delete in database
  DataModule1.Db.ExecSql('DELETE FROM Areas WHERE Id = ' + IntToStr(GetNodeId(aNode)));
  Datamodule1.Db.Commit;
  // Delete children
  for I := 0 to aNode.Count - 1 do
    DeleteNode(aNode.Items[I]);
  aNode.Delete;
end;

procedure TFormAreas.BtnDeleteClick(Sender: TObject);

begin
  CheckNode(Tree.Selected);

  if ConfirmationMessage('ConfirmDeleteArea', [Tree.Selected.Text],
    HelpKeyWord) = mrNo then
    Abort;

  DeleteNode(Tree.Selected);
end;


procedure TFormAreas.BtnEditClick(Sender: TObject);

begin
  if TFormArea.Launch(GetParentId(Tree.Selected), GetNodeId(Tree.Selected)) <> mrOk then
    exit;

  Tree.Selected.Text := FormArea.EditName.Text;
  TData(Tree.Selected.Data).DeliveryId := FormArea.EditDeliveryId.Value;
end;

//===========================  Imports ========================================//
class function TFormAreas.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitAreasBase.ImportDefinition, aParamFileName);
end;

end.
