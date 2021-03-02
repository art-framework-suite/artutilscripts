#!/bin/bash

# build sphinx with the native compiler

working_dir=${WORKSPACE}
version=${VERS}
product=sphinx

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  exit 1
fi
if [ -z ${version} ]
then
  echo "ERROR: the release version is undefined"
  exit 1
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
pyqual=`echo ${pyver} | sed -e 's/_//g' | sed -e 's/^v/p/'`

echo "building ${product} ${version} -q ${pyqual}"

OS=`uname`
if [ "${OS}" = "Linux" ]
then
  id=`lsb_release -is`
  if [ "${id}" = "Ubuntu" ]
  then
    flvr=u`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
  else
    flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
  fi
elif [ "${OS}" = "Darwin" ]
then
  flvr=d`uname -r | cut -f1 -d"."`
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "build flavor is ${flvr}"
echo

srcdir=${working_dir}/source
blddir=${working_dir}/build
copydir=${working_dir}/copyBack
# start with clean directories
rm -rf ${srcdir}
rm -rf ${blddir}
rm -rf ${copydir} 
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1
mkdir -p ${copydir} || exit 1

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW || exit 1
chmod +x buildFW

echo
echo "begin build"
echo
cd ${blddir} || exit 1
set -x
# -b X and prof are irrelevant, but we need to set them anyway
./buildFW -t -b e20 ${blddir} prof sphinx-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1
 }
set +x

echo
echo "move files"
echo
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/*.bz2* $WORKSPACE/copyBack/
mv ${blddir}/*.txt $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
