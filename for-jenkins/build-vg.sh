#!/bin/bash

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

have_label() {
  for label in "${labels[@]}"; do
    for wanted in "$@"; do
      [[ "${label}" == "${wanted}" ]] && return 0
    done
  done
  return 1
}

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set>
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
version="${1:-${VECVER}}"
qual_set="${2:-${QUAL}}"
oIFS=${IFS}; IFS=:; quals=(${qual_set//-/:}); IFS=$oIFS; unset oIFS

labels=()
for onequal in "${quals[@]}"; do
  if [[ "${onequal}" =~ ^([ec])([0-9]+)$ ]]; then
    basequal=${onequal}
  else
    labels+=${onequal}
  fi
done

if [ -z ${working_dir} ]
then
  echo "ERROR: the working directory is undefined"
  usage
  exit 1
fi
if [ -z ${version} ]
then
  echo "ERROR: the version is undefined"
  usage
  exit 1
fi
if [ -z ${qual_set} ]
then
  echo "ERROR: the qualifiers are undefined"
  usage
  exit 1
fi


# create copyBack so artifact copy does not fail on early exit
rm -rf "${working_dir}/copyBack"
mkdir -p "${working_dir}/copyBack" || exit 1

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
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if { [[ ${basequal} =~ ^e(9$|[1-9][0-9]) ]] && \
    [[ ${xver} < 7 ]] && \
    [[ ${OSnum} > 13 ]]; }; then
    # XCode too old on this platform.
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > \
      "${working_dir}/copyBack/skipping_build"
    exit 0
  elif { [[ "$basequal" == e* ]] || \
    { [[ "$basequal" == c* ]] && (( $OSnum < 15 )); }; }; then
      # Don't normally support GCC builds on MacOS.
      msg="${basequal} build not supported on `uname -s`${OSnum} -- export CET_BUILD_UNSUPPORTED=1 to override."
      echo "$msg"
      echo "$msg" > "${working_dir}/copyBack/skipping_build"
      exit 0
  fi
elif [[ "${flvr}" == slf6 ]] && have_label py3; then
    msg="Python3 builds not supported on SLF6 -- export CET_BUILD_UNSUPPORTED=1 to override."
    echo "${msg}"
    echo "${msg}" > "${working_dir}/copyBack/skipping_build"
    exit 0
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the vg distribution for ${version} (${dotver}) ${qual_set}"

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

for build_type in prof debug; do
"${buildFW}" -t -b "${basequal}" \
  ${lopt} $(IFS=:; printf '%s' "${labels[*]}") \
 "${blddir}" "${build_type}" "vg-${version}" || \
 { mv "${blddir}/"*.log  "${working_dir}/copyBack/"
   mv "${blddir}/"*.bz2  "${working_dir}/copyBack/"
   exit 1 
 }
done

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
