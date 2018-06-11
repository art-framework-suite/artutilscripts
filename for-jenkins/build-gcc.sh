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

blddir=${working_dir}/build
copydir=${working_dir}/copyBack
# start with clean directories
rm -rf ${blddir}
rm -rf ${copydir} 
# now make the dfirectories
mkdir -p ${blddir} || exit 1
mkdir -p ${copydir} || exit 1

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW || exit 1
chmod +x buildFW

echo
echo "writing build config"
echo
cfgfile=gcc-cfg-${dotver}
echo "# clhep and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_7" >> ${cfgfile}
##echo "do_build cmake v3_10_1" >> ${cfgfile}
echo "do_build gcc ${version}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}
#
qual_set=e17
build_type=prof
set -x
./buildFW -t -b ${qual_set} ${blddir} ${build_type} gcc-${version} || \
 { mv ${blddir}/*.log  ${copydir}/
   exit 1 
 }
set +x

##set -x
##cd ${blddir}/gcc/${version} || exit 1
##./build_gcc.sh ${blddir} tar >& log.build  || exit 1

mv ${blddir}/gcc*.tar.bz2 ${copydir}/

exit 0
