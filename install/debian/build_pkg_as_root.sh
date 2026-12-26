#!/bin/sh

# exit on any error
set -e

# to assign required rights to files in the package
# we need to run this as root user, using sudo.

for arg; do
  case $arg in
    TARGET=*) export TARGET=${arg#TARGET=};;
    SVNUSER=*) export SVNUSER=${arg#SVNUSER=};;
    PROJECT=*) export PROJECT=${arg#PROJECT=};;
    ARCHITECTURE=*) export ARCHITECTURE=${arg#ARCHITECTURE=};;
    VERSION=*) export VERSION=${arg#VERSION=};;
    LINUXUSER=*) export LINUXUSER=${arg#LINUXUSER=};;
  esac;
done

# extract stability level (alpha,beta,rc,stable)
destname="gestinux"
stability=`echo $VERSION | cut -d- -f2`
if [ "$stability" != "stable" ]; then
  # if not stable version, -test is added to software name
  destname="$destname-test"
fi 

# install files (same as a local install)
currdir=`dirname $0`
"$currdir/install.sh" SOURCEDIR=/tmp/gestinux DESTDIR=/tmp/gestinux/package NAME=$destname
if [ $? -ne 0 ] 
then  
  read x
  exit $?
fi

# copy control file 
mkdir -p /tmp/gestinux/package/DEBIAN
cp /tmp/gestinux/install/debian/DEBIAN/control  /tmp/gestinux/package/DEBIAN

# copy icons
mkdir -p /tmp/gestinux/package/usr/share/$destname/icons
cp /tmp/gestinux/install/icons/*.png  /tmp/gestinux/package/usr/share/$destname/icons
chmod -R 0664 /tmp/gestinux/package/usr/share/$destname/icons/*.png

# copy desktop shortcut
desktop_dir="/tmp/gestinux/package/usr/share/applications"
echo "$desktop_dir"
mkdir -p "$desktop_dir"
cp /tmp/gestinux/install/debian/$destname.desktop  "$desktop_dir"
desktop_file="$desktop_dir/$destname.desktop"

#get the date
year=$(date "+%Y")
month=$(date "+%m")
day=$(date "+%d")

# create man pages in every language available using translation files
# english translation by default
# and add localized comment to desktop file

en_file="/tmp/gestinux/languages/en_US.ini"
echo "creating man pages..."
pattern="/tmp/gestinux/languages/??_??.ini"
# for each file in languages
for langfile in $( find $pattern )
do
  # set man dir
  mandir="$(basename $langfile)"
  echo "$mandir"
  if [ "$mandir" = "en_US.ini" ]; then
    dirdest="/tmp/gestinux/package/usr/share/man/man1"
    lng_desktop=""
  else
    lng=$(echo $mandir| cut -d'_' -f 1) 
    dirdest="/tmp/gestinux/package/usr/share/man/$lng/man1"
    lng_desktop="[$lng]"
  fi 
  # change CRLF to LF only because sed don't works fine otherwise
  tmp="/tmp/gestinux/language_lfonly_$mandir"
  tr -d "\r" < $langfile > $tmp
  # capitalize 
  projectname=$(echo "${destname^}")
  # get translations in inifiles
  projecttitle=$(sed -n -u 's/^ProjectTitle=\s*//p' $tmp)
  if [ "$projecttitle" = "" ]; then
    projecttitle=$(sed -n 's/^ProjectTitle=\s*//p' $en_file)
  fi
  projectabstract=$(sed -n -u 's/^ProjectAbstract=\s*//p' $tmp)
  if [ "$projectabstract" = "" ]; then
    projectabstract=$(sed -n 's/^ProjectAbstract=\s*//p' $en_file)
  fi      
  projectdescription=$(sed -n 's/^ProjectDescription=\s*//p' $tmp)
  if [ "$projectdescription" = "" ]; then
    projectdescription=$(sed -n 's/^ProjectDescription=\s*//p' $en_file)
  fi
  projectoptions=$(sed -n -u 's/^ProjectOptions=\s*//p' $tmp)
  if [ "$projectoptions" = "" ]; then
    projectoptions=$(sed -n 's/^ProjectOptions=\s*//p' $en_file)
  fi 
  projectdocumentation=$(sed -n 's/^ProjectDocumentation=\s*//p' $tmp)
  if [ "$projectdocumentation" = "" ]; then
    projectdocumentation=$(sed -n 's/^ProjectDocumentation=\s*//p' $en_file)
  fi 
  filename=$(sed -n 's/^FileName=\s*//p' $tmp)
  if [ "$filename" = "" ]; then
    filename=$(sed -n 's/^FileName=\s*//p' $en_file)
  fi  
  mkdir -p "$dirdest"
  manfile="$dirdest/$destname.1"
  # generate manfile
  echo ".TH $projectname 1 $year-$month-$day \"$projecttitle\""  > $manfile
  echo ".SH NAME" >> $manfile
  echo "\\fB$projectname\\fP \\ - $projecttitle" >> $manfile
  echo ".SH SYNOPSIS" >> $manfile
  cmdline="gestinux [-p $filename |--preferences $filename]"
  echo "$cmdline" >> $manfile
  echo ".SH DESCRIPTION" >> $manfile
  echo "$projectabstract" >> $manfile
  echo ".PP" >> $manfile
  echo "$projectdescription" >> $manfile
  echo ".SH OPTIONS" >> $manfile
  echo ".IP \"\fB\-\-preferences\fR \fI$filename\fR\fB\" 4" >> $manfile
  echo ".IX Item \"--preferences $filename\"" >> $manfile
  echo ".IP \"\fB\-p\fR \fI$filename\fR\fB\" 4" >> $manfile
  echo ".IX Item \"-p $filename\"" >> $manfile
  echo "$projectoptions" >> $manfile
  echo ".SH SEE ALSO" >> $manfile
  echo "$projectdocumentation" >> $manfile
  echo "." >> $manfile
  gzip -9f "$manfile" 
  chmod -R 0664 "$manfile.gz"
  # add line to desktop file
  echo "Comment$lng_desktop=$projecttitle" >> $desktop_file  
done

# update control file
sysdate=`date -R`
maintainer="$SVNUSER <$SVNUSER@sourceforge.net>"

echo "Writing package dependencies : $depend"
sed -i "1cPackage: $destname"	/tmp/gestinux/package/DEBIAN/control
sed -i "2cVersion: $VERSION"	/tmp/gestinux/package/DEBIAN/control
sed -i "5cArchitecture: $ARCHITECTURE"	/tmp/gestinux/package/DEBIAN/control
sed -i "6cDepends: libc6"	/tmp/gestinux/package/DEBIAN/control
sed -i "7cMaintainer: $maintainer"	/tmp/gestinux/package/DEBIAN/control

# update copyright file
sed -i "3cMaintainer: $maintainer" /tmp/gestinux/install/debian/DEBIAN/copyright
sed -i "6cCopyright: (C) 2010-$year $maintainer" /tmp/gestinux/install/debian/DEBIAN/copyright

# copy copyright file in doc
mkdir -p /tmp/gestinux/package/usr/share/doc/$destname
cp /tmp/gestinux/install/debian/DEBIAN/copyright /tmp/gestinux/package/usr/share/doc/$destname

# update and copy changelog file
cp /tmp/gestinux/install/debian/DEBIAN/changelog /tmp/gestinux/package/usr/share/doc/$destname/changelog
sed -i "1cgestinux ($VERSION) wheezy; urgency=low" /tmp/gestinux/package/usr/share/doc/$destname/changelog
sed -i "5c\ -- $maintainer  $sysdate" /tmp/gestinux/package/usr/share/doc/$destname/changelog
gzip -9 /tmp/gestinux/package/usr/share/doc/$destname/changelog  
mv /tmp/gestinux/package/usr/share/doc/$destname/changelog.gz /tmp/gestinux/package/usr/share/doc/$destname/changelog.Debian.gz

# compute and store installed size
size=$(du -s /tmp/gestinux/package | cut  -f1) 
echo "Installed-Size: $size"
sed -i "8cInstalled-Size: $size" /tmp/gestinux/package/DEBIAN/control

# required by debian policy 
find "/tmp/gestinux/package/usr/share" -type f -exec chmod 0644 {} \;
chmod o=rx "/tmp/gestinux/package/usr/share/applications/$destname.desktop"

# final build
echo "creating package $filename..."

# generate the filename from the version
# changing the stability by a more significant text 
# and "-" (required by debian in version) by "_" more readable in filename 
stability=`echo "$VERSION" | sed 's/^\(.*\)\-rc\-\([1-9]\)$/\1-release-candidate-\2/'`
stability=`echo "$stability" | sed 's/^\(.*\)\-s\$/\1-stable/'`

filename="$PROJECT/install/debian/install_gestinux_`echo $stability`_debian_`echo $TARGET`bits.deb"
fakeroot dpkg-deb --build /tmp/gestinux/package  "$filename"
chmod o=rw "$filename"
chown $LINUXUSER "$filename"

echo "installing on this system..."
dpkg -i "$filename"
exit

