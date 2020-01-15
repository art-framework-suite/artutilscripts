#!/bin/bash

# build protobuf

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0})
       env WORKSPACE=<workspace> PVER=<protobuf version> QUAL=<qualifier> $(basename ${0})
EOF
}

working_dir="${WORKSPACE}"
version="${1:-${PVER}}"
basequal="${2:-${QUAL}}"

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  usage
  exit 1
fi

qual_set=${basequal}

case ${basequal} in
  e19) basever=v8_2_0 ;;
  c7) basever=v7_0_0;;
  *)
    echo "ERROR: unrecognized qualifier ${basequal}"
    echo "       Allowed qualifiers are e19 and c7"
    exit 1
esac

# create copyBack so artifact copy does not fail on early exit
rm -rf $WORKSPACE/copyBack
mkdir -p $WORKSPACE/copyBack || exit 1

# Find platform flavor.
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
  # set locale
  echo
  locale
  echo
  export LANG=C
  export LC_ALL=$LANG
  locale
  echo
else
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi

# Check supported builds.
if [[ `uname -s` == Darwin ]]; then
  OSnum=`uname -r | cut -f1 -d"."`
  if [[ "$basequal" == e* ]]; then
      # Don't support GCC builds on MacOS.
      msg="${basequal} build not supported on `uname -s`${OSnum} -- export CET_BUILD_UNSUPPORTED=1 to override."
      echo "$msg"
      echo "$msg" > "${working_dir}/copyBack/skipping_build"
      exit 0
  fi
elif [[ "${flvr}" = slf6 ]] && [[ "${basequal}" = c7 ]]; then
  # Clang 7 cannot build protobof on SLF6
  msg="${basequal} build not supported on $flvr"
  echo "$msg"
  echo "$msg" > "${working_dir}/copyBack/skipping_build"
  exit 0
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building protobuf ${version} ${basequal}"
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
cfgfile=protobuf-cfg-${dotver}
echo "# protobuf and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_7" >> ${cfgfile}
echo "do_build cmake v3_13_2" >> ${cfgfile}
if [[ "$basequal" == e19 ]]; then
    echo "do_build gcc ${basever}" >> ${cfgfile}
else
    echo "do_build clang ${basever}" >> ${cfgfile}
fi
echo "do_build protobuf ${version} \${basequal}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo
set -x
./buildFW -t -b ${basequal} ${blddir} prof protobuf-${version} || \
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
