#!/bin/bash

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set> <build_type>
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
version="${1:-${CVER}}"
qual_set="${2:-${QUAL}}"
oIFS=${IFS}; IFS=:; quals=(${qual_set//-/:}); IFS=$oIFS; unset oIFS
build_type="${3:-${BUILDTYPE}}"

d14_ok=true
d16_ok=true

labels=()
for onequal in "${quals[@]}"; do
  case ${onequal} in
    e6)
      d14_ok=false
      d16_ok=false
      basequal=${onequal}
      ;;
    e[79]) d16_ok=false; basequal=${onequal} ;;
    e10) d16_ok=false; basequal=${onequal} ;;
    e12) d16_ok=false; basequal=${onequal} ;;
    e1[4567]) basequal=${onequal} ;;
    c[12]) d14_ok=false; basequal=${onequal} ;;
    *)
      labels+=${onequal}
  esac
done

case ${build_type} in
  debug) qflag="-d" ;;
  prof) qflag="-p" ;;
  *)
    usage
    exit 1
esac

# create copyBack so artifact copy does not fail on early exit
rm -rf "${working_dir}/copyBack"
mkdir -p "${working_dir}/copyBack" || exit 1

# check XCode
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if [[ ${basequal} == e9 ]] && [[ ${xver} < 7 ]] && [[ ${OSnum} > 13 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > ${working_dir}/copyBack/skipping_build
    exit 0
  elif [[ ${basequal} == e1[04] ]] && [[ ${xver} < 7 ]] && [[ ${OSnum} > 13 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > "${working_dir}/copyBack/skipping_build"
    exit 0
  fi
  if [[ ${d16_ok} == false ]] && [[ ${OSnum} > 15 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > "${working_dir}/copyBack/skipping_build"
    exit 0
  fi
  # using this to disable unsupported El Capitan c2 build
  if [[ ${d14_ok} == false ]] && [[ ${OSnum} < 16 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > "${working_dir}/copyBack/skipping_build"
    exit 0
  fi
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the canvas_base distribution for ${version} ${dotver} ${qual_set} ${build_type}"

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
echo "build flavor is ${flvr}"
echo ""

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

set -x

pullPackage="${working_dir}/artutilscripts/tools/pullPackage"
pullProducts="${working_dir}/artutilscripts/tools/pullProducts"
buildFW="${working_dir}/artutilscripts/tools/buildFW"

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

cd ${blddir} || exit 1

echo
echo "begin build"
echo

(( ${#labels[@]} > 0 )) && lopt=-l
"${buildFW}" -t -b "${basequal}" \
  ${lopt} $(IFS=:; printf '%s' "${labels[*]}") \
 "${blddir}" "${build_type}" "canvas_product_stack-${version}" || \
 { mv "${blddir}/"*.log  "${working_dir}/copyBack/"
   mv "${blddir}/"*.bz2  "${working_dir}/copyBack/"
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
