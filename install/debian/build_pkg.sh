#!/bin/bash

#set -e

currdir=`dirname $0`
#
# Parses command line options. Currently supported options are:
#
# SYSTEM                Destination system : (Debian, ...)
# TARGET		Destination processor : (i386, x86_64, ...)
# SVNUSER		SourceForge username of the maintainer
# BRANCH                SourceForge branch (trunk or x.y)
 
TARGET=""
SVNUSER=""
BRANCH=""
SYSTEM=""

# get project folder
project=`dirname $0`
project=`dirname $project`
PROJECT=`dirname $project`
TARGET=''
BRANCH=''

for arg; do
  case $arg in
    TARGET=*) export TARGET=${arg#TARGET=};;
    BRANCH=*) export BRANCH=${arg#BRANCH=};;
    SVNUSER=*) export SVNUSER=${arg#SVNUSER=};;
  esac;
done

if [[ -z $TARGET ]]
then
  echo "Target is not defined."
  read x
  exit
fi
echo "Target is $TARGET"
case "$TARGET" in
  "x86_64") ARCHITECTURE="amd64";;
  "i386_32") ARCHITECTURE="i386";;
  *) echo "not a valid TARGET"; exit ;;
esac;
echo "Architecture is $ARCHITECTURE"

if [[ -z $BRANCH ]]
then
  echo "Branch is not defined."
  read x
  exit
fi
echo "Branch is $BRANCH"
#
# remove temp directory
sudo rm -Rf /tmp/gestinux

#echo "extracting from http://svn.code.sf.net/p/gestinux/code/$BRANCH ..." 
svn export --username=@SVNUSER http://svn.code.sf.net/p/gestinux/code/$BRANCH "/tmp/gestinux" >/tmp/gestinux_version.tmp
if [ $? -ne 0 ]
then
  echo "Error extracting from svn with user $SVNUSER."
  read x
  exit $?
fi
tail -n 1 /tmp/gestinux_version.tmp > /tmp/gestinux/svnversion.tmp
# extract only digits
svnrev=$(sed -e "s/\([^0-9]*\)//g" /tmp/gestinux/svnversion.tmp)
echo "SVN revision is $svnrev"
if [ "$svnrev" -ne "$svnrev" ] 2>/dev/null; 
then
  cat /tmp/gestinux/svnversion.tmp
  echo "Error extracting svn revision."
  exit $?
fi
echo "'$svnrev'" > /tmp/gestinux/revision.inc

# the build mode packaging_debian defines a directive -dDebian
# it uses some directories compliant with debian policy (in the .dpr)
cd "/tmp/gestinux"
echo "lazbuild..."
lazbuild gestinux.lpi -B -r --build-mode=packaging_debian --language=en > /tmp/gestinux/lazbuild.log
if [ $? -ne 0 ]
then
  echo "error lazbuild. see /tmp/gestinux/lazbuild.log"
  read x
  exit $?
fi

echo "building package..."
mkdir -p package

echo "extracting version..."
VERSION=`tr -d "'" <"version.inc"`

sudo bash "$currdir/build_pkg_as_root.sh" SYSTEM="$SYSTEM" TARGET="$TARGET" SVNUSER="$SVNUSER" PROJECT="$PROJECT" ARCHITECTURE="$ARCHITECTURE" VERSION="$VERSION" LINUXUSER="$USER"
if [ $? -ne 0 ] 
then  
  read x
  exit $?
fi

echo "$filename successfully built and installed" 
read x
exit 


