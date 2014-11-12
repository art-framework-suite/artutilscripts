#!/bin/bash

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set> <build_type>

Options:

  -h    This help.

Arguments:

  version

  qual_set         Supported qualifier sets: e5, e6

  build_type       debug, prof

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

version=${1}
qual_set="${2}"
build_type=${3}

case ${qual_set} in
  e5) ;;
  e6) ;;
  *)
    usage
    exit 1
esac

case ${build_type} in
  debug) ;;
  prof) ;;
  *)
    usage
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building artdev for ${version} ${dotver} ${qual_set} ${build_type}"

flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
echo "flavor is ${flvr}"

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

set -x
working_dir=/data/build/artdev-${dotver}/${qualdir}/${build_type}
if [ ! -d ${working_dir} ]
then
 mkdir -p ${working_dir}
fi
cd ${working_dir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/art/${version}/pullProducts || exit 1
chmod +x pullProducts
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/projects/art/v1_12_02/pullProducts-v1_12_02 || exit 1
chmod +x pullProducts-v1_12_02
# source code tarballs MUST be pulled first
./pullProducts ${working_dir} source artdev-${version} || \
      { cat 1>&2 <<EOF
ERROR: pull of artdev-${version} failed
EOF
        exit 1
      }
# pull the artbase buildconfig - this will fail
./pullProducts ${working_dir} source artbase-${version}

# pulling binaries is allowed to fail
./pullProducts-v1_12_02 ${working_dir} ${flvr} artdev ${qual_set} ${build_type} 
./pullProducts ${working_dir} ${flvr} artdev-${version} ${qual_set} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${qual_set} ${working_dir} ${build_type} artdev-${version} || exit 1

exit 0
