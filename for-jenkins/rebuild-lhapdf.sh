#!/bin/bash

# rebuild lhapdf to fix embedded rpath

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       env WORKSPACE=<workspace> LVER=<lhapdf version> QUAL=<basequal> $(basename ${0}) 

       Recognized qualifiers: c2 c5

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
version=${LVER}
basequal="${QUAL}"

case ${basequal} in
  c2) basever=v5_0_1 ;;
  c5) basever=v6_0_1 ;;
  *)
    usage
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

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

echo "building lhapdf ${version} ${basequal}"

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW || exit 1
chmod +x buildFW

cd ${blddir} || exit 1
echo
echo "pull base"
echo
./pullProducts ${blddir} ${flvr} build_base_clang-${basever} ${basequal} prof || \
 { echo "pull of build_base_clang-${basever} failed"
   exit 1
 }

cd ${blddir} || exit 1
echo
echo "writing build config"
echo
cfgfile=lhapdf-cfg-${dotver}
echo "# lhapdf and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_7" >> ${cfgfile}
echo "do_build lhapdf ${version} \${basequal}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo

for build_type in prof debug
do
  echo "building lhapdf ${version} ${basequal}:${build_type}"
  set -x
  ./buildFW -t -F -b ${basequal} ${blddir} ${build_type} lhapdf-${version} || \
   { mv ${blddir}/*.log  $WORKSPACE/copyBack/
     exit 1 
   }
  set +x
done

echo
echo "move tarball and cleanup"
echo
mv ${blddir}/lhapdf-${dotver}*.bz2  $WORKSPACE/copyBack/

rm -rf ${srcdir} ${blddir}

exit 0
