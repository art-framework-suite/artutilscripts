#!/bin/bash

# build a single product with no dependencies and the native compiler

working_dir=${WORKSPACE}

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  exit 1
fi

product=python
echo "building ${product} v2_7_10 v2_7_11 v2_7_12"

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
./pullProducts ${blddir} ${flvr} build_base-v4_9_3a e10 prof || \
      { cat 1>&2 <<EOF
ERROR: pull of ${flvr} build_base-v4_9_3a failed
EOF
        exit 1
      }

cd ${blddir} || exit 1
source ${blddir}/setup
rm -rf ${blddir}/${product}

ls -l /usr/kerberos

# pull sqlite
for sqver in v3_08_10_02 v3_12_02_00 v3_14_02_00
do
  ${working_dir}/artutilscripts/tools/pullPackage -f ${blddir} sl7 sqlite-${sqver} || exit 1
done

# pull ${product} source
for version in v2_7_10 v2_7_11 v2_7_12
do
  dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
  cd ${blddir} || exit 1
  curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/${product}/${version}/${product}-${dotver}-source.tar.bz2 || exit 1
  tar xf ${product}-${dotver}-source.tar.bz2 || exit 1
  # now build
  echo
  echo "begin build"
  echo
  set -x
  cd ${blddir}/${product}/${version} || exit 1
  ./build_${product}.sh ${blddir} tar >& log.build  || exit 1
  mv ${blddir}/${product}-${dotver}*.tar.bz2 ${copydir}/
  set +x
done

exit 0
