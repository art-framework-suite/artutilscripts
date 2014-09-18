#!/bin/bash

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <version> <qual_set> 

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

version=${1}
qual_set="${2}"

case ${qual_set} in
  s5:e5) 
     basequal=e5
     squal=s5
  ;;
  s5:e6) 
     basequal=e6
     squal=s5
  ;;
  s4:e5) 
     basequal=e5
     squal=s4
     sver=v1_11_03
  ;;
  s4:e6) 
     basequal=e6
     squal=s4
     sver=v1_11_03
  ;;
  s3) 
     basequal=e5
     squal=s3
     sver=v1_10_00b
  ;;
  *)
    usage
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building artdev for ${version} ${dotver} ${qual_set}"

flvr=d`uname -r | cut -f1 -d"."`
echo "pull for ${flvr}"

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

set -x
working_dir=/Users/garren/jenkins/workspace/art-release
if [ ! -d ${working_dir} ]
then
 mkdir -p ${working_dir}
fi
cd ${working_dir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/projects/art/${version}/pullProducts-${version} || exit 1
chmod +x pullProducts-${version}
# source code tarballs MUST be pulled first
./pullProducts-${version} ${working_dir} source artdev || \
      { cat 1>&2 <<EOF
ERROR: pull of artdev failed
EOF
        exit 1
      }
./pullProducts-${version} ${working_dir} source mu2e || exit 1
./pullProducts-${version} ${working_dir} source novaddt || exit 1
./pullProducts-${version} ${working_dir} source nu || exit 1
# pulling binaries is allowed to fail
./pullProducts-${version} ${working_dir} ${flvr} artdev ${basequal} debug
./pullProducts-${version} ${working_dir} ${flvr} artdev ${basequal} prof
echo
echo "begin debug build"
echo
./buildFW-${version} -t -b ${basequal} ${working_dir} debug artdev || exit 1
./buildFW-${version} -t -b ${basequal} ${working_dir} debug mu2e || exit 1
./buildFW-${version} -t -b ${basequal} -s ${squal} ${working_dir} debug novaddt || exit 1
./buildFW-${version} -t -b ${basequal} -s ${squal} ${working_dir} debug nu || exit 1
echo
echo "begin prof build"
echo
./buildFW-${version} -t -b ${basequal} ${working_dir} prof artdev || exit 1
./buildFW-${version} -t -b ${basequal} ${working_dir} prof mu2e || exit 1
./buildFW-${version} -t -b ${basequal} -s ${squal} ${working_dir} prof novaddt || exit 1
./buildFW-${version} -t -b ${basequal} -s ${squal} ${working_dir} prof nu || exit 1

exit 0
