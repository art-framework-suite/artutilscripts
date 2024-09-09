#!/bin/bash

# Build a single product

function find_scriptdir() {
  local sdir
  if [[ -L "${BASH_SOURCE}" ]]; then
    sdir=$(readlink "${BASH_SOURCE}")
  else
    sdir="${BASH_SOURCE}"
  fi
  ( cd "$(dirname "${sdir}")" && /bin/pwd )
}

working_dir="${WORKSPACE:-$(pwd)}"
product="${1:-${PROD}}"
version="${2:-${PVER}}"
qual_set="${3:-${QUAL}}"
build_type="${4:-${BUILDTYPE}}"
pullPackage="${working_dir}/artutilscripts/tools/pullPackage"
pullProducts="${working_dir}/artutilscripts/tools/pullProducts"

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

compiler_name=gcc
case ${qual_set} in
  e14) basever=v6_3_0 ;;
  e15) basever=v6_4_0 ;;
  e17) basever=v7_3_0 ;;
  e19) basever=v8_2_0 ;;
  e20) basever=v9_3_0 ;;
  e26) basever=v12_1_0 ;;
  e28) basever=v13_1_0 ;;
  c2) compiler_name=clang; basever=v5_0_1 ;;
  c7) compiler_name=clang; basever=v7_0_0; gccver=v8_2_0 ;;
  c14) compiler_name=clang; basever=v14_0_6c; gccver=v12_1_0 ;;
  c15) compiler_name=clang; basever=v15_0_7; gccver=v12_1_0 ;;
  *)
    echo "ERROR: unrecognized qualifier ${qual_set}"
    exit 1
esac
basequal=${qual_set}

case ${build_type} in
  debug|prof|"") ;;
  *)
    echo "ERROR: unrecognized build type ${build_type}"
    exit 1
esac

# create copyBack so artifact copy does not fail on early exit
rm -rf $working_dir/copyBack 
mkdir -p $working_dir/copyBack || exit 1

# check XCode
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if [[ ${basequal} == e* ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > $working_dir/copyBack/skipping_build
    exit 0
  fi
  # disable unsupported El Capitan c2 builds
  if [[ ${basequal} == c* ]] && [[ ${OSnum} < 16 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > $working_dir/copyBack/skipping_build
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
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "build flavor is ${flvr}"
echo ""

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

scriptdir=$(find_scriptdir)

blddir=${working_dir}/build

# create working directories
srcdir=${working_dir}/source
blddir=${working_dir}/build
# start with clean directories
(cd "${working_dir}"; ls -l; du -sh *)
rm -rf ${blddir}
rm -rf ${srcdir}
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1
(cd "${working_dir}"; ls -l; du -sh *)


cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW || exit 1
chmod +x buildFW

echo
echo "writing build config"
echo
cfgfile=${product}-cfg-${dotver}
echo "# ${product} and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_1_0" >> ${cfgfile}
echo "do_build cmake v3_20_0" >> ${cfgfile}
echo "do_build cmake v3_22_0" >> ${cfgfile}
if [[ ${compiler_name} == clang ]]; then
if [ -n ${gccver} ];then
echo "do_build gcc ${gccver}" >> ${cfgfile}
fi
fi
echo "do_build ${compiler_name} ${basever}" >> ${cfgfile}
echo "do_build ${product} ${version} \${basequal}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

cd ${blddir} || exit 1
echo
echo "begin build"
echo
set -x
./buildFW -t -b ${qual_set} ${blddir} ${build_type} ${product}-${version} || \
 { mv ${blddir}/*.log  $working_dir/copyBack/
   exit 1 
 }
set +x

echo
echo "move files"
echo
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/${product}*.bz2  $working_dir/copyBack/

exit 0
