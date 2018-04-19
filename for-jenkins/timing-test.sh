#!/bin/bash

# timing test
# 1. run checkPrerequisites
# 2. build clhep using the native compiler if possible 
# 3. build clhep using gcc from cvmfs
# 4. build clhep using clang from cvmfs

build_native() {
  if [ -d ${workingdir}/native ]; then rm -rf ${workingdir}/native; fi
  mkdir -p ${workingdir}/native || exit 1
  cd ${workingdir}/native || exit 1
  cmake -DCMAKE_INSTALL_PREFIX=${workingdir}/products \
	-DCMAKE_BUILD_TYPE=MinSizeRel \
	${workingdir}/${pkgdotver}/CLHEP
  (( $? == 0 )) || exit 1
  time make || exit 1
  time make test || exit 1
}

build_gcc() {
  if [ -d ${workingdir}/gcc ]; then rm -rf ${workingdir}/gcc; fi
  mkdir -p ${workingdir}/gcc || exit 1
  cd ${workingdir}/gcc || exit 1
  setup gcc v6_4_0
  env CC=gcc CXX=g++ FC=gfortran \
    cmake -DCMAKE_INSTALL_PREFIX=${workingdir}/products \
	  -DCMAKE_BUILD_TYPE=MinSizeRel \
	  -DCLHEP_BUILD_CXXSTD="-std=c++14" \
	  ${workingdir}/${pkgdotver}/CLHEP
  (( $? == 0 )) || exit 1
  time make || exit 1
  time make test || exit 1
}

build_clang() {
  if [ -d ${workingdir}/clang ]; then rm -rf ${workingdir}/clang; fi
  mkdir -p ${workingdir}/clang || exit 1
  cd ${workingdir}/clang || exit 1
  setup clang v5_0_1
  env CC=clang CXX=clang++ FC=gfortran \
    cmake -DCMAKE_INSTALL_PREFIX=${workingdir}/products \
	  -DCMAKE_BUILD_TYPE=MinSizeRel \
	  -DCLHEP_BUILD_CXXSTD="-std=c++17" \
	  ${workingdir}/${pkgdotver}/CLHEP
  (( $? == 0 )) || exit 1
  time make || exit 1
  time make test || exit 1
}

## --- processing begins here

product_dir=${1}

if [ -z ${WORKSPACE} ]; then
workingdir=`pwd`
else
workingdir=${WORKSPACE}
fi
echo "working in ${workingdir}"

# create copyBack so artifact copy does not fail on early exit
##rm -rf ${workingdir}/copyBack 
##mkdir -p ${workingdir}/copyBack || exit 1
if [ ! -d ${workingdir}/copyBack ]; then mkdir -p ${workingdir}/copyBack; fi

if [ -z ${product_dir} ]; then
  if [ -e /cvmfs/larsoft.opensciencegrid.org/products/setup ]; then
    source /cvmfs/larsoft.opensciencegrid.org/products/setup
  elif [ -e /grid/fermiapp/products/larsoft/setup ]; then
    source /grid/fermiapp/products/larsoft/setup
  else 
    echo "ERROR: cannot find a product directory"
    exit 1
  fi
else
  if [ -e ${product_dir}/setup ]; then
    source ${product_dir}/setup
  else 
    echo "ERROR: cannot find a product directory"
    exit 1
  fi
fi
echo "products are in ${PRODUCTS}"
echo

cd ${workingdir}

curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/checkPrerequisites || exit 1
chmod +x checkPrerequisites
./checkPrerequisites >& ${workingdir}/copyBack/`hostname`.check

if [[ `uname -s` == Darwin ]]; then
  system_profiler >& ${workingdir}/copyBack/`hostname`.profile
fi

package=clhep
origpkgver=v2_4_0_4
pkgver=${origpkgver}
pkgdotver=`echo ${origpkgver} | sed -e 's/_/./g' | sed -e 's/^v//'`
sourceurl=http://proj-clhep.web.cern.ch/proj-clhep/DISTRIBUTION/tarFiles/clhep-${pkgdotver}.tgz

curl --fail --silent --location --insecure -O ${sourceurl} || exit 1
tar xf clhep-${pkgdotver}.tgz || exit 1

setup cetpkgsupport
subdir=`get-directory-name subdir`
setup cmake v3_10_1
which cmake
echo
echo "building for ${subdir}"
echo

if [[ ${subdir} == "slf6.x86_64" ]]; then
 build_gcc
 build_clang
elif [[ ${subdir} == "slf7.x86_64" ]]; then
 build_native
 build_gcc
 build_clang
elif [[ ${subdir} == "d17.x86_64" ]]; then
 build_native
 build_clang
elif [[ ${subdir} == "d16.x86_64" ]]; then
 build_native
 build_gcc
 build_clang
elif [[ ${subdir} == "d15.x86_64" ]]; then
 build_native
 build_gcc
else
  echo "ERROR: unrecognized platform ${subdir}"
  exit 1
fi

exit 0

