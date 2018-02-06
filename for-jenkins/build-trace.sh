#!/bin/bash

# build python and sqlite

working_dir=${WORKSPACE}
#version=v3_12_00
version=${TVER}

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  exit 1
fi
if [ -z ${version} ]
then
  echo "ERROR: the python version is undefined"
  exit 1
fi


# create copyBack so artifact copy does not fail on early exit
rm -rf $WORKSPACE/copyBack 
mkdir -p $WORKSPACE/copyBack || exit 1

# check XCode
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building trace ${version} "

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

srcdir=${working_dir}/source
blddir=${working_dir}/build
# start with clean directories
rm -rf ${blddir}
rm -rf ${srcdir}
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW || exit 1
chmod +x buildFW

cd ${blddir} || exit 1
echo
echo "writing build config"
echo
cfgfile=trace-cfg-${dotver}
echo "# trace and friends" > ${cfgfile}
echo "check_ups v6_0_7" >> ${cfgfile}
echo "do_build cmake v3_9_2" >> ${cfgfile}
echo "(( \${darwin:-0} )) && { do_build getopt v1_1_6; }" >> ${cfgfile}
echo "# Git (optional)." >> ${cfgfile}                                         
echo "(( \${build_git:-0} )) && do_build git v2_14_1" >> ${cfgfile}                 
echo "build_noarch gitflow v1_11_0" >> ${cfgfile}                            
echo "ensure_cetpkgsupport v1_13_00" >> ${cfgfile}
echo "ensure_cetbuildtools v5_14_04" >> ${cfgfile}
echo "ensure_cetbuildtools v6_01_00" >> ${cfgfile}
echo "build_cet -p trace-git TRACE ${version} -nq-" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo
set -x
./buildFW -t -b e14 ${blddir} prof trace-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
set +x

echo
echo "move files"
echo
mv ${blddir}/T*.bz2  $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
