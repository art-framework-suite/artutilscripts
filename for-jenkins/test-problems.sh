#!/bin/bash

working_dir=$WORKSPACE

echo "default workspace is $WORKSPACE"
echo ""


# edit as needed to debug specific problems

echo "incoming variables:"
printenv
echo

# try building tbb 

working_dir=${WORKSPACE}
build_type=${BUILDTYPE}

source /grid/fermiapp/products/uboone/setup_uboone.sh || exit 1
source /grid/fermiapp/products/dune/setup_dune.sh || exit 1

export PRODUCTS=/Users/macdev/workspace/lar_ci_test/label_exp/OSX-10.10/label_exp2/swarm/localProducts_larsoft_lar_ci_e10_prof:/grid/fermiapp/products/dune:/grid/fermiapp/products/larsoft:/grid/fermiapp/products/common/db:/grid/fermiapp/products/lariat:/grid/fermiapp/products/argoneut:/grid/fermiapp/products/uboone:/cvmfs/uboone.opensciencegrid.org/products


echo
echo $PRODUCTS
echo
ups list -aK+ larbatch v01_26_02
ups verify -a larbatch v01_26_02
ups depend larbatch v01_26_02
echo
ups list -aK+ larbatch v01_26_03
ups verify -a larbatch v01_26_03
ups depend larbatch v01_26_03
echo
setup -B larbatch v01_26_03
ups active


exit 0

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

set -x

blddir=${working_dir}/build
# start with clean directories
rm -rf ${blddir}
rm -rf $WORKSPACE/copyBack 
# now make the dfirectories
mkdir -p ${blddir} || exit 1
mkdir -p $WORKSPACE/copyBack || exit 1


cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${blddir} source art-${artver} || \
      { cat 1>&2 <<EOF
ERROR: pull of art-${artver} failed
EOF
        exit 1
      }
# pull gcc
./pullProducts ${blddir} ${flvr}  build_base-v4_9_1 e6 ${build_type} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-v4_9_1  failed
EOF
        exit 1
      }


# build tbb
source ${blddir}/setup || exit 1
cd ${blddir}/tbb/${version} || exit 1
./build_tbb.sh ${blddir} e6  ${build_type} tar || exit 1

cp -p ${blddir}/tbb*bz2 $WORKSPACE/copyBack/

exit 0
