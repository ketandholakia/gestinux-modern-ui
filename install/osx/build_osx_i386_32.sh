#!/bin/sh
# Force Bourne shell in case tcsh is default.
#
 
echo "========================================================"
echo "    Bundle creation script"
echo "========================================================"
echo ""

 
#
# Creates the bundle
#nouveau fichier
 
appname=gestinux
appfolder=$appname.app
macosfolder=$appfolder/Contents/MacOS
plistfile=$appfolder/Contents/Info.plist
appdir=../..
appexec=../../gestinux
 
if ! [ -e $appexec ]
then
  echo "$appexec does not exist"
  exit 1
fi  
  
if [ -e $appfolder ]
then
  echo "Deleting existing $appfolder,,,"
  rm -R $appfolder  
fi
echo "Creating $appfolder..."
mkdir $appfolder
mkdir $appfolder/Contents
mkdir $appfolder/Contents/MacOS
mkdir $appfolder/Contents/Resources
mkdir $appfolder/languages
mkdir $appfolder/reports
mkdir $appfolder/imports
 
cp $appexec $macosfolder/$appexec
cp icon_512x512@2x.png.icns $appfolder/Contents/Resources/gestinux.icns
cp $appdir/languages/*.* $appfolder/languages
cp $appdir/util/languages/*.* $appfolder/languages
cp -R $appdir/reports $appfolder

#
# Create PkgInfo file.
  echo $PkgInfoContents >$appfolder/Contents/PkgInfo
#
# Create information property list file (Info.plist).
echo '<?xml version="1.0" encoding="UTF-8"?>' >$plistfile
echo '<!DOCTYPE plist PUBLIC "-//Apple Computer//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">' >>$plistfile
echo '<plist version="1.0">' >>$plistfile
echo '<dict>' >>$plistfile
echo '  <key>CFBundleDevelopmentRegion</key>' >>$plistfile
echo '  <string>English</string>' >>$plistfile
echo '  <key>CFBundleExecutable</key>' >>$plistfile
echo '  <string>gestinux</string>' >>$plistfile
echo '  <key>CFBundleIconFile</key>' >>$plistfile
echo '  <string>gestinux.icns</string>' >>$plistfile
echo '  <key>CFBundleIdentifier</key>' >>$plistfile
echo '  <string>gestinux.mrit.com</string>' >>$plistfile
echo '  <key>CFBundleInfoDictionaryVersion</key>' >>$plistfile
echo '  <string>6.0</string>' >>$plistfile
echo '  <key>CFBundlePackageType</key>' >>$plistfile
echo '  <string>APPL</string>' >>$plistfile
echo '  <key>CFBundleSignature</key>' >>$plistfile
echo '  <string>MRIT#</string>' >>$plistfile
echo '  <key>CFBundleVersion</key>' >>$plistfile
echo '  <string>1.4.3.0</string>' >>$plistfile
echo '</dict>' >>$plistfile
echo '</plist>' >>$plistfile
  
echo "Bundle was created." 
exit 0 
