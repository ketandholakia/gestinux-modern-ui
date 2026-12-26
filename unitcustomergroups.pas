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
unit UnitCustomerGroups;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  ComCtrls,
  Buttons,
  GEdit,
  GEditButton,
  GForm,
  GCommon,
  GPanel,
  UnitImportCommon;

type

  { TFormCustomerGroups }

  TFormCustomerGroups = class(TGForm)
    BtnDelete: TSpeedButton;
    BtnNew: TSpeedButton;
    ImageList: TImageList;
    PanelTop: TGPanel;
    BtnEdit: TSpeedButton;
    Tree: TTreeView;
    procedure BtnOkClick(Sender: TObject);
    procedure Btndeleteclick(Sender: TObject);
    procedure Btneditclick(Sender: TObject);
    procedure BtnNewClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure ReturnKey; override;
    procedure Treedblclick(Sender: TObject);
    procedure TreeMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure TreeMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure Treeselectionchanged(Sender: TObject);
  private
    procedure CheckNode(const aNode: TTreeNode);
    procedure DeleteNode(const aNode: TTreeNode);
    function GetColorIndex(const aColor: Tcolor): integer;
    procedure Init(const Id: TId);
    procedure LoadNode(const ParentNode: TTreeNode; const Id: TId);
  public
    SelectMode: boolean;
    NodeSrc: TTreeNode;
    class function Launch: boolean;
    class function Select(var aId: TId): boolean;
    class function Select(const aEdit: TGEditButton; var aId: TId): boolean; overload;
    class procedure Display(const aEdit: TGeditButton; const aId: TId);
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
  end;

type
  TData = class
    Id: TId;
    ParentId: TId;
    Color: TColor;
  end;

var
  FormCustomerGroups: TFormCustomerGroups;

implementation

{$R *.lfm}

uses
  GDbConnection,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDataModule,
  UnitCustomerGroup,
  UnitImport,
  UnitCustomerGroupsBase;

{ TFormCustomerGroups }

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

function GetColor(const Node: TTreeNode): TColor;

begin
  if Node = nil then
    Result := clBlack
  else
    Result := TData(Node.Data).Color;
end;

function TFormCustomerGroups.GetColorIndex(const aColor: TColor): integer;

var
  I: integer;
  Image: TBitMap;

begin
  Image := TBitMap.Create;
  for I := 0 to ImageList.Count - 1 do
  begin
    ImageList.GetBitmap(I, Image);
    if Image.Canvas.Pixels[0, 0] = aColor then
    begin
      Image.Free;
      Result := I;
      exit;
    end;
  end;
  Image.SetSize(16, 16);
  Image.Canvas.Pen.Color := aColor;
  Image.Canvas.Brush.Color := aColor;
  Image.Canvas.Rectangle(0, 0, Image.Width, Image.Height);
  Result := ImageList.Add(Image, nil);
end;

procedure TFormCustomerGroups.LoadNode(const ParentNode: TTreeNode; const Id: TId);

var
  Query: TGQuery;
  Data: TData;
  ParentId: TId;
  Node: TTreeNode;

begin
  ParentId := GetNodeId(ParentNode);
  Query := TGQuery.Create(DataModule1.Db, //-
    'SELECT Id,ParentId,Color,Name                                      ' + // -
    'FROM CustomerGroups                                                ' + // -
    'WHERE (' + IdSql(ParentId) + ' IS NULL AND NULLIF(ParentId,0) IS NULL) ' + //-
    '       OR (ParentId = ' + IdSql(ParentId) + ')                     ' + //-
    'ORDER BY Name                                                      ');
  try
    while not Query.EOF do
    begin
      Data := TData.Create;
      Data.Id := Query.Fields[0].AsInteger;
      Data.ParentId := Query.Fields[1].AsInteger;
      Data.Color := Query.Fields[2].AsInteger;
      Node := Tree.Items.AddChildObject(ParentNode, Query.Fields[3].AsString, Data);
      Node.ImageIndex := GetColorIndex(Data.Color);
      Node.SelectedIndex := Node.ImageIndex;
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
procedure TFormCustomerGroups.Init(const Id: TId);

var
  Data: TData;
  Node: TTreeNode;

begin
  Tree.Items.Clear;
  // create root node
  Data := TData.Create;
  Data.Id := 0;
  Data.ParentId := 0;
  Data.Color := clNone;
  Node := Tree.Items.AddObject(nil, TranslateText(ClassName, 'Root'), Data);
  HelpKeyWord := 'CustomerGroups';
  LoadNode(Node, Id);
  TreeSelectionChanged(nil);
  ModalResult := mrNone;
end;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function Tformcustomergroups.Launch: boolean;

begin
  if FormCustomerGroups = nil then
    Application.CreateForm(TFormCustomerGroups, FormCustomerGroups);
  FormCustomerGroups.Init(0);
  FormCustomerGroups.SelectMode := False;
  Result := FormCustomerGroups.ShowModal = mrOk;
end;

//-----------------------------------------------------------------------------
//   Select a Customer Group
//-----------------------------------------------------------------------------
class function Tformcustomergroups.Select(var aId: TId): boolean;

begin
  if FormCustomerGroups = nil then
    Application.CreateForm(TFormCustomerGroups, FormCustomerGroups);
  FormCustomerGroups.Init(aId);
  FormCustomerGroups.SelectMode := True;
  Result := FormCustomerGroups.ShowModal = mrOk;
  if Result then
    aId := GetNodeId(FormCustomerGroups.Tree.Selected);
end;

//-----------------------------------------------------------------------------
//   Select a Customer Group
//-----------------------------------------------------------------------------
class function Tformcustomergroups.Select(const aEdit: TGEditButton;
  var aId: TId): boolean;

begin
  Result := Select(aId);
  if Result then
  begin
    aEdit.Id := aId;
    aEdit.Text := FormCustomerGroups.Tree.Selected.Text;
    aEdit.Font.Color := GetColor(FormCustomerGroups.Tree.Selected);
  end;
end;

//-----------------------------------------------------------------------------
//   Create a customer group
//-----------------------------------------------------------------------------
procedure Tformcustomergroups.BtnNewClick(Sender: TObject);

var
  Data: TData;

begin
  NodeSrc := nil;
  if TFormCustomerGroup.Launch(GetNodeId(Tree.Selected), 0) <> mrOk then
    exit;
  Data := TData.Create;
  try
    Data.Id := FormCustomerGroup.PanelEntry.Id;
    Data.ParentId := GetNodeId(Tree.Selected);
    Data.Color := FormCustomerGroup.EditColor.Color;
    Tree.Selected := Tree.Items.AddChildObject(Tree.Selected,
      FormCustomerGroup.EditName.Text, Data);
    Tree.Selected.ImageIndex := GetColorIndex(Data.Color);
    Tree.Selected.SelectedIndex := Tree.Selected.ImageIndex;
  except
    Data.Free;
  end;
end;

// -----------------------------------------------------------------------------------------
//  Select root when opening form
// -----------------------------------------------------------------------------------------
procedure TFormCustomerGroups.FormShow(Sender: TObject);
begin
  Tree.Selected := Tree.Items[0];
end;

// -----------------------------------------------------------------------------------------
//  When Return Key is pressed
// -----------------------------------------------------------------------------------------
procedure Tformcustomergroups.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    BtnEditClick(nil);
end;

//---------------------------------------------------------------------------
// DblClick on tree : modify
//---------------------------------------------------------------------------
procedure Tformcustomergroups.Treedblclick(Sender: TObject);

begin
  ReturnKey;
end;

//---------------------------------------------------------------------------
// Start drag
//---------------------------------------------------------------------------
procedure TFormCustomerGroups.TreeMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  // node is selected
  NodeSrc := Tree.GetNodeAt(X, Y);
  if NodeSrc <> nil then
    Tree.Cursor := crDrag;
end;

//-----------------------------------------------------------------------------
// Drop on a node, inserts dragged node
//-----------------------------------------------------------------------------
procedure TFormCustomerGroups.TreeMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);

var
  NodeDest: TTreeNode;

begin
  NodeDest := Tree.GetNodeAt(X, Y);
  if (NodeSrc <> nil) and (NodeDest <> nil) and (NodeSrc <> NodeDest) and
    (NodeDest <> NodeSrc.Parent) then
  begin
    // update database
    Datamodule1.Db.ExecSql(
      'UPDATE CustomerGroups SET                        ' + //-
      '   ParentId = ' + IdSql(GetNodeId(NodeDest)) + ' ' + //-
      'WHERE Id = ' + IdSql(GetNodeId(Tree.Selected)));
    Datamodule1.Db.Commit;
    // add a copy of dragged node
    Tree.Selected := Tree.Items.AddChildObjectFirst(NodeDest, NodeSrc.Text,
      NodeSrc.Data);
    Tree.Selected.ImageIndex := NodeSrc.ImageIndex;
    Tree.Selected.SelectedIndex := NodeSrc.SelectedIndex;
    LoadNode(Tree.Selected, GetNodeId(Tree.Selected));
    // delete
    NodeSrc.Delete;
    NodeSrc := nil;
  end;
  Tree.Cursor := crDefault;
end;

procedure Tformcustomergroups.Treeselectionchanged(Sender: TObject);

begin
  BtnNew.Enabled := Tree.Selected <> nil;
  BtnDelete.Enabled := (Tree.Selected <> nil) and (Tree.Selected.Parent <> nil);
  BtnEdit.Enabled := BtnDelete.Enabled;
end;

procedure Tformcustomergroups.CheckNode(const aNode: TTreeNode);

var
  I: integer;

begin
  // Check childs
  for I := 0 to aNode.Count - 1 do
    CheckNode(aNode.Items[I]);

  // if succeeded, check if node referenced
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM Customers WHERE GroupId = ' +
    IdSql(GetNodeId(aNode))) then
  begin
    Tree.Selected := aNode;
    AbortMessage('GroupReferencedByCustomer', [aNode.Text]);
  end;

end;

procedure Tformcustomergroups.DeleteNode(const aNode: TTreeNode);

var
  I: integer;

begin
  // Delete in database
  DataModule1.Db.ExecSql('DELETE FROM CustomerGroups WHERE Id = ' +
    IdSql(GetNodeId(aNode)));
  Datamodule1.Db.Commit;
  // Delete children
  for I := 0 to aNode.Count - 1 do
    DeleteNode(aNode.Items[I]);
  aNode.Delete;
end;

procedure Tformcustomergroups.BtnDeleteClick(Sender: TObject);

begin
  NodeSrc := nil;
  CheckNode(Tree.Selected);
  if ConfirmationMessage('ConfirmDeleteCustomerGroup', [Tree.Selected.Text],
    HelpKeyWord) = mrNo then
    Abort;
  DeleteNode(Tree.Selected);
end;

procedure Tformcustomergroups.BtnOkClick(Sender: TObject);

begin
  ModalResult := mrOk;
end;

procedure TFormCustomerGroups.BtnEditClick(Sender: TObject);

begin
  NodeSrc := nil;
  if TFormCustomerGroup.Launch(GetParentId(Tree.Selected), GetNodeId(Tree.Selected)) <>
    mrOk then
    exit;
  Tree.Selected.Text := FormCustomerGroup.EditName.Text;
  TData(Tree.Selected.Data).Color := FormCustomerGroup.EditColor.Color;
  Tree.Selected.ImageIndex := GetColorIndex(FormCustomerGroup.EditColor.Color);
  Tree.Selected.SelectedIndex := Tree.Selected.ImageIndex;
end;

//-------------------------------------------------------------------------------------------
//  Display CustomerGroup name in a TGEditButton
//-------------------------------------------------------------------------------------------
class procedure TFormCustomerGroups.Display(const aEdit: TGeditButton; const aId: TId);

var
  Query: TGQuery;

begin
  Query := TGQuery.Create(DataModule1.Db, //-
    'SELECT Id, Name         ' + //-
    'FROM CustomerGroups     ' + //-
    'WHERE Id = ' + IdSql(aId));
  try
    aEdit.Id := Query.Fields[0].AsInteger;
    aEdit.Text := Query.Fields[1].AsString;
  finally
    Query.Free;
  end;

end;

//------------------------------------------------------------------------
//  Call to import
//------------------------------------------------------------------------
class function TFormCustomerGroups.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitCustomerGroupsBase.ImportDefinition, aParamFileName);
end;

end.
