#!/bin/bash

# build python and sqlite

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       env WORKSPACE=<workspace> OVER=<opencv version> QUAL=<qualifier> $(basename ${0})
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

working_dir=${WORKSPACE}
version=${OVER}
qual_set="${QUAL}"

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  usage
  exit 1
fi

case ${qual_set} in
 *p2715a*) pyver=v2_7_15a; sqver=v3_26_00_00 ;;
 *p372*) pyver=v3_7_2; sqver=v3_26_00_00 ;;
 * )
    echo "ERROR: unrecognized python version in ${qual_set}"
    exit 1
esac

case ${qual_set} in
  *e19*) basequal=e19; basever=v8_2_0 ;;
  *c7*) basequal=c7; basever=v7_0_0 ;;
  *)
    usage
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
  if [[ "$basequal" == e* ]]; then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
pyqual=`echo ${pyver} | sed -e 's/_//g' | sed -e 's/^v/p/'`

echo "building opencv ${version} ${basequal}:${pyqual}"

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

# Bail out if trying to build Python 3 on SLF6
if [[ "${flvr}" == slf6 ]] && [[ "${pyqual}" == p3* ]]; then
  msg="Python3 builds not supported on SLF6."
  echo "${msg}"
  echo "${msg}" > "${working_dir}/copyBack/skipping_build"
  exit 0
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
cfgfile=opencv-cfg-${dotver}
echo "# opencv and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_7" >> ${cfgfile}
echo "do_build cmake v3_13_2" >> ${cfgfile}
if [[ "$basequal" == e* ]]; then
    echo "do_build gcc ${basever}" >> ${cfgfile}
else
    echo "do_build clang ${basever}" >> ${cfgfile}
fi
echo "do_build sqlite ${sqver}" >> ${cfgfile}
echo "do_build python ${pyver}" >> ${cfgfile}
echo "do_build opencv ${version} ${basequal}:${pyqual}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo
set -x
./buildFW -t -b ${basequal} -l ${pyqual} ${blddir} prof opencv-${version} || \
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
