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
unit UnitProductGroup;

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
  GCommon,
  GEdit,
  GForm,
  GColorEdit,
  GDbConnection,
  GButton,
  GPanel,
  GImage,
  GCheckBox,
  GPageControl,
  GMemo,
  GEditButton,
  GLabel,
  UnitCoeffStock;

type

  { TFormProductGroup }

  TFormProductGroup = class(TGForm)
    BtnCancel: TGButton;
    BtnCoeffStock: TGButton;
    BtnOk: TGButton;
    EditCoeffStockSales: TGEdit;
    EditColor: TGColorEdit;
    EditInternalNotes: TGMemo;
    EditName: TGEdit;
    EditPicture: TGimage;
    EditPublicDescription: TGMemo;
    EditSalesUnit: TGEditButton;
    EditStockManaged: TGCheckBox;
    EditStockUnit: TGEditButton;
    LabelCoeffStockSales: TGLabel;
    PanelBtnCoeffStock: TGPanel;
    PanelCoeffStock: TGPanel;
    PanelStockManagement: TGPanel;
    PageControl: TGPageControl;
    PanelBottom: TGPanel;
    PanelDefaults: TGPanel;
    PanelDescription: TGPanel;
    PanelEntry: TGEntryPanel;
    PanelMemo: TGPanel;
    Splitter4: TSplitter;
    Splitter5: TSplitter;
    TabSheetDefaults: TTabSheet;
    TabSheetDescription: TTabSheet;
    procedure BtnCoeffStockClick(Sender: TObject);
    procedure Btnokclick(Sender: TObject);
    procedure EditChange(Sender: TObject);
    procedure EditCoeffStockSalesChange(Sender: TObject);
    procedure EditCoeffStockSalesDbToDisplay(const aQuery: TGQuery;
      const aFieldName: string);
    function EditCoeffStockSalesEntryToSql(const aText: string): string;
    procedure EditSalesUnitButtonClick(Sender: TObject);
    procedure EditSalesUnitChange(Sender: TObject);
    procedure EditStockManagedChange(Sender: TObject);
    procedure EditStockUnitButtonClick(Sender: TObject);
    procedure EditStockUnitChange(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    procedure Display(const aId: TId; const aWithLock: TWithLock);
    procedure SetModified(const aState: boolean);
  public
    Modified: boolean;
    ParentId: TId;
    CoeffStock : TCoeffStock;
    class function Launch(const aParentId, aId: TId): word;
    function FId: TId;
    procedure Translate; override;
  end;

var
  FormProductGroup: TFormProductGroup;

implementation

{$R *.lfm}

uses
  GTranslations,
  GDbConnectionBase,
  UnitDataModule,
  UnitUnits;

{ TFormProductGroup }

//-----------------------------------------------------------------------------
//   Create the form when possible and show
//-----------------------------------------------------------------------------
class function TFormProductGroup.Launch(const aParentId, aId: TId): word;

begin
  if FormProductGroup = nil then
    Application.CreateForm(TFormProductGroup, FormProductGroup);
  FormProductGroup.PanelEntry.ParentId := aParentId;
  FormProductGroup.Display(aId, WITH_LOCK);
  FormProductGroup.ActiveControl := FormProductGroup.EditName;
  FormProductGroup.ModalResult := mrNone;
  Result := FormProductGroup.ShowModal;
end;

function TFormProductGroup.FId: TId;
begin
  Result := PanelEntry.Id;
end;

procedure TFormProductGroup.Translate;
begin
  inherited Translate;
  if not Assigned(CoeffStock) then
     CoeffStock := TCoeffStock.Create( ClassName, EditCoeffStockSales, EditSalesUnit, EditStockUnit, LabelCoeffStockSales );
  CoeffStock.UpdateLabelCoeffStockSales;
end;


procedure TFormProductGroup.Btnokclick(Sender: TObject);

var
  DupId: TId;

begin
  ModalResult := mrNone;
  if Trim(EditName.Text) = '' then
    AbortMessage('NameRequired', [], HelpKeyWord);
  // check unique name
  DupId := Datamodule1.Db.SelectSqlInteger(
    'SELECT Id FROM ProductGroups WHERE Name = ' + StringSql(Trim(EditName.Text)));
  if (DupId <> 0) and (DupId <> PanelEntry.Id) then
    AbortMessage('GroupAlreadyExists', []);
  // Save
  PanelEntry.SaveToTable;
  Datamodule1.Db.Commit;
  SetModified(False);
  ModalResult := mrOk;
end;

procedure TFormProductGroup.BtnCoeffStockClick(Sender: TObject);
begin
  CoeffStock.InvertEditCoeffStockSales;
  CoeffStock.UpdateLabelCoeffStockSales;
end;

procedure TFormProductGroup.SetModified(const aState: boolean);

begin
  BtnOk.Enabled := aState;
  BtnCancel.Enabled := aState;
  Modified := aState;
end;

procedure TFormProductGroup.Display(const aId: TId; const aWithLock: TWithLock);
begin
  PanelEntry.ReadFromQuery(aId,
    'SELECT P.Name, P.Color,                                              ' + //-
    '       P.PublicDescription, P.InternalNotes, P.Picture,              ' + //-
    '       P.StockManaged, P.SalesUnitId, USA.Plural AS SalesUnitText,   ' + //-
    '       P.StockUnitId, UST.Plural AS StockUnitText, P.CoeffStockSales ' + //-
    'FROM ProductGroups P                                                 ' + //-
    'LEFT JOIN Units USA ON USA.Id = P.SalesUnitId                        ' + //-
    'LEFT JOIN Units UST ON UST.Id = P.StockUnitId                        ' + //-
    'WHERE P.Id = ' + IdSql(aId), aWithLock);
  EditStockManagedChange(nil);
  PageControl.ActivePage := TabSheetDescription;
  CoeffStock.Init;
  CoeffStock.UpdateLabelCoeffStockSales;
  SetModified(False);
end;

procedure TFormProductGroup.EditChange(Sender: TObject);
begin
  SetModified(True);
end;

procedure TFormProductGroup.EditCoeffStockSalesChange(Sender: TObject);
begin
  CoeffStock.ChangeCoeff;
  EditChange(Sender);
end;

procedure TFormProductGroup.EditCoeffStockSalesDbToDisplay(
  const aQuery: TGQuery; const aFieldName: string);
begin
  CoeffStock.DbToDisplay( aQuery, aFieldName );
end;

function TFormProductGroup.EditCoeffStockSalesEntryToSql(const aText: string): string;
begin
  Result := CoeffStock.EntryToSql(aText);
end;

procedure TFormProductGroup.EditSalesUnitButtonClick(Sender: TObject);
begin
  TFormUnits.Select(EditSalesUnit);
end;

procedure TFormProductGroup.EditSalesUnitChange(Sender: TObject);
begin
  CoeffStock.UpdateLabelCoeffStockSales;
  EditChange(Sender);
end;

procedure TFormProductGroup.EditStockManagedChange(Sender: TObject);
begin
  PanelStockManagement.Enabled := EditStockManaged.Checked;
  if EditStockManaged.Checked then
  begin
    if EditStockUnit.Id = 0 then
      EditStockUnit.Id := EditSalesUnit.Id;
    if EditCoeffStockSales.Text = '' then
      EditCoeffStockSales.Text := FormatDecimal(1, 3);
  end;
  EditChange(Sender);
end;

procedure TFormProductGroup.EditStockUnitButtonClick(Sender: TObject);
begin
  TFormUnits.Select(EditStockUnit);
end;

procedure TFormProductGroup.EditStockUnitChange(Sender: TObject);
begin
  CoeffStock.UpdateLabelCoeffStockSales;
  EditChange(Sender);
end;

//--------------------------------------------------------------------------
//  Ask for confirmation before closing form
//--------------------------------------------------------------------------
procedure TFormProductGroup.FormCloseQuery(Sender: TObject; var CanClose: boolean);

begin
  CanClose := False;
  CancelEntriesMessage(Modified);
  Datamodule1.Db.Rollback;
  CanClose := True;
end;

procedure TFormProductGroup.FormCreate(Sender: TObject);
begin
  CoeffStock := TCoeffStock.Create( ClassName, EditCoeffStockSales, EditSalesUnit, EditStockUnit, LabelCoeffStockSales );
end;

procedure TFormProductGroup.FormDestroy(Sender: TObject);
begin
  CoeffStock.Free;
end;

procedure TFormProductGroup.FormShow(Sender: TObject);
begin
  EditName.SetFocus;
end;

end.
