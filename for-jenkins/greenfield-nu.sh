#!/bin/bash

# complete build of the art and nu distribution stacks
# This build is for purposes of testing and just does the prof build.

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

working_dir=${WORKSPACE}
version=${NUVER}
qual_set="${QUAL}"
build_type=prof

case ${qual_set} in
  s8-e7) 
     basequal=e7
     squal=s8
     artver=v1_13_02
     gccver=v4_9_2
     ifver=v1_09_00
  ;;
  s11-e7) 
     basequal=e7
     squal=s11
     artver=v1_14_02
     gccver=v4_9_2
     ifver=v1_10_01
  ;;
  *)
    echo "unexpected qualifier set ${qual_set}"
    echo "supporting s8-e7 and s11-e7"
    exit 1
esac

case ${build_type} in
  debug) ;;
  prof) ;;
  *)
    echo "ERROR: build type must be debug or prof"
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the nu distribution for ${version} ${dotver} ${qual_set} ${build_type}"

${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh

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

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${blddir} source art-${artver} || \
      { cat 1>&2 <<EOF
ERROR: pull of art-${artver} source failed
EOF
        exit 1
      }
./pullProducts ${blddir} source nu-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of nu-${version} source failed
EOF
        exit 1
      }
# copy root v6
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/packages/root/v6_02_10/root-6.02.10-source.tar.bz2 || exit 1
tar xf root-6.02.10-source.tar.bz2
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1

echo
echo "begin art build"
echo
./buildFW -t -b ${basequal} ${blddir} ${build_type} art-${artver} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   ${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh
   exit 1 
 }

echo
echo "begin nu build"
echo
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} nu-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   ${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh
   exit 1 
 }

echo
echo "begin root v6 build"
echo
cd ${blddir}/root/v6_02_10 || exit 1
./build_root.sh ${blddir} e7 prof tar >& log.e7.prof 
./build_root.sh ${blddir} e7:nu prof tar >& log.e7.nu.prof 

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
