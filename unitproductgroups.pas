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
unit UnitProductGroups;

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
  GCommon,
  GEdit,
  GEditButton,
  GForm,
  GPanel,
  UnitImportCommon,
  UnitGroups ;

type

  { TFormProductGroups }

  TFormProductGroups = class(TGForm)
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
    procedure PanelTopClick(Sender: TObject);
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
    procedure Init(const aId: TId);
    procedure LoadNode(const ParentNode: TTreeNode; const aId: TId);
  public
    SelectMode: boolean;
    NodeSrc: TTreeNode;
    class function Launch: boolean;
    class function Select(const aEdit: TGEditButton): boolean;
    class function Import(const aChained: boolean;
      const aParamFileName: TFileName): boolean;
  end;

type
  TProductGroupData = class (TGroupData)
    Color: TColor;
  end;

var
  FormProductGroups: TFormProductGroups;

function GetColor(const Node: TTreeNode): TColor;

implementation

{$R *.lfm}

uses
  GDbConnection,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDataModule,
  UnitProductGroupsBase,
  UnitProductGroup,
  UnitImport;

{ TFormProductGroups }

function GetColor(const Node: TTreeNode): TColor;

begin
  if Node = nil then
    Result := clBlack
  else
    Result := TProductGroupData(Node.Data).Color;
end;

function TFormProductGroups.GetColorIndex(const aColor: TColor): integer;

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

procedure TFormProductGroups.LoadNode(const ParentNode: TTreeNode; const aId: TId);

var
  Query: TGQuery;
  GroupData: TProductGroupData;
  ParentId: integer;
  Node: TTreeNode;

begin
  ParentId := GetNodeId(ParentNode);

  Query := TGQuery.Create(DataModule1.Db, //-
      'SELECT Id,ParentId,Color,Name           ' + //-
      'FROM ProductGroups                      ' + //-
      'WHERE '+IdSelection('ParentId',ParentId) + //-
      'ORDER BY Name');
  try
    while not Query.EOF do
    begin
      GroupData := TProductGroupData.Create;
      GroupData.Id := Query.Fields[0].AsInteger;
      GroupData.ParentId := Query.Fields[1].AsInteger;
      GroupData.Color := Query.Fields[2].AsInteger;
      Node := Tree.Items.AddChildObject(ParentNode, Query.Fields[3].AsString, GroupData);
      Node.ImageIndex := GetColorIndex(GroupData.Color);
      Node.SelectedIndex := Node.ImageIndex;
      if GroupData.Id = aId then
        Tree.Selected := Node;
      // recursive call to load childs
      LoadNode(Node, aId);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

//-----------------------------------------------------------------------------
//   Initialization
//-----------------------------------------------------------------------------
procedure TFormProductGroups.Init(const aId: TId);

var
  Data: TProductGroupData;
  Node: TTreeNode;

begin
  Tree.Items.Clear;
  // create root node
  Data := TProductGroupData.Create;
  Data.Id := 0;
  Data.ParentId := 0;
  Data.Color := clNone;
  Node := Tree.Items.AddObject(nil, TranslateText(ClassName, 'Root'), Data);
  HelpKeyWord := 'ProductGroups';
  LoadNode(Node, aId);
  TreeSelectionChanged(nil);
  ModalResult := mrNone;
end;

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormProductGroups.Launch: boolean;

begin
  if FormProductGroups = nil then
    Application.CreateForm(TFormProductGroups, FormProductGroups);

  FormProductGroups.Init(0);
  FormProductGroups.SelectMode := False;
  Result := FormProductGroups.ShowModal = mrOk;
end;

//-----------------------------------------------------------------------------
//   Select a Product Group
//-----------------------------------------------------------------------------
class function TFormProductGroups.Select(const aEdit: TGEditButton): boolean;

begin
  if FormProductGroups = nil then
    Application.CreateForm(TFormProductGroups, FormProductGroups);
  FormProductGroups.Init(aEdit.Id);
  FormProductGroups.SelectMode := True;
  Result := FormProductGroups.ShowModal = mrOk;
  if Result then
  begin
    aEdit.Id := GetNodeId(FormProductGroups.Tree.Selected);
    aEdit.Text := FormProductGroups.Tree.Selected.Text;
    aEdit.Font.Color := GetColor(FormProductGroups.Tree.Selected);
  end;
end;

//-----------------------------------------------------------------------------
//   Create a Product group
//-----------------------------------------------------------------------------
procedure TFormProductGroups.BtnNewClick(Sender: TObject);

var
  Data: TProductGroupData;

begin
  if TFormProductGroup.Launch(GetNodeId(Tree.Selected), 0) <> mrOk then
    exit;

  Data := TProductGroupData.Create;
  try
    Data.Id := FormProductGroup.FId;
    Data.ParentId := GetNodeId(Tree.Selected);
    Data.Color := FormProductGroup.EditColor.Color;
    Tree.Selected := Tree.Items.AddChildObject(Tree.Selected,
      FormProductGroup.EditName.Text, Data);
    Tree.Selected.ImageIndex := GetColorIndex(Data.Color);
    Tree.Selected.SelectedIndex := Tree.Selected.ImageIndex;
  except
    Data.Free;
  end;
end;

// -----------------------------------------------------------------------------------------
//  Select root when opening form
// -----------------------------------------------------------------------------------------
procedure TFormProductGroups.FormShow(Sender: TObject);
begin
  Tree.Selected := Tree.Items[0];
end;

// ------------------------------------TreeDblClick-----------------------------------------------------
//  When Return is pressed
// -----------------------------------------------------------------------------------------
procedure TFormProductGroups.ReturnKey;

begin
  // can't select or edit the root node
  if Tree.Selected.AbsoluteIndex > 0 then
    begin
    if SelectMode then
      ModalResult := mrOk
    else
      BtnEditClick(nil);
    end;
end;

procedure TFormProductGroups.PanelTopClick(Sender: TObject);
begin
  Tree.Selected := nil;
end;

procedure TFormProductGroups.Treedblclick(Sender: TObject);

begin
  ReturnKey;
end;

procedure TFormProductGroups.TreeMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  // node is selected
  NodeSrc := Tree.GetNodeAt(X, Y);
  if NodeSrc <> nil then
    Tree.Cursor := crDrag;
end;

procedure TFormProductGroups.TreeMouseUp(Sender: TObject; Button: TMouseButton;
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
      'UPDATE ProductGroups SET                            ' + //-
      '   ParentId = ' + IdSql(GetNodeId(NodeDest)) + '    ' + //-
      'WHERE '+IdSelection('Id', GetNodeId(Tree.Selected) ) );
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

procedure TFormProductGroups.Treeselectionchanged(Sender: TObject);
begin
  BtnNew.Enabled := Tree.Selected <> nil;
  BtnDelete.Enabled := (Tree.Selected <> nil) and (Tree.Selected.Parent <> nil);
  BtnEdit.Enabled := BtnDelete.Enabled;
end;

procedure TFormProductGroups.CheckNode(const aNode: TTreeNode);

var
  I: integer;

begin
  // Check childs
  for I := 0 to aNode.Count - 1 do
    CheckNode(aNode.Items[I]);

  // if succeeded, check if node referenced
  if DataModule1.Db.ExistingQuery( //-
      'SELECT 1 FROM Products WHERE GroupId = ' +IdSql(GetNodeId(aNode)))
  then
  begin
    Tree.Selected := aNode;
    AbortMessage('GroupReferencedByProduct', [aNode.Text]);
  end;

end;

procedure TFormProductGroups.DeleteNode(const aNode: TTreeNode);

var
  I: integer;

begin
  // Delete in database
  DataModule1.Db.ExecSql( //-
    'DELETE FROM ProductGroups WHERE Id = ' +IdSql(GetNodeId(aNode)));
  Datamodule1.Db.Commit;
  // Delete children
  for I := aNode.Count - 1 downto 0 do
    DeleteNode(aNode.Items[I]);
  aNode.Delete;
end;

procedure TFormProductGroups.BtnDeleteClick(Sender: TObject);

begin
  CheckNode(Tree.Selected);

  if ConfirmationMessage('ConfirmDeleteProductGroup', [Tree.Selected.Text],
    HelpKeyWord) = mrNo then
    Abort;

  DeleteNode(Tree.Selected);
end;

procedure TFormProductGroups.BtnOkClick(Sender: TObject);

begin
  ModalResult := mrOk;
end;

procedure TFormProductGroups.BtnEditClick(Sender: TObject);

begin
  if TFormProductGroup.Launch(GetParentId(Tree.Selected), GetNodeId(Tree.Selected)) <>
    mrOk then
    exit;
  Tree.Selected.Text := FormProductGroup.EditName.Text;
  TProductGroupData(Tree.Selected.Data).Color := FormProductGroup.EditColor.Color;
  Tree.Selected.ImageIndex := GetColorIndex(FormProductGroup.EditColor.Color);
  Tree.Selected.SelectedIndex := Tree.Selected.ImageIndex;
end;

//------------------------------------------------------------------------
//  Call to import
//------------------------------------------------------------------------
class function TFormProductGroups.Import(const aChained: boolean;
  const aParamFileName: TFileName): boolean;

begin
  Result := TFormImport.Launch(aChained, @UnitProductGroupsBase.ImportDefinition, aParamFileName);
end;

end.
