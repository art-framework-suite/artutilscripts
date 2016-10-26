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
# pull the basics 
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# pull ups
./pullProducts ${blddir} ${flvr} build_base-v4_9_2 e7 prof || \
      { cat 1>&2 <<EOF
ERROR: pull of ${flvr} build_base-v4_9_2 failed
EOF
        exit 1
      }
# pull ${product} source
rm -rf ${blddir}/${product}
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/${product}/${version}/${product}-${dotver}-source.tar.bz2 || exit 1
tar xf ${product}-${dotver}-source.tar.bz2 || exit 1
# now build
source ${blddir}/setup
echo
echo "begin build"
echo
set -x
cd ${blddir}/${product}/${version}
./build_${product}.sh ${blddir} tar >& log.build  || exit 1
mv ${blddir}/${product}-${dotver}*.tar.bz2 ${copydir}/
set +x

exit 0
