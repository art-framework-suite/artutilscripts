#!/bin/bash

# Build a single product

function find_scriptdir() {
  local sdir
  if [[ -L "${BASH_SOURCE}" ]]; then
    sdir=$(readlink "${BASH_SOURCE}")
  else
    sdir="${BASH_SOURCE}"
  fi
  ( cd "$(dirname "${sdir}")" && /bin/pwd )
}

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

case ${qual_set} in
  e7) basever=v4_9_2a ;;
  e9) basever=v4_9_3 ;;
  e10) basever=v4_9_3a ;;
  e12) basever=v6_2_0 ;;
  e14) basever=v6_3_0 ;;
  e15) basever=v6_4_0 ;;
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

# check XCode
basequal=${qual_set}
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if [[ ${basequal} == e9 ]] && [[ ${xver} < 7 ]] && [[ ${OSnum} > 13 ]]
  then
  echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
  exit 0
  fi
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
  # set locale
  echo
  locale
  echo
  export LANG=C
  export LC_ALL=$LANG
  locale
  echo
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "build flavor is ${flvr}"
echo ""

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

scriptdir=$(find_scriptdir)


set -x

blddir=${working_dir}/build

# start with clean directories
rm -rf ${blddir}
rm -rf $WORKSPACE/copyBack 
# now make the dfirectories
mkdir -p ${blddir} || exit 1
mkdir -p $WORKSPACE/copyBack || exit 1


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

# testing a new buildFW
#cp ${scriptdir}/../buildFW ${blddir}/ || exit 1

cd ${blddir} || exit 1
echo
echo "begin build"
echo
tarball=${product}-${dotver}-source.tar.bz2
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/${product}/${version}/${tarball} || \
      { cat 1>&2 <<EOF
ERROR: pull of ${tarball} failed
EOF
        exit 1
      }

tar xf ${tarball} || exit 1

set +x

source ${blddir}/setup || exit 1

set -x
cd ${blddir}/cmake/v3_7_0 || exit 1
./build_cmake.sh ${blddir} tar >& log.build  || exit 1
cd ${blddir}/${product}/${version} || exit 1
./build_${product}.sh ${blddir} ${qual_set} ${build_type} tar >& log.${qual_set}.${build_type} || exit 1

echo
echo "move files"
echo
mv ${blddir}/${product}*.bz2  $WORKSPACE/copyBack/

exit 0
