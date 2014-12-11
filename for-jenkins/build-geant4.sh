#!/bin/bash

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

#working_dir=/data/build/artdev-${dotver}/${qualdir}/${build_type}
working_dir=${WORKSPACE}
version=${GVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

case ${qual_set} in
  e5) gccver=v4_8_2 ;;
  e6) gccver=v4_9_1 ;;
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

echo "building the art base distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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
if [ ! -d ${working_dir} ]
then
 mkdir -p ${working_dir}
fi
cd ${working_dir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${working_dir} source build_base-${gccver} || \
      { cat 1>&2 <<EOF
ERROR: pull of art-${version} failed
EOF
        exit 1
      }
./pullProducts ${working_dir} source geant4-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of art-${version} failed
EOF
        exit 1
      }

# pulling binaries is allowed to fail
./pullProducts ${working_dir} ${flvr} build_base-${gccver} ${qual_set} ${build_type} 
./pullProducts ${working_dir} ${flvr} geant4-${version} ${qual_set} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${qual_set} ${working_dir} ${build_type} build_base-${gccver} || exit 1
./buildFW -t -b ${qual_set} ${working_dir} ${build_type} geant4-${version} || exit 1

echo
echo "move files"
echo
mkdir -p $WORKSPACE/copyBack
mv *.bz2  $WORKSPACE/copyBack/ || exit 1
mv *.txt  $WORKSPACE/copyBack/ || exit 1

exit 0
