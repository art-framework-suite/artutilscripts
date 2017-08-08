#!/bin/bash

# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

# build the toyExperiment product
# build both the nu and vanilla distributions

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]

Options:

  -h    This help.

Environmental Variables:

  WORKSPACE
  TOYVER
  QUAL
  BUILDTYPE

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
version=${TOYVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

d14_ok=true
d16_ok=true

case ${qual_set} in
  s30-e9) 
     basequal=e9
     squal=s30
     gccver=v4_9_2
     artver=v1_17_07
     nuver=v1_24_05
     d16_ok=false
  ;;
  s14-e7) 
     basequal=e7
     squal=s14
     gccver=v4_9_3
     artver=v1_15_01
     nuver=v1_14_01
     d16_ok=false
  ;;
  s13-e7) 
     basequal=e7
     squal=s13
     gccver=v4_9_2
     artver=v1_15_00
     nuver=v1_14_00
     d16_ok=false
  ;;
  s12-e7) 
     basequal=e7
     squal=s12
     gccver=v4_9_2
     artver=v1_14_03
     nuver=v1_13_01
     d16_ok=false
  ;;
  s11-e7) 
     basequal=e7
     squal=s11
     gccver=v4_9_2
     artver=v1_14_02
     nuver=v1_11_01
     d16_ok=false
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

# create copyBack so artifact copy does not fail on early exit
rm -rf $WORKSPACE/copyBack 
mkdir -p $WORKSPACE/copyBack || exit 1

# check XCode
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if [[ ${basequal} == e9 ]] && [[ ${xver} < 7 ]] && [[ ${OSnum} > 13 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  elif [[ ${basequal} == e1[04] ]] && [[ ${xver} < 7 ]] && [[ ${OSnum} > 13 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
  if [[ ${d16_ok} == false ]] && [[ ${OSnum} > 15 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the toyExperiment distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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

# create directories
blddir=${working_dir}/build
srcdir=${working_dir}/source
# start with clean directories
rm -rf ${blddir}
rm -rf ${srcdir}
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1

set -x

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW_classic || exit 1
chmod +x buildFW_classic
# source code tarballs MUST be pulled first
./pullProducts ${blddir} source art-${artver} || \
      { cat 1>&2 <<EOF
ERROR: pull of art-${artver} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source nu-${nuver} || \
      { cat 1>&2 <<EOF
ERROR: pull of nu-${nuver} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source toyExperiment-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of toyExperiment-${version} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

# old style - pull binary builds
./pullProducts ${blddir} ${flvr} build_base-${gccver} ${basequal} ${build_type}
./pullProducts ${blddir} ${flvr} art-${artver} ${basequal} ${build_type}
./pullProducts ${blddir} ${flvr} nu-${nuver} ${squal}-${basequal} ${build_type}
./pullProducts ${blddir} ${flvr} toyExperiment-${version} ${squal}-${basequal} ${build_type}
./pullProducts ${blddir} ${flvr} toyExperiment-${version} ${squal}-nu-${basequal} ${build_type}

cd ${blddir} || exit 1
echo
echo "begin build"
echo
./buildFW_classic -t -b ${basequal} -s ${squal} ${blddir} ${build_type} toyExperiment-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
./buildFW_classic -t -b ${basequal} -s ${squal} -l nu ${blddir} ${build_type} toyExperiment-${version} || \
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

exit 0
