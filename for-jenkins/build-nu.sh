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

  qual_set         Supported qualifier sets: e5, e6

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
  s5:e5) 
     basequal=e5
     squal=s5
     artver=v1_12_04
     gccver=v4_8_2
  ;;
  s5:e6) 
     basequal=e6
     squal=s5
     artver=v1_12_04
     gccver=v4_9_1
  ;;
  s6:e6) 
     basequal=e6
     squal=s6
     artver=v1_12_05
     gccver=v4_9_1
  ;;
  s7:e6) 
     basequal=e6
     squal=s7
     artver=v1_13_01
     gccver=v4_9_1
     ifver=v1_08_00
  ;;
  s7:e7) 
     basequal=e7
     squal=s7
     artver=v1_13_01
     gccver=v4_9_2
     ifver=v1_08_00
  ;;
  s8:e6) 
     basequal=e6
     squal=s8
     artver=v1_13_02
     gccver=v4_9_1
     ifver=v1_09_00
  ;;
  s8:e7) 
     basequal=e7
     squal=s8
     artver=v1_13_02
     gccver=v4_9_2
     ifver=v1_09_00
  ;;
  s10:e6) 
     basequal=e6
     squal=s10
     artver=v1_14_01
     gccver=v4_9_1
     ifver=v1_10_00
  ;;
  s10:e7) 
     basequal=e7
     squal=s10
     artver=v1_14_01
     gccver=v4_9_2
     ifver=v1_10_00
  ;;
  s7-e6) 
     basequal=e6
     squal=s7
     artver=v1_13_01
     gccver=v4_9_1
     ifver=v1_08_00
  ;;
  s7-e7) 
     basequal=e7
     squal=s7
     artver=v1_13_01
     gccver=v4_9_2
     ifver=v1_08_00
  ;;
  s8-e6) 
     basequal=e6
     squal=s8
     artver=v1_13_02
     gccver=v4_9_1
     ifver=v1_09_00
  ;;
  s8-e7) 
     basequal=e7
     squal=s8
     artver=v1_13_02
     gccver=v4_9_2
     ifver=v1_09_00
  ;;
  s10-e6) 
     basequal=e6
     squal=s10
     artver=v1_14_01
     gccver=v4_9_1
     ifver=v1_10_00
  ;;
  s10-e7) 
     basequal=e7
     squal=s10
     artver=v1_14_01
     gccver=v4_9_2
     ifver=v1_10_00
  ;;
  s11-e6) 
     basequal=e6
     squal=s11
     artver=v1_14_02
     gccver=v4_9_1
     ifver=v1_10_01
  ;;
  s11-e7) 
     basequal=e7
     squal=s11
     artver=v1_14_02
     gccver=v4_9_2
     ifver=v1_10_01
  ;;
  *)
    echo "unexpected qualifier set ${qual_set}"
    usage
    exit 1
esac

case ${build_type} in
  debug) ;;
  prof) ;;
  *)
    echo "ERROR: build type must be debug or prof"
    usage
    exit 1
esac

# only allow Yosemite (d14) build with e7
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  if [[ ${OSnum} > 13 ]] && [[ ${basequal} != e7 ]]
  then
  echo "${basequal} build not supported on `uname -s`${OSnum}"
  exit 0
  fi
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the nu distribution for ${version} ${dotver} ${qual_set} ${build_type}"

${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh

OS=`uname`
if [ "${OS}" = "Linux" ]
then
  flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
elif [ "${OS}" = "Darwin" ]
then
  flvr=d`uname -r | cut -f1 -d"."`
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "build flavor is ${flvr}"
echo ""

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
./pullProducts ${blddir} source build_base-${gccver} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${gccver} source failed
EOF
        exit 1
      }
./pullProducts ${blddir} source nu-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of nu-${version} source failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
#./pullProducts ${blddir} ${flvr} build_base-${gccver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} artbase-${artver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nubase-v1_11_00 ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nubase-${version} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nu-v1_11_00 ${squal}-${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nu-${version} ${squal}-${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} ifdh-${ifver} ${squal}-${basequal} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} nu-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   ${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh
   exit 1 
 }

echo
echo "move files"
echo
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
mv ${blddir}/*.txt  $WORKSPACE/copyBack/

${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh

exit 0
