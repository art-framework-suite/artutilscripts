#!/bin/bash

# Build a single product

working_dir=${WORKSPACE}
product=${PROD}
version=${PVER}
qual_set="${QUAL}"
##build_type=${BUILDTYPE}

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

d14_ok=true
d16_ok=true

case ${qual_set} in
  e7)
    basever=v4_9_2a
    d16_ok=false
    ;;
  e9)
    basever=v4_9_3
    d16_ok=false
    ;;
  e10) 
    basever=v4_9_3a
    d16_ok=false
    ;;
  e12) 
    basever=v6_2_0
    d16_ok=false
    ;;
  e14) basever=v6_3_0 ;;
  e15) basever=v6_4_0 ;;
  e19) basever=v8_2_0 ;;
  e20) basever=v9_3_0 ;;
  e26) basever=v12_1_0 ;;
  e28) basever=v13_1_0 ;;
  *)
    echo "ERROR: unrecognized qualifier ${qual_set}"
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

export UPS_OVERRIDE='-H Linux64bit+3.10-2.17'

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building ${product} ${version} ${dotver}"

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
  # set locale
  echo
  locale
  echo
  export LANG=C
  export LC_ALL=$LANG
  locale
  echo
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "build flavor is ${flvr}"
echo ""

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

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
cfgfile=${product}-cfg-${dotver}
echo "# ${product} and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_1_0" >> ${cfgfile}
echo "do_build cmake v3_20_0" >> ${cfgfile}
echo "do_build cmake v3_22_0" >> ${cfgfile}
echo "do_build gcc ${basever}" >> ${cfgfile}
echo "do_build ${product} ${version} \${basequal}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

set -x

cd ${blddir} || exit 1
echo
echo "begin build"
echo
set -x
./buildFW -t -b ${qual_set} ${blddir} prof ${product}-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
set +x

echo
echo "move files"
echo
mv ${blddir}/*noarch* ${srcdir}/
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
