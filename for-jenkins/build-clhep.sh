#!/bin/bash

# build both debug and prof for a set of qualifiers

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       env WORKSPACE=<workspace> CLVER=<clhep version> $(basename ${0}) 

Options:

  -h    This help.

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
version=${CLVER}
##quals="${QUAL}"
##build_type=${BUILDTYPE}

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
qual_list="e14 e15 e17 c2"

# create copyBack so artifact copy does not fail on early exit
rm -rf $WORKSPACE/copyBack 
mkdir -p $WORKSPACE/copyBack || exit 1

# check XCode
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if [[ ${OSnum} < 16 ]]; then
     qual_list="e14 e15 e17"
  elif [[ ${OSnum} > 16 ]]; then
     qual_list=c2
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

srcdir=${working_dir}/source
blddir=${working_dir}/build
# start with clean directories
rm -rf ${blddir}
rm -rf ${srcdir}
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1

echo "building clhep ${version} ${basequal}:${build_type}"

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW || exit 1
chmod +x buildFW

cd ${blddir} || exit 1
echo
echo "writing build config"
echo
cfgfile=clhep-cfg-${dotver}
echo "# clhep and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_7" >> ${cfgfile}
echo "do_build cmake v3_10_1" >> ${cfgfile}
if [ "${OS}" = "Linux" ]; then
  echo "do_build gcc v6_3_0" >> ${cfgfile}
  echo "do_build gcc v6_4_0" >> ${cfgfile}
  echo "do_build gcc v7_3_0" >> ${cfgfile}
  echo "do_build clang v5_0_1" >> ${cfgfile}
elif [ "${OS}" = "Darwin" ]; then
if [[ ${OSnum} < 16 ]]; then
  echo "do_build gcc v6_3_0" >> ${cfgfile}
  echo "do_build gcc v6_4_0" >> ${cfgfile}
  echo "do_build gcc v7_3_0" >> ${cfgfile}
elif [[ ${OSnum} > 16 ]]; then
  echo "do_build gcc v6_4_0" >> ${cfgfile}
  echo "do_build clang v5_0_1" >> ${cfgfile}
else
  echo "do_build gcc v6_3_0" >> ${cfgfile}
  echo "do_build gcc v6_4_0" >> ${cfgfile}
  echo "do_build gcc v7_3_0" >> ${cfgfile}
  echo "do_build clang v5_0_1" >> ${cfgfile}
fi
fi
echo "do_build clhep ${version} \${basequal}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo

for qual_set in ${qual_list}
do
  for build_type in prof debug
  do
    set -x
    ./buildFW -t -b ${qual_set} ${blddir} ${build_type} clhep-${version} || \
     { mv ${blddir}/*.log  $WORKSPACE/copyBack/
       exit 1 
     }
    set +x
  done
done

echo
echo "move tarball"
echo
mv ${blddir}/clhep-${dotver}*.bz2  $WORKSPACE/copyBack/

exit 0
