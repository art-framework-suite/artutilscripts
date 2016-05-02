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
  s18-e9) 
     basequal=e9
     squal=s18
     artver=v1_16_02
     basever=v4_9_3
  ;;
  s15-e7) 
     basequal=e7
     squal=s15
     artver=v1_15_02
     basever=v4_9_2a
  ;;
  s14-e7) 
     basequal=e7
     squal=s14
     artver=v1_15_01
     basever=v4_9_2a
  ;;
  s13-e7) 
     basequal=e7
     squal=s13
     artver=v1_15_00
     basever=v4_9_2a
  ;;
  s12-e7) 
     basequal=e7
     squal=s12
     artver=v1_14_03
     basever=v4_9_2a
  ;;
  s11-e7) 
     basequal=e7
     squal=s11
     artver=v1_14_02
     basever=v4_9_2a
  ;;
  s7-e7) 
     basequal=e7
     squal=s7
     artver=v1_13_01
     basever=v4_9_2a
     nuver=v1_09_01
  ;;
  s6-e6) 
     basequal=e6
     squal=s6
     artver=v1_12_05
     basever=v4_9_1
     nuver=v1_07_01
  ;;
  s6-e6) 
     basequal=e6
     squal=s6
     artver=v1_12_05
     basever=v4_9_1
     nuver=v1_07_01
  ;;
  s5-e6) 
     basequal=e6
     squal=s5
     artver=v1_12_04
     basever=v4_9_1
     nuver=v1_07_00
  ;;
  s4-e6) 
     basequal=e6
     squal=s4
     artver=v1_11_02
     basever=v4_9_1
     nuver=v1_05_01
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
  # check XCode version
  xcodebuild -version
  xcode-select -v
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "build flavor is ${flvr}"
echo ""

qualdir=${qual_set}

set -x

srcdir=${working_dir}/source
blddir=${working_dir}/build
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
./pullProducts ${blddir} source build_base-${basever} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${basever} source failed
EOF
        exit 1
      }
./pullProducts ${blddir} source nu-${nuver} || \
      { cat 1>&2 <<EOF
ERROR: pull of nu-${nuver} source  failed
EOF
        exit 1
      }
./pullProducts ${blddir} source ifdh-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of ifdh-${version} source  failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
./pullProducts ${blddir} ${flvr} build_base-${basever} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nu-${nuver} ${squal}-${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} ifdh-${version} ${squal}-${basequal} ${build_type} 


echo
echo "begin build"
echo
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} ifdh-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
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
. ${blddir}/ifdh_art/${version}/src/ups/setup_for_development ${dop} ${squal}:nu:${basequal} || exit 1
set -x
buildtool -c -I ${blddir} -A -R || exit 1
#make package || exit 1
mv ifdh_art-${dotver}*.tar.bz2 $WORKSPACE/copyBack/  || exit 1
set +x

exit 0
