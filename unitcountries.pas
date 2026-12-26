//**********************************************************//
//    Copyright (c) 2010-2020 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//
unit UnitCountries;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  Lresources,
  Forms,
  Controls,
  DBGrids,
  GCommon,
  GEditButton,
  GForm,
  GPanel,
  GEdit,
  GDbGrid,
  GNavbuttons,
  GDbconnection;

type

  { TFormCountries }

  TFormCountries = class(TGForm)
    Datasource: TDatasource;
    NavButtons: TGNavButtons;
    Query: TGQuery;
    Grid: TGDBGrid;
    Panel1: TGPanel;
    QueryCountryCode: TStringField;
    QueryCountryId: TLongintField;
    QueryCountryName: TStringField;
    QueryCountryNameEnglish: TStringField;
    QueryId: TLongintField;
    procedure ReturnKey; override;
    procedure FormShow(Sender: TObject);
    procedure GridDblClick(Sender: TObject);
    procedure NavButtonsClickAdd(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure NavButtonsClickEdit(Sender: TObject);
  public
    SelectMode: boolean;
    procedure Translate; override;
    procedure DisplayCountries;
    class procedure Display(const aEdit: TGeditButton; const aId: TId);
    class function Launch: boolean;
    class function Select(var aId: TId): boolean; overload;
    class function Select(const aEdit: TGEditButton): boolean; overload;
  end;

var
  FormCountries: TFormCountries;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  GDbconnectionBase,
  UnitDataModule,
  UnitCountry;

//-----------------------------------------------------------------------------
//  Show countries to edit
//-----------------------------------------------------------------------------
class function TFormCountries.Launch: boolean;

begin
  if FormCountries = nil then
    Application.CreateForm(TFormCountries, FormCountries);
  FormCountries.SelectMode := False;
  FormCountries.DisplayCountries;
  FormCountries.ModalResult := mrCancel;
  Result := FormCountries.ShowModal = mrOk;
end;

function ShowCountries: boolean;

begin
  Result := TFormCountries.Launch;
end;

//-------------------------------------------------------------------------------------------
//  Select one record into a TGEditButton
//-------------------------------------------------------------------------------------------
class function TFormCountries.Select(const aEdit: TGEditButton): boolean;
var
  aId: TId;
begin
  aId := aEdit.Id;
  Result := TFormCountries.Select(aId);
  if Result then
  begin
    aEdit.Text := FormCountries.QueryCountryName.AsString;
    aEdit.Id := aId;
  end;
end;

//-------------------------------------------------------------------------------------------
//  Select one record
//-------------------------------------------------------------------------------------------
class function TFormCountries.Select(var aId: TId): boolean; overload;

begin
  if FormCountries = nil then
    Application.CreateForm(TFormCountries, FormCountries);
  FormCountries.Grid.Multiselect := False;
  FormCountries.SelectMode := True;
  FormCountries.DisplayCountries;
  if aId <> 0 then
    FormCountries.Query.Locate('Id', aId, []);
  FormCountries.ModalResult := mrCancel;
  Result := FormCountries.ShowModal = mrOk;
  if Result then
    aId := FormCountries.QueryId.AsInteger;
end;

// -----------------------------------------------------------------------------------------
//  Display list of countries in selected language
// -----------------------------------------------------------------------------------------
procedure TFormCountries.DisplayCountries;

begin
  Query.Active := False;
  Query.Sql.Text :=
    'SELECT CC.Id, CC.Code as CountryCode, CN.Id AS CountryId,        ' + //-
    'CN.CountryName, CNEN.CountryName AS CountryNameEnglish           ' + //-
    'FROM CountryCodes CC                                             ' + //-
    'LEFT JOIN Countries CN ON CN.CountryCodeId=CC.Id                 ' + //-
    '     AND CN.UserLanguage = ' + StringSql(GetCurrentLanguage) + ' ' + //-
    'LEFT JOIN Countries CNEN ON CNEN.CountryCodeId=CC.Id             ' + //-
    '     AND CNEN.UserLanguage = ' + StringSql(EN_US) + '            ' + //-
    'ORDER BY CC.Code                                                 ';
  Grid.OpenQuery;
end;

// -----------------------------------------------------------------------------------------
//  Return => Edit or Select depending on SelectMode
// -----------------------------------------------------------------------------------------
procedure TFormCountries.ReturnKey;

begin
  if SelectMode then
    ModalResult := mrOk
  else
    NavButtonsClickEdit(nil);
end;

procedure TFormCountries.FormShow(Sender: TObject);
begin
  Translate;
  Grid.SetFocus;
end;

procedure TFormCountries.GridDblClick(Sender: TObject);

begin
  ReturnKey;
end;

procedure TFormCountries.NavButtonsClickAdd(Sender: TObject);
begin
  Grid.OpenQuery(TFormCountry.Launch(0) );
end;

procedure TFormCountries.NavButtonsClickDelete(Sender: TObject);

begin
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM Company WHERE CountryCode = ' +
    StringSql(QueryCountryCode.AsString)) then
    AbortMessage('CountryCodeReferencedInCompany', []);
  if DataModule1.Db.ExistingQuery(
    'SELECT 1 FROM CustomerAddresses WHERE CountryCode = ' + StringSql(
    QueryCountryCode.AsString)) then
    AbortMessage('CountryCodeReferencedByCustomer', []);
  if DataModule1.Db.ExistingQuery('SELECT 1 FROM SalesDocs ' + //-
    'WHERE InvoiceCountryCode = ' + StringSql(QueryCountryCode.AsString) + ' ' + //-
    '   OR DeliveryCountryCode = ' + StringSql(QueryCountryCode.AsString)) then
    AbortMessage('CountryCodeReferencedBySalesDoc', []);
  if ConfirmationMessage('ConfirmDeleteCountry', []) <> mrYes then
    Abort;
  try
    if QueryId.AsString > '' then
      DataModule1.Db.ExecSql('DELETE From Countries WHERE Id = ' + QueryCountryId.AsString);
    DataModule1.Db.ExecSql('DELETE From CountryCodes WHERE Id = ' + QueryId.AsString);
    DataModule1.Db.Commit;
  except
    DataModule1.Db.Rollback;
    raise;
  end;
  Grid.OpenQuery;
end;

procedure TFormCountries.NavButtonsClickEdit(Sender: TObject);

begin
  Grid.OpenQuery(TFormCountry.Launch(QueryId.AsInteger));
end;

procedure TFormCountries.Translate;

var
  Id : TId;
  Column : TColumn;
  I : integer;

begin
  inherited Translate;
  // hide useless column
  for I := 0 to Grid.Columns.Count-1 do
    begin
    Column := Grid.Columns[I];
    Assert( Assigned(Column) );
    if Column.FieldName = 'CountryNameEnglish' then
      Column.Visible := GetCurrentLanguage <> EN_US;
    end;
  // reload countries
  Id := QueryId.AsInteger;
  try
    DisplayCountries;
  finally
    Query.Locate('Id', Id, []);
  end;
end;

//-------------------------------------------------------------------------------------------
//  Display country name in TGEditButton
//-------------------------------------------------------------------------------------------
class procedure TFormCountries.Display(const aEdit: TGeditButton; const aId: TId);

var
  LQuery: TGQuery;

begin
  LQuery := TGQuery.Create(DataModule1.Db,
    'SELECT CC.Id,                                                   ' + //-
    '       COALESCE(CN.CountryName,CNEN.CountryName) AS CountryName ' + //-
    'FROM CountryCodes CC                                            ' + //-
    'LEFT JOIN Countries CN                                          ' + //-
    '     ON CN.CountryCodeId=CC.Id                                  ' + //-
    '    AND CN.UserLanguage=' + StringSql(GetCurrentLanguage) + '   ' + //-
    'LEFT JOIN Countries CNEN                                        ' + //-
    '     ON CNEN.CountryCodeId=CC.Id                                ' + //-
    '    AND CNEN.UserLanguage=' + StringSql(EN_US) + '              ' + //-
    'WHERE CC.Id = ' + IdSql(aId) );
  try
    aEdit.Id := LQuery.Fields[0].AsInteger;
    aEdit.Text := LQuery.Fields[1].AsString;
  finally
    LQuery.Free;
  end;
end;


end.
