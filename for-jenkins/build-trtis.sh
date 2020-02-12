#!/bin/bash

# build trtis_clients
# This script currently uses opencv v4_2_0 and protobuf v3_11_2a
# trtis_clients is not supported for python 2

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set> <build_type>
       env WORKSPACE=<workspace> TVER=<nulite version> QUAL=<qualifier> BUILDTYPE=<debug|prof> $(basename ${0}) 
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
qual_set="${2:-${QUAL}}"
build_type="${3:-${BUILDTYPE}}"

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  usage
  exit 1
fi

case ${qual_set} in
 *p372*) pyver=v3_7_2; pyqual=p372; sqver=v3_26_00_00 ;;
 * )
    echo "ERROR: unrecognized python version in ${qual_set}"
    usage
    exit 1
esac

case ${qual_set} in
  *e19*) basequal=e19; basever=v8_2_0 ;;
  *c7*) basequal=c7; basever=v7_0_0 ;;
  *)
    echo "ERROR: unrecognized base qualifier in ${qual_set}"
    usage
    exit 1
esac

# create copyBack so artifact copy does not fail on early exit
rm -rf ${working_dir}/copyBack
mkdir -p ${working_dir}/copyBack || exit 1

# check XCode
if [[ `uname -s` == Darwin ]]
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if [[ "$basequal" == e* ]]; then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
fi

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

# Bail out on SLF6
if [[ "${flvr}" == slf6 ]]; then
  msg="Python3 builds not supported on SLF6."
  echo "${msg}"
  echo "${msg}" > "${working_dir}/copyBack/skipping_build"
  exit 0
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building trtis_clients ${version} ${qual_set}"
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
cfgfile=trtis_clients-cfg-${dotver}
echo "# trtis_clients and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_8" >> ${cfgfile}
echo "do_build cmake v3_9_2" >> ${cfgfile}
echo "do_build cmake v3_10_1" >> ${cfgfile}
echo "do_build cmake v3_13_2" >> ${cfgfile}
echo "do_build cmake v3_14_3" >> ${cfgfile}
if [[ "$basequal" == e* ]]; then
    echo "do_build gcc ${basever}" >> ${cfgfile}
else
    echo "do_build clang ${basever}" >> ${cfgfile}
fi
echo "do_build sqlite ${sqver}" >> ${cfgfile}
echo "do_build python ${pyver}" >> ${cfgfile}
echo "do_build opencv v4_2_0 ${basequal}:${pyqual}" >> ${cfgfile}
echo "do_build protobuf v3_11_2a \${basequal}" >> ${cfgfile}
echo "do_build trtis_clients ${version} ${basequal}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo
if [[ ${label} == py2 ]]; then lopt="-l py2"; fi
for build_type in prof debug
do
set -x
./buildFW -t -b ${basequal} ${lopt} ${blddir} ${build_type} trtis_clients-${version} || \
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
