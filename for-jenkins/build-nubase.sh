#!/bin/bash

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set> <build_type>

Options:

  -h    This help.

Arguments:

  version

  qual_set         Supported qualifier sets: e6, e7, e9

  build_type       debug, prof

EOF
}

while getopts :h OPT; do
  case ${OPT} in
    h)
      usage
      exit 1
      ;;
    *)
      usage
      exit 1
  esac
done
shift `expr $OPTIND - 1`
OPTIND=1

working_dir=${WORKSPACE}
version=${NUVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

case ${qual_set} in
  e6) 
     basequal=e6
     artver=v1_16_00
     basever=v4_9_1
  ;;
  e7) 
     basequal=e7
     artver=v1_16_00
     basever=v4_9_2a
  ;;
  e9) 
     basequal=e9
     artver=v1_16_00
     basever=v4_9_3
  ;;
  e9-r5) 
     basequal=e9
     artver=v1_17_03
     basever=v4_9_3
     extra="-l r5"
  ;;
  e9-r6) 
     basequal=e9
     artver=v1_18_01
     basever=v4_9_3
     extra="-l r6"
  ;;
  e10) 
     basequal=e10
     artver=v2_03_00
     basever=v4_9_3a
     canver=v1_04_06
     oldver=v2_03_00
  ;;
  *)
    usage
    exit 1
esac

case ${build_type} in
  debug) ;;
  prof) ;;
  *)
    usage
    exit 1
esac

# check XCode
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

echo "building the nubase base distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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

${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

set -x

blddir=${working_dir}/build
srcdir=${working_dir}/source
# start with clean directories
rm -rf ${blddir}
rm -rf ${srcdir}
rm -rf $WORKSPACE/copyBack 
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1
mkdir -p $WORKSPACE/copyBack || exit 1

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${blddir} source build_base-${basever} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${basever} source failed
EOF
        exit 1
      }
./pullProducts ${blddir} source nubase-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of nubase-${version} source failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
# art v1 builds have artbase, art v2 builds have canvas_base
./pullProducts ${blddir} ${flvr} build_base-${basever} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} artbase-${artver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} canvas_base-${canver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nubase-${oldver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nubase-${version} ${basequal} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${basequal}  ${blddir} ${build_type} nubase-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   ${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh
   exit 1 
 }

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

${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh

exit 0
