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

unit UnitBalanceSheetFields;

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
  Buttons,
  GCommon,
  GDbConnection,
  GEdit,
  GButton,
  GForm,
  GCombobox,
  GPanel;

const
  ItemType_Constant = 2;
  ItemType_CompanyData = 3;
  ItemType_PeriodData = 4;
  ItemType_Computation = 5;
  ItemType_Max = 5;

type
  TObjField = class
    Name: string;
    constructor Create(const aName: string);
  end;

  { TFormBalanceSheetFields }

  TFormBalanceSheetFields = class(TGForm)
    BtnOk: TGButton;
    EditFieldName: TGComboBox;
    EntryPanel: TGEntryPanel;
    PanelBottom: TGPanel;
    procedure FillFieldNameItems(const aItemType: integer);
    procedure FormDestroy(Sender: TObject);
  private
    procedure FormShow(Sender: TObject);
    { private Declarations }
  public
    { public Declarations }
  end;

var
  FormBalanceSheetFields: TFormBalanceSheetFields;

function SelectBalanceSheetField(const aItemType: integer;
  var aFieldName, aTranslatedFieldName: string): boolean;
function TranslateFieldName(const aItemType: integer; const aFieldName: string): string;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  Unitdatamodule,
  UnitCompany,
  UnitFiscalPeriods;

//-----------------------------------------------------------------------------
//   Translate field name
//-----------------------------------------------------------------------------
function TranslateFieldName(const aItemType: integer; const aFieldName: string): string;

var
  Section: string;

begin
  case aItemType of
    ItemType_CompanyData: Section := 'TFormCompany';
    ItemType_PeriodData: Section := 'TFormFiscalYear';
    else
      raise Exception.Create('Invalid ItemType');
  end;
  Result := TranslateText(Section, 'Edit' + aFieldName + '.Caption',
    TranslateText(Section, aFieldName));
end;

{ TObjField }

constructor TObjField.Create(const aName: string);
begin
  inherited Create;
  Name := aName;
end;

//-----------------------------------------------------------------------------
//   Fill combobox with possible values
//   Translated label is displayed and db field name in objects
//-----------------------------------------------------------------------------
procedure TFormBalanceSheetFields.FillFieldNameItems(const aItemType: integer);

var
  I: integer;

begin
  EditFieldName.Clear;

  case aItemType of
    ItemType_CompanyData:
    begin
      TFormCompany.OpenQuery;
      for I := 0 to FormCompany.Query.Fields.Count - 1 do
        if RightStr(FormCompany.Query.Fields[I].FieldName, 2) <> 'Id' then
        begin
          EditFieldName.Items.AddObject(TranslateFieldName(
            aItemType, FormCompany.Query.Fields[I].FieldName),
            TObjField.Create(FormCompany.Query.Fields[I].FieldName));
        end;
    end;
    ItemType_PeriodData:
    begin
      if FormFiscalPeriods = nil then
        Application.CreateForm(TFormFiscalPeriods, FormFiscalPeriods);
      FormFiscalPeriods.Query.Open;
      for I := 0 to FormFiscalPeriods.Query.Fields.Count - 1 do
        if RightStr(FormFiscalPeriods.Query.Fields[I].FieldName, 2) <> 'Id' then
          EditFieldName.Items.AddObject(TranslateFieldName(
            aItemType, FormFiscalPeriods.Query.Fields[I].FieldName),
            TObjField.Create(FormFiscalPeriods.Query.Fields[I].FieldName));
    end;
    else
      raise Exception.Create('Invalid ItemType');
  end;
end;

//-----------------------------------------------------------------------------
//   Free objects in ComboBox
//-----------------------------------------------------------------------------
procedure TFormBalanceSheetFields.FormDestroy(Sender: TObject);

var
  I: integer;

begin
  for I := 0 to EditFieldName.Items.Count - 1 do
    if EditFieldName.Items.Objects[I] <> nil then
      TObjField(EditFieldName.Items.Objects[I]).Free;


  EditFieldName.Clear;
end;

//-----------------------------------------------------------------------------
//   Create the form and show
//-----------------------------------------------------------------------------
function SelectBalanceSheetField(const aItemType: integer;
  var aFieldName, aTranslatedFieldName: string): boolean;

begin
  Application.CreateForm(TFormBalanceSheetFields, FormBalanceSheetFields);
  try
    FormBalanceSheetFields.FillFieldNameItems(aItemType);
    FormBalanceSheetFields.EditFieldName.ItemIndex :=
      FormBalanceSheetFields.EditFieldName.Items.IndexOf(aTranslatedFieldName);
    Result := FormBalanceSheetFields.ShowModal = mrOk;
    if Result then
    begin
      aTranslatedFieldName := FormBalanceSheetFields.EditFieldName.Text;
      aFieldName := TObjField(FormBalanceSheetFields.EditFieldName.Items.Objects[
        FormBalanceSheetFields.EditFieldName.ItemIndex]).Name;
    end;
  finally
    FormBalanceSheetFields.Free;
  end;
end;


//-----------------------------------------------------------------------------
//   Focus in the right field
//-----------------------------------------------------------------------------
procedure TFormBalanceSheetFields.FormShow(Sender: TObject);

begin
  ModalResult := mrNone;
  EditFieldName.SetFocus;
end;

end.
