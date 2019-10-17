#!/bin/bash

# build a single product with no dependencies and the native compiler

working_dir=${WORKSPACE}
product=${PRODUCT}
version=${VERS}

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
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW || exit 1
chmod +x buildFW

# we need a build config
cd ${blddir} || exit 1
echo
echo "writing build config"
echo
cfgfile=simple-cfg-${dotver}
echo "# ups and ${product} ${version}" > ${cfgfile}
echo "check_ups v6_0_8" >> ${cfgfile}
[[ -n "${WANT_CMAKE}" ]] && \
  echo "do_build cmake ${WANT_CMAKE}" >> ${cfgfile}
echo "do_build ${product} ${version}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo
cd ${blddir} || exit 1
set -x
# -b e10 and prof are irrelevant, but we need to set them anyway
./buildFW -t -b e17 -F ${blddir} prof simple-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
set +x

echo
echo "move files"
echo
mv ${blddir}/${product}-${dotver}*.tar.bz2 ${copydir}/
echo
echo "cleanup"
echo
rm -rf ${blddir}

exit 0
