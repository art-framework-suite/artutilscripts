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

  qual_set         Supported qualifier sets: e14, e14-nu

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

d14_ok=true
d16_ok=true
basequal=${qual_set}

case ${qual_set} in
  e10) basever=v4_9_3a 
       d16_ok=false
      ;;
  e10:nu) basever=v4_9_3a 
       d16_ok=false
      ;;
  e14) basever=v6_3_0 ;;
  e14:nu) basever=v6_3_0 ;;
  *)
    echo "ERROR: unrecognized qualifier ${qual_set}"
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

echo "building pandora ${version} ${basequal}:${build_type}"

# check to see which product directory we can use
ls /cvmfs/fermilab.opensciencegrid.org/products >& /dev/null
cvmfs_status=$?
ls /grid/fermiapp/products/larsoft >& /dev/null
grid_status=$?
if [[ ${cvmfs_status} == 0 ]]; then
  product_dir=/cvmfs/fermilab.opensciencegrid.org/products/larsoft
elif [[ ${grid_status} == 0 ]]; then
  product_dir=/grid/fermiapp/products/larsoft
else
  echo "ERROR: cannot find a product directory"
  exit 1
fi
echo "using ${product_dir}"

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

blddir=${working_dir}/build
# start with clean directories
rm -rf ${blddir}
# now make the dfirectories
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
