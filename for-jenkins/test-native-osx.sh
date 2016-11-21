#!/bin/bash

# Build clhep or similar on OSX

working_dir=${WORKSPACE}
product=${PROD}
version=${PVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}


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

if [[ `uname -s` != Darwin ]] 
then
  echo "This test is only for Darwin"
  exit 0
fi

case ${qual_set} in
  e7) basever=v4_9_2a ;;
  e9) basever=v4_9_3 ;;
  e10) basever=v4_9_3a ;;
  e12) basever=v6_2_0 ;;
  *)
    echo "ERROR: unrecognized qualifier ${qual_set}"
    exit 1
esac

case ${build_type} in
  debug) qflag="-d" ;;
  prof) qflag="-p" ;;
  *)
    echo "ERROR: unrecognized build type ${build_type}"
    exit 1
esac


xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
xcver=`xcodebuild -version | grep Xcode`
flvr=d`uname -r | cut -f1 -d"."`

echo 
echo "building ${product} ${version} with Xcode ${xcver} [${xver}]"
echo


blddir=${working_dir}/build

# start with clean directories
rm -rf ${blddir}
rm -rf $WORKSPACE/copyBack 
# now make the dfirectories
mkdir -p ${blddir} || exit 1
mkdir -p $WORKSPACE/copyBack || exit 1

# get infrastructure so we can build cmake
cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# pull the base
./pullProducts ${blddir} ${flvr} build_base-${basever} ${qual_set} ${build_type} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${basever} failed
EOF
        exit 1
      }
# get cmake
tarball=cmake-3.7.0-source.tar.bz2
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/cmake/v3_7_0/${tarball} || \
      { cat 1>&2 <<EOF
ERROR: pull of ${tarball} failed
EOF
        exit 1
      }

tar xf ${tarball} || exit 1

source ${blddir}/setup || exit 1

set -x
cd ${blddir}/cmake/v3_7_0 || exit 1
./build_cmake.sh ${blddir} >& log.build  || exit 1
set +x

cd ${blddir} || exit 1
echo
echo "begin build"
echo
mkdir -p ${blddir}/${product}/${version} || exit 1
cd ${blddir}/${product}/${version} || exit 1
tarball=http://proj-clhep.web.cern.ch/proj-clhep/DISTRIBUTION/tarFiles/clhep-2.3.4.0.tgz
curl --fail --silent --location --insecure -O ${tarball} || \
      { cat 1>&2 <<EOF
ERROR: pull of ${tarball} failed
EOF
        exit 1
      }
setup cmake v3_7_0

set -x
mkdir src bld install || exit 1
cd ${blddir}/${product}/${version}/src || exit 1
tar xf ../clhep-2.3.4.0.tgz
cd ${blddir}/${product}/${version}/bld || exit 1
which cmake
cmake -DCMAKE_INSTALL_PREFIX=${blddir}/${product}/${version}/install ${blddir}/${product}/${version}/src/2.3.4.0/CLHEP || exit 1
make install || exit 1
make test || exit 1
set +x

exit 0
