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
  s13-e6) 
     basequal=e6
     squal=s13
     d14_ok=false
     d16_ok=false
  ;;
  s13-e7) 
     basequal=e7
     squal=s13
     d16_ok=false
  ;;
  s14-e6) 
     basequal=e6
     squal=s14
     d16_ok=false
  ;;
  s14-e7) 
     basequal=e7
     squal=s14
     d16_ok=false
  ;;
  s15-e6) 
     basequal=e6
     squal=s15
     d16_ok=false
  ;;
  s15-e7) 
     basequal=e7
     squal=s15
     d16_ok=false
  ;;
  s16-e9) 
     basequal=e9
     squal=s16
     d16_ok=false
  ;;
  s16-e7) 
     basequal=e7
     squal=s16
     d16_ok=false
  ;;
  s18-e9) 
     basequal=e9
     squal=s18
     d16_ok=false
  ;;
  s18-e7) 
     basequal=e7
     squal=s18
     d16_ok=false
  ;;
  s20-e9) 
     basequal=e9
     squal=s20
     d16_ok=false
  ;;
  s20-e7) 
     basequal=e7
     squal=s20
     d16_ok=false
  ;;
  s21-e9) 
     basequal=e9
     squal=s21
     d16_ok=false
  ;;
  s21-e7) 
     basequal=e7
     squal=s21
     d16_ok=false
  ;;
  s22-e9) 
     basequal=e9
     squal=s22
     d16_ok=false
  ;;
  s23-e9) 
     basequal=e9
     squal=s23
     d16_ok=false
  ;;
  s21-e9-r5) 
     basequal=e9
     squal=s21
     d16_ok=false
  ;;
  s23-e9-r6) 
     basequal=e9
     squal=s23
     d16_ok=false
  ;;
  s24-e9) 
     basequal=e9
     squal=s24
     d16_ok=false
  ;;
  s24-e7) 
     basequal=e7
     squal=s24
     d16_ok=false
  ;;
  s25-e9) 
     basequal=e9
     squal=s25
     d16_ok=false
  ;;
  s25-e9-r6) 
     basequal=e9
     squal=s25
     d16_ok=false
  ;;
  s26-e9) 
     basequal=e9
     squal=s26
     d16_ok=false
  ;;
  s26-e7) 
     basequal=e7
     squal=s26
     d16_ok=false
  ;;
  s28-e7) 
     basequal=e7
     squal=s28
     d16_ok=false
  ;;
  s28-e9) 
     basequal=e9
     squal=s28
     d16_ok=false
  ;;
  s30-e9) 
     basequal=e9
     squal=s30
     d16_ok=false
  ;;
  s31-e9) 
     basequal=e9
     squal=s31
     d16_ok=false
  ;;
  s33-e10) 
     basequal=e10
     squal=s33
     d16_ok=false
  ;;
  s36-e10) 
     basequal=e10
     squal=s36
     d16_ok=false
  ;;
  s35-e10) 
     basequal=e10
     squal=s35
     d16_ok=false
  ;;
  s38-e10) 
     basequal=e10
     squal=s38
     d16_ok=false
  ;;
  s39-e10) 
     basequal=e10
     squal=s39
     d16_ok=false
  ;;
  s41-e10) 
     basequal=e10
     squal=s41
     d16_ok=false
  ;;
  s42-e10) 
     basequal=e10
     squal=s42
     d16_ok=false
  ;;
  s43-e10) 
     basequal=e10
     squal=s43
     d16_ok=false
  ;;
  s44-e10) 
     basequal=e10
     squal=s44
     d16_ok=false
  ;;
  s46-e10)
     basequal=e10
     squal=s46
     d16_ok=false
  ;;
  s46-e14)
     basequal=e14
     squal=s46
  ;;
  s47-e10)
     basequal=e10
     squal=s47
     d16_ok=false
  ;;
  s47-e14)
     basequal=e14
     squal=s47
  ;;
  s48-e10)
     basequal=e10
     squal=s48
     d16_ok=false
  ;;
  s48-e14)
     basequal=e14
     squal=s48
  ;;
  s50-e14)
     basequal=e14
     squal=s50
  ;;
  s53-e14)
     basequal=e14
     squal=s53
  ;;
  s54-e14)
     basequal=e14
     squal=s54
  ;;
  s56-e14)
     basequal=e14
     squal=s56
  ;;
  s57-e14)
     basequal=e14
     squal=s57
  ;;
  s59-e10)
     basequal=e10
     squal=s59
     d16_ok=false
  ;;
  s60-e14)
     basequal=e14
     squal=s60
  ;;
  s60-e15)
     basequal=e15
     squal=s60
  ;;
  s61-e14)
     basequal=e14
     squal=s61
  ;;
  s61-e15)
     basequal=e15
     squal=s61
  ;;
  s62-e14)
     basequal=e14
     squal=s62
  ;;
  s62-e15)
     basequal=e15
     squal=s62
  ;;
  s64-e15)
     basequal=e15
     squal=s64
  ;;
  s65-e15)
     basequal=e15
     squal=s65
  ;;
  s65-c2)
     basequal=c2
     squal=s65
     d14_ok=false
  ;;
  s66-e15)
     basequal=e15
     squal=s66
  ;;
  s66-c2)
     basequal=c2
     squal=s66
     d14_ok=false
  ;;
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
  s74-e15)
     basequal=e15
     squal=s74
  ;;
  s74-e17)
     basequal=e17
     squal=s74
     d16_ok=false
  ;;
  s74-c2)
     basequal=c2
     squal=s74
     d14_ok=false
  ;;
  s79-e15)
     basequal=e15
     squal=s79
  ;;
  s79-e17)
     basequal=e17
     squal=s79
     d16_ok=false
  ;;
  s79-c2)
     basequal=c2
     squal=s79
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
  # only supporting clang for newer releases
  if [[ ${dotmajver} == "2" ]] && [[ ${dotminver} > 20 ]] && [[ "$basequal" == e* ]]; then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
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
./buildFW -t -b ${basequal} ${blddir} ${build_type} nubase-${version} || \
 { mv ${blddir}/*.log  $WORKSPACE/copyBack/
   exit 1 
 }
./buildFW -t -b ${basequal} -s ${squal} ${blddir} ${build_type} nu-${version} || \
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
