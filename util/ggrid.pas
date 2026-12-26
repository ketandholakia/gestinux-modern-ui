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


unit GGrid;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  LResources,
  Forms,
  Controls,
  LCLType,
  Graphics,
  Dialogs,
  StdCtrls,
  Grids;

const
  READONLY_COLOR = clBtnFace;
  FIXED_COLOR = READONLY_COLOR;

type
  { TGGrid }
  TGGridOption = (ggoInsertRow, ggoAppendRow, ggoDeleteRow);
  TGGridOptions = set of TGGridOption;

  TGetCellPropertyEvent = procedure(Sender: TObject; ACol, ARow: integer;
    var Value: boolean) of object;
  TGetRowPropertyEvent = procedure(Sender: TObject; ARow: integer;
    var Value: boolean) of object;
  TGetPropertyEvent = procedure(Sender: TObject) of object;
  TNewRowPropertyEvent = procedure(Sender: TCustomStringGrid;
    const PreviousRow: integer) of object;
  TValidRowPropertyEvent = procedure(Sender: TObject; ARow: integer) of object;
  TGGrid = class(TCustomStringGrid)
  private
    FRowToDelete: integer;
    FCellEditable: TGetCellPropertyEvent;
    FCellSelectable: TGetCellPropertyEvent;
    FGOptions: TGGridOptions;
    FRowDeletable: TGetRowPropertyEvent;
    FValidRow: TValidRowPropertyEvent;
    FNewRow: TNewRowPropertyEvent;
    FRowEmpty: TGetRowPropertyEvent;
    FInitialTitles: array of string;
    FLineMemo: array of string;
    FTargetCol, FTargetRow: integer;
    FColWidthsRead: boolean;
    FColResized: boolean;
    FFormClassName: string;
    FSelecting: boolean;
    function FirstColOfRow(const Arow: integer): integer;
    function IscellEditable(const Acol, Arow: integer): boolean;
    function IsCellSelectable(const Acol, Arow: integer): boolean;
    function IsCellValid(const Acol, Arow: integer): boolean;
    function LastColOfRow(const Arow: integer): integer;
    procedure TranslateColumn(const aCol: integer);
    procedure ValidateRowCells(const aRow: integer);
  protected
    function SelectCell(ACol, ARow: integer): boolean; override;
    procedure SelectEditor; override;
    procedure BeforeMoveSelection(const DCol, DRow: integer); override;
    procedure MoveSelection; override;
    procedure Loaded; override;
    procedure PrepareCanvas(aCol, aRow: integer; aState: TGridDrawState); override;
    procedure KeyDown(var Key: word; Shift: TShiftState); override;
    procedure HeaderSized(IsColumn: boolean; index: integer); override;
    function ValidateEntry(const ACol, ARow: integer; const OldValue: string;
      var NewValue: string): boolean; override;
    procedure CellClick(const aCol,aRow: Integer; const Button:TMouseButton); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Translate;
    procedure NewRowAfter(const aNewRow: integer);
    procedure NewRowBefore(const aNewRow: integer);
    procedure AddRow;
    procedure DeleteRow(aRow: integer); override;
    procedure DeleteAllRows;
    procedure CancelCell(const aCol, aRow: integer);
    procedure CancelRow(const Arow: integer);
    function IsRowValid(const Arow: integer): boolean;
    // should be private (and not used by UnitSalesDoc)
    function IsRowEmpty(const Arow: integer): boolean;
    function Initialvalue(const Acol: integer): string;
    procedure MemoValues(const Arow: integer);
    procedure SetColDefaultSize;
    procedure AddColumn(const aInitialTitle: string);
    procedure GotoCell(const Acol, Arow: integer);
    procedure ValidateRow(const aRow: integer);
    procedure ValidateGrid;
  published
    property Align;
    property AlternateColor;
    property Anchors;
    property BorderSpacing;
    property BorderStyle;
    property Color;
    property Columns;
    property Constraints;
    property DefaultColWidth;
    property DefaultDrawing;
    property DefaultRowHeight;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property ExtendedSelect;
    property FixedCols;
    property FixedRows;
    property Flat;
    property Font;
    property GridLineWidth;
    property GOptions: TGGridOptions read FGOptions write FGOptions default
      [ggoInsertRow, ggoAppendRow, ggoDeleteRow];
    property HeaderHotZones;
    property HeaderPushZones;
    property MouseWheelOption;
    property Options;
    property PopupMenu;
    property ScrollBars;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property TitleFont;
    property TitleImageList;
    property TitleStyle;
    property Visible;
    property VisibleColCount;
    property VisibleRowCount;
    property OnBeforeSelection;
    property OnClick;
    property OnColRowDeleted;
    property OnColRowExchanged;
    property OnColRowInserted;
    property OnColRowMoved;
    property OnCompareCells;
    property OnDragDrop;
    property OnDragOver;
    property OnDblClick;
    property OnDrawCell;
    property OnEditButtonClick;
    property OnEditingDone;
    property OnEndDock;
    property OnEndDrag;
    property OnEnter;
    property OnExit;
    property OnGetEditMask;
    property OnGetEditText;
    property OnHeaderClick;
    property OnHeaderSized;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMouseWheel;
    property OnMouseWheelDown;
    property OnMouseWheelUp;
    property OnPickListSelect;
    property OnPrepareCanvas;
    property OnResize;
    property OnSelectEditor;
    property OnSelection;
    property OnSelectCell;
    property OnSetCheckBoxState; // read FSetCheckBoxState write FSetCheckBoxState ;
    property OnSetEditText;
    property OnShowHint;
    property OnStartDock;
    property OnStartDrag;
    property OnTopLeftChanged;
    property OnValidateEntry;
    property OnGetCellEditable: TGetCellPropertyEvent
      read FCellEditable write FCellEditable;
    property OnGetCellSelectable: TGetCellPropertyEvent
      read FCellSelectable write FCellSelectable;
    property OnGetRowDeletable: TGetRowPropertyEvent
      read FRowDeletable write FRowDeletable;
    property OnValidRow: TValidRowPropertyEvent read FValidRow write FValidRow;
    property OnGetRowEmpty: TGetRowPropertyEvent read FRowEmpty write FRowEmpty;
    // Currently, this event is not called before adding a row when goAutoAddRows is in Options
    // Do not use both functionnalities together in the same grid
    property OnNewRow: TNewRowPropertyEvent read FNewRow write FNewRow;
  end;


procedure Register;

implementation

uses
  GCommon,
  GTranslations,
  GTranslationsBase;

procedure Register;
begin
  RegisterComponents('Gestinux', [TGGrid]);
end;

function TGGrid.FirstColOfRow(const Arow: integer): integer;

begin
  Result := FixedCols;
  while not IsCellSelectable(Result, aRow) do
    Inc(Result);
  assert(Result < ColCount);
end;

function TGGrid.LastColOfRow(const Arow: integer): integer;

begin
  Result := ColCount - 1;
  while not IsCellSelectable(Result, aRow) do
    Dec(Result);
  assert(Result >= FixedCols);
end;

function TGGrid.IsRowEmpty(const Arow: integer): boolean;

var
  C: integer;

begin
  Result := False;
  if Assigned(FRowEmpty) then
    FRowEmpty(Self, aRow, Result)
  else
  begin
    for C := FixedCols to ColCount - 1 do
    begin
      Result := Cells[C, aRow] = '';
      if not Result then
        exit;
    end;
  end;
end;

function TGGrid.IscellEditable(const Acol, Arow: integer): boolean;

begin
  Result := True;
  if Assigned(FCellEditable) then
    FCellEditable(Self, aCol, aRow, Result);
end;

function TGGrid.IsCellSelectable(const Acol, Arow: integer): boolean;

begin
  Result := True;
  if Assigned(FCellSelectable) then
    FCellSelectable(Self, aCol, aRow, Result);
end;

// memo initial values and validation status
procedure TGGrid.MemoValues(const Arow: integer);
var
  C: integer;
begin
  if Length(FLineMemo) < ColCount then
    SetLength(FLineMemo, ColCount);
  for C := FixedCols to ColCount - 1 do
    FLineMemo[C] := Cells[C, aRow];
end;

procedure TGGrid.SetColDefaultSize;

begin
  if not FColWidthsRead then
  begin
    Options := Options + [goColSizing];
    AutoSizeColumns;
  end;
end;

procedure TGGrid.AddColumn(const aInitialTitle: string);

var
  C: integer;

begin
  C := Columns.Count;
  SetLength(FInitialTitles, C + 1);
  FInitialTitles[C] := aInitialTitle;
  Columns.Add;
  TranslateColumn(C);
end;

function TGGrid.Initialvalue(const Acol: integer): string;

begin
  if aCol < Length(FLineMemo) then
    Result := FLineMemo[aCol]
  else
    Result := '';
end;

function TGGrid.IsCellValid(const Acol, Arow: integer): boolean;

var
  NewValue: string;

begin
  try
    NewValue := Cells[aCol, aRow];
    ValidateEntry(aCol, aRow, '', NewValue);
    Cells[aCol, aRow] := NewValue;
    Result := True;
  except
    Result := False;
  end;
end;

//-------------------------------------------------------------------
//  Test silently if all cells of a row are valid
//-------------------------------------------------------------------
function TGGrid.IsRowValid(const Arow: integer): boolean;
begin
  if aRow < FixedRows then
  begin
    Result := True;
    exit;
  end;
  if Assigned(FValidRow) then
  begin
    // global row validation when defined
    try
      FValidRow(Self, aRow);
      Result := True;
    except
      Result := False;
      Exit;
    end;
  end
  else
    Result := True;
end;

//-------------------------------------------------------------------
//  Test if all cells of a row are valid and raise exception
//-------------------------------------------------------------------
procedure TGGrid.ValidateRowCells(const aRow: integer);
var
  C: integer;
  OldValue, NewValue: string;
begin
  // Check every editable cell
  for C := 0 to ColCount - 1 do
    if IsCellEditable(C, aRow) and Assigned(@OnValidateEntry) then
    begin
      NewValue := Cells[C, aRow];
      try
        OldValue := Initialvalue(C);
        OnValidateEntry(Self, C, aRow, OldValue, NewValue);
        Cells[C, aRow] := NewValue;
      except
        SetFocus;
        GotoCell(C, aRow);
        raise;
      end;
    end;
end;

//-------------------------------------------------------------------
//  Test if all cells of a row are valid and raise exception
//-------------------------------------------------------------------
procedure TGGrid.ValidateRow(const aRow: integer);
begin
  // validate each cell
  ValidateRowCells(aRow);
  // specific row validation if any
  if Assigned(FValidRow) then
    FValidRow(Self, aRow);
end;

//-------------------------------------------------------------------
//  Validate all rows
//-------------------------------------------------------------------
procedure TGGrid.ValidateGrid;
var
  R: integer;
begin
  for R := 1 to RowCount - 1 do
    ValidateRow(R);
end;


//-------------------------------------------------------------------
//  Inserts a row before the current one
//-------------------------------------------------------------------
procedure TGGrid.NewRowBefore(const aNewRow: integer);

begin
  if not (ggoInsertRow in FGOptions) then
    exit;
  if (IsRowEmpty(aNewRow) or not IsRowValid(aNewRow)) then
    exit;
  InsertColRow(False, aNewRow);
  if Assigned(FNewRow) then
    FNewRow(Self, aNewRow);
  GotoCell(FirstColOfRow(aNewRow), aNewRow);
  SetFocus;
  MemoValues(Row);
end;

//-------------------------------------------------------------------
//  Add a row at the end of the Grid
//-------------------------------------------------------------------
procedure TGGrid.AddRow;

begin
  InsertColRow(False, RowCount);
end;

//-------------------------------------------------------------------
//  Delete all existing rows and objects.
//-------------------------------------------------------------------
procedure TGGrid.DeleteAllRows;

var
  C, R: integer;

begin
  BeginUpdate;
  try
    while RowCount > FixedRows do
    begin
      // free objects
      R := RowCount - 1;
      for C := 0 to ColCount - 1 do
        if Objects[C, R] <> nil then
          Objects[C, R].Free;
      DeleteColRow(False, R);
    end;
  finally
    EndUpdate;
  end;
end;

//-------------------------------------------------------------------
//  Change cell
//-------------------------------------------------------------------
procedure TGGrid.GotoCell(const Acol, Arow: integer);
var
  GridValidateEntry: TValidateEntryEvent;
  GridGetCellSelectable: TGetCellPropertyEvent;
begin
  if CanFocus then
    SetFocus;
  GridValidateEntry := OnValidateEntry;
  GridGetCellSelectable := OnGetCellSelectable;
  OnValidateEntry := nil;
  OnGetCellSelectable := nil;
  try
    Col := aCol;
    Row := aRow;
  finally
    OnValidateEntry := GridValidateEntry;
    OnGetCellSelectable := GridGetCellSelectable;
  end;
end;

//-------------------------------------------------------------------
//  When a key is pressed in Grid
//-------------------------------------------------------------------
procedure TGGrid.KeyDown(var Key: word; Shift: TShiftState);

begin
  // Return is used in exactly the same way as Tab
  if Key = VK_RETURN then
    Key := VK_TAB;

  inherited Keydown(Key, Shift);
  case Key of
    VK_TAB:
    begin
      // AutoAdd functionnality without setting goAddRows, for compatibility
      // If possible, avoid using this in new developments
      if not (goAutoAddRows in Options) and (ggoAppendRow in GOptions) and
        (Row = RowCount - 1) and not (ssShift in Shift) and
        (Col = LastColOfRow(Row)) and not IsRowEmpty(Row) {////  and IsCellValid(Col, Row) and
        // must validate cell before row in case of computations
        IsRowValid(Row)} then
      begin
        NewRowAfter(Row);
        Key := VK_UNKNOWN;
      end;
    end;

    VK_F8:
    begin
      NewRowBefore(Row);
      Key := VK_UNKNOWN;
    end;

    VK_F9:
    begin
      Key := VK_UNKNOWN;
      NewRowAfter(Row);
    end;

    VK_UP:
      if Row = 1 then
        Key := VK_UNKNOWN;

    VK_DOWN:
    begin
      if (ggoDeleteRow in GOptions) and IsRowEmpty(Row) and
        (Row < RowCount - 1) then
      begin
        // current row is empty and not last row : delete it
        Key := VK_UNKNOWN;
        DeleteRow(Row);
      end;
      if (Row = RowCount - 1) and (ggoAppendRow in GOptions) and
        // keydown on the last row will add a new row, after validation
        not IsRowEmpty(Row) and IsCellValid(Col, Row) and
        // must validate cell before row in case of computations
        IsRowValid(Row) then
      begin
        Key := VK_UNKNOWN;
        NewRowAfter(Row);
      end;
    end;

    VK_F10:
    begin
      if ggoDeleteRow in GOptions then
        DeleteRow(Row);
      Key := 0;
    end;

    VK_END:
    begin
      if (ssCtrl in Shift) and (RowCount > 1) then
      begin
        // Ctrl+End : goto end of grid
        Row := RowCount - 1;
        Key := 0;
      end;
    end;

    VK_HOME:
    begin
      if (ssCtrl in Shift) and (RowCount > 1) then
      begin
        // Ctrl+Home : goto top of grid
        Row := 1;
        Key := 0;
      end;
    end;

    VK_NEXT:
    begin
      if Row + 10 < RowCount then
      begin
        // Ctrl+Pagedown : goto end of Grid
        Row := Row + 10;
        Key := 0;
      end;
    end;

    VK_PRIOR:
    begin
      if Row - 10 > 1 then
      begin
        // Ctrl+Page up : goto top of Grid
        Row := Row - 10;
        Key := 0;
      end;
    end;
    else;
  end;
end;

procedure TGGrid.HeaderSized(IsColumn: boolean; index: integer);
begin
  FColResized := True;
  inherited HeaderSized(IsColumn, index);
end;

function TGGrid.ValidateEntry(const ACol, ARow: integer; const OldValue: string;
  var NewValue: string): boolean;
begin
  if ((FTargetCol > aCol) or (FTargetRow > aRow)) and IscellEditable(aCol, aRow) then
    Result := inherited ValidateEntry(ACol, ARow, OldValue, NewValue)
  else
    // do not validate after backwards move
    Result := True;
end;

procedure TGGrid.CellClick(const aCol, aRow: Integer; const Button: TMouseButton );
begin
  if (Acol >= FixedCols) and (ARow >= FixedRows) and IsCellSelectable(Acol, Arow) then
    inherited CellClick(aCol, aRow, Button);
end;

// ----------------------------------------------------------------------------------
// Color the background depending on Selectable and Editable property of cell
// ----------------------------------------------------------------------------------
procedure TGGrid.PrepareCanvas(aCol, aRow: integer; aState: TGridDrawState);

begin
  inherited Preparecanvas(Acol, Arow, AState);
  if (Acol < FixedCols) or (ARow < FixedRows) or not IsCellSelectable(Acol, Arow) or
    not IsCellEditable(Acol, Arow) then
    Canvas.Brush.Color := READONLY_COLOR;
end;


//-------------------------------------------------------------------
//  Initial values at design time
//-------------------------------------------------------------------
constructor TGGrid.Create(AOwner: TComponent);

begin
  inherited Create(Aowner);
  FFormClassName := Owner.ClassName;
  FRowToDelete := -1;
  FColWidthsRead := False;
  // One empty line for input
  RowCount := FixedCols + 1;
  // defaults
  Options := Options + [goAlwaysShowEditor, goEditing, goTabs];
  AutoAdvance := aaRightDown;
  AutoEdit := True;
  GOptions := [ggoInsertRow, ggoAppendRow, ggoDeleteRow];
end;

//-------------------------------------------------------------------
//  Save column widths, only after some column has been resized
//-------------------------------------------------------------------
destructor TGGrid.Destroy;

var
  C: integer;

begin
  if (IniFileParam <> nil) and FColResized then
  begin
    for C := 0 to Columns.Count - 1 do
      IniFileParam.WriteInteger(FFormClassName, Name + '_col_' + IntToStr(C),
        Columns[C].Width);
  end;
  inherited Destroy;
end;

//-----------------------------------------------------------------------------
//  Translate columns and picklist
//  Must be done only after component is loaded, because column titles are
//  used as KeyName and are known and saved in FInitialTitles only after loading
//-----------------------------------------------------------------------------
procedure TGGrid.TranslateColumn(const aCol: integer);

var
  I: integer;

begin
  Columns[aCol].Title.Caption :=
    TranslateText(FFormClassName, Name + '.' + FInitialTitles[aCol] +
    '.Title', FInitialTitles[aCol]);
  if Columns[aCol].ButtonStyle = cbsPickList then
    for i := 0 to Columns[aCol].PickList.Count - 1 do
      Columns[aCol].PickList[i] :=
        TranslateText(FFormClassName, Name + '.' + FInitialTitles[aCol] +
        '.PickList.' + IntToStr(I), Columns[aCol].PickList[i]);
end;

procedure TGGrid.Translate;

var
  C: integer;

begin
  if Length(FInitialTitles) = Columns.Count then
  begin
    // translate defined columns and picklists
    for C := 0 to Columns.Count - 1 do
      TranslateColumn(C);
  end;
end;

//-------------------------------------------------------------------
//  Inserts a row after the current one
//-------------------------------------------------------------------
procedure TGGrid.NewRowAfter(const aNewRow: integer);

begin
  if not (ggoInsertRow in FGOptions) then
    exit;
 {////
  if not IsRowValid(aNewRow) then
    // current line is not valid
    exit;
  }
  if IsRowEmpty(aNewRow) then
  begin
    // current line is empty
    SetFocus;
    exit;
  end;
  if (aNewRow >= RowCount - 1) or not IsRowEmpty(aNewRow + 1) then
    // next line is not already empty
    InsertColRow(False, aNewRow + 1);
  if Assigned(FNewRow) then
    FNewRow(Self, aNewRow);
  GotoCell(FirstColOfRow(aNewRow + 1), aNewRow + 1);
  SetFocus;
  MemoValues(aNewRow);
end;

// ----------------------------------------------------------------------------------
// allow or not to select another cell
// used to validate entries
// ----------------------------------------------------------------------------------
function TGGrid.SelectCell(ACol, ARow: integer): boolean;

begin
  FRowToDelete := -1;


  // row and col not changed
  if (Col = aCol) and (Row = aRow) then
  begin
    Result := True;
    exit;
  end;

  Result := inherited SelectCell(Acol, ARow);

  // Selectable cell ?
  Result := Result and not FSelecting and IsCellSelectable(aCol, aRow);
  if not Result then
    exit;

  FTargetCol := aCol;
  FTargetRow := aRow;

  if aRow <> Row then
  begin
    // changing row
    if IsRowEmpty(Row) then
    begin
      // do not validate and delete an empty row
      if (Row >= FixedRows) and (Row < RowCount - 1) then
        // Row will be deleted after selecting ARow
        FRowToDelete := Row;
      Result := aRow < Row;
      exit;
    end;
    Result := IsRowValid(Row); // useless with Lazarus 1.8.4 ?
    if Result then
      MemoValues(aRow);
  end;

end;

//-----------------------------------------------------------------------------
//  Set editor to nil if current cell is not modifiable
//-----------------------------------------------------------------------------
procedure TGGrid.SelectEditor;

var
  Editable: boolean;

begin
  Editable := True;
  if Assigned(FCellSelectable) then
    FCellSelectable(Self, Col, Row, Editable);
  if Editable and Assigned(FCellEditable) then
    FCellEditable(Self, Col, Row, Editable);
  if Editable then
    inherited SelectEditor
  else
    Editor := nil;
end;

//-----------------------------------------------------------------------------
//
//-----------------------------------------------------------------------------
procedure TGGrid.BeforeMoveSelection(const DCol, DRow: integer);
begin
  inherited BeforeMoveSelection(DCol, DRow);
  FSelecting := True;
end;

//-----------------------------------------------------------------------------
//  Delete an empty row, only after selection was changed
//-----------------------------------------------------------------------------
procedure TGGrid.MoveSelection;
begin
  inherited Moveselection;
  if FRowToDelete >= FixedRows then
    DeleteColRow(False, FRowToDelete);
  FSelecting := False;
end;

//-----------------------------------------------------------------------------
//  Set column widths and translations
//-----------------------------------------------------------------------------
procedure TGGrid.Loaded;

var
  C, W: integer;

begin
  inherited Loaded;

  if csDesigning in ComponentState then
    exit;

  // load saved column width
  if IniFileParam <> nil then
  begin
    for C := 0 to Columns.Count - 1 do
    begin
      W := IniFileParam.ReadInteger(FFormClassName, Name + '_col_' + IntToStr(C), -1);
      if W > 0 then
      begin
        Columns[C].Width := W;
        FColWidthsRead := True;
      end;
    end;
  end;

  if Columns.Count > 0 then
  begin
    // start at first selectable cell in first non fixed row
    Row := FixedRows;
    Col := FirstColOfRow(Row);
  end;

  // memo column titles before translation
  SetLength(FInitialTitles, Columns.Count);
  for C := 0 to Columns.Count - 1 do
    FInitialTitles[C] := Columns[C].Title.Caption;

  FColResized := False;

  // For this component, we must translate after loading
  // because we use Columns titles
  Translate;

  // workaround for bad display on MAC OS/X
  {$ifdef DARWIN}
  if DefaultRowHeight < 22 then
    DefaultRowHeight := 22;
  {$endif}
end;

//------------------------------------------------------------------
//  Delete a row
//------------------------------------------------------------------
procedure TGGrid.DeleteRow(aRow: integer);

var
  C: integer;
  CanDelete: boolean;

begin
  CanDelete := True;
  if Assigned(FRowDeletable) then
    FRowDeletable(Self, aRow, CanDelete);
  if not CanDelete then
    exit;

  // free objects
  for C := 0 to ColCount - 1 do
    if Objects[C, aRow] <> nil then
    begin
      Objects[C, aRow].Free;
      Objects[C, aRow] := nil;
    end;

  DeleteColRow(False, Row);

  // last row deleted : re-create a new row
  if (aRow > RowCount - 1) and (ggoAppendRow in GOptions) then
    AddRow
  else
    aRow := Row;

  // goto first cell
  GotoCell(FirstColOfRow(aRow), aRow);
end;

procedure TGGrid.CancelCell(const aCol, aRow: integer);

begin
  if Length(FLineMemo) <= aCol then
    Cells[aCol, aRow] := ''
  else
    Cells[aCol, aRow] := FLineMemo[aCol];
end;

procedure TGGrid.CancelRow(const Arow: integer);

var
  C: integer;

begin
  for C := FixedCols to ColCount - 1 do
    CancelCell(C, aRow);
end;

initialization
  // created by :  lazres ggrid.lrs tggrid.xpm
  {$I lrs/ggrid.lrs}
end.
