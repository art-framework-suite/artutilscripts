#!/bin/bash

# build ifdhc for testing purposes

working_dir=${WORKSPACE}
version=${IVER}
pyver=${PYVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  exit 1
fi
if [ -z ${pyver} ]
then
  echo "ERROR: the python version is undefined"
  exit 1
fi

case ${pyver} in
 v2_7_11 ) sqver=v3_12_02_00 ;;
 v2_7_13b ) sqver=v3_16_02_00a ;;
 v2_7_13c ) sqver=v3_17_00_00 ;;
 v2_7_13d ) sqver=v3_16_02_00a ;;
 v2_7_14 ) sqver=v3_20_01_00 ;;
 v2_7_14b ) sqver=v3_20_01_00 ;;
 v3_5_3 ) sqver=v3_16_02_00a ;;
 * )
    echo "ERROR: unrecognized python version ${pyver}"
    exit 1
esac

d14_ok=true
d16_ok=true
basequal=${qual_set}

case ${qual_set} in
  e10) basever=v4_9_3a 
       compiler=gcc
       d16_ok=false
      ;;
  e14) compiler=gcc; basever=v6_3_0 ;;
  e15) compiler=gcc; basever=v6_4_0 ;;
  c2) compiler=clang; basever=v5_0_1 ;;
  *)
    echo "ERROR: unrecognized qualifier ${qual_set}"
    exit 1
esac

case ${build_type} in
  debug) qflag="-d" ;;
  prof) qflag="-p" ;;
  *)
    echo "ERROR: unrecognized build type ${build_type}"
    exit 1
esac

# create copyBack so artifact copy does not fail on early exit
rm -rf $WORKSPACE/copyBack 
mkdir -p $WORKSPACE/copyBack || exit 1

# check XCode
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if [[ ${basequal} == e9 ]] && [[ ${xver} < 7 ]] && [[ ${OSnum} > 13 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  elif [[ ${basequal} == e1[04] ]] && [[ ${xver} < 7 ]] && [[ ${OSnum} > 13 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  elif [[ ${basequal} == e1[045] ]] && [[ ${OSnum} > 16 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
  if [[ ${d16_ok} == false ]] && [[ ${OSnum} > 15 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
pyqual=`echo ${pyver} | sed -e 's/_//g' | sed -e 's/^v/p/'`

echo "building ifdhc ${version} ${basequal}:${pyqual}"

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

pullPackage="${WORKSPACE}/artutilscripts/tools/pullPackage"
pullProducts="${WORKSPACE}/artutilscripts/tools/pullProducts"
buildFW="${WORKSPACE}/artutilscripts/tools/buildFW"

cd ${blddir} || exit 1
echo
echo "writing build config"
echo
cfgfile=ifdhc-cfg-${dotver}
echo "# ifdhc and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_7" >> ${cfgfile}
echo "do_build cmake v3_10_1" >> ${cfgfile}
echo "do_build ${compiler} ${basever}" >> ${cfgfile}
echo "do_build sqlite ${sqver}" >> ${cfgfile}
echo "do_build python ${pyver}" >> ${cfgfile}
echo "do_build libwda v2_24_0" >> ${cfgfile}
echo "do_build ifdhc ${version} \${basequal}:${pyqual}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo
set -x
${buildFW} -t -b ${qual_set} ${blddir} ${build_type} ifdhc-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
set +x

echo
echo "move files"
echo
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
