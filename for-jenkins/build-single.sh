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
  flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
elif [ "${OS}" = "Darwin" ]
then
  flvr=d`uname -r | cut -f1 -d"."`
  # check XCode version
  xcodebuild -version
  xcode-select -v
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "build flavor is ${flvr}"
echo ""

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
./pullProducts ${blddir} ${flvr} build_base-v4_9_2 e7 prof || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-v4_9_2 failed
EOF
        exit 1
      }
./pullProducts ${blddir} ${flvr} build_base-v4_9_3 e9 prof || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-v4_9_3 failed
EOF
        exit 1
      }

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
cd ${product}/${version} || exit 1
./build_${product}.sh ${blddir} e7 prof tar >& log.e7.prof || exit 1
./build_${product}.sh ${blddir} e9 prof tar >& log.e9.prof || exit 1

echo
echo "move files"
echo
mv ${blddir}/${product}*.bz2  $WORKSPACE/copyBack/

exit 0
