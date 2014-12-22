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
  s6:e6) 
     basequal=e6
     squal=s6
     artver=v1_12_05
  ;;
  s5:e5) 
     basequal=e5
     squal=s5
     artver=v1_12_04
  ;;
  s5:e6) 
     basequal=e6
     squal=s5
     artver=v1_12_04
  ;;
  s4:e5) 
     basequal=e5
     squal=s4
     artver=v1_11_03
  ;;
  s4:e6) 
     basequal=e6
     squal=s4
     artver=v1_11_03
  ;;
  s3) 
     basequal=e5
     squal=s3
     artver=v1_10_00b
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

echo "building the novaddt distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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
./pullProducts ${blddir} source art-${artver} || \
      { cat 1>&2 <<EOF
ERROR: pull of art-${artver} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source novaddt-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of novaddt-${version} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
if [ "${squal}" = "s3" ]
then
  curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/projects/art/${artver}/pullProducts-${artver} || exit 1
  chmod +x pullProducts-${artver}
  # source code tarballs MUST be pulled first
  ./pullProducts-${artver} ${working_dir} source novaddt || exit 1
  # pulling binaries is allowed to fail
  ./pullProducts-${artver} ${working_dir} ${flvr} artdev ${basequal} ${build_type} 
else
# pulling binaries is allowed to fail
./pullProducts ${blddir} ${flvr} art-${artver} ${basequal} ${build_type} 
fi
./pullProducts ${blddir} ${flvr} novaddt-${version} ${squal}-${basequal} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} novaddt-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }

echo
echo "move files"
echo
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
mv ${blddir}/*.txt  $WORKSPACE/copyBack/
mv ${blddir}/*.log  $WORKSPACE/copyBack/

exit 0
