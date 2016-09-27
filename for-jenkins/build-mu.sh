#!/bin/bash

# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

# the mu distribution uses the art release version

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
version=${ARTVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

d14_ok=true
build_us=true

case ${qual_set} in
  s10-e6) 
     basequal=e6
     squal=s10
     basever=v4_9_1
     bartver=v1_14_01
     ifver=v1_10_00
      d14_ok=false
  ;;
  s10-e7) 
     basequal=e7
     squal=s10
     basever=v4_9_2
     bartver=v1_14_01
     ifver=v1_10_00
  ;;
  s11-e6) 
     basequal=e6
     squal=s11
     basever=v4_9_1
     bartver=v1_14_02
     ifver=v1_10_01
      d14_ok=false
  ;;
  s11-e7) 
     basequal=e7
     squal=s11
     basever=v4_9_2
     bartver=v1_14_02
     ifver=v1_10_01
  ;;
  s12-e6) 
     basequal=e6
     squal=s12
     basever=v4_9_1
     bartver=v1_14_03
     ifver=v1_11_00
      d14_ok=false
  ;;
  s12-e7) 
     basequal=e7
     squal=s12
     basever=v4_9_2
     bartver=v1_14_03
     ifver=v1_11_00
  ;;
  s13-e6) 
     basequal=e6
     squal=s13
     basever=v4_9_1
     bartver=v1_15_00
     ifver=v1_12_00
      d14_ok=false
  ;;
  s13-e7) 
     basequal=e7
     squal=s13
     basever=v4_9_2
     bartver=v1_15_00
     ifver=v1_12_00
  ;;
  s14-e6) 
     basequal=e6
     squal=s14
     basever=v4_9_1
     bartver=v1_15_01
     ifver=v1_12_01
      d14_ok=false
  ;;
  s14-e7) 
     basequal=e7
     squal=s14
     basever=v4_9_2
     bartver=v1_15_01
     ifver=v1_12_01
  ;;
  s15-e6) 
     basequal=e6
     squal=s15
     basever=v4_9_1
     bartver=v1_15_02
     ifver=v1_12_02
      d14_ok=false
  ;;
  s15-e7) 
     basequal=e7
     squal=s15
     basever=v4_9_2
     bartver=v1_15_02
     ifver=v1_12_02
  ;;
  s16-e7) 
     basequal=e7
     squal=s16
     basever=v4_9_2a
     bartver=v1_16_00
     oldver=v1_16_00
     ifver=v1_13_00
  ;;
  s16-e9) 
     basequal=e9
     squal=s16
     basever=v4_9_3
     bartver=v1_16_00
     oldver=v1_16_00
     ifver=v1_13_00
  ;;
  s18-e7) 
     basequal=e7
     squal=s18
     basever=v4_9_2a
     bartver=v1_16_02
     oldver=v1_16_00
     ifver=v1_13_01
  ;;
  s18-e9) 
     basequal=e9
     squal=s18
     basever=v4_9_3
     bartver=v1_16_02
     oldver=v1_16_00
     ifver=v1_13_01
  ;;
  s20-e9) 
     basequal=e9
     squal=s20
     basever=v4_9_3
     bartver=v1_17_02
     oldver=v1_16_02
     ifver=v1_13_03
  ;;
  s21-e9) 
     basequal=e9
     squal=s21
     basever=v4_9_3
     bartver=v1_17_03
     oldver=v1_17_02
     ifver=v1_13_04
  ;;
  s22-e9) 
     basequal=e9
     squal=s22
     artver=v1_18_00
     basever=v4_9_3
     ifver=v1_14_00
     oldver=v1_17_03
  ;;
  s23-e9) 
     basequal=e9
     squal=s23
     artver=v1_18_01
     basever=v4_9_3
     ifver=v1_14_00
     oldver=v1_17_03
  ;;
  s24-e9) 
     basequal=e9
     squal=s24
     basever=v4_9_3
     bartver=v1_17_04
     oldver=v1_17_03
     ifver=v1_14_02
  ;;
  s25-e9) 
     basequal=e9
     squal=s25
     artver=v1_18_02
     basever=v4_9_3
     ifver=v1_14_00
     oldver=v1_18_01
  ;;
  s26-e9) 
     basequal=e9
     squal=s26
     basever=v4_9_3
     bartver=v1_17_05
     oldver=v1_17_04
     ifver=v1_14_04
  ;;
  s28-e9) 
     basequal=e9
     squal=s28
     basever=v4_9_3
     bartver=v1_17_06
     oldver=v1_17_05
     ifver=v1_14_06
  ;;
  s30-e9) 
     basequal=e9
     squal=s30
     basever=v4_9_3
     bartver=v1_17_07
     oldver=v1_17_06
     ifver=v1_14_07
  ;;
  s36-e10) 
     basequal=e10
     squal=s36
     bartver=v2_00_03
     basever=v4_9_3a
     canver=v1_03_03
     ifver=v1_8_11
     oldver=v2_00_03
  ;;
  s35-e10) 
     basequal=e10
     squal=s35
     bartver=v2_01_02
     basever=v4_9_3a
     canver=v1_04_02
     ifver=v1_8_11
     oldver=v2_01_02
  ;;
  s37-e10) 
     basequal=e10
     squal=s37
     bartver=v2_02_00
     basever=v4_9_3a
     canver=v1_04_03
     ifver=v1_8_11
     oldver=v2_01_02
  ;;
  s38-e10) 
     basequal=e10
     squal=s38
     artver=v2_02_01
     basever=v4_9_3a
     canver=v1_04_04
     ifver=v1_8_11
     oldver=v2_01_02
  ;;
  s39-e10) 
     basequal=e10
     squal=s39
     artver=v2_02_02
     basever=v4_9_3a
     canver=v1_04_05
     ifver=v1_8_11
     oldver=v2_02_01
  ;;
  s41-e10) 
     basequal=e10
     squal=s41
     bartver=v2_03_00
     basever=v4_9_3a
     canver=v1_04_06
     ifver=v1_8_11
     oldver=v2_03_00
  ;;
  s42-e10) 
     basequal=e10
     squal=s42
     bartver=v2_04_00
     basever=v4_9_3a
     canver=v1_05_00
     ifver=v1_8_11
     oldver=v2_03_00
  ;;
  e10) 
     basequal=e10
     squal=s42
     bartver=v2_04_00a
     basever=v4_9_3a
     canver=v1_05_00a
     ifver=v1_8_11
     oldver=v2_04_00
     build_us=false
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

echo "building the mu distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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

# create directories so artifact copy does not fail on early exit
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

set -x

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
./pullProducts ${blddir} source mubase-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of mubase-${version} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source mu-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of mu-${version} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
./pullProducts ${blddir} ${flvr} build_base-${basever} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} artbase-${bartver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} art-${bartver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} canvas_base-${canver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} ifdh-${ifver} ${squal}-${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} mubase-${oldver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} mu-${oldver} ${squal}-${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} mubase-${version} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} mu-${version} ${squal}-${basequal} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${basequal} ${blddir} ${build_type} mubase-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} mu-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
if [[ "${build_us}" == "true" ]]; then
  if [ "${flvr}" != "d13" ]
  then
  ./buildFW -t -b ${basequal} -l us ${blddir} ${build_type} mubase-${version} || \
   { mv ${blddir}/*.log  $WORKSPACE/copyBack/
     exit 1 
   }
  ./buildFW -t -b ${basequal} -s ${squal} -l us ${blddir} ${build_type} mu-${version} || \
   { mv ${blddir}/*.log  $WORKSPACE/copyBack/
     exit 1 
   }
  fi
fi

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
