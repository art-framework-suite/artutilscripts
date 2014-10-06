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

  qual_set         Supported qualifier sets: s5:e6 s5:e5 s4:e6 s4:e5 s3:e5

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
basever=v1_12_01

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
  s3:e5) 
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

echo "building art distributions for ${version} ${dotver} ${qual_set}"

flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
echo "flavor is ${flvr}"

qualdir=`echo ${qual_set} | sed -e 's%:%-%'`

set -x
working_dir=/data/build/art-${dotver}/${qualdir}/${build_type}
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

# we are going to pull binaries from a previous release
curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/projects/art/${basever}/pullProducts-${basever} || exit 1
chmod +x pullProducts-${basever}

# pulling binaries from the previous release
./pullProducts-${basever} ${working_dir} ${flvr} artdev ${basequal} ${build_type} 
./pullProducts-${basever} ${working_dir} ${flvr} mu2e ${basequal} ${build_type} 
./pullProducts-${basever} ${working_dir} ${flvr} novaddt ${sver}-${basequal} ${build_type} 
./pullProducts-${basever} ${working_dir} ${flvr} nu ${sver}-${basequal} ${build_type} 

# pulling new binaries if they exist
./pullProducts-${version} ${working_dir} ${flvr} artdev ${basequal} ${build_type}
./pullProducts-${version} ${working_dir} ${flvr} mu2e ${basequal}  ${build_type}
./pullProducts-${version} ${working_dir} ${flvr} novaddt ${sver}-${basequal} ${build_type} 
./pullProducts-${version} ${working_dir} ${flvr} nu ${sver}-${basequal} ${build_type} 

echo
echo "begin build"
echo
./buildFW-${version} -t -b ${basequal} ${working_dir} ${build_type} artdev || exit 1
./buildFW-${version} -t -b ${basequal} -s ${squal} ${working_dir} ${build_type} mu2e || exit 1
./buildFW-${version} -t -b ${basequal} -s ${squal} ${working_dir} ${build_type} novaddt || exit 1
./buildFW-${version} -t -b ${basequal} -s ${squal} ${working_dir} ${build_type} nu || exit 1

exit 0
