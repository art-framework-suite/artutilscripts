#!/bin/bash

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <gojsonnet version>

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

working_dir="${WORKSPACE:-$(pwd)}"
version="${1:-${GOVER}}"
##quals="${QUAL}"
##build_type=${BUILDTYPE}

if [[ -z ${working_dir} ]] || [[ -z ${version} ]]; then
  usage
  exit 1
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

# create copyBack so artifact copy does not fail on early exit
rm -rf ${working_dir}/copyBack 
mkdir -p ${working_dir}/copyBack || exit 1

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

if [ "${OS}" = "Linux" ]; then
  qual_list="e19 e20 c7"
else
  echo "ERROR: unrecognized OS ${OS}"
  exit 1
fi

echo "building gojsonnet ${version}"

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW || exit 1
chmod +x buildFW

cd ${blddir} || exit 1
echo
echo "writing build config"
echo
cfgfile=gojsonnet-cfg-${dotver}
echo "# gojsonnet and friends" > ${cfgfile}
echo "basequal=\${1}" >> ${cfgfile}
echo "check_ups v6_0_8" >> ${cfgfile}
if [ "${OS}" = "Linux" ]; then
  echo "do_build gcc v8_2_0" >> ${cfgfile}
  echo "do_build gcc v9_3_0" >> ${cfgfile}
  echo "do_build clang v7_0_0" >> ${cfgfile}
fi
echo "do_build golang v1_17" >> ${cfgfile}
echo "do_build gojsonnet ${version} \${basequal}" >> ${cfgfile}
echo "return 0" >> ${cfgfile}

echo
echo "begin build"
echo

for qual_set in ${qual_list}
do
    set -x
    ./buildFW -t -b ${qual_set} ${blddir} prof gojsonnet-${version} || \
     { mv ${blddir}/*.log  ${working_dir}/copyBack/
       exit 1 
     }
    set +x
done

echo
echo "move tarballs"
echo
mv ${blddir}/go*.bz2  ${working_dir}/copyBack/

exit 0
