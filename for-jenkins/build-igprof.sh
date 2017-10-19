#!/bin/bash

# build python and sqlite

working_dir=${WORKSPACE}
version=${IGVER}
qual_set="${QUAL}"

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  exit 1
fi
if [ -z ${pyver} ]
then
  echo "ERROR: the python version is undefined"
  exit 1
fi

case ${qual_set} in
  e9) basever=v4_9_3 ;;
  e10) basever=v4_9_3a ;;
  e14) basever=v6_3_0 ;;
  e15) basever=v6_4_0 ;;
  *)
    echo "ERROR: unrecognized qualifier ${qual_set}"
    exit 1
esac

# create copyBack so artifact copy does not fail on early exit
rm -rf $WORKSPACE/copyBack 
mkdir -p $WORKSPACE/copyBack || exit 1

# igprof is not supported for macOS, use Apple's tools
if [[ `uname -s` == Darwin ]] 
then
    echo "igprof build not supported on `uname -s`"
    echo "igprof build not supported on `uname -s`" > $WORKSPACE/copyBack/skipping_build
    exit 0
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building igprof ${version} ${basequal}:${pyqual}"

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
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "building igprof ${version} for flavor ${flvr}"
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
cfgfile=igprof-cfg-${dotver}
echo "# igprof and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v5_2_0" >> ${cfgfile}
echo "do_build cmake v3_9_2" >> ${cfgfile}
echo "do_build gcc ${basever}" >> ${cfgfile}
echo "do_build igprof ${version} \${basequal}:${pyqual}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo
set -x
./buildFW -t -b ${qual_set} ${blddir} prof igprof-${version} || \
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
