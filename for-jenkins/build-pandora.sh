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

  qual_set         Supported qualifier sets: e6, e7, e6-nu, e7-nu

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
version=${PVER}
quals="${QUAL}"
build_type=${BUILDTYPE}

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
qual_set=`echo ${quals} | sed -e 's/-/:/g'`

case ${qual_set} in
  e6) 
    basequal=e6
    gccver=v4_9_1
    pull_dist=art-v1_13_01
    qualdir=e6
    product_dir=/cvmfs/mu2e.opensciencegrid.org/artexternals
    ;;
  e7) 
    basequal=e7
    gccver=v4_9_2
    pull_dist=art-v1_13_01
    qualdir=e7
    product_dir=/cvmfs/mu2e.opensciencegrid.org/artexternals
    ;;
  nu:e6) 
    basequal=e6
    gccver=v4_9_1
    pull_dist=nu-v1_09_01
    qualdir=s7-e6
    product_dir=/cvmfs/oasis.opensciencegrid.org/fermilab/products/larsoft
    ;;
  nu:e7) 
    basequal=e7
    gccver=v4_9_2
    pull_dist=nu-v1_09_01
    qualdir=s7-e7
    product_dir=/cvmfs/oasis.opensciencegrid.org/fermilab/products/larsoft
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

ls /cvmfs/fermilab.opensciencegrid.org/products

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

rm -rf $WORKSPACE/copyBack
mkdir -p $WORKSPACE/copyBack || exit 1

blddir=${working_dir}/build
mkdir -p ${blddir} || exit 1

echo
echo "begin build"
echo

source ${product_dir}/setup || exit 1

set -x
cd ${blddir} || exit 1
cp -pr  ${product_dir}/.upsfiles .
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/pandora/${version}/pandora-${dotver}-source.tar.bz2 || exit 1
tar xf pandora-${dotver}-source.tar.bz2 || exit 1
cd ${blddir}/pandora/${version} || exit 1
./build_pandora.sh ${blddir} ${qual_set} ${build_type} tar || exit 1 

echo
echo "move tarball"
echo
mv ${blddir}/pandora-${dotver}*${build_type}*.bz2  $WORKSPACE/copyBack/

exit 0
