#!/bin/bash

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set> <build_type>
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
version=${GVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

d16_ok=true
d14_ok=true

case ${qual_set} in
  e10) 
    basequal=e10
    d16_ok=false
    ;;
  e12) 
    basequal=e12
    d16_ok=false
    ;;
  e14)
    basequal=e14
    ;;
  e15)
    basequal=e15
    ;;
  e14-cl23)
    basequal=e14
    localqual="-l cl23"
    ;;
  e15-cl23)
    basequal=e15
    d14_ok=false
    d16_ok=false
    localqual="-l cl23"
    ;;
  c2-cl23)
    basequal=c2
    d14_ok=false
    localqual="-l cl23"
    ;;
  e15-cl24)
    basequal=e15
    d14_ok=false
    d16_ok=false
    localqual="-l cl24"
    ;;
  c2-cl24)
    basequal=c2
    d14_ok=false
    localqual="-l cl24"
    ;;
  *)
    usage
    exit 1
esac

case ${build_type} in
  debug) ;;
  prof) ;;
  *)
    usage
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the geant4 distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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

# create directories so artifact copy does not fail on early exit
blddir=${working_dir}/build
srcdir=${working_dir}/source
# start with clean directories
rm -rf ${blddir}
rm -rf ${srcdir}
rm -rf $WORKSPACE/copyBack 
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1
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
  # using this to disable unsupported El Capitan c2 builds
  if [[ ${d14_ok} == false ]] && [[ ${OSnum} < 16 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
fi

pullPackage="${WORKSPACE}/artutilscripts/tools/pullPackage"
pullProducts="${WORKSPACE}/artutilscripts/tools/pullProducts"
buildFW="${WORKSPACE}/artutilscripts/tools/buildFW"

if [ -z "${localqual}" ]; then
   uqual="-l us"
   mtqual="-l mt"
else
   uqual="${localqual}:us"
   mtqual="${localqual}:mt"
fi

set -x

# now start the build
cd ${blddir} || exit 1
echo
echo "begin build"
echo
 ${buildFW} -t -b ${basequal} ${localqual} ${blddir} ${build_type} geant4-${version} || \
{ mv ${blddir}/*.log  $WORKSPACE/copyBack/
  mv ${blddir}/*source* ${srcdir}/
  mv ${blddir}/*noarch* ${srcdir}/
  mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
  exit 1 
}

# multi threaded option
 ${buildFW} -t -b ${basequal} ${mtqual} ${blddir} ${build_type} geant4-${version} || \
{ mv ${blddir}/*.log  $WORKSPACE/copyBack/
  mv ${blddir}/*source* ${srcdir}/
  mv ${blddir}/*noarch* ${srcdir}/
  mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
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
