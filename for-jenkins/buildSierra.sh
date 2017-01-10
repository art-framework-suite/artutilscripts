#!/bin/bash

# Test build for MacOS Sierra only 

working_dir=${WORKSPACE}
version=${SVER}
qual_set=${QUAL}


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

echo ""
echo "building for ${version} ${dotver}"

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


set -x

pullProducts="${WORKSPACE}/artutilscripts/tools/pullProducts"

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

case ${qual_set} in
  e10) basever=v4_9_3a ;;
  e12) basever=v6_2_0 ;;
  e14) basever=v6_3_0 ;;
  *)
    echo "ERROR: unrecognized qualifier ${qual_set}"
    exit 1
esac


cd ${blddir} || exit 1
# source code tarballs MUST be pulled first
${pullProducts} ${blddir} source build_base-${basever} || \
      { cat 1>&2 <<EOF
ERROR: pull of build_base-${version} failed
EOF
        exit 1
      }
"${pullProducts}" ${blddir} source canvas_product_stack-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of canvas_product_stack-${version} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

# check for unistd
echo
find /System -name unistd.h
find /usr -name unistd.h
echo

cd ${blddir} || exit 1
echo
echo "begin build"
echo
for build_type in prof debug; do
  ./buildFW -t -b ${qual_set} ${blddir} ${build_type} canvas_product_stack-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
   exit 1 
 }
done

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
