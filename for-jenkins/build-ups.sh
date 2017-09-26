#!/bin/bash

# ups is a special case

working_dir=${WORKSPACE}
version=${VERS}

product=ups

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

echo "building ${product} ${version} ${dotver}"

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
echo ""

blddir=${working_dir}/build
copydir=${working_dir}/copyBack
# start with clean directories
rm -rf ${blddir}
rm -rf ${copydir} 
# now make the dfirectories
mkdir -p ${blddir} || exit 1
mkdir -p ${copydir} || exit 1

cd ${blddir} || exit 1
echo
echo "get tarball"
echo
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/ups/${version}/ups-${dotver}-source.tar.bz2 || exit 1
tar xf ups-${dotver}-source.tar.bz2 || exit 1

echo
echo "begin build"
echo
cd ${blddir}/ups/${version} || exit 1
set -x
./build_ups.sh ${blddir} >& build_ups-${version}.log
set +x

echo
echo "move files"
echo
cd ${working_dir}
mv ${blddir}/${product}-${dotver}*.tar.bz2 ${copydir}/
echo
echo "cleanup"
echo
rm -rf ${blddir}

exit 0
