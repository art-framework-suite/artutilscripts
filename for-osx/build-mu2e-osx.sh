#!/bin/bash

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <working_dir> <version> <qual_set> 

Options:

  -h    This help.

Arguments:

  version

  qual_set         Supported qualifier sets: e5, e6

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

working_dir=${1}
version=${2}
qual_set="${3}"
basever=v1_12_02

case ${qual_set} in
  e5) sver=s5 ;;
  e6) sver=s5 ;;
  *)
    usage
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building mu2e for ${version} ${dotver} ${qual_set} "

flvr=d`uname -r | cut -f1 -d"."`
echo "pull for ${flvr}"

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

set -x
##working_dir=/Users/garren/jenkins/workspace/art-release
if [ ! -d ${working_dir} ]
then
 mkdir -p ${working_dir}
fi
cd ${working_dir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${working_dir} source mu2e-${version} || exit 1
# pulling binaries is allowed to fail
./pullProducts ${working_dir} ${flvr} art-${version} ${qual_set} debug
./pullProducts ${working_dir} ${flvr} art-${version} ${qual_set} prof
echo
echo "begin debug build"
echo
./buildFW -t -b ${qual_set} -s ${sver} ${working_dir} debug mu2e-${version} || exit 1
echo
echo "begin prof build"
echo
./buildFW -t -b ${qual_set} -s ${sver} ${working_dir} prof mu2e-${version} || exit 1

exit 0
