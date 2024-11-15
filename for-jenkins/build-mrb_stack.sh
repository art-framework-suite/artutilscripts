#!/bin/bash

# build both debug and prof for a set of qualifiers

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <clhep version>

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
version="${1:-${MVER}}"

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

export UPS_OVERRIDE='-H Linux64bit+3.10-2.17'

echo "building mrb_stack ${version}"

cd ${blddir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW || exit 1
chmod +x buildFW

cd ${blddir} || exit 1

echo
echo "begin build"
echo

qual_list="e20"
for qual_set in ${qual_list}
do
  for build_type in prof
  do
    set -x
    ./buildFW -t -b ${qual_set} ${blddir} ${build_type} mrb_stack-${version} || \
     { mv ${blddir}/*.log  ${working_dir}/copyBack/
       exit 1 
     }
    set +x
  done
done

echo
echo "move files"
echo

mv "${blddir}/"*source* "${srcdir}/"
mv "${blddir}/"*.{txt,bz2*}  "${working_dir}/copyBack/"

echo
echo "cleanup"
echo

rm -rf "${blddir}" "${srcdir}"

exit 0

