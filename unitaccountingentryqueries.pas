unit UnitAccountingEntryQueries;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, FileUtil, LResources, gcommon, Gdbconnection;

type

  { TAccountingEntryQueries }
  TAccountingEntryQueries = class(TDataModule)
    QueryIsInActivePeriod: TGQuery;
    QueryIsValidatedInvoice: TGQuery;
    QueryIsANouveauEntry: TGQuery;
  private
    LastDate : TDateTime;
    LastInActivePeriodResult : boolean;
  public
    function IsInActivePeriod ( const aMoveDate : TDateTime ): boolean ;
    function IsANouveauEntry(const aMoveId: TId): boolean;
    function IsValidatedInvoice(const aMoveId: TId): boolean;
    procedure Init(const aDb: TGDbConnection );
  end;

var
  AccountingEntryQueries: TAccountingEntryQueries;

implementation

{$R *.lfm}

procedure TAccountingEntryQueries.Init( const aDb : TGDbConnection);

begin
  LastDate := 0;
  QueryIsInActivePeriod.Connection := aDb ;
  QueryIsValidatedInvoice.Connection := aDb ;
  QueryIsANouveauEntry.Connection := aDb ;
end;

function TAccountingEntryQueries.IsInActivePeriod(const aMoveDate: TDateTime
  ): boolean;

begin
  Assert ( aMoveDate > 0);
  if aMoveDate = LastDate then
    Result := LastInActivePeriodResult
  else
    try
      QueryIsInActivePeriod.Params[0].AsDateTime := aMoveDate;
      QueryIsInActivePeriod.Active := true;
      Result := not QueryIsInActivePeriod.Eof ;
      LastDate := aMoveDate;
      LastInActivePeriodResult := Result ;
    finally
      QueryIsInActivePeriod.Active := false ;
    end;
end;

function TAccountingEntryQueries.IsValidatedInvoice(const aMoveId: TId
  ): boolean;

begin
  try
    QueryIsValidatedInvoice.Params[0].AsInteger := aMoveId;
    QueryIsValidatedInvoice.Active := true;
    result := not QueryIsValidatedInvoice.Eof ;
  finally
    QueryIsValidatedInvoice.Active := false ;
  end;
end;

function TAccountingEntryQueries.IsANouveauEntry(const aMoveId: TId
  ): boolean;

begin
  try
    QueryIsANouveauEntry.Params[0].Asinteger := aMoveId;
    QueryIsANouveauEntry.Active := true;
    result := not QueryIsANouveauEntry.Eof ;
  finally
    QueryIsANouveauEntry.Active := false ;
  end;
end;

end.

