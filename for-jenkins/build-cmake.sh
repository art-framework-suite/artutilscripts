#!/bin/bash

# just build cmake

working_dir=${WORKSPACE}
version=${VERS}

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

echo "building cmake ${version} ${dotver}"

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

blddir=${working_dir}/build
copydir=${working_dir}/copyBack
# start with clean directories
rm -rf ${blddir}
rm -rf ${copydir} 
# now make the dfirectories
mkdir -p ${blddir} || exit 1
mkdir -p ${copydir} || exit 1

cd ${blddir} || exit 1
buildFW="${WORKSPACE}/artutilscripts/tools/buildFW"
echo
echo "writing build config"
echo
cfgfile=cmake-cfg-${dotver}
echo "# just cmake" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_7" >> ${cfgfile}
if [ "${flvr}" = "slf6" ]; then
echo "maybe_build_gcc" >> ${cfgfile}
fi
echo "do_build cmake ${version}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}
# now build
# qualifier and build_type are arbitrary
set -x
${buildFW} -t -b e15 ${blddir} prof cmake-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
set +x
echo
echo "move tarball"
echo
mv ${blddir}/cmake-${dotver}*.bz2  $WORKSPACE/copyBack/

exit 0
