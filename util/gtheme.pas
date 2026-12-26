//**********************************************************//
// The source code of Gestinux is distributed               //
// under the GNU General Public License (GPL)               //
//**********************************************************//

// Colours and font of the user interface, in one place.
// The values follow the "Modern Light" palette.
// TColor is written $00BBGGRR.

unit gtheme;

{$mode objfpc}{$H+}

interface

uses
  Graphics;

const
  ThemeFontName = 'Segoe UI';

  clThemeBackground    = TColor($00F9F5F1); // #F1F5F9
  clThemeSurface       = TColor($00FFFFFF); // #FFFFFF
  clThemePrimary       = TColor($00EB6325); // #2563EB
  clThemeBorder        = TColor($00E1D5CB); // #CBD5E1
  clThemeText          = TColor($003B291E); // #1E293B
  clThemeTextSecondary = TColor($00695547); // #475569
  clThemeHover         = TColor($00F0E8E2); // #E2E8F0
  clThemeActive        = TColor($00FEEADB); // #DBEAFE
  clThemeActiveText    = TColor($00D84E1D); // #1D4ED8

implementation

end.
