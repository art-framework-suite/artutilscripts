#!/bin/bash

# build sphinx with the native compiler

working_dir=${WORKSPACE}
version=${VERS}
pyver=${PYVER}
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

case ${pyver} in
 v3_7_2 ) sqver=v3_26_00_00 ;;
 v3_8_2 ) sqver=v3_31_01_00 ;;
 * )
    echo "ERROR: unrecognized python version ${pyver}"
    exit 1
esac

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

# we need a build config
cd ${blddir} || exit 1
echo
echo "writing build config"
echo
cfgfile=sphinx-cfg-${dotver}
echo "# ups and ${product} ${version}" > ${cfgfile}
echo "check_ups v6_0_7" >> ${cfgfile}
echo "do_build sqlite ${sqver}" >> ${cfgfile}
echo "do_build python ${pyver}" >> ${cfgfile}
echo "do_build sphinx ${version} ${pyqual}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo
cd ${blddir} || exit 1
set -x
# -b e17 and prof are irrelevant, but we need to set them anyway
./buildFW -t -b e17 ${blddir} prof sphinx-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
set +x

echo
echo "move files"
echo
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
