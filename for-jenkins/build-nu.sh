#!/bin/bash

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set> <build_type>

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
  s13-e6) 
     basequal=e6
     squal=s13
     artver=v1_15_00
     basever=v4_9_1
     ifver=v1_12_00
  ;;
  s13-e7) 
     basequal=e7
     squal=s13
     artver=v1_15_00
     basever=v4_9_2
     ifver=v1_12_00
  ;;
  s14-e6) 
     basequal=e6
     squal=s14
     artver=v1_15_01
     basever=v4_9_1
     ifver=v1_12_01
  ;;
  s14-e7) 
     basequal=e7
     squal=s14
     artver=v1_15_01
     basever=v4_9_2
     ifver=v1_12_01
  ;;
  s15-e6) 
     basequal=e6
     squal=s15
     artver=v1_15_02
     basever=v4_9_1
     ifver=v1_12_02
  ;;
  s15-e7) 
     basequal=e7
     squal=s15
     artver=v1_15_02
     basever=v4_9_2
     ifver=v1_12_05
  ;;
  s16-e9) 
     basequal=e9
     squal=s16
     artver=v1_16_00
     basever=v4_9_3
     ifver=v1_13_00
  ;;
  s16-e7) 
     basequal=e7
     squal=s16
     artver=v1_16_00
     basever=v4_9_2a
     ifver=v1_13_00
  ;;
  s18-e9) 
     basequal=e9
     squal=s18
     artver=v1_16_02
     basever=v4_9_3
     ifver=v1_13_01
  ;;
  s18-e7) 
     basequal=e7
     squal=s18
     artver=v1_16_02
     basever=v4_9_2a
     ifver=v1_13_01
  ;;
  s20-e9) 
     basequal=e9
     squal=s20
     artver=v1_17_02
     basever=v4_9_3
     ifver=v1_13_03
     oldver=v1_16_00
  ;;
  s20-e7) 
     basequal=e7
     squal=s20
     artver=v1_17_02
     basever=v4_9_2a
     ifver=v1_13_03
     oldver=v1_16_00
  ;;
  s21-e9) 
     basequal=e9
     squal=s21
     artver=v1_17_03
     basever=v4_9_3
     ifver=v1_14_01
     oldver=v1_16_01
  ;;
  s21-e7) 
     basequal=e7
     squal=s21
     artver=v1_17_03
     basever=v4_9_2a
     ifver=v1_14_01
     oldver=v1_16_01
  ;;
  s22-e9) 
     basequal=e9
     squal=s22
     artver=v1_18_00
     basever=v4_9_3
     ifver=v1_14_00
     oldver=v1_16_00
  ;;
  s23-e9) 
     basequal=e9
     squal=s23
     artver=v1_18_01
     basever=v4_9_3
     ifver=v1_14_00
     oldver=v1_16_00
  ;;
  s21-e9-r5) 
     basequal=e9
     squal=s21
     artver=v1_17_03
     basever=v4_9_3
     ifver=v1_14_00
     oldver=v1_16_00
     extra=r5
  ;;
  s23-e9-r6) 
     basequal=e9
     squal=s23
     artver=v1_18_01
     basever=v4_9_3
     ifver=v1_14_00
     oldver=v1_16_00
     extra=r6
  ;;
  s24-e9) 
     basequal=e9
     squal=s24
     artver=v1_17_04
     basever=v4_9_3
     ifver=v1_14_02
     oldver=v1_17_00
  ;;
  s24-e7) 
     basequal=e7
     squal=s24
     artver=v1_17_04
     basever=v4_9_2a
     ifver=v1_14_02
     oldver=v1_17_00
  ;;
  s25-e9) 
     basequal=e9
     squal=s25
     artver=v1_18_02
     basever=v4_9_3
     ifver=v1_14_00
     oldver=v1_17_01
  ;;
  s25-e9-r6) 
     basequal=e9
     squal=s25
     artver=v1_18_02
     basever=v4_9_3
     ifver=v1_14_00
     oldver=v1_17_01
     extra=r6
  ;;
  s26-e9) 
     basequal=e9
     squal=s26
     artver=v1_17_05
     basever=v4_9_3
     ifver=v1_14_05
     oldver=v1_18_01
  ;;
  s26-e7) 
     basequal=e7
     squal=s26
     artver=v1_17_05
     basever=v4_9_2a
     ifver=v1_14_05
     oldver=v1_18_01
  ;;
  s28-e7) 
     basequal=e7
     squal=s28
     artver=v1_17_06
     basever=v4_9_2a
     ifver=v1_14_06
     oldver=v1_19_00
  ;;
  s28-e9) 
     basequal=e9
     squal=s28
     artver=v1_17_06
     basever=v4_9_3
     ifver=v1_14_06
     oldver=v1_19_00
  ;;
  s30-e9) 
     basequal=e9
     squal=s30
     artver=v1_17_07
     basever=v4_9_3
     ifver=v1_14_08
     oldver=v1_24_01
  ;;
  s31-e9) 
     basequal=e9
     squal=s31
     artver=v1_18_05
     basever=v4_9_3
     ifver=v1_14_08
     oldver=v1_24_01
  ;;
  s33-e10) 
     basequal=e10
     squal=s33
     artver=v2_00_02
     basever=v4_9_3a
     canver=v1_03_02
     ifver=v1_8_10
     oldver=v2_00_00
  ;;
  s36-e10) 
     basequal=e10
     squal=s36
     artver=v2_00_03
     basever=v4_9_3a
     canver=v1_03_03
     ifver=v1_8_11
     oldver=v2_00_00
  ;;
  s35-e10) 
     basequal=e10
     squal=s35
     artver=v2_01_02
     basever=v4_9_3a
     canver=v1_04_02
     ifver=v1_8_11
     oldver=v2_00_03
  ;;
  s38-e10) 
     basequal=e10
     squal=s38
     artver=v2_02_01
     basever=v4_9_3a
     canver=v1_04_04
     ifver=v1_8_11
     oldver=v2_01_01
  ;;
  s39-e10) 
     basequal=e10
     squal=s39
     artver=v2_02_02
     basever=v4_9_3a
     canver=v1_04_05
     ifver=v1_8_11
     oldver=v2_02_00
  ;;
  s41-e10) 
     basequal=e10
     squal=s41
     artver=v2_03_00
     basever=v4_9_3a
     canver=v1_04_06
     ifver=v1_8_11
     oldver=v2_03_01
  ;;
  s42-e10) 
     basequal=e10
     squal=s42
     artver=v2_04_00
     basever=v4_9_3a
     canver=v1_05_00
     ifver=v1_8_11
     oldver=v2_05_00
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

# special cases 
case ${version} in
  v1_24_00) oldver=v1_24_00 ;;
  v1_24_01) oldver=v1_24_00 ;;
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

echo "building the nu distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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
./pullProducts ${blddir} source nu-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of nu-${version} source failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
# older releases will have artbase, art 2.x releases will have canvas_base
./pullProducts ${blddir} ${flvr} build_base-${basever} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} artbase-${artver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} canvas_base-${canver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} ifdh-${ifver} ${squal}-${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nubase-${oldver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nu-${oldver} ${squal}-${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nubase-${version} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nu-${version} ${squal}-${basequal} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${basequal} ${blddir} ${build_type} nubase-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} nu-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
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
