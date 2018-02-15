#!/bin/bash

# build both debug and prof for a set of qualifiers

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       env WORSPACE=<workspace> CLVER=<clhep version> $(basename ${0}) 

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
version=${CLVER}
##quals="${QUAL}"
##build_type=${BUILDTYPE}

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

# create copyBack so artifact copy does not fail on early exit
rm -rf $WORKSPACE/copyBack 
mkdir -p $WORKSPACE/copyBack || exit 1

# check XCode
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
fi

echo "building clhep ${version} ${basequal}:${build_type}"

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
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/clhep/${version}/clhep-${dotver}-source.tar.bz2 || exit 1
tar xf clhep-${dotver}-source.tar.bz2 || exit 1
cd ${blddir}/clhep/${version} || exit 1

for qual_set in e14 e15 e17 c2
do
  for build_type in prof debug
  do
    ./build_clhep.sh ${blddir} ${qual_set} ${build_type} tar >& log.${qual_set}.${build_type} || exit 1 
  done
done

echo
echo "move tarball"
echo
mv ${blddir}/clhep-${dotver}*.bz2  $WORKSPACE/copyBack/

exit 0
