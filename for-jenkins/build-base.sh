#!/bin/bash

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

# These basic products have no qualifiers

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
version=${BVER}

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

echo "building the base distribution for ${version} ${dotver}"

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

pullPackage="${WORKSPACE}/artutilscripts/tools/pullPackage"
pullProducts="${WORKSPACE}/artutilscripts/tools/pullProducts"

srcdir=${working_dir}/source
blddir=${working_dir}/build

# start with clean directories
rm -rf ${blddir}
rm -rf ${srcdir}
rm -rf $WORKSPACE/copyBack 
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1
mkdir -p $WORKSPACE/copyBack || exit 1

case ${version} in
  v4_9_1) bqual=e6 ;;
  v4_9_2) bqual=e7 ;;
  v4_9_2a) bqual=e7 ;;
  v4_9_3) bqual=e9 ;;
  v4_9_3a) bqual=e10 ;;
  v5_2_0) bqual=e8 ;;
  v6_2_0) bqual=e12 ;;
  *)
    echo "ERROR: unrecognized base build version ${version}"
    exit 1
esac


cd ${blddir} || exit 1
# source code tarballs MUST be pulled first
${pullProducts} ${blddir} source build_base-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${version} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

# testing a new buildFW
#cp ${scriptdir}/../buildFW ${blddir}/ || exit 1

cd ${blddir} || exit 1
echo
echo "begin build"
echo
# No need to rebuild GCC if we already have it.
${pullPackage} ${blddir} ${flvr} gcc-${version} ${bqual}
for build_type in prof debug; do
  # Attempt to pull first.
  ${pullProducts} ${blddir} ${flvr} build_base-${version} ${bqual} ${build_type}
  # Now build.
  ./buildFW -t -b ${bqual} ${blddir} ${build_type} build_base-${version} || \
    { mv ${blddir}/*.log  $WORKSPACE/copyBack/; exit 1; }
done

echo
echo "move files"
echo
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
mv ${blddir}/*.txt  $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
