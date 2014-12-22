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

echo "building nu for ${version} ${dotver} ${qual_set} ${build_type}"

flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
echo "flavor is ${flvr}"

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

set -x
working_dir=/data/build/nu-${dotver}/${qualdir}/${build_type}
if [ ! -d ${working_dir} ]
then
 mkdir -p ${working_dir}
fi
cd ${working_dir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${working_dir} source nu-${version}
# pulling binaries is allowed to fail
./pullProducts ${working_dir} ${flvr} art-v1_12_05 ${qual_set} ${build_type} 
./pullProducts ${working_dir} ${flvr} mu2e-v1_12_05 ${qual_set} ${build_type} 
./pullProducts ${working_dir} ${flvr} novaddt-v1_04_08 ${qual_set} ${build_type} 
./pullProducts ${working_dir} ${flvr} nu-${version} ${qual_set} ${build_type} 
echo
echo "begin build"
echo
./buildFW -t -b ${qual_set} -s s6 ${working_dir} ${build_type} nu-${version} || exit 1

exit 0
