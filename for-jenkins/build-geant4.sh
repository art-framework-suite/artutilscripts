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

  qual_set         Supported qualifier sets: e5, e6, e7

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

case ${qual_set} in
  e5) 
    basequal=e5
    basever=v4_8_2
    oldver=${version}
    ;;
  e6) 
    basequal=e6
    basever=v4_9_1
    oldver=${version}
    ;;
  e7-c2205) 
    basequal=e7
    basever=v4_9_2a
    oldver=v4_9_6_p04a
    ;;
  e7) 
    basequal=e7
    basever=v4_9_2a
    oldver=${version}
    ;;
  e9) 
    basequal=e9
    basever=v4_9_3
    oldver=${version}
    ;;
  e10) 
    basequal=e10
    basever=v4_9_3a
    oldver=${version}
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
  basequal=${qual_set}
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if [[ ${basequal} == e9 ]] && [[ ${xver} < 7 ]] && [[ ${OSnum} > 13 ]]
  then
  echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
  exit 0
  fi
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the geant4 distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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

# create directories so artifact copy does not fail on early exit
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

set -x

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${blddir} source geant4-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of geant4-${version} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source geant4-${oldver} || \
      { cat 1>&2 <<EOF
ERROR: pull of geant4-${oldver} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# require gcc, etc.
./pullProducts ${blddir} ${flvr} build_base-${basever} ${basequal} ${build_type} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${basever} ${basequal} ${build_type} failed
EOF
        exit 1
      }
# pulling binaries is allowed to fail
./pullProducts ${blddir} ${flvr} geant4-${version} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} geant4-${oldver} ${basequal} ${build_type} 
echo
echo "begin build"
echo
if [ "${qual_set}" = "e7-c2205" ]
then
   ./buildFW -t -b ${basequal} -l c2205 ${blddir} ${build_type} geant4-${version} || \
  { mv ${blddir}/*.log  $WORKSPACE/copyBack/
    exit 1 
  }
else
   ./buildFW -t -b ${basequal} ${blddir} ${build_type} geant4-${version} || \
  { mv ${blddir}/*.log  $WORKSPACE/copyBack/
    exit 1 
  }
  if [ "${flvr}" != "d13" ]
  then
     ./buildFW -t -b ${basequal} -l us ${blddir} ${build_type} geant4-${version} || \
    { mv ${blddir}/*.log  $WORKSPACE/copyBack/
      exit 1 
    }
  fi
  if [ "${OS}" != "Darwin" ]
  then
     ./buildFW -t -b ${basequal} -l qt ${blddir} ${build_type} geant4-${version} || \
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
