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
version=${GVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

d14_ok=true

case ${qual_set} in
  e9) basever=v4_9_3 ;;
  e10) basever=v4_9_3a ;;
  *)
    usage
    exit 1
esac

case ${build_type} in
  debug) qflag="-d" ;;
  prof) qflag="-p" ;;
  *)
    usage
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
  elif [[ ${basequal} == e10 ]] && [[ ${xver} < 7 ]] && [[ ${OSnum} > 13 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    exit 0
  fi
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
case ${version} in
  v1_02_02) 
   oldver=v1_02_02
   canver=v1_03_02
   ;;
  v1_02_03) 
   oldver=v1_02_02
   canver=v1_03_03
   ;;
  v1_03_02) 
   oldver=v1_02_02
   canver=v1_04_02
   ;;
  v1_03_03) 
   oldver=v1_03_02
   canver=v1_04_03
   ;;
  v1_03_04) 
   oldver=v1_03_03
   canver=v1_04_04
   ;;
  v1_03_05) 
   oldver=v1_03_04
   canver=v1_04_05
   ;;
  v1_03_06) 
   oldver=v1_03_05
   canver=v1_04_06
   ;;
  v1_03_07) 
   oldver=v1_03_06
   canver=v1_05_00
   ;;
  *)
   oldver=v1_02_02
   canver=v1_04_02
esac

echo "building the gallery base distribution for ${version} ${dotver} ${qual_set} ${build_type}"

${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh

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

set -x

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

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${blddir} source build_base-${basever} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${basever} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source gallery_product_stack-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of gallery_product_stack-${version} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source gallery-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of gallery-${version} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
./pullProducts ${blddir} ${flvr} build_base-${basever} ${qual_set} ${build_type} 
./pullProducts ${blddir} ${flvr} gallery_product_stack-${oldver} ${qual_set} ${build_type} 
./pullProducts ${blddir} ${flvr} gallery-${oldver} ${qual_set} ${build_type} 
./pullProducts ${blddir} ${flvr} canvas_product_stack-${canver} ${qual_set} ${build_type} 
./pullProducts ${blddir} ${flvr} canvas_base-${canver} ${qual_set} ${build_type} 
./pullProducts ${blddir} ${flvr} gallery_product_stack-${version} ${qual_set} ${build_type} 
./pullProducts ${blddir} ${flvr} gallery-${version} ${qual_set} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${qual_set} ${blddir} ${build_type} gallery_product_stack-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
./buildFW -t -b ${qual_set} ${blddir} ${build_type} gallery-${version} || \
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

exit 0
