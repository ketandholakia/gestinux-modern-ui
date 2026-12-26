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
unit UnitSalesDocs;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  DB,
  Fileutil,
  Lresources,
  Forms,
  Controls,
  Graphics,
  Dialogs,
  ExtCtrls,
  DBCtrls,
  Buttons,
  Menus,
  LMessages,
  GCommon,
  GDbgrid,
  GDbconnection,
  GNavbuttons,
  GForm,
  GPanel,
  GButton,
  UnitSalesDocsBase;

type
  { TFormSalesDocs }
  {==============================================================

  This form is a common ancestor for FormSalesInvoices, FormQuotes, and others
  It must not contain code specific to any kind of document
  ==============================================================}
  TFormSalesDocs = class(TGForm)
    BtnCopy: TGButton;
    BtnEdiExport: TGButton;
    BtnEDIImport: TGButton;
    DatasourceSalesDocs: TDatasource;
    pnl_bottom: TGPanel;
    NavButtons: TGNavButtons;
    Grid: TGDBGrid;
    Panel1: TPanel;
    PanelTop: TGPanel;
    Query: TGQuery;
    QueryCustomerName: TStringField;
    QueryDocDate: TDateField;
    QueryDocType: TStringField;
    QueryId: TLongintField;
    QueryInvoiceContactName: TStringField;
    QueryInvoiceCity: TStringField;
    QueryInvoicePostCode: TStringField;
    QueryLayoutName: TStringField;
    QueryTotalWOTaxes: TLargeintField;
    QueryValidated: TSmallintField;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure NavButtonsClickDelete(Sender: TObject);
    procedure QueryDocTypeGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
    procedure QueryLayoutNameGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
    procedure QueryTotalWOTaxesGetText(Sender: TField; var aText: string;
      DisplayText: boolean);
    procedure BtnEdiExportClick(Sender: TObject); virtual;
    procedure BtnEdiImportClick(Sender: TObject); virtual;
  private
    function GetFolder(const aKeyword: string): string;
    procedure MoveFile(const aSourceFileName, aDestinationFolder: TFileName);
    procedure RefreshMessageHandler(var Message: TLMessage); message LM_REFRESH;
  protected
    MenuItemTestExportEdiFact : TMenuItem;
    function SalesDocType: TSalesDocType; virtual; abstract;
    function SalesDocKeyName: string; virtual; abstract;
    procedure DefineQuery(const aFilter: string); virtual;
    procedure ExportEdiFactTestClick(Sender: TObject); virtual;
    procedure ExportEdiFactDocument(const aId: TId; const aTest : boolean ); virtual; abstract;
    function ImportEdiFactDocument( const aFileName : TFileName ): TId; virtual; abstract;
  public
    SelectMode: boolean;
    procedure Translate; override;
  end;

var
  FormSalesDocs: TFormSalesDocs;

implementation

{$R *.lfm}

uses
  GTranslationsBase,
  gmessage,
  UnitDataModule,
  UnitReportLayouts
  ;

//----------------------------------------------------------------------------
// Set Focus to the grid when the form is shown
//----------------------------------------------------------------------------
procedure TFormSalesDocs.FormShow(Sender: TObject);

begin
  MenuItemTestExportEdiFact.Visible := BtnEdiExport.Visible;
  Grid.SetFocus;
end;

procedure TFormSalesDocs.FormCreate(Sender: TObject);

begin
  Query.Connection := DataModule1.Db;
  MenuItemTestExportEdiFact := TMenuItem.Create(Grid);
  MenuItemTestExportEdiFact.Caption:= TranslateText('TFormSalesDocs', 'MenuTestExportEDIFact.Caption');
  MenuItemTestExportEdiFact.Hint := TranslateText('TFormSalesDocs', 'MenuTestExportEDIFact.Hint');
  MenuItemTestExportEdiFact.OnClick := @ExportEdiFactTestClick;
  Grid.PopupMenu.Items.Add(MenuItemTestExportEdiFact);
end;

//------------------------------------------------------------------------------
//  Export all sales documents not already exported
//------------------------------------------------------------------------------
procedure TFormSalesDocs.BtnEdiExportClick(Sender: TObject);
var
  QueryExport:TGQuery;
  N : integer;
begin
  N := 0;
  QueryExport := TGQuery.Create(Datamodule1.Db, 'SELECT Id FROM SalesDocs WHERE DocType='+SalesDocTypeSql(SalesDocType)+' AND EDIChrono IS NULL ORDER BY Id');
  try
    While not QueryExport.Eof do
      begin
      try
        ExportEdiFactDocument (QueryExport.FieldByName('Id').AsInteger, FALSE) ;
        inc(N);
      except
        on E : Exception do
          begin
          ErrorMessage( E.Message , [] );
          break;
          end;
        end;
      QueryExport.Next;
      end;
  finally
    QueryExport.Free;
  end;
  InformationMessage( 'Exported' + SalesDocKeyName, [N] );
end;

//------------------------------------------------------------------------------
//  Get and check a pathname saved in .ini file
//------------------------------------------------------------------------------
function TFormSalesDocs.GetFolder ( const aKeyword : string ): string ;

begin
  Result := IniFileParam.ReadString ( CurrentConfiguration, 'EDI' + aKeyword, '' );
  if Result = '' then
    AbortMessage('EDI'+aKeyword + 'NotDefined', []);
  Result += DirectorySeparator + SalesDocKeyName;
  if not DirectoryExists(Result) then
    AbortMessage('EDI'+aKeyword + 'NotFound', [Result]);
  end;

//------------------------------------------------------------------------------
//  Move a file from a folder to another
//------------------------------------------------------------------------------
procedure TFormSalesDocs.MoveFile ( const aSourceFileName, aDestinationFolder : TFileName );
var
  DestinationFileName : TFileName;
  Extension, NameWoExt : string;
  N : integer;
begin
  DestinationFileName := IncludeTrailingPathDelimiter(aDestinationFolder)+ExtractFileName(aSourceFileName);
  Extension := ExtractFileExt(DestinationFileName);
  NameWoExt := ChangeFileExt(DestinationFileName,'');
  N := 0;
  While FileExists(DestinationFileName) do
    begin
    inc(N);
    DestinationFileName := ChangeFileExt( NameWoExt+'_'+inttostr(N), Extension );
    end;
  if CopyFile(aSourceFileName,DestinationFileName,[],True) then
    DeleteFile(aSourceFileName);
end;

//------------------------------------------------------------------------------
//  Import all files present in import folder
//------------------------------------------------------------------------------
procedure TFormSalesDocs.BtnEdiImportClick(Sender: TObject);
var
  I, N_ok, N_error : integer;
  ImportFolder, ProcessedFolder, ErrorFolder : string;
  Files : TStringList;
  Id, FirstDocId : TId;
begin
  FirstDocId := 0;
  N_ok := 0;
  N_error := 0;
  ImportFolder := GetFolder ( 'ImportFolder');
  ProcessedFolder := GetFolder ( 'ImportProcessedFolder');
  ErrorFolder := GetFolder ( 'ImportErrorFolder');
  Files := FindAllFiles( ImportFolder, '*.*', TRUE );
  try
    For I := 0 to Files.Count-1 do
      begin
      try
        Id := ImportEdiFactDocument( Files[I] );
        MoveFile (  Files[I], ProcessedFolder );
        If FirstDocId = 0 then
          FirstDocId := Id;
        inc(N_ok);
      except
        on E : Exception do
          begin
          MoveFile (  Files[I], ErrorFolder );
          ErrorMessage( E.Message , [] );
          inc(N_error);
          end;
        end;
      end;
  finally
    Files.Free;
    end;
  if FirstDocId > 0 then
    Grid.OpenQuery(FirstDocId);
  if N_ok+N_error = 0 then
    DisplayMessage( Self, 'EDI', 'NoEDIMessageImported', [ImportFolder], mtInformation, '' )
  else
    if N_error = 0 then
      DisplayMessage( Self, 'EDI', 'EDIMessagesImported', [ N_ok], mtInformation, '' )
    else
      DisplayMessage( Self, 'EDI', 'EDIMessagesImportedAndError', [N_ok, N_error], mtInformation, '' );
end;

//----------------------------------------------------------------------------
//   Delete a sales document if not validated
//---------------------------------------------------------------------------
procedure TFormSalesDocs.NavButtonsClickDelete(Sender: TObject);
begin
  if QueryValidated.AsInteger = 1 then
    AbortMessage('Validated' + SalesDocKeyName, []);
  if ConfirmationMessage('Delete' + SalesDocKeyName, [], '') = mrNo then
    exit;
  // Delete document
  try
    DataModule1.Db.ExecSql('DELETE FROM SalesDocs WHERE Id = ' + QueryId.AsString);
    DataModule1.Db.Commit;
  except
    DataModule1.Db.Rollback;
    raise;
  end;
  Grid.OpenQuery;
end;

//----------------------------------------------------------------------------
//   Display translations of column content
//---------------------------------------------------------------------------
procedure TFormSalesDocs.QueryDocTypeGetText(Sender: TField;
  var aText: string; DisplayText: boolean);

begin
  aText := TranslateText(ClassName, QueryDocType.AsString);
end;

procedure TFormSalesDocs.QueryLayoutNameGetText(Sender: TField;
  var aText: string; DisplayText: boolean);
begin
  aText := LayoutNameDisplayed(QueryLayoutName.AsString);
end;

//----------------------------------------------------------------------------
//   Format Amount
//---------------------------------------------------------------------------
procedure TFormSalesDocs.QueryTotalWOTaxesGetText(Sender: TField;
  var aText: string; DisplayText: boolean);
begin
  aText := FormatAmount(QueryTotalWoTaxes.AsInteger);
end;



//----------------------------------------------------------------------------
//   When Refresh message is received, refresh the grid
//---------------------------------------------------------------------------
procedure TFormSalesDocs.RefreshMessageHandler(var Message: TLMessage);

var
  Id: TId;

begin
  if Query.Active then
  begin
    if Message.wParam = 1 then
      Id := Message.LParam
    else
      Id := Query.FieldByName('Id').AsInteger;
    Grid.OpenQuery(Id);
  end;
end;

procedure TFormSalesDocs.DefineQuery(const aFilter: string);

var
  Where: string;

begin
  Where := 'DocType = ' + SalesDocTypeSql(SalesDocType);
  if aFilter <> '' then
    Where += ' AND ' + aFilter;

  Query.Sql.Text :=
    'SELECT                                                          ' + //-
    'SD.Id,                                                          ' + //-
    'SD.DocDate,                                                     ' + //-
    'SD.DocCode,                                                     ' + //-
    'SD.CustomerName,                                                ' + //-
    'SD.InvoicePostCode,' + //-
    'SD.InvoiceCity,                                                 ' + //-
    'SD.InvoiceContactName,                                          ' + //-
    'SD.Validated,                                                   ' + //-
    'RL.LayoutName,                                                  ' + //-
    'SUM(SDL.Quantity*SDL.UnitPrice) AS TotalWoTaxes                 ' + //-
    'FROM SalesDocs SD                                               ' + //-
    'JOIN SalesDocsLines SDL ON SDL.DocId=SD.Id                      ' + //-
    'LEFT OUTER JOIN ReportLayouts RL ON RL.Id=SD.LayoutId           ' + //-
    'WHERE ' + Where + '                                             ' + //-
    'GROUP BY SD.Id, SD.DocDate, SD.DocCode, SD.CustomerName,        ' + //-
    '       SD.InvoicePostCode,SD.InvoiceCity, SD.InvoiceContactName,' + //-
    '       SD.Validated, RL.LayoutName                              ' + //-
    'ORDER BY SD.DocDate, SD.Id ;                                    ';

end;

procedure TFormSalesDocs.ExportEdiFactTestClick(Sender: TObject);
begin
  ExportEdiFactDocument (QueryId.AsInteger, TRUE );
  InformationMessage ('Exported' + SalesDocKeyName, [1] );
end;

procedure TFormSalesDocs.Translate;
begin
  inherited Translate;
  if assigned(MenuItemTestExportEdiFact) then
    begin
    MenuItemTestExportEdiFact.Caption:= TranslateText('TFormSalesDocs', 'MenuTestExportEDIFact.Caption');
    MenuItemTestExportEdiFact.Hint := TranslateText('TFormSalesDocs', 'MenuTestExportEDIFact.Hint');
    end;
end;

end.

