#!/bin/bash

# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack
# This script does not make a distribution manifesst
# It just builds ifdh_art -q nu:...

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]

Options:

  -h    This help.

EOF
}

working_dir=${WORKSPACE}
version=${VERSION}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

case ${qual_set} in
  s6:e6) 
     basequal=e6
     squal=s6
     artver=v1_12_05
     nuver=v1_07_01
  ;;
  s5:e5) 
     basequal=e5
     squal=s5
     artver=v1_12_04
     nuver=v1_07_00
  ;;
  s5:e6) 
     basequal=e6
     squal=s5
     artver=v1_12_04
     nuver=v1_07_00
  ;;
  *)
    echo "unexpected qualifier set ${qual_set}"
    usage
    exit 1
esac

case ${build_type} in
  debug) dop='-d';;
  prof) dop='-p';;
  *)
    echo "ERROR: build type must be debug or prof"
    usage
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the ifdh distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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
# we are just pulling this for ups
./pullProducts ${blddir} ${flvr} build_base-v4_9_1 ${basequal} ${build_type} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-v4_9_1 ${basequal} ${build_type} failed
EOF
        exit 1
      }
./pullProducts ${blddir} ${flvr} ifdh-${version} ${squal}-${basequal} ${build_type} || \
      { cat 1>&2 <<EOF
ERROR: pull of ifdh-${version} ${squal}-${basequal} ${build_type} failed
EOF
        exit 1
      }

source /grid/fermiapp/products/larsoft/setup
source ${blddir}/setup

set -x


mkdir -p ${blddir}/ifdh_art/${version}/src || exit 1
mkdir -p ${blddir}/ifdh_art/${version}/build/${flvr} || exit 1

cd ${blddir}/ifdh_art/${version}/src
curl --fail --silent --location --insecure \
 "http://cdcvs.fnal.gov/cgi-bin/git_archive.cgi/cvs/projects/ifdh-art/ifdh_art.git.${version}.tbz2" \
  > "ifdh_art.${version}.tbz2" || \
   { echo "ERROR: Unable to obtain source from Redmine for ifdh_art ${version}" 1>&2; exit 1; }

tar xf "ifdh_art.${version}.tbz2" || \
   { echo "ERROR: Unable to unpack source archive ${blddir}/ifdh_art/${version}/tar/ifdh_art.${version}.tbz2" 1>&2
     ( cd .. && rm -rf src )
     exit 1;
   }
rm -f ifdh_art.${version}.tbz2 || exit 1

set +x

cd ${blddir}/ifdh_art/${version}/build/${flvr} || exit 1
. ${blddir}/ifdh_art/${version}/src/ups/setup_for_development ${dop} ${qual_set}:nu || exit 1
set -x
buildtool -c -I ${blddir} -A -R || exit 1
#make package || exit 1
mv ifdh_art-${dotver}*.tar.bz2 $WORKSPACE/copyBack/  || exit 1
set +x

exit 0
