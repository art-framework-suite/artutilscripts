#!/bin/bash

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       env WORKSPACE=<workspace> NUVER=<nutools version> QUAL=<qualifier> BUILDTYPE=<debug|prof> $(basename ${0}) 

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
version=${NUVER}
qual_set="${QUAL}"
build_type=${BUILDTYPE}

d14_ok=true
d16_ok=true

case ${qual_set} in
  s67-e17)
     basequal=e17
     squal=s67
     d16_ok=false
  ;;
  s67-e15)
     basequal=e15
     squal=s67
  ;;
  s67-c2)
     basequal=c2
     squal=s67
     d14_ok=false
  ;;
  s68-e17)
     basequal=e17
     squal=s68
     d16_ok=false
  ;;
  s68-e15)
     basequal=e15
     squal=s68
  ;;
  s68-c2)
     basequal=c2
     squal=s68
     d14_ok=false
  ;;
  s69-e17)
     basequal=e17
     squal=s69
     d16_ok=false
  ;;
  s69-e15)
     basequal=e15
     squal=s69
  ;;
  s69-c2)
     basequal=c2
     squal=s69
     d14_ok=false
  ;;
  s70-e17)
     basequal=e17
     squal=s70
     d16_ok=false
  ;;
  s70-e15)
     basequal=e15
     squal=s70
  ;;
  s70-c2)
     basequal=c2
     squal=s70
     d14_ok=false
  ;;
  s71-e17)
     basequal=e17
     squal=s71
     d16_ok=false
  ;;
  s71-c2)
     basequal=c2
     squal=s71
     d14_ok=false
  ;;
  s75-e17)
     basequal=e17
     squal=s75
     d16_ok=false
  ;;
  s75-c2)
     basequal=c2
     squal=s75
     d14_ok=false
  ;;
  s78-e17)
     basequal=e17
     squal=s78
     d16_ok=false
  ;;
  s78-c2)
     basequal=c2
     squal=s78
     d14_ok=false
  ;;
  *)
    echo "unexpected qualifier set ${qual_set}"
    usage
    exit 1
esac

case ${build_type} in
  debug) ;;
  prof) ;;
  *)
    echo "ERROR: build type must be debug or prof"
    usage
    exit 1
esac

# create copyBack so artifact copy does not fail on early exit
rm -rf $WORKSPACE/copyBack 
mkdir -p $WORKSPACE/copyBack || exit 1

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
shortdotver=`echo ${dotver} | cut -f1-2 -d"."`
dotmajver=`echo ${dotver} | cut -f1 -d"."`
dotminver=`echo ${dotver} | cut -f2 -d"."`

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
  # only supporting clang for newer releases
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

echo "building the nu distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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

set -x

blddir=${working_dir}/build
srcdir=${working_dir}/source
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
echo "begin build"
echo
./buildFW -t -b ${basequal} ${blddir} ${build_type} nulite_base-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} nulite-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }

echo
echo "move files"
echo
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/g*noarch* ${srcdir}/
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
mv ${blddir}/*.txt  $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
