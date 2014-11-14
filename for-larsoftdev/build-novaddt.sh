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

case ${build_type} in
  debug) ;;
  prof) ;;
  *)
    usage
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building novaddt-${version} for ${version} ${dotver} ${basequal} ${build_type}"

flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
echo "flavor is ${flvr}"

qualdir=`echo ${basequal} | sed -e 's%:%-%'`

set -x
working_dir=/data/build/novaddt-${dotver}/${qualdir}/${build_type}
if [ ! -d ${working_dir} ]
then
 mkdir -p ${working_dir}
fi
cd ${working_dir} || exit 1
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/pullProducts || exit 1
chmod +x pullProducts
# source code tarballs MUST be pulled first
./pullProducts ${working_dir} source novaddt-${version} || exit 1
# s3 and s4 are using the old build style
if [ "${squal}" = "s3" ]
then
  curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/projects/art/${sver}/pullProducts-${sver} || exit 1
  chmod +x pullProducts-${sver}
  # source code tarballs MUST be pulled first
  ./pullProducts-${sver} ${working_dir} source novaddt || exit 1
  # pulling binaries is allowed to fail
  ./pullProducts-${sver} ${working_dir} ${flvr} artdev ${basequal} ${build_type} 
elif [ "${squal}" = "s4" ]
then
  curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/projects/art/${sver}/pullProducts-${sver} || exit 1
  chmod +x pullProducts-${sver}
  # source code tarballs MUST be pulled first
  ./pullProducts-${sver} ${working_dir} source novaddt-${version} || exit 1
  # pulling binaries is allowed to fail
  ./pullProducts-${sver} ${working_dir} ${flvr} artdev ${basequal} ${build_type} 
else
  # pulling binaries is allowed to fail
  ./pullProducts ${working_dir} ${flvr} art-v1_12_04 ${basequal} ${build_type} 
fi
echo
echo "begin build"
echo
./buildFW -t -b ${basequal} -s ${squal} ${working_dir} ${build_type} novaddt-${version} || exit 1

exit 0
