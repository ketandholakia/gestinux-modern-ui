{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit gestinux_util;

{$warn 5023 off : no warning about unused units}
interface

uses
  GEdit, GTranslations, GNavbuttons, GLabel, GCheckBox, GComboBox, 
  gradiogroup, GDateEdit, GDateTimeEdit, GSpinEdit, GMemo, gmenu, gbutton, 
  GPageControl, GColorEdit, GFrame, GGrid, gdbgrid, GPanel, GTranslator, 
  GFileEdit, GEditButton, GForm, GLanguages, GDbidentification, GImage, GName, 
  GFolderEdit, gmessage, GDatabase, GCommonGUI, GDbConnection, gtheme, 
  UnitTabManager, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('GEdit', @GEdit.Register);
  RegisterUnit('GTranslations', @GTranslations.Register);
  RegisterUnit('GNavbuttons', @GNavbuttons.Register);
  RegisterUnit('GLabel', @GLabel.Register);
  RegisterUnit('GCheckBox', @GCheckBox.Register);
  RegisterUnit('GComboBox', @GComboBox.Register);
  RegisterUnit('gradiogroup', @gradiogroup.Register);
  RegisterUnit('GDateEdit', @GDateEdit.Register);
  RegisterUnit('GDateTimeEdit', @GDateTimeEdit.Register);
  RegisterUnit('GSpinEdit', @GSpinEdit.Register);
  RegisterUnit('GMemo', @GMemo.Register);
  RegisterUnit('gmenu', @gmenu.Register);
  RegisterUnit('gbutton', @gbutton.Register);
  RegisterUnit('GPageControl', @GPageControl.Register);
  RegisterUnit('GColorEdit', @GColorEdit.Register);
  RegisterUnit('GFrame', @GFrame.Register);
  RegisterUnit('GGrid', @GGrid.Register);
  RegisterUnit('gdbgrid', @gdbgrid.Register);
  RegisterUnit('GPanel', @GPanel.Register);
  RegisterUnit('GFileEdit', @GFileEdit.Register);
  RegisterUnit('GEditButton', @GEditButton.Register);
  RegisterUnit('GForm', @GForm.Register);
  RegisterUnit('GImage', @GImage.Register);
  RegisterUnit('GFolderEdit', @GFolderEdit.Register);
  RegisterUnit('GDbConnection', @GDbConnection.Register);
end;

initialization
  RegisterPackage('gestinux_util', @Register);
end.
