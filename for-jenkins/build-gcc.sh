#!/bin/bash

# test build of gcc

# presume git is available on the slaves

working_dir=${WORKSPACE}
version=${GCCVER}

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  exit 1
fi
if [ -z ${version} ]
then
  echo "ERROR: the release version is undefined"
  exit 1
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building gcc for ${version} ${dotver}"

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

blddir=${working_dir}/build
copydir=${working_dir}/copyBack
# start with clean directories
rm -rf ${blddir}
rm -rf ${copydir} 
# now make the dfirectories
mkdir -p ${blddir} || exit 1
mkdir -p ${copydir} || exit 1

cd ${blddir} || exit 1
# pull the source and build of the base
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${blddir} source build_base-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${version} failed
EOF
        exit 1
      }
./pullProducts ${blddir} ${flvr} build_base-${version} e7 prof || \
      { cat 1>&2 <<EOF
ERROR: pull of ${flvr} build_base-${version} failed
EOF
        exit 1
      }
#
rm -rf ${blddir)/gcc*
# 
cd ${blddir} || exit 1
git clone ssh://p-build-framework@cdcvs.fnal.gov/cvs/projects/build-framework-gcc-ssi-build gcc-ssi-build || \
      { cat 1>&2 <<EOF
ERROR: failed to clone gcc-ssi-build
EOF
        exit 1
      }

${blddir}/gcc-ssi-build/bootstrap ${blddir} || \
      { cat 1>&2 <<EOF
ERROR: failed to bootstrap gcc
EOF
        exit 1
      }

echo
ls ${blddir}
echo 

echo
echo "begin build"
echo

set -x
cd ${blddir}/gcc/${version} || exit 1
./build_gcc ${builddir} tar >& log.build  || exit 1

mv gcc*.tar.bz2 ${copydir}/

exit 0
