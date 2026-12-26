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
unit GNavbuttons;

{$mode objfpc}{$h+}

interface

uses
  Math,
  SysUtils,
  Classes,
  LCLProc,
  Controls,
  ExtCtrls,
  Buttons,
  DbCtrls,
  Forms,
  GraphType,
  Graphics,
  LResources,
  LMessages,
  Dialogs,
  Db ;

type
  TNavButton = (BtnAdd,BtnEdit,BtnDelete,BtnExport,BtnImport,BtnFirst,BtnPrior,BtnNext,BtnLast,BtnOk,BtnAll);
  TSetNavButtons = set of TNavButton;

type

  { TPanelBitBtn }

  TPanelBitBtn = class(TCustomBitBtn)
  private
    FButton : TNavButton ;
  public
    constructor Create(AOwner: TComponent; const aButton : TNavButton ); overload ;
    procedure Click; override;
    property Left stored False;
    property Top stored False;
    property Width stored False;
    property Height stored False;
    property Enabled;
    property Font;
    property Glyph;
    property Name stored True;
  end;

  TGDataLink = class ;

  { TCustomGNavButtons }

  TCustomGNavButtons = class(TCustomPanel)
  private
    FGlyphs: array[TNavButton] of TBitmap;
    FButtons: array[TNavButton] of TPanelBitBtn;
    FBtnSelect: Boolean;
    FSpacing: TSpacingSize;
    FDataLink : TGDataLink;
    FLoaded : boolean ;
    FBtnNone : boolean ;
    FOnClickAdd : TNotifyEvent;
    FOnClickEdit : TNotifyEvent;
    FOnClickDelete : TNotifyEvent;
    FOnClickExport : TNotifyEvent;
    FOnClickImport : TNotifyEvent;
    procedure ActiveChanged;
    procedure CreateButton(AButton: TNavButton);
    procedure DataChanged;
    procedure DoShowButtons;
    function GetDatasource: TDatasource;
    procedure SetBtnNone(const AValue: Boolean);
    procedure SetOnClick(const aValue: TNotifyEvent; var aEvent : TNotifyEvent );
    procedure SetOnClickAdd(const AValue: TNotifyEvent);
    procedure SetOnClickDelete(const AValue: TNotifyEvent);
    procedure SetOnClickEdit(const AValue: TNotifyEvent);
    procedure SetOnClickExport(const AValue: TNotifyEvent);
    procedure SetOnClickImport(const AValue: TNotifyEvent);
    procedure SetDatasource(const AValue: TDatasource);
    procedure SetBtnSelect(const AValue: Boolean);
    procedure UpdateVisibility;
  protected
    function CreateControlBorderSpacing: TControlBorderSpacing; override;
    function CustomAlignInsertBefore(AControl1, AControl2: TControl): boolean; override;
    procedure Loaded; override ;
    procedure CustomAlignPosition(AControl: TControl;
      var ANewLeft, ANewTop, ANewWidth, ANewHeight: integer;
      var AlignRect: TRect; AlignInfo: TAlignInfo); override;
    procedure CMAppShowBtnGlyphChanged(var Message: TLMessage);
      message CM_APPSHOWBTNGLYPHCHANGED;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    property OnClickEdit: TNotifyEvent read FOnClickEdit write FOnClickEdit;
    property OnClickDelete: TNotifyEvent read FOnClickDelete write FOnClickDelete;
    property OnClickAdd: TNotifyEvent read FOnClickAdd write FOnClickAdd;
    property OnClickExport: TNotifyEvent read FOnClickExport write FOnClickExport;
    property OnClickImport: TNotifyEvent read FOnClickImport write FOnClickImport;
    property Datasource : TDatasource read GetDatasource write SetDatasource;
    property BtnSelect : Boolean read FBtnSelect write SetBtnSelect ;
    property BtnNone : Boolean read FBtnNone write SetBtnNone ;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Translate; virtual ;
    procedure DoClickFirst;
    procedure DoClickPrior;
    procedure DoClickNext;
    procedure DoClickLast;
    procedure DoClickOk;
    procedure DoClickAll;
  published
  end;

  TGNavButtons = class(TCustomGNavButtons)
  published
    property BtnSelect;
    property BtnNone;
    property Anchors;
    property TabOrder;
    property Visible;
    property OnClickAdd;
    property OnClickEdit;
    property OnClickDelete;
    property OnClickExport;
    property OnClickImport;
    property Datasource ;
  end;

  { TGNavDataLink }

  TGDataLink = class(TDataLink)
  private
    FNavigator: TCustomGNavButtons;
  protected
    procedure DataSetChanged; override;
    procedure ActiveChanged; override;
  public
    constructor Create(TheNavigator: TCustomGNavButtons);
    destructor Destroy; override;
  end;

procedure Register;

implementation

uses
  GTranslations,
  GTranslationsBase;

const
  DEFAULT_BUTTONPANEL_BORDERSPACING: TControlBorderSpacingDefault = ( Left: 0; Top: 0; Right: 0; Bottom: 0; Around: 1;);

procedure Register;

begin
  RegisterComponents('Gestinux', [TGNavButtons]);
end;

{ TPanelBitBtn }
procedure TPanelBitBtn.Click;

var
  OnClickEvent : TNotifyEvent ;

begin
  inherited Click;
  OnClickEvent := nil ;
  Case FButton of
    BtnAdd    : OnClickEvent := TCustomGNavButtons(Owner).OnClickAdd;
    BtnEdit   : OnClickEvent := TCustomGNavButtons(Owner).OnClickEdit;
    BtnDelete : OnClickEvent := TCustomGNavButtons(Owner).OnClickDelete;
    BtnExport : OnClickEvent := TCustomGNavButtons(Owner).OnClickExport;
    BtnImport : OnClickEvent := TCustomGNavButtons(Owner).OnClickImport;
    BtnFirst  : TCustomGNavButtons(Owner).DoClickFirst;
    BtnPrior  : TCustomGNavButtons(Owner).DoClickPrior;
    BtnNext   : TCustomGNavButtons(Owner).DoClickNext;
    BtnLast   : TCustomGNavButtons(Owner).DoClickLast;
    BtnOk   : TCustomGNavButtons(Owner).DoClickOk;
    BtnAll :  TCustomGNavButtons(Owner).DoClickAll;
  end;

  if Assigned(OnClickEvent) then
    OnClickEvent (Self);
end;

constructor TPanelBitBtn.Create(AOwner: TComponent; const aButton: TNavButton); overload ;
begin
  inherited Create(AOwner);
  FButton := aButton ;
  Align := alLeft;
  AutoSize := true ;
  SetSubComponent(True);
end;

{ TCustomGNavButtons }

procedure TCustomGNavButtons.DataChanged;
var
  PriorEnable, NextEnable: Boolean;

begin
  PriorEnable:=Enabled and FDataLink.Active and not FDataLink.DataSet.BOF;
  NextEnable:=Enabled and FDataLink.Active and not FDataLink.DataSet.EOF;
  FButtons[BtnFirst].Enabled:=PriorEnable;
  FButtons[BtnPrior].Enabled:=PriorEnable;
  FButtons[BtnNext].Enabled:=NextEnable;
  FButtons[BtnLast].Enabled:=NextEnable;

  FButtons[BtnAdd].Enabled:=Enabled and FDataLink.Active
                    and FDataLink.DataSet.CanModify;

  FButtons[BtnOk].Enabled:=Enabled
                               and FDataLink.Active
                               and (not (FDataLink.DataSet.BOF and FDataLink.DataSet.EOF));
  FButtons[BtnAll].Enabled := FButtons[BtnOk].Enabled ;
  FButtons[BtnExport].Enabled := FButtons[BtnOk].Enabled ;
  FButtons[BtnImport].Enabled := FDataLink.DataSet.CanModify ;

  FButtons[BtnDelete].Enabled:=FButtons[BtnExport].Enabled and FDataLink.DataSet.CanModify ;
  FButtons[BtnEdit].Enabled := FButtons[BtnDelete].Enabled ;

end;

procedure TCustomGNavButtons.ActiveChanged;

var
  Btn : TNavButton;

begin
  if not (Enabled and FDataLink.Active) then
  begin
    for Btn:=Low(TNavButton) to High(TNavButton) do
      FButtons[Btn].Enabled:=False
  end
  else
    DataChanged;
end;

procedure TCustomGNavButtons.DoShowButtons;
var
  btn: TNavButton;
  aButton: TPanelBitBtn;

begin
  for btn := High(btn) downto Low(btn) do
  begin
    if FButtons[btn] = nil then
      CreateButton(btn);
    aButton := FButtons[btn];
    aButton.Visible := True;
    aButton.Enabled := True;
    aButton.Caption := '';
    aButton.Glyph.Assign(FGlyphs[btn]);
    if csDesigning in ComponentState then
      aButton.ControlStyle := aButton.ControlStyle - [csNoDesignVisible];
  end;
end;

function TCustomGNavButtons.GetDatasource: TDatasource;
begin
  Result:=FDataLink.DataSource;
end;

procedure TCustomGNavButtons.SetBtnNone(const AValue: Boolean);
begin
  if FBtnNone=AValue then exit;
  FBtnNone:=AValue;
  if FLoaded then
    UpdateVisibility ;
end;

procedure TCustomGNavButtons.SetOnClick(const aValue: TNotifyEvent; var aEvent : TNotifyEvent );

begin
  if aEvent <> AValue then
  begin
    aEvent := AValue;
    if FLoaded then
      UpdateVisibility ;
  end;
end;

procedure TCustomGNavButtons.SetOnClickAdd(const AValue: TNotifyEvent);
begin
  if FOnClickAdd=AValue then exit;
  FOnClickAdd:=AValue;
end;

procedure TCustomGNavButtons.SetOnClickDelete(const AValue: TNotifyEvent);
begin
  SetOnClick ( AValue, FOnClickDelete);
end;

procedure TCustomGNavButtons.SetOnClickEdit(const AValue: TNotifyEvent);

begin
  SetOnClick ( AValue, FOnClickEdit );
end;

procedure TCustomGNavButtons.SetOnClickExport(const AValue: TNotifyEvent);
begin
  SetOnClick ( AValue, FOnClickExport);
end;

procedure TCustomGNavButtons.SetOnClickImport(const AValue: TNotifyEvent);
begin
  SetOnClick ( AValue, FOnClickImport);
end;

procedure TCustomGNavButtons.SetDatasource(const AValue: TDatasource);
begin
  if AValue=DataSource then exit;
  ChangeDataSource(Self,FDataLink,AValue);
  if not (csLoading in ComponentState) then
    UpdateVisibility;
end;

procedure TCustomGNavButtons.SetBtnSelect(const AValue: Boolean);
begin
  if FBtnSelect=AValue then exit;
  FBtnSelect:=AValue;
  FBtnNone := FBtnNone and FBtnSelect ;
  if FLoaded then
    UpdateVisibility ;
end;

procedure TCustomGNavButtons.CMAppShowBtnGlyphChanged(var Message: TLMessage);

begin
  NotifyControls(Message.msg);
end;

//-------------------------------------------------------------------------
//  When the Datasource component is removed
//-------------------------------------------------------------------------
procedure TCustomGNavButtons.Notification(AComponent: TComponent; Operation: TOperation);

begin
  inherited Notification(AComponent, Operation);
  if Operation = opRemove then
  begin
    if (Datasource<>nil) and (AComponent=DataSource) then
      DataSource:=nil;
    // UpdateVisibility;  sevrien 04/09/2018 : causes a crash ?
  end;
end;

constructor TCustomGNavButtons.Create(AOwner: TComponent);

begin
  inherited Create(AOwner);
  FDataLink:=TGDataLink.Create(Self);

  ControlStyle := ControlStyle + [csAcceptsControls];

  Align := alTop;
  Height := 30 ;
  BevelInner := bvNone;
  BevelOuter := bvNone;
  Caption := '';
  ControlStyle := ControlStyle - [csSetCaption];
  AutoSize := False ;
  FSpacing := 1;
  FLoaded := false ;

  // create the buttons
  DoShowButtons;
end;

procedure TCustomGNavButtons.CreateButton(AButton: TNavButton);

const
  NAMES: array[TNavButton] of string = ('BtnAdd', 'BtnEdit', 'BtnDelete', 'BtnExport', 'BtnImport', 'BtnFirst', 'BtnPrior', 'BtnNext', 'BtnLast', 'BtnOk', 'BtnNone' );

begin
  if FButtons[AButton] <> nil then
    Exit;

  FButtons[AButton] := TPanelBitBtn.Create(Self, AButton);
  with FButtons[AButton] do
  begin
    Name := NAMES[AButton];
    Kind := bkCustom;
    Constraints.MinWidth := 27;
    TabOrder := Ord(AButton); //initial order
    Align := alLeft;
    ShowHint := true ;
    if FGlyphs[AButton] = nil then
    begin
      // first time
      LoadGlyphFromLazarusResource(NAMES[AButton]);
      FGlyphs[AButton] := TBitmap.Create;
      FGlyphs[AButton].Assign(Glyph);
    end;
    // (re)set the glyph if needed
    Glyph.Assign(FGlyphs[AButton]);
    Parent := Self;
  end;
end;

function TCustomGNavButtons.CreateControlBorderSpacing: TControlBorderSpacing;
begin
  Result := TControlBorderSpacing.Create(Self, @DEFAULT_BUTTONPANEL_BORDERSPACING);
end;

function TCustomGNavButtons.CustomAlignInsertBefore(AControl1, AControl2:
  TControl): boolean;
begin
  Result := TWincontrol(AControl2).TabOrder > TWincontrol(AControl1).TabOrder;
  if not (AControl1 is TPanelBitBtn) and (AControl2 is TPanelBitBtn) then
    Exit(True);
  if (AControl1 is TPanelBitBtn) and not (AControl2 is TPanelBitBtn) then
    Exit(False);
end;

procedure TCustomGNavButtons.Loaded;

begin
  inherited Loaded;
  FLoaded := true ;
  if not (csDesigning in ComponentState) then
  begin
    Translate ;
    UpdateVisibility ;
  end;
end;

procedure TCustomGNavButtons.Translate;

var
  Btn : TNavButton;

begin
  for Btn := Low(TNavButton) to High(TNavButton) do
    if FButtons[Btn] <> nil then
      FButtons[Btn].Hint := TranslateText('General', 'Nav'+FButtons[Btn].Name+'.Hint', '' );
end;

//----------------------------------------------------------------------------
//  Hide buttons non assigned to an event, or not allowed
//----------------------------------------------------------------------------
procedure TCustomGNavButtons.UpdateVisibility;

var
  Btn : TNavButton;

begin
  for btn := Low(btn) to High(btn) do
  begin
    if FButtons[btn] <> nil then
      Case Btn of
        BtnAdd    : FButtons[Btn].Visible := Assigned ( FOnClickAdd );
        BtnEdit   : FButtons[Btn].Visible := Assigned ( FOnClickEdit );
        BtnDelete : FButtons[Btn].Visible := Assigned ( FOnClickDelete );
        BtnExport : FButtons[Btn].Visible := Assigned ( FOnClickExport);
        BtnImport : FButtons[Btn].Visible := Assigned ( FOnClickImport);
        BtnOk  : FButtons[Btn].Visible := BtnSelect;
        BtnAll : FButtons[Btn].Visible := BtnNone;
      end;
  end;
end;

procedure TCustomGNavButtons.CustomAlignPosition(AControl: TControl;
  var ANewLeft, ANewTop, ANewWidth, ANewHeight: integer; var AlignRect: TRect;
  AlignInfo: TAlignInfo);

begin
  inherited CustomAlignPosition(AControl, ANewLeft, ANewTop, ANewWidth, ANewHeight, AlignRect, AlignInfo);
  ANewTop := AlignRect.Top;
  ANewHeight := AControl.Constraints.MinMaxHeight(AlignRect.Bottom - ANewTop );
  ANewLeft := AlignRect.Right - ANewWidth - FSpacing;
  AlignRect.Right := Max(AlignRect.Left, ANewLeft);
end;

destructor TCustomGNavButtons.Destroy;
var
  btn: TNavButton;

begin
  FDataLink.Free;
  for btn := Low(btn) to High(btn) do
    FreeAndNil(FGlyphs[btn]);
  inherited Destroy;
end;

procedure TCustomGNavButtons.DoClickFirst;
begin
  Assert( Assigned(Datasource) and Assigned(Datasource.Dataset) );
  Datasource.Dataset.First ;
end;

procedure TCustomGNavButtons.DoClickPrior;

begin
  Assert( Assigned(Datasource) and Assigned(Datasource.Dataset) );
  Datasource.Dataset.Prior ;
end;

procedure TCustomGNavButtons.DoClickNext;

begin
  Assert( Assigned(Datasource) and Assigned(Datasource.Dataset) );
  Datasource.Dataset.Next ;
end;

procedure TCustomGNavButtons.DoClickLast;
begin
  Assert( Assigned(Datasource) and Assigned(Datasource.Dataset) );
  Datasource.Dataset.Last ;
end;

procedure TCustomGNavButtons.DoClickOk;
begin
  if Owner is TCustomForm then
    TCustomForm(Owner).ModalResult := mrOk ;
end;

procedure TCustomGNavButtons.DoClickAll;
begin
  if Owner is TCustomForm then
    TCustomForm(Owner).ModalResult := mrAll ;
end;

//---------------------------------------------------------------------
//   GDataLink
//--------------------------------------------------------------------
procedure TGDataLink.DataSetChanged;
begin
  if FNavigator<>nil then FNavigator.DataChanged;
end;

procedure TGDataLink.ActiveChanged;
begin
  if FNavigator<>nil then FNavigator.ActiveChanged;
end;

constructor TGDataLink.Create(TheNavigator: TCustomGNavButtons);

begin
  inherited Create;
  FNavigator := TheNavigator;
  VisualControl := True;
end;

destructor TGDataLink.Destroy;
begin
  FNavigator := nil;
  inherited Destroy;
end;

initialization
  // resource file for component images
  {$I lrs/gnavbuttons.lrs}
  // lazres images/gnavbuttons_img.lrs BtnAdd.xpm BtnEdit.xpm BtnDelete.xpm BtnFirst.xpm BtnPrior.xpm BtnNext.xpm BtnLast.xpm BtnOk.xpm BtnNone.xpm BtnExport.xpm  BtnImport.xpm
  {$I lrs/gnavbuttons_img.lrs}

end.

