#!/bin/bash

# build python and sqlite

working_dir=${WORKSPACE}
product=python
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

case ${version} in
 v2_7_13c ) sqver=v3_17_00_00 ;;
 v2_7_13d ) sqver=v3_16_02_00a ;;
 v3_5_3 ) sqver=v3_16_02_00a ;;
 * )
    echo "ERROR: unrecognized version ${version}"
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
sqdotver=`echo ${sqver} | sed -e 's/_/./g' | sed -e 's/^v//'`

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
./pullProducts ${blddir} ${flvr} build_base-v6_3_0 e14 prof || \
      { cat 1>&2 <<EOF
ERROR: pull of ${flvr} build_base-v6_3_0 failed
EOF
        exit 1
      }

cd ${blddir} || exit 1
# pull source
rm -rf ${blddir}/sqlite
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/sqlite/${sqver}/sqlite-${sqdotver}-source.tar.bz2 || exit 1
tar xf sqlite-${sqdotver}-source.tar.bz2 || exit 1
rm -rf ${blddir}/${product}
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/${product}/${version}/${product}-${dotver}-source.tar.bz2 || exit 1
tar xf ${product}-${dotver}-source.tar.bz2 || exit 1
# now build
source ${blddir}/setup
echo
echo "begin build"
echo
set -x
cd ${blddir}/sqlite/${sqver}
./build_sqlite.sh ${blddir} tar >& log.build  || exit 1
cd ${blddir}/${product}/${version}
./build_${product}.sh ${blddir} tar >& log.build  || exit 1
mv ${blddir}/sqlite-${sqdotver}*.tar.bz2 ${copydir}/
mv ${blddir}/${product}-${dotver}*.tar.bz2 ${copydir}/
set +x

exit 0
