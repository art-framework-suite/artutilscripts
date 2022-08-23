#!/bin/bash

# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack
# This script does not make a distribution manifesst
# It just builds ifdh_art -q nu:...

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set> <build_type>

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
version="${1:-${VERSION}}"
qual_set="${2:-${QUAL}}"
oIFS=${IFS}; IFS=:; quals=(${qual_set//-/:}); IFS=$oIFS; unset oIFS
build_type="${3:-${BUILDTYPE}}"

labels=()
for onequal in "${quals[@]}"; do
  if [[ "${onequal}" =~ ^([ecs])([0-9]+)$ ]]; then
    case ${BASH_REMATCH[1]} in
      c|e) basequal=${onequal};;
      s) squal=${onequal};;
    esac
  else
    labels+=${onequal}
  fi
done

case ${build_type} in
  debug) qflag="-d" ;;
  prof) qflag="-p" ;;
  *)
    echo "ERROR: build type must be debug or prof"
    usage
    exit 1
esac


# create copyBack so artifact copy does not fail on early exit
rm -rf "${working_dir}/copyBack"
mkdir -p "${working_dir}/copyBack" || exit 1


dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the ifdh distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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
  # check XCode version
  xcodebuild -version
  xcode-select -v
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "build flavor is ${flvr}"
echo ""

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

set -x

srcdir=${working_dir}/source
blddir=${working_dir}/build
# start with clean directories
rm -rf ${blddir}
rm -rf ${srcdir}
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1

buildFW="${working_dir}/artutilscripts/tools/buildFW"

cd ${blddir} || exit 1

echo
echo "begin build"
echo
(( ${#labels[@]} > 0 )) && lopt=-l
"${buildFW}" -t -b "${basequal}" -s ${squal} \
  ${lopt} $(IFS=:; printf '%s' "${labels[*]}") \
 "${blddir}" "${build_type}" "ifdh-${version}" || \
 { mv "${blddir}/"*.log  "${working_dir}/copyBack/"
   exit 1 
 }

echo
echo "move files"
echo
mv "${blddir}/"*source* "${srcdir}/"
mv "${blddir}/"*.bz2  "${working_dir}/copyBack/"
mv "${blddir}/"*.txt  "${working_dir}/copyBack/"
echo
echo "cleanup"
echo
rm -rf "${blddir}"
rm -rf "${srcdir}"

exit 0

