#!/bin/bash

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
      [[ "${label}" == "${wanted}" ]] && return 0
    done
  done
  return 1
}

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <stan version> <qual_set> <build_type>
       env WORKSPACE=<workspace> NUVER=<nutools version> STVER=<stan version> QUAL=<qual_set> BUILDTYPE=<debug|prof> $(basename ${0}) 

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
version="${1:-${NUVER}}"
stan_version="${2:-${STVER}}"
qual_set="${3:-${QUAL}}"
oIFS=${IFS}; IFS=:; quals=(${qual_set//-/:}); IFS=$oIFS; unset oIFS
build_type="${4:-${BUILDTYPE}}"

labels=()
for onequal in "${quals[@]}"; do
  if [[ "${onequal}" =~ ^([ecs])([0-9]+)$ ]]; then
    case ${BASH_REMATCH[1]} in
      c|e) basequal=${onequal};;
      s) squal=${onequal};;
    esac
  elif [[ "${onequal}" == s11[1-9]a ]]; then
    squal=${onequal}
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
elif [[ "${flvr}" == slf6 ]]; then
  if have_label py2; then
       echo "Building unsupported Python2 build on SLF6"
  else
    if want_unsupported; then
      echo "Building unsupported Python3 build on SLF6 due to \$CET_BUILD_UNSUPPORTED=${CET_BUILD_UNSUPPORTED}"
    else
      msg="Python3 builds not supported on SLF6 -- export CET_BUILD_UNSUPPORTED=1 to override."
      echo "${msg}"
      echo "${msg}" > "${working_dir}/copyBack/skipping_build"
      exit 0
    fi
  fi
fi

export UPS_OVERRIDE='-H Linux64bit+3.10-2.17'

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
shortdotver=`echo ${dotver} | cut -f1-2 -d"."`

echo "building the nu distribution for ${version} ${dotver} ${qual_set} ${build_type}"
echo "build flavor is ${flvr}"
echo ""

set -x

blddir=${working_dir}/build
srcdir=${working_dir}/source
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
echo "begin build"
echo
(( ${#labels[@]} > 0 )) && lopt=-l
./buildFW -t -b "${basequal}" \
  ${lopt} $(IFS=:; printf '%s' "${labels[*]}") \
 "${blddir}" "${build_type}" "stan-${stan_version}" || \
 { mv "${blddir}/"*.log  "${working_dir}/copyBack/"
   exit 1
 }
./buildFW -t -b "${basequal}" \
  ${lopt} $(IFS=:; printf '%s' "${labels[*]}") \
 "${blddir}" "${build_type}" "nubase-${version}" || \
 { mv "${blddir}/"*.log  "${working_dir}/copyBack/"
   exit 1 
 }
./buildFW -t -b "${basequal}" -s ${squal} \
  ${lopt} $(IFS=:; printf '%s' "${labels[*]}") \
 "${blddir}" "${build_type}" "nu-${version}" || \
 { mv "${blddir}/"*.log  "${working_dir}/copyBack/"
   exit 1 
 }

echo
echo "move files"
echo
mv "${blddir}/"*source* "${srcdir}/"
mv "${blddir}/"g*noarch* "${srcdir}/"
mv "${blddir}/"*.bz2  "${working_dir}/copyBack/"
mv "${blddir}/"*.txt  "${working_dir}/copyBack/"
echo
echo "cleanup"
echo
rm -rf "${blddir}"
rm -rf "${srcdir}"

exit 0
