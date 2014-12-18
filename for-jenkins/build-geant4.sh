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

  qual_set         Supported qualifier sets: e5, e6, e6:qt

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

geant4_build_label=""
case ${qual_set} in
  e5) 
    basequal=e5
    gccver=v4_8_2
    ;;
  e6) 
    basequal=e6
    gccver=v4_9_1
    ;;
  e6:qt)
    basequal=e6
    geant4_build_label="-l qt"
    gccver=v4_9_1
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

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the geant4 distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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

rm -rf $WORKSPACE/copyBack
mkdir -p $WORKSPACE/copyBack || exit 1

if [ "${qual_set}" = "e6:qt" ] && [ "${flvr}" = "slf6" ]
then
  echo "The QT build is supported for ${flvr}"
  echo
elif [ "${qual_set}" = "e6:qt" ]
then
  echo "The QT build is NOT supported for ${flvr}"
  echo "The QT build is NOT supported for ${flvr}" > $WORKSPACE/copyBack/unsupported_build_request
  echo
  exit 0
else
  echo "building without QT for ${flvr}"
  echo
fi

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

set -x

blddir=${working_dir}/build
srcdir=${working_dir}/source
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1


cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${blddir} source build_base-${gccver} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${version} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source geant4-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of geant4-${version} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
./pullProducts ${blddir} ${flvr} build_base-${gccver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} geant4-${version} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} geant4-${version} ${qualdir} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${basequal} ${blddir} ${build_type} build_base-${gccver} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
./buildFW -t -b ${basequal} ${geant4_build_label} ${blddir} ${build_type} geant4-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }

echo
echo "move files"
echo
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
mv ${blddir}/*.txt  $WORKSPACE/copyBack/
mv ${blddir}/*.log  $WORKSPACE/copyBack/

exit 0
