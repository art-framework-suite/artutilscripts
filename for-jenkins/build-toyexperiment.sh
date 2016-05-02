#!/bin/bash

# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

# build the toyExperiment product
# build both the nu and vanilla distributions

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]

Options:

  -h    This help.

Environmental Variables:

  WORKSPACE
  TOYVER
  QUAL
  BUILDTYPE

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
version=${TOYVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

case ${qual_set} in
  s14-e7) 
     basequal=e7
     squal=s14
     gccver=v4_9_2
     artver=v1_15_01
     nuver=v1_14_01
  ;;
  s13-e7) 
     basequal=e7
     squal=s13
     gccver=v4_9_2
     artver=v1_15_00
     nuver=v1_14_00
  ;;
  s12-e7) 
     basequal=e7
     squal=s12
     gccver=v4_9_2
     artver=v1_14_03
     nuver=v1_13_01
  ;;
  s11-e7) 
     basequal=e7
     squal=s11
     gccver=v4_9_2
     artver=v1_14_02
     nuver=v1_11_01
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

echo "building the toyExperiment distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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

# create directories so artifact copy does not fail on early exit
srcdir=${working_dir}/source
blddir=${working_dir}/build
# start with clean directories
rm -rf ${blddir}
rm -rf ${srcdir}
rm -rf $WORKSPACE/copyBack 
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1
mkdir -p $WORKSPACE/copyBack || exit 1

# only allow Yosemite (d14) build with e7
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  if [[ ${OSnum} > 13 ]] && [[ ${basequal} != e7 ]]
  then
  echo "${basequal} build not supported on `uname -s`${OSnum}"
  exit 0
  fi
fi

set -x

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${blddir} source art-${artver} || \
      { cat 1>&2 <<EOF
ERROR: pull of art-${artver} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source nu-${nuver} || \
      { cat 1>&2 <<EOF
ERROR: pull of nu-${nuver} failed
EOF
        exit 1
      }
./pullProducts ${blddir} source toyExperiment-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of toyExperiment-${version} failed
EOF
        exit 1
      }
mv ${blddir}/*source* ${srcdir}/

cd ${blddir} || exit 1
# pulling binaries is allowed to fail
#./pullProducts ${blddir} ${flvr} build_base-${gccver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} art-${artver} ${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} nu-${nuver} ${squal}-${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} toyExperiment-${version} ${squal}-${basequal} ${build_type} 
./pullProducts ${blddir} ${flvr} toyExperiment-${version} ${squal}-nu-${basequal} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} toyExperiment-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
./buildFW -t -b ${basequal} -s ${squal} -l nu ${blddir} ${build_type} toyExperiment-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }

echo
echo "move files"
echo
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
mv ${blddir}/*.txt  $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
