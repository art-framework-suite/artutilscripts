#!/bin/bash

# pull source code in ${working_dir}/source
# build in ${working_dir}/build
# copyback directory is ${working_dir}/copyBack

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
       env WORKSPACE=<workspace> ARTVER=<art version> QUAL=<qualifier> BUILDTYPE=<debug|prof> $(basename ${0}) 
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
version="${1:-${ARTVER}}"
qual_set="${2:-${QUAL}}"
oIFS=${IFS}; IFS=:; quals=(${qual_set//-/:}); IFS=$oIFS; unset oIFS
build_type="${3:-${BUILDTYPE}}"

labels=()
for onequal in "${quals[@]}"; do
  case ${onequal} in
    e[679]|e1[0-9]|c[0-9])
      basequal=${onequal}
      ;;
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
rm -rf ${working_dir}/copyBack 
mkdir -p ${working_dir}/copyBack || exit 1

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
    if want_unsupported; then
      echo "Building unsupported ${basequal} on `uname -s`${OSnum} due to \$CET_BUILD_UNSUPPORTED=${CET_BUILD_UNSUPPORTED}"
    else
      # Don't normally support GCC builds on MacOS.
      msg="${basequal} build not supported on `uname -s`${OSnum} -- export CET_BUILD_UNSUPPORTED=1 to override."
      echo "$msg"
      echo "$msg" > "${working_dir}/copyBack/skipping_build"
      exit 0
    fi
  fi
elif [[ "${flvr}" == slf6 ]] && have_label py3; then
  if want_unsupported; then
    echo "Building unsupported Python3 build on SLF6 due to \$CET_BUILD_UNSUPPORTED=${CET_BUILD_UNSUPPORTED}"
  else
    msg="Python3 builds not supported on SLF6 -- export CET_BUILD_UNSUPPORTED=1 to override."
    echo "${msg}"
    echo "${msg}" > "${working_dir}/copyBack/skipping_build"
    exit 0
  fi
fi

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
shortdotver=`echo ${dotver} | cut -f1-2 -d"."`

echo "building the art distribution for ${version} ${dotver} ${qual_set} ${build_type}"
echo "build flavor is ${flvr}"
echo ""

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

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

set -x

cd ${blddir} || exit 1

echo
echo "begin build"
echo
(( ${#labels[@]} > 0 )) && lopt=-l
"./buildFW" -t -b "${basequal}" \
  ${lopt} $(IFS=:; printf '%s' "${labels[*]}") \
 "${blddir}" "${build_type}" "art-${version}" || \
 { mv "${blddir}/"*.log  "${working_dir}/copyBack/"
   exit 1 
 }

# find canvas version
canver=`ls canvas_base-cfg* | cut -f3 -d"-" | sed -e 's/\./_/g'`

# generate canvas manifests
(( ${#labels[@]} > 0 )) && lopt=-l
"./buildFW" -t -b "${basequal}" \
  ${lopt} $(IFS=:; printf '%s' "${labels[*]}") \
 "${blddir}" "${build_type}" "canvas_base-v${canver}" || \
 { mv "${blddir}/"*.log  "${working_dir}/copyBack/"
   exit 1 
 }
(( ${#labels[@]} > 0 )) && lopt=-l
"./buildFW" -t -b "${basequal}" \
  ${lopt} $(IFS=:; printf '%s' "${labels[*]}") \
 "${blddir}" "${build_type}" "canvas_product_stack-v${canver}" || \
 { mv "${blddir}/"*.log  "${working_dir}/copyBack/"
   exit 1 
 }

echo
echo "move files"
echo
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/*.bz2  ${working_dir}/copyBack/
mv ${blddir}/*.txt  ${working_dir}/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
