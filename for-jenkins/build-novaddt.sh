#!/bin/bash

# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]

Options:

  -h    This help.

EOF
}

working_dir=${WORKSPACE}
version=${ARTVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

case ${qual_set} in
  s7:e7) 
     basequal=e7
     squal=s7
     artver=v1_13_01
     gccver=v4_9_2
     oldver=v1_04_10
  ;;
  s7:e6) 
     basequal=e6
     squal=s7
     artver=v1_13_01
     gccver=v4_9_1
     oldver=v1_04_10
  ;;
  s6:e6) 
     basequal=e6
     squal=s6
     artver=v1_12_05
     gccver=v4_9_1
     oldver=v1_04_08
  ;;
  s5:e6) 
     basequal=e6
     squal=s5
     artver=v1_12_04
     gccver=v4_9_1
     oldver=v1_04_07
  ;;
  s8:e6)
     basequal=e6
     squal=s8
     artver=v1_13_02
     gccver=v4_9_1
     oldver=v1_04_11
  ;;
  s8:e7) 
     basequal=e7
     squal=s8
     artver=v1_13_02
     gccver=v4_9_2
     oldver=v1_04_11
  ;;
  s10:e6) 
     basequal=e6
     squal=s10
     artver=v1_14_01
     gccver=v4_9_1
     oldver=v1_04_12
  ;;
  s10:e7) 
     basequal=e7
     squal=s10
     artver=v1_14_01
     gccver=v4_9_2
     oldver=v1_04_12
  ;;
  s7-e6) 
     basequal=e6
     squal=s7
     artver=v1_13_01
     gccver=v4_9_1
     oldver=v1_04_10
  ;;
  s7-e7) 
     basequal=e7
     squal=s7
     artver=v1_13_01
     gccver=v4_9_2
     oldver=v1_04_10
  ;;
  s8-e6) 
     basequal=e6
     squal=s8
     artver=v1_13_02
     gccver=v4_9_1
     oldver=v1_04_11
  ;;
  s8-e7) 
     basequal=e7
     squal=s8
     artver=v1_13_02
     gccver=v4_9_2
     oldver=v1_04_11
  ;;
  s10-e6) 
     basequal=e6
     squal=s10
     artver=v1_14_01
     gccver=v4_9_1
     oldver=v1_04_12
  ;;
  s10-e7) 
     basequal=e7
     squal=s10
     artver=v1_14_01
     gccver=v4_9_2
     oldver=v1_04_12
  ;;
  s11-e6) 
     basequal=e6
     squal=s11
     artver=v1_14_02
     gccver=v4_9_1
     oldver=v1_04_13
  ;;
  s11-e7) 
     basequal=e7
     squal=s11
     artver=v1_14_02
     gccver=v4_9_2
     oldver=v1_04_13
  ;;
  *)
    echo "unexpected qualifier set ${qual_set}"
    usage
    exit 1
esac

case ${build_type} in
  debug) ;;
  prof) ;;
  *)
    echo "ERROR: build type must be debug or prof"
    usage
    exit 1
esac


# only allow Yosemite (d14) build with e7
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  if [[ ${OSnum} > 13 ]] && [[ ${basequal} != e7 ]]
  then
  echo "${basequal} build not supported on `uname -s`${OSnum}"
  exit 0
  fi
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the novaddt distribution for ${version} ${dotver} ${qual_set} ${build_type}"

${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh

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

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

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
./pullProducts -p ${blddir} source novaddt-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of novaddt-${version} failed
EOF
        exit 1
      }
./pullProducts -p ${blddir} source build_base-${gccver} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${gccver} failed
EOF
        exit 1
      }
./pullProducts -p ${blddir} source art-${artver} || \
      { cat 1>&2 <<EOF
ERROR: pull of art-${artver} failed
EOF
        exit 1
      }
./pullProducts -p ${blddir} source novaddt-${oldver} || \
      { cat 1>&2 <<EOF
ERROR: pull of novaddt-${oldver} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
./pullProducts -p ${blddir} ${flvr} build_base-${gccver} ${basequal} ${build_type} 
./pullProducts -p ${blddir} ${flvr} art-${artver} ${basequal} ${build_type} 
./pullProducts -p ${blddir} ${flvr} novaddt-${oldver} ${squal}-${basequal} ${build_type} 
./pullProducts -p ${blddir} ${flvr} novaddt-${version} ${squal}-${basequal} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} art-${artver} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} novaddt-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }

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

${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh

exit 0
