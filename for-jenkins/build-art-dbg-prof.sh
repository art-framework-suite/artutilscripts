#!/bin/bash

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       env WORKSPACE=<workspace> ARTVER=<art version> CANVER=<canvas version> QUAL=<qualifier> $(basename ${0}) 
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
version=${ARTVER}
qual_set="${QUAL}"
canver=${CANVER}

d14_ok=true
d16_ok=true
basequal=${qual_set}

if [[ "${qual_set}" =~ ([ec])([0-9+]) ]]; then
  case ${BASH_REMATCH[0]} in
    c) (( ${BASH_REMATCH[1]} > 2 )) || d14_ok=false;;
    e) (( ${BASH_REMATCH[1]} < 14 )) || \
      (( ${BASH_REMATCH[1]} > 16 )) && d16_ok=false
      (( ${BASH_REMATCH[1] > 6 )) || d14_ok=false;;
    *) usage; exit 1
  esac
else
  usage; exit 1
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

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
shortdotver=`echo ${dotver} | cut -f1-2 -d"."`

echo "building the art distribution for ${version} ${dotver} ${qual_set} ${build_type}"

##${WORKSPACE}/artutilscripts/for-jenkins/query-resources.sh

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

pullPackage="${WORKSPACE}/artutilscripts/tools/pullPackage"
pullProducts="${WORKSPACE}/artutilscripts/tools/pullProducts"
buildFW="${WORKSPACE}/artutilscripts/tools/buildFW"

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

set -x

cd ${blddir} || exit 1
echo
echo "begin build"
echo
for build_type in prof debug
do
if [ ${canver} = "none" ]; then
  ${pullProducts} ${blddir} source art-${version} || \
	{ cat 1>&2 <<EOF
  ERROR: pull of art-${version} failed
  EOF
          exit 1
	}
  mv ${blddir}/*source* ${srcdir}/
  ${buildFW} -t -b ${qual_set} ${blddir} ${build_type} artbase-${version} || \
   { mv ${blddir}/*.log  $WORKSPACE/copyBack/
     exit 1 
   }
else
  ${buildFW} -t -b ${qual_set} ${blddir} ${build_type} canvas_product_stack-${canver} || \
   { mv ${blddir}/*.log  $WORKSPACE/copyBack/
     mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
     exit 1 
   }
  ${buildFW} -t -b ${qual_set} ${blddir} ${build_type} canvas_base-${canver} || \
   { mv ${blddir}/*.log  $WORKSPACE/copyBack/
     exit 1 
   }
fi
${buildFW} -t -b ${qual_set} ${blddir} ${build_type} art-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
# build the nu qualified bundles for art 2.07, 2.08, and 2.09
if [[ ${shortdotver} == "2.07" ]] || [[ ${shortdotver} == "2.08" ]] || [[ ${shortdotver} == "2.09" ]]; then
${buildFW} -t -b ${qual_set} -l nu ${blddir} ${build_type} gallery-${version} || \
${buildFW} -t -b ${qual_set} -l nu ${blddir} ${build_type} canvas_base-${canver} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
${buildFW} -t -b ${qual_set} -l nu ${blddir} ${build_type} art-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
fi
done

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
