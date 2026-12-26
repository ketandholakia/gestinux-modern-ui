#!/bin/sh
#
# Parses command line options. Currently supported options are:
#
# DESTDIR	Destination root directory
# VERSION 	Version to install
# 

# exit on error
set -e

# extract parameters
SOURCEDIR=""
DESTDIR=""
NAME="" 

for arg; do
  case $arg in
    SOURCEDIR=*) SOURCEDIR=${arg#SOURCEDIR=};;
    DESTDIR=*) DESTDIR=${arg#DESTDIR=};;
    NAME=*) NAME=${arg#NAME=};;
  esac;
done

echo "install.sh SOURCEDIR=$SOURCEDIR DESTDIR=$DESTDIR NAME=$NAME"

# create new directories 
mkdir -p "$DESTDIR/usr/share/$NAME"
mkdir -p "$DESTDIR/usr/share/$NAME/languages"
mkdir -p "$DESTDIR/usr/share/$NAME/reports"
mkdir -p "$DESTDIR/usr/share/$NAME/reports/Balance"
mkdir -p "$DESTDIR/usr/share/$NAME/reports/BalanceSheet"
mkdir -p "$DESTDIR/usr/share/$NAME/reports/GeneralLedger"
mkdir -p "$DESTDIR/usr/share/$NAME/reports/Journal"
mkdir -p "$DESTDIR/usr/share/$NAME/reports/SalesDoc"

# copy files for all languages
cp --recursive "$SOURCEDIR/reports" "$DESTDIR/usr/share/$NAME"
cp --recursive "$SOURCEDIR/languages" "$DESTDIR/usr/share/$NAME"
cp --recursive "$SOURCEDIR/util/languages" "$DESTDIR/usr/share/$NAME"

# copy main executable
mkdir -p "$DESTDIR/usr/bin"
cp -T $SOURCEDIR/gestinux "$DESTDIR/usr/bin/$NAME"

echo "install ok"

# end
exit 0


