#!/bin/bash

# build python and sqlite

working_dir=${WORKSPACE}
version=v5_0_1a
pqver=v9_5_5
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
       d16_ok=false
      ;;
  e14) basever=v6_3_0 ;;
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

echo "building pqxx ${version} ${basequal}:${pyqual}"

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
cfgfile=pqxx-cfg-${dotver}
echo "# pqxx and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v5_2_0" >> ${cfgfile}
echo "do_build cmake v3_7_1" >> ${cfgfile}
echo "do_build gcc ${basever}" >> ${cfgfile}
echo "do_build sqlite ${sqver}" >> ${cfgfile}
echo "do_build python ${pyver}" >> ${cfgfile}
echo "do_build postgresql ${pqver} ${pyqual}" >> ${cfgfile}
echo "do_build pqxx ${version} \${basequal}:${pyqual}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo
set -x
./buildFW -t -b ${qual_set} -l ${pyqual} ${blddir} ${build_type} pqxx-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
set +x

echo
echo "move files"
echo
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
mv ${blddir}/*.txt  $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
