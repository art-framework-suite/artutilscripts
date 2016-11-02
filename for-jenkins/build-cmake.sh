#!/bin/bash

# just build cmake

working_dir=${WORKSPACE}
version=${VERS}
pullPackage=`type pullPackage 2>/dev/null`
[[ -n "${pullPackage}" ]] || pullPackage="${WORKSPACE}/artutilscripts/tools/pullPackage"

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

echo "building cmake ${version} ${dotver}"

OS=`uname`
if [ "${OS}" = "Linux" ]
then
  flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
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

# Pull and build UPS (best way to get the right binary).
rm -rf ups upd .upsfiles .updfiles
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/ups/v5_2_0/ups-5.2.0-source.tar.bz2 || exit 1
tar xf ups-5.2.0-source.tar.bz2 || exit $?
( cd ups/v5_2_0 && ./build_ups.sh "${blddir}" tar >& "${blddir}/build_ups-v5_2_0.log" ) || exit $?

# pull cmake source
rm -rf ${blddir}/cmake
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/cmake/${version}/cmake-${dotver}-source.tar.bz2 || exit 1
tar xf cmake-${dotver}-source.tar.bz2 || exit 1
# now build
source ${blddir}/setup
echo
echo "begin build"
echo
set -x
cd ${blddir}/cmake/${version}
./build_cmake.sh ${blddir} tar >& "${blddir}/build_cmake-${version}.log"  || exit 1
mv ${blddir}/cmake-${dotver}*.tar.bz2 ${copydir}/
set +x

exit 0
