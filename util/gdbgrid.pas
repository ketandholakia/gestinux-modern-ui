//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
//                                                          //
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit gdbgrid;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs,
  Grids, DBGrids, Menus, GDbConnection, GCommon ;

type
  { TGDbGrid --------------------------------------------------------------

  A ReadOnly DbGrid to be linked to a TGQuery via a DataSource

  Column widths, and column order can be changed.
  Can be sorted on 3 columns, by clicking the header.
  This layout can be saved by a context menu, and is loaded at first component instanciation.

  TODO : ask for an optional name to save several layouts.
  TODO : include a query editor to exclude some rows from the default.
  -------------------------------------------------------------------------}

  { TCustomGDbGrid }

  TCustomGDbGrid = class(TCustomDBGrid)
  private
    FSortList: TStringList;
    FSearchedWord: string;
    FFormClassName: string;
    FMultiselect: boolean;
    FBookmarkList: TBookmarkList;
    FLayoutSaved: boolean;
    FMenuAutoSizeColumns: TMenuItem;
    FMenuSaveLayout: TMenuItem;
    FMenuReadLayout: TMenuItem;
    FMenuShowHiddenColumns: TMenuItem;
    FFooter: boolean;
    procedure ExtractSqlOrder(const aSql: string);
    function GetMultiSelect: boolean;
    procedure LocateSearchedWord;
    procedure ReadGridLayout;
    function ReplaceOrderByClause(const aSql: string; aOrderByClause: string): string;
    procedure WriteGridLayout;
    procedure SelectRow(const Shift: TShiftState);
    procedure SetMultiSelect(const AValue: boolean);
    procedure SortRows(Column: TColumn);
    procedure UpdateTitleImages;
    procedure MenuReadSavedLayout(Sender: TObject);
    procedure MenuSaveGridLayout(Sender: TObject);
    procedure MenuAutoSizeColumns(Sender: TObject);
    procedure MenuShowHiddenColums(Sender: TObject);
    procedure MenuPopup(Sender: TObject);
  protected
    procedure Loaded; override;
    procedure HeaderClick(IsColumn: boolean; index: integer); override;
    procedure KeyPress(var Key: char); override;
    procedure KeyDown(var Key: word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure HeaderSized(IsColumn: boolean; Index: integer); override;
    procedure ColRowMoved(IsColumn: boolean; FromIndex, ToIndex: integer); override;
    property Multiselect: boolean read GetMultiSelect write SetMultiSelect;
    property Footer : boolean read FFooter write FFooter;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure OpenQuery(const aLocateId: TId = 0);
    procedure Translate;
    property SelectedRows;
  end;

  TGDbGrid = class(TCustomGDBGrid)
  published
    property Align;
    property Anchors;
    property AutoFillColumns;
    property Color;
    property Columns;
    property Constraints;
    property DataSource;
    property DefaultDrawing;
    property DefaultRowHeight default 27;
    property Enabled;
    property FixedColor;
    property FixedCols;
    property Font;
    property Footer;
    property MultiSelect default False;
    property ParentColor default False;
    property ParentFont;
    property PopupMenu;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnCellClick;
    property OnColEnter;
    property OnColExit;
    property OnColumnMoved;
    property OnColumnSized;
    property OnContextPopup;
    property OnDrawColumnCell;
    property OnDblClick;
    property OnEditButtonClick;
    property OnEnter;
    property OnExit;
    property OnFieldEditMask;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnPrepareCanvas;
    property OnSelectEditor;
    property OnTitleClick;
  end;

procedure Register;

procedure ReplaceWhereClause(const aQuery: TGQuery; const aWhereClause: string);

implementation

uses
  Buttons,
  DB,
  GTranslations,
  GTranslationsBase,
  LCLType,
  GMessage,
  GMenu,
  GForm;

const
  KeyWordDescending = ' DESC';

procedure Register;
begin
  RegisterComponents('Gestinux', [TGDbGrid]);
end;

{ TGDbGrid }

constructor TCustomGDbGrid.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);

  FBookmarkList := TBookmarkList.Create(Self);

  if not (csDesigning in ComponentState) then
  begin
    Assert(Owner is TGForm);
    ////InitCommon;
    InitTranslations;
  end;

  // List of sorted fields
  FSortList := TStringList.Create;
  FSortList.CaseSensitive := False;
  FSortList.StrictDelimiter := True;

  // fixed properties
  Options := [dgTitles, dgColumnResize, dgColumnMove, dgColLines,
    dgRowLines, dgTabs, dgRowSelect, dgAlwaysShowSelection];
  FixedHotColor := clInfoBk;
  ReadOnly := True;
  UseXORFeatures := True;
  Flat := False;
  HeaderHotZones := [gzFixedRows];
  HeaderPushZones := [gzFixedRows];

  // default properties
  MultiSelect := False;
  Footer := False;

  // Add context menu
  PopupMenu := TGPopupMenu.Create(Self);
  PopupMenu.OnPopup := @MenuPopup;

  FMenuAutoSizeColumns := TMenuItem.Create(Self);
  FMenuAutoSizeColumns.Name := 'MenuAutosizeColumns';
  FMenuAutoSizeColumns.Caption := FMenuAutoSizeColumns.Name;
  FMenuAutoSizeColumns.OnClick := @MenuAutoSizeColumns;
  PopupMenu.Items.Add(FMenuAutoSizeColumns);

  FMenuSaveLayout := TMenuItem.Create(Self);
  FMenuSaveLayout.Name := 'MenuReadSavedLayout';
  FMenuSaveLayout.Caption := FMenuSaveLayout.Name;
  FMenuSaveLayout.OnClick := @MenuReadSavedLayout;
  PopupMenu.Items.Add(FMenuSaveLayout);

  FMenuReadLayout := TMenuItem.Create(Self);
  FMenuReadLayout.Name := 'MenuSaveLayout';
  FMenuReadLayout.Caption := FMenuReadLayout.Name;
  FMenuReadLayout.OnClick := @MenuSaveGridLayout;
  PopupMenu.Items.Add(FMenuReadLayout);

  FMenuShowHiddenColumns := TMenuItem.Create(Self);
  FMenuShowHiddenColumns.Name := 'MenuShowHiddenColumns';
  FMenuShowHiddenColumns.Caption := FMenuShowHiddenColumns.Name;
  FMenuShowHiddenColumns.OnClick := @MenuShowHiddenColums;
  PopupMenu.Items.Add(FMenuShowHiddenColumns);
end;

//----------------------------------------------------------------------------
//   Component is destroyed, free objects
//----------------------------------------------------------------------------
destructor TCustomGDbGrid.Destroy;

begin
  FBookmarkList.Free;
  FSortList.Free;
  PopupMenu.Items.Clear;
  PopupMenu.Free;
  inherited Destroy;
end;

//----------------------------------------------------------------------------
//   Write the current layout in an inifile
//----------------------------------------------------------------------------
procedure TCustomGDbGrid.WriteGridLayout;

var
  C: integer;
  SavedSortList: string;

begin
  IniFileParam.WriteBool(FFormClassName, Name + '_autosized',
    dgAutoSizeColumns in Options);
  for C := 0 to Columns.Count - 1 do
  begin
    if dgAutoSizeColumns in Options then
      IniFileParam.DeleteKey(FFormClassName, Name + '_col_' + IntToStr(C))
    else
    begin
      // col width
      if Columns[C].Visible then
        IniFileParam.WriteInteger(FFormClassName, Name + '_col_' + IntToStr(C),
          Columns[C].Width)
      else
        // Width of an unvisible column is not returned
        IniFileParam.WriteInteger(FFormClassName, Name + '_col_' + IntToStr(C), 0);
    end;
    // col position
    IniFileParam.WriteString(FFormClassName, Name + '_fld_' + IntToStr(C),
      Columns[C].FieldName);
  end;
  // Save sort order
  SavedSortList := StringReplace(FSortList.CommaText, FSortList.QuoteChar,
    '', [rfReplaceAll]);
  IniFileParam.WriteString(FFormClassName, Name + '_Sort', SavedSortList);
  FLayoutSaved := True;
end;

//----------------------------------------------------------------------------
//   Extract 3 first sorted columns from Sql expression
//   to make the FSortList when not saved previously
//----------------------------------------------------------------------------
procedure TCustomGDbGrid.ExtractSqlOrder(const aSql: string);

var
  Sql: string;
  P,F: integer;
  List: TStringList;
  FieldName: string;

begin
  FSortList.Clear;
  Sql := StringReplace(aSql, chr(10), ' ', [rfReplaceAll]);
  P := Pos(' ORDER BY ', Uppercase(Sql));
  if P > 0 then
  begin
    List := TStringList.Create;
    try
      List.Delimiter := ',';
      List.StrictDelimiter := True;
      List.DelimitedText := copy(Sql, P + 10, Length(Sql) - P - 9);
      for P := 0 to List.Count - 1 do
        if P < 3 then
          begin
          FieldName := Trim(List[P]);
          if TryStrToInt(FieldName,F) and (F < Datasource.Dataset.Fields.Count) then
            // numeric position
            FSortList.Add(UpperCase(Datasource.Dataset.Fields[F].FieldName))
          else
            // named field
            FSortList.Add(FieldName);
          end;
    finally
      List.Free;
    end;
  end;
end;

//----------------------------------------------------------------------------
//   Read column width and order from inifile
//----------------------------------------------------------------------------
procedure TCustomGDbGrid.ReadGridLayout;

var
  C, W, P, I: integer;
  FieldName : string;
  Column: TColumn;
  AutoSized_default: boolean;

begin
  if Columns.Count > 0 then
  begin
    // read image list to display as sort criteria
    TitleImageList := TImageList.CreateSize(32, 32);
    for C := 1 to 6 do
      TitleImageList.AddLazarusResource('gdbgrid_sort' + IntToStr(C));
  end;


  // read saved column width, or prepare autosize after query opened
  FFormClassName := Owner.ClassName;
  // read order of column
  for C := 0 to Columns.Count - 1 do
  begin
    FieldName := IniFileParam.ReadString(FFormClassName, Name + '_fld_' +
      IntToStr(C), '');
    if FieldName <> '' then
    begin
      // search the index of the column containing this field
      P := -1;
      for I := C + 1 to Columns.Count - 1 do
      begin
        if Columns[I].FieldName = FieldName then
        begin
          P := I;
          break;
        end;
      end;
      if P > C then
      begin
        Column := TColumn.Create(Columns);
        try
          Column.Assign(Columns[P]);
          Columns[P].Assign(Columns[C]);
          Columns[C].Assign(Column);
        finally
          Column.Free;
        end;
      end;
    end;
  end;

  // read column widths (after ordering)
  AutoSized_default := True;
  for C := 0 to Columns.Count - 1 do
  begin
    W := IniFileParam.ReadInteger(FFormClassName, Name + '_col_' + IntToStr(C), -1);
    if W >= 0 then
    begin
      Columns[C].Visible := W > 0;
      Columns[C].Width := W;
      AutoSized_default := False;
    end;
    Columns[C].Title.ImageIndex := -1;
  end;

  if IniFileParam.ReadBool(FFormClassName, Name + '_autosized', AutoSized_default) then
    Options := Options + [dgAutoSizeColumns]
  else
    Options := Options - [dgAutoSizeColumns];

  // read saved sort order
  FSortList.CommaText := IniFileParam.ReadString(FFormClassName, Name + '_sort', '');
  if (FSortList.Count = 0) and (Datasource.Dataset is TGQuery) then
    // never saved, read default sort order from SQL query
    ExtractSqlOrder (  TGQuery(Datasource.Dataset).Sql.Text );
  FLayoutSaved := True;
end;

//----------------------------------------------------------------------------
//   Find saved column widths
//----------------------------------------------------------------------------
procedure TCustomGDbGrid.Loaded;

begin
  inherited Loaded;

  if not (csDesigning in ComponentState) then
  begin
    ReadGridLayout;
    Translate;
  end;
end;

// ----------------------------------------------------------------------------
// Translate columns titles and picklists
// ----------------------------------------------------------------------------
procedure TCustomGDbGrid.Translate;

var
  C, I: integer;

begin
  for C := 0 to Columns.Count - 1 do
  begin
    Columns[C].Title.Caption :=
      TranslateText(FFormClassName, Name + '.' + Columns[C].FieldName +
      '.Title', Columns[C].Title.Caption);
    if Columns[C].ButtonStyle = cbsPickList then
      for I := 0 to Columns[C].PickList.Count - 1 do
        Columns[C].PickList[I] :=
          TranslateText(FFormClassName, Name + '.' + Columns[C].FieldName +
          '.PickList.' + IntToStr(I), Columns[C].PickList[I]);
  end;

  // translate popup menu
  for I := 0 to PopupMenu.Items.Count - 1 do
    TranslateMenuItem(PopupMenu.Items[I], 'General');

end;

procedure TCustomGDbGrid.MenuReadSavedLayout(Sender: TObject);

begin
  ReadGridLayout;
  DisplayMessage(TGForm(Owner), 'General', 'GridLayoutRead', [],
    mtInformation, 'DbGridManagement');
end;

procedure TCustomGDbGrid.MenuSaveGridLayout(Sender: TObject);

begin
  WriteGridLayout;
  DisplayMessage(TGForm(Owner), 'General', 'GridLayoutSaved', [],
    mtInformation, 'DbGridManagement');
end;

procedure TCustomGDbGrid.MenuAutoSizeColumns(Sender: TObject);

begin
  if dgAutoSizeColumns in Options then
    Options := Options - [dgAutoSizeColumns]
  else
  begin
    Options := Options + [dgAutoSizeColumns, dgColumnResize];
    AutoAdjustColumns;
    DisplayMessage(TGForm(Owner), 'General', 'ColumnAutoSized', [],
      mtInformation, 'DbGridManagement');
  end;
  FMenuAutoSizeColumns.Checked := dgAutoSizeColumns in Options;
  FLayoutSaved := False;
end;

procedure TCustomGDbGrid.MenuShowHiddenColums(Sender: TObject);

var
  C: integer;

begin
  for C := 0 to Columns.Count - 1 do
    if not Columns[C].Visible or (Columns[C].Width < 2) then
    begin
      Columns[C].Visible := True;
      AutoAdjustColumn(C);
      if Columns[C].Width < 3 then
        // Auto adjust don't work on Linux
        Columns[C].Width := 50;
    end;
  DisplayMessage(TGForm(Owner), 'General', 'HiddenColumnShown', [],
    mtInformation, 'DbGridManagement');
end;

//-------------------------------------------------------------------------------------------
// Enable or disable some menu items
//-------------------------------------------------------------------------------------------
procedure TCustomGDbGrid.MenuPopup(Sender: TObject);

var
  C: integer;

begin
  FMenuAutoSizeColumns.Checked := dgAutoSizeColumns in Options;
  FMenuSaveLayout.Enabled := not FLayoutSaved;
  FMenuReadLayout.Enabled := not FLayoutSaved;

  for C := 0 to Columns.Count - 1 do
    if not Columns[C].Visible or (Columns[C].Width < 2) then
    begin
      FMenuShowHiddenColumns.Enabled := True;
      exit;
    end;
  FMenuShowHiddenColumns.Enabled := False;
end;

//-------------------------------------------------------------------------------------------
// Replace WHERE Clause in SQL Query
//-------------------------------------------------------------------------------------------
procedure ReplaceWhereClause(const aQuery: TGQuery; const aWhereClause: string);

var
  Sql, SqlBefore, SqlAfter: string;
  D, F: integer;

begin
  Sql := StringReplace(aQuery.Sql.Text, chr(10), ' ', [rfReplaceAll]);
  D := Pos(' WHERE', Uppercase(Sql));
  F := Pos(' ORDER BY', Uppercase(Sql));

  if D > 0 then
    SqlBefore := Copy(Sql, 1, D)
  else
  if F > 0 then
    SqlBefore := Copy(Sql, 1, F)
  else
    SqlBefore := Sql;

  if F > 0 then
    SqlAfter := Copy(Sql, F, Length(Sql) - F + 1)
  else
    SqlAfter := '';

  if aWhereClause = '' then
    SqlAfter := SqlBefore + SqlAfter
  else
    SqlAfter := SqlBefore + ' WHERE ' + aWhereClause + SqlAfter;

  if SqlAfter <> Sql then
  begin
    if aQuery.Active then
      aQuery.Close;
    aQuery.Sql.Clear;
    aQuery.Sql.Add(SqlAfter);
  end;
end;

//-------------------------------------------------------------------------------------------
// Replace ORDER BY Clause in SQL Query
//-------------------------------------------------------------------------------------------
function TCustomGDbGrid.ReplaceOrderByClause(const aSql: string;
  aOrderByClause: string): string;

var
  Sql, SqlBefore: string;
  D: integer;

begin
  Sql := Uppercase(StringReplace(StringReplace(aSql, Chr(13), ' ', [rfReplaceAll]),
    Chr(10), ' ', [rfReplaceAll]));
  D := Pos(' ORDER BY', Sql);
  if D > 0 then
    SqlBefore := Copy(aSql, 1, D)
  else
    SqlBefore := aSql;

  if Footer and (copy(aOrderbyClause,1,3) <> '1, ') then
    aOrderByClause := '1, '+aOrderByClause ;

  if aOrderByClause = '' then
    Result := SqlBefore
  else
    Result := SqlBefore + ' ORDER BY ' + aOrderByClause;
end;

//---------------------------------------------------------------------------
// Returns true if the criteria is descending
//---------------------------------------------------------------------------
function DescendingField(const aFieldName: string): boolean;

begin
  Result := Pos(KeyWordDescending, uppercase(aFieldName)) > 1;
end;

//---------------------------------------------------------------------------
// Find a field name in the SortList and returns indice and order
//---------------------------------------------------------------------------
procedure ExtractSortField(const aSortList: TStrings; const aFieldName: string;
  out aIndice: integer; out aDescending: boolean);

begin
  aIndice := aSortList.IndexOf(aFieldName);
  if aIndice < 0 then
  begin
    aIndice := aSortList.IndexOf(aFieldName + KeyWordDescending);
    aDescending := (aIndice >= 0);
  end
  else
    aDescending := False;
end;

//---------------------------------------------------------------------
// Update title images according to sort criteria
//---------------------------------------------------------------------
procedure TCustomGDbGrid.UpdateTitleImages;

var
  K, I: integer;
  Desc: boolean;

begin
  for K := 0 to Columns.Count - 1 do
  begin
    if Columns[K].Field <> nil then
    begin
      ExtractSortField(FSortList, Columns[K].Field.FieldName, I, Desc);
      Columns[K].Title.ImageLayout := blGlyphLeft;
      if I in [0..2] then
      begin
        if Desc then
          Columns[K].Title.ImageIndex := 2 * I + 1
        else
          Columns[K].Title.ImageIndex := 2 * I;
      end
      else
        Columns[K].Title.ImageIndex := -1;
    end
    else
      Columns[K].Title.ImageIndex := -1;
  end;
end;

//----------------------------------------------------------------------------
//   Title clicked, sort on the column
//----------------------------------------------------------------------------
procedure TCustomGDbGrid.OpenQuery(const aLocateId: TId);

var
  Id: integer;
  Query: TGQuery;
  OrderBy: string;

begin
  Assert(DataSource <> nil, 'Datasource unassigned');
  Assert(DataSource.DataSet is TGQuery, 'Datasource.Dataset is not TGQuery');
  Query := TGQuery(DataSource.DataSet);

  Id := aLocateId;
  if Id = 0 then
  begin
    // memo previous Id
    if Query.Active then
      Id := Query.FieldByName('Id').AsInteger
    else
      Id := -1;
  end;

  // Replace ORDER BY Clause and reopen
  OrderBy := StringReplace(FSortList.CommaText, FSortList.QuoteChar,
    '', [rfReplaceAll]);
  try
    Query.Select(ReplaceOrderByClause(Query.Sql.Text, OrderBy));
  except
    // in case of wrong order clause : deleted field or any other reason
    FSortList.Clear;
    OrderBy := ReplaceOrderByClause(Query.Sql.Text, '1');
    Query.Select(OrderBy);
  end;

  BeginUpdate;
  try
    UpdateTitleImages;
    // Relocate on same record
    if Id > 0 then
      Query.Locate('Id', Id, []);
    FSearchedWord := '';
  finally
    EndUpdate;
  end;

end;

//---------------------------------------------------------------------------
// Sort on a new column
//---------------------------------------------------------------------------
procedure TCustomGDbGrid.SortRows(Column: TColumn);

var
  I: integer;
  Desc: boolean;
  FieldName: string;

begin
  ExtractSortField(FSortList, Column.Field.FieldName, I, Desc);
  if I = 0 then
  begin
    // Already first criteria : Toggle ascending/descending
    FieldName := FSortList[0];
    if Desc then
      // remove DESC
      FieldName := copy(FieldName, 1, pos(KeyWordDescending, FieldName) - 1)
    else
      // Add DESC
      FieldName := FieldName + KeyWordDescending;
    FSortList[0] := FieldName;
  end
  else
  begin
    if I > 0 then
      // Already non first criteria : remove
      FSortList.Delete(I);

    // Add field as first ascending sort criteria
    FSortList.Insert(0, Column.Field.FieldName);
    FSortList.Objects[0] := nil;

    // delete over 3rd criteria
    if FSortList.Count > 3 then
      FSortList.Delete(3);
  end;
  OpenQuery;
  FLayoutSaved := False;
end;

//-------------------------------------------------------------------------------------------
// Clicked header : define the column as main sort criteria
//-------------------------------------------------------------------------------------------
procedure TCustomGDbGrid.HeaderClick(IsColumn: boolean; index: integer);

var
  Column: TColumn;

begin
  if IsColumn and assigned(DataSource) and (DataSource.DataSet is TGQuery) then
  begin
    Column := TColumn(ColumnFromGridColumn(Index));
    if Assigned(Column) and Assigned(Column.Field) and
      (Column.Field.FieldKind = fkData) then
      SortRows(Column);
  end;
end;

//-------------------------------------------------------------------------------------------
// locate first record with 1st sort order field key matching current word
//-------------------------------------------------------------------------------------------
procedure TCustomGDbGrid.LocateSearchedWord;

var
  FieldName: string;

begin
  if FSearchedWord <> '' then
  begin
    if FSortList.Count = 0 then
    begin
      DisplayMessage(nil, 'General', 'NoSortCriteria', [], mtInformation, '');
      exit;
    end;
    FieldName := FSortList[0];
    if DescendingField(FieldName) then
      // remove DESC
      FieldName := copy(FieldName, 1, pos(KeyWordDescending, FieldName) - 1);
    DataSource.Dataset.Locate(FieldName, FSearchedWord,
      [loCaseInsensitive, loPartialKey]);
  end;
end;

//-------------------------------------------------------------------------------------------
// MultiSelect property
//-------------------------------------------------------------------------------------------
function TCustomGDbGrid.GetMultiSelect: boolean;
begin
  Result := FMultiselect;
end;

procedure TCustomGDbGrid.SetMultiSelect(const AValue: boolean);

begin
  if FMultiselect <> aValue then
  begin
    if aValue then
      Options := Options + [dgMultiSelect, dgPersistentMultiSelect, dgIndicator]
    else
      Options := Options - [dgMultiSelect, dgPersistentMultiSelect, dgIndicator];
    FMultiselect := AValue;
  end;
end;

//-------------------------------------------------------------------------------------------
// Key pressed, locate first record with key matching current word
//-------------------------------------------------------------------------------------------
procedure TCustomGDbGrid.KeyPress(var Key: char);

begin
  inherited KeyPress(Key);
  if Ord(Key) >= 32 then
  begin
    FSearchedWord := FSearchedWord + Key;
    LocateSearchedWord;
  end;
end;

//-------------------------------------------------------------------------------------------
// if Backspace Key pressed, erase last letter in searched word
//-------------------------------------------------------------------------------------------
procedure TCustomGDbGrid.KeyDown(var Key: word; Shift: TShiftState);
begin
  case Key of
    VK_RETURN: exit; // return selected rows
    VK_F3: SelectRow(Shift);
    VK_BACK:
    begin
      if FSearchedWord <> '' then
      begin
        // remove last char of searched word and find 1st occurence
        FSearchedWord := copy(FSearchedWord, 1, Length(FSearchedWord) - 1);
        DataSource.Dataset.First;
        LocateSearchedWord;
      end;
      Key := 0;
    end;
    else
      inherited KeyDown(Key, Shift);
  end;
end;

//-------------------------------------------------------------------------------------------
// Select or unselect a row
//-------------------------------------------------------------------------------------------
procedure TCustomGDbGrid.SelectRow(const Shift: TShiftState);

begin
  if not DataSource.DataSet.Active or DataSource.DataSet.IsEmpty then
    exit;
  if MultiSelect and (ssCtrl in Shift) then
  begin
    // Add current row to selected rows
    SelectedRows.CurrentRowSelected := not SelectedRows.CurrentRowSelected;
  end
  else
  begin
    // select only the current row
    SelectedRows.Clear;
    SelectedRows.CurrentRowSelected := True;
  end;
end;

//-----------------------------------------------------------------------------
//  Click on a row without Ctrl pressed : select only the current row
//-----------------------------------------------------------------------------
procedure TCustomGDbGrid.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: integer);

begin
  inherited MouseDown(Button, Shift, X, Y);
  if not DataSource.DataSet.Active or DataSource.DataSet.IsEmpty then
    exit;
  if not MultiSelect or not (ssCtrl in Shift) then
  begin
    // select only the current row
    SelectedRows.Clear;
    SelectedRows.CurrentRowSelected := True;
  end;
end;

procedure TCustomGDbGrid.ColRowMoved(IsColumn: boolean; FromIndex, ToIndex: integer);
begin
  inherited ColRowMoved(IsColumn, FromIndex, ToIndex);
  FLayoutSaved := False;
end;

procedure TCustomGDbGrid.HeaderSized(IsColumn: boolean; Index: integer);
begin
  inherited HeaderSized(IsColumn, Index);
  FLayoutSaved := False;
  FMenuAutoSizeColumns.Checked := False;
  Options := Options - [dgAutoSizeColumns];
end;

initialization
  // created by :  lazres gdbgrid.lrs images\TCustomGDbGrid.xpm images\gdbgrid_sort1.xpm images\gdbgrid_sort2.xpm images\gdbgrid_sort3.xpm images\gdbgrid_sort4.xpm images\gdbgrid_sort5.xpm images\gdbgrid_sort6.xpm
  {$I lrs/gdbgrid.lrs}

end.
