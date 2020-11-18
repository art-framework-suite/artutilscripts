#!/bin/bash

# Build the libtorch distribution.
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

# Ascertain whether the CET_BUILD_UNSUPPORTED environment variable is
# set to anything that would indicate an affirmative value.
want_unsupported() {
  local result
  (( result = 1 ))
  local cet_build_unsupported=$(echo "$CET_BUILD_UNSUPPORTED" | tr '[A-Z]' '[a-z]')
  if [[ -n "$cet_build_unsupported" ]] && \
    { { [[ "${cet_build_unsupported}" =~ ^[-0-9]+$ ]] && \
    (( ${cet_build_unsupported} > 0 )); } || \
    [[ "${cet_build_unsupported}" =~ ^t(rue)?$ ]] || \
    [[ "${cet_build_unsupported}" =~ ^y(es)?$ ]]; }; then
    (( result = 0 ))
  fi
  return $result;
} 

have_label() {
  for label in "${labels[@]}"; do
    for wanted in "$@"; do
      eval [[ \"${label}\" == ${wanted} ]] && return 0
    done
  done
  return 1
}

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set> 
       env WORKSPACE=<workspace> TVER=<libtorch version> QUAL=<qualifier> $(basename ${0}) 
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
version="${1:-${TVER}}"
qual_set="${2:-${QUAL}}"
oIFS=${IFS}; IFS=:; quals=(${qual_set//-/:}); IFS=$oIFS; unset oIFS

if [ -z ${version} ] || [ -z ${qual_set} ] ; then
  echo "ERROR: Please specify version and qualifier"
  usage
  exit 1
fi

labels=()
for onequal in "${quals[@]}"; do
  if [[ "${onequal}" =~ ^([ec])([0-9]+)$ ]]; then
    basequal=${onequal}
  else
    labels+=${onequal}
  fi
done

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
msg=
# Check supported builds.
if [[ `uname -s` == Darwin ]]; then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if { [[ ${basequal} =~ ^e(9$|[1-9][0-9]) ]] && \
    [[ ${xver} < 7 ]] && \
    [[ ${OSnum} > 13 ]]; }; then
    # XCode too old on this platform.
    msg="${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
  elif { [[ "$basequal" == e* ]] || \
    { [[ "$basequal" == c* ]] && (( $OSnum < 15 )); }; }; then
    if want_unsupported; then
      echo "Building unsupported ${basequal} on `uname -s`${OSnum} due to \$CET_BUILD_UNSUPPORTED=${CET_BUILD_UNSUPPORTED}"
    else
      # Don't normally support GCC builds on MacOS.
      msg="${basequal} build not supported on `uname -s`${OSnum} -- export CET_BUILD_UNSUPPORTED=1 to override."
    fi
  fi
elif [[ "${flvr}" == slf6 ]]; then
  if have_label "p3*"; then
    if want_unsupported; then
      echo "Building unsupported Python3 build on SLF6 due to \$CET_BUILD_UNSUPPORTED=${CET_BUILD_UNSUPPORTED}"
    else
      msg="Python3 builds not supported on SLF6 -- export CET_BUILD_UNSUPPORTED=1 to override."
    fi
  elif [ "${basequal:0:1}" == e ] && (( ${basequal:1} > 19 )); then
    msg="This distribution not supported on $flvr with base qualifier ${basequal}"
  fi
elif [[ "${basequal}" = e17 ]] && have_label "p3*"; then
  msg="Python3 builds not supported with e17"
elif [ "${basequal:0:1}" = e ] && (( ${basequal:1} > 19 )) && \
  [[ "${labels}" =~ ^p([[:digit:]]+) ]] && \
  { (( ${BASH_REMATCH[1]:0:1} == 2 )) || (( ${BASH_REMATCH[1]:1} < 83 )); }; then
  msg="GCC > 8.3 not supported with Python < 3.8.3".
fi
if [ -n "${msg}" ]; then
  echo "${msg}"
  echo "${msg}" > "${working_dir}/copyBack/skipping_build"
  exit 0
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the libtorch distribution for ${version} ${dotver} ${qual_set}"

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
# now make the directories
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
 "${blddir}" prof "libtorch-${version}" || \
 { mv "${blddir}/"*.log  "${working_dir}/copyBack/"
   mv "${blddir}/"*.bz2  "${working_dir}/copyBack/"
   exit 1 
 }

echo
echo "move files"
echo
mv "${blddir}/"*source* "${srcdir}/"
# we want to be able to check the build log for libtorch
mv "${blddir}/"build_libtorch*.log  "${working_dir}/copyBack/"
mv "${blddir}/"*.bz2  "${working_dir}/copyBack/"
mv "${blddir}/"*.txt  "${working_dir}/copyBack/"
echo
echo "cleanup"
echo
rm -rf "${blddir}"
rm -rf "${srcdir}"

exit 0
