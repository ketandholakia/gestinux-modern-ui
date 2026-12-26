//**********************************************************//
//    Copyright (c) 2010-2019 Martin RODOT                  //
//                                                          //
// The source code of the gestinux software is distributed  //
// under the GNU General Public License (GPL)               //
//                                                          //
// This software is distributed in the hope that it will be //
// useful, but without any warranty; without even the       //
// implied warranty of merchantability or fitness for       //
// a particular purpose.                                    //
//**********************************************************//

// To be used by console or web applications,
// this unit must not contain any references to GUI objects or units

unit UnitCountriesBase;

{$mode objfpc}{$H+}

interface

uses
  Classes,
  SysUtils,
  UnitImportCommon;

function GetId(const aValue: string): variant;

implementation

uses
  GDbConnection,
  GDbConnectionBase,
  GTranslationsBase,
  UnitDatamodule;

  //------------------------------------------------------------------------
//  Convert CountryName to CountryId
//------------------------------------------------------------------------
function GetId(const aValue: string): variant;

begin
  Result := 0;
  if Length(aValue) = 2 then
  begin
    // is it a valid country code ?
    Result := Datamodule1.Db.SelectSqlInteger( //-
      'SELECT Id FROM CountryCodes ' + //-
      'WHERE CountryCode = ' + Uppercase(StringSql(aValue)));
  end;

  if (Result = 0) and (aValue <> '') then
  begin
    // searching country name in any language
    Result := Datamodule1.Db.SelectSqlInteger(
      'SELECT CountryCodeId                ' + //-
      'FROM Countries                      ' + //-
      'WHERE CountryName = ' + StringSql(aValue));
    if Result = 0 then
      raise Exception.Create(TranslateMessage('TFormCountries',
        'CountryNameNotFound', [aValue]));
  end;
end;

end.

