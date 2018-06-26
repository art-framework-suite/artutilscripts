#!/bin/bash

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       env WORKSPACE=<workspace> GVER=<artg4tk version> QUAL=<qualifier> BUILDTYPE=<debug|prof> $(basename ${0}) 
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
version=${CVER}
qual_set="${QUAL}"

case ${qual_set} in
  e1[02457]) 
    basequal=${qual_set}
    ;;
  c2)
    basequal=${qual_set}
    ;;
  *)
    echo "ERROR: unrecognized qualifier ${qual_set}"
    usage
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building cstxsd ${version} (${dotver}) -q ${qual_set}"

# create copyBack so artifact copy does not fail on early exit
rm -rf $WORKSPACE/copyBack 
mkdir -p $WORKSPACE/copyBack || exit 1

# check XCode
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if [[ ${basequal} == e* ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
  # disable unsupported El Capitan c2 builds
  if [[ ${basequal} == c* ]] && [[ ${OSnum} < 16 ]]
  then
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
echo "build flavor is ${flvr}"
echo ""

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

pullPackage="${WORKSPACE}/artutilscripts/tools/pullPackage"
pullProducts="${WORKSPACE}/artutilscripts/tools/pullProducts"
buildFW="${WORKSPACE}/artutilscripts/tools/buildFW"

set -x

# now start the build
cd ${blddir} || exit 1
echo
echo "writing build config"
echo
cfgfile=cstxsd-cfg-${dotver}
echo "# cstxsd and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_7" >> ${cfgfile}
echo "maybe_build_gcc" >> ${cfgfile}
echo "maybe_build_other_compilers v3_20_01_00 v2_7_14b || exit \$?" >> ${cfgfile}
echo "build_type=prof do_build xerces_c v3_2_0a \${basequal}" >> ${cfgfile}
echo "build_type=prof do_build cstxsd ${version} \${basequal}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}
echo
echo "begin build"
echo
${buildFW} -t -b ${basequal} ${blddir} prof cstxsd-${version} || \
{ mv ${blddir}/*.log  $WORKSPACE/copyBack/
  exit 1 
}

echo
echo "move files"
echo
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/*noarch* ${srcdir}/
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
mv ${blddir}/*.txt  $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
