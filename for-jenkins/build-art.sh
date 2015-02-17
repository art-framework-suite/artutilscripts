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

#working_dir=/data/build/artdev-${dotver}/${qualdir}/${build_type}
working_dir=${WORKSPACE}
version=${ARTVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

case ${qual_set} in
  e5) gccver=v4_8_2 ;;
  e6) gccver=v4_9_1 ;;
  e7) gccver=v4_9_2 ;;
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

srcdir=${working_dir}/source
mkdir -p ${srcdir} || exit 1
# start with a clean build directory
blddir=${working_dir}/build
rm -rf ${blddir}
mkdir -p ${blddir} || exit 1
mkdir -p $WORKSPACE/copyBack || exit 1

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${blddir} source art-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of art-${version} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
./pullProducts ${blddir} ${flvr} build_base-${gccver} ${qual_set} ${build_type} 
./pullProducts ${blddir} ${flvr} artbase-${version} ${qual_set} ${build_type} 
./pullProducts ${blddir} ${flvr} art-${version} ${qual_set} ${build_type} 
echo
echo "begin build"
echo
ls -l tbb/v4_3_3/*/lib
./buildFW -t -b ${qual_set} ${blddir} ${build_type} art-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   ls -l ${blddir}/tbb/v4_3_3/*/lib
   source ${blddir}/setup 
   source ${blddir}/art/${version}/src/ups/setup_for_development ${qflag}
   cd ${blddir}/art/${version}/build*
   make VERBOSE=t
   exit 1 
 }

echo
echo "move files"
echo
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
mv ${blddir}/*.txt  $WORKSPACE/copyBack/
#mv ${blddir}/*.log  $WORKSPACE/copyBack/

exit 0
