#!/bin/bash

# build tensorflow with python and sqlite

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set> <python version> <build_type>
EOF
}

while getopts :h OPT; do
  case ${OPT} in
    h)
      usage
      exit 1
      ;;
    *)
      usage
      exit 1
  esac
done
shift `expr $OPTIND - 1`
OPTIND=1

working_dir="${WORKSPACE:-$(pwd)}"
version="${1:-${TVER}}"
basequal="${2:-${QUAL}}"
pyver="${3:-${PYVER}}"
build_type="${4:-${BUILDTYPE}}"

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  usage
  exit 1
fi
if [ -z ${pyver} ]
then
  echo "ERROR: the python version is undefined"
  usage
  exit 1
fi

qual_set=${basequal}
case ${pyver} in
 v2_7_11 ) sqver=v3_12_02_00 ;;
 v2_7_13b ) sqver=v3_16_02_00a ;;
 v2_7_13c ) sqver=v3_17_00_00 ;;
 v2_7_13d ) sqver=v3_16_02_00a ;;
 v2_7_14b ) sqver=v3_20_01_00 ;;
 v2_7_15a ) sqver=v3_26_00_00; label=py2; qual_set=${basequal}:py2 ;;
 v3_5_3 ) sqver=v3_16_02_00a ;;
 v3_7_2 ) sqver=v3_26_00_00  ;;
 * )
    echo "ERROR: unrecognized python version ${pyver}"
    exit 1
esac

case ${basequal} in
  e10) basever=v4_9_3a;;
  e14) basever=v6_3_0 ;;
  e15) basever=v6_4_0 ;;
  e17) basever=v7_3_0 ;;
  e19) basever=v8_2_0 ;;
  *)
    echo "ERROR: unrecognized qualifier ${basequal}"
    exit 1
esac

# create copyBack so artifact copy does not fail on early exit
rm -rf ${working_dir}/copyBack
mkdir -p ${working_dir}/copyBack || exit 1

# Find platform flavor.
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

# Check supported builds.
if [[ `uname -s` == Darwin ]]; then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if { [[ ${basequal} =~ ^e(9$|[1-9][0-9]) ]] && \
    [[ ${xver} < 7 ]] && \
    [[ ${OSnum} > 13 ]]; }; then
    # XCode too old on this platform.
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > \
      "${working_dir}/copyBack/skipping_build"
    exit 0
  elif { [[ "$basequal" == e* ]] || \
    { [[ "$basequal" == c* ]] && (( $OSnum < 15 )); }; }; then
    if want_unsupported; then
      echo "Building unsupported ${basequal} on `uname -s`${OSnum} due to \$CET_BUILD_UNSUPPORTED=${CET_BUILD_UNSUPPORTED}"
    else
      # Don't normally support GCC builds on MacOS.
      msg="${basequal} build not supported on `uname -s`${OSnum} -- export CET_BUILD_UNSUPPORTED=1 to override."
      echo "$msg"
      echo "$msg" > "${working_dir}/copyBack/skipping_build"
      exit 0
    fi
  fi
elif [[ "${flvr}" == slf6 ]]; then
  if [[ ${label} == py2 ]]; then
       echo "Building supported Python2 build on SLF6"
  else
    if want_unsupported; then
      echo "Building unsupported Python3 build on SLF6 due to \$CET_BUILD_UNSUPPORTED=${CET_BUILD_UNSUPPORTED}"
    else
      msg="Python3 builds not supported on SLF6 -- export CET_BUILD_UNSUPPORTED=1 to override."
      echo "${msg}"
      echo "${msg}" > "${working_dir}/copyBack/skipping_build"
      exit 0
    fi
  fi
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building tensorflow ${version} ${basequal} with python ${pyver}"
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
cfgfile=tensorflow-cfg-${dotver}
echo "# tensorflow and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_8" >> ${cfgfile}
echo "do_build cmake v3_9_2" >> ${cfgfile}
echo "do_build cmake v3_10_1" >> ${cfgfile}
echo "do_build cmake v3_13_2" >> ${cfgfile}
echo "do_build cmake v3_14_3" >> ${cfgfile}
echo "do_build gcc ${basever}" >> ${cfgfile}
echo "do_build sqlite ${sqver}" >> ${cfgfile}
echo "do_build python ${pyver}" >> ${cfgfile}
echo "do_build protobuf v3_11_2a \${basequal}" >> ${cfgfile}
echo "do_build tensorflow ${version} ${qual_set}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo
if [[ ${label} == py2 ]]; then lopt="-l py2"; fi
for build_type in prof debug
do
set -x
./buildFW -t -b ${basequal} ${lopt} ${blddir} ${build_type} tensorflow-${version} || \
 { mv ${blddir}/*.log  ${working_dir}/copyBack/
   exit 1
 }
set +x
done

echo
echo "move files"
echo
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/*.bz2  ${working_dir}/copyBack/
mv ${blddir}/*.txt  ${working_dir}/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
