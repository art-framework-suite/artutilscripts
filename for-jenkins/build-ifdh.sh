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
version=${VERSION}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

case ${qual_set} in
  s25-e9) 
     basequal=e9
     squal=s25
     artver=v1_18_02
     basever=v4_9_3
  ;;
  s24-e9) 
     basequal=e9
     squal=s24
     artver=v1_17_04
     basever=v4_9_3
  ;;
  s23-e9) 
     basequal=e9
     squal=s23
     artver=v1_18_01
     basever=v4_9_3
  ;;
  s22-e9) 
     basequal=e9
     squal=s22
     artver=v1_18_00
     basever=v4_9_3
  ;;
  s21-e9) 
     basequal=e9
     squal=s21
     artver=v1_17_03
     basever=v4_9_3
  ;;
  s20-e9) 
     basequal=e9
     squal=s20
     artver=v1_17_02
     basever=v4_9_3
  ;;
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
  s11-e6) 
     basequal=e6
     squal=s11
     artver=v1_14_02
     basever=v4_9_2a
  ;;
  s7-e7) 
     basequal=e7
     squal=s7
     artver=v1_13_01
     basever=v4_9_2a
  ;;
  s4-e6) 
     basequal=e6
     squal=s4
     artver=v1_11_02
     basever=v4_9_1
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
./pullProducts ${blddir} source art-${artver} || \
      { cat 1>&2 <<EOF
ERROR: pull of art-${artver} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source ifdh-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of ifdh-${version} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
./pullProducts ${blddir} ${flvr} build_base-${basever} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} art-${artver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} ifdh-${version} ${squal}-${basequal} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} ifdh-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }

set +x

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
