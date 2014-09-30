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
     sver=v1_12_01
  ;;
  s5:e6) 
     basequal=e6
     squal=s5
     sver=v1_12_01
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
  debug)
  btopt=-d 
  ;;
  prof) 
  btopt=-p 
  ;;
  *)
    usage
    exit 1
esac

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building artextensions for ${version} ${dotver} ${basequal} ${build_type}"

flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
echo "flavor is ${flvr}"

qualdir=`echo ${basequal} | sed -e 's%:%-%'`

working_dir=/data/build/artextensions-${dotver}/${qualdir}/${build_type}
if [ ! -d ${working_dir} ]
then
 mkdir -p ${working_dir}
fi

project=artextensions
cd ${working_dir} || exit 1
# checkout the source code
  curl --fail --silent --location --insecure \
   "http://cdcvs.fnal.gov/cgi-bin/git_archive.cgi/cvs/projects/${project}.${version}.tbz2" \
   > "${project}.${version}.tbz2" || \
   { echo "ERROR: Unable to obtain source from Redmine for ${project} ${version}" 1>&2; exit 1; }
mkdir ${project}-code
cd ${project}-code
tar xf ${working_dir}/${project}.${version}.tbz2
cd ${working_dir} || exit 1


if [ "${squal}" = "s5" ]
then
  curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/projects/art/${sver}/pullProducts-${sver} || exit 1
  chmod +x pullProducts-${sver}
  # source code tarballs MUST be pulled first
  ./pullProducts-${sver} ${working_dir} source artdev || exit 1
  # pulling binaries is allowed to fail
  ./pullProducts-${sver} ${working_dir} ${flvr} artdev ${basequal} ${build_type} 
  ./pullProducts-${sver} ${working_dir} ${flvr} nu s5-${basequal} ${build_type} 
elif [ "${squal}" = "s3" ]
then
  curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/projects/art/${sver}/pullProducts-${sver} || exit 1
  chmod +x pullProducts-${sver}
  # source code tarballs MUST be pulled first
  ./pullProducts-${sver} ${working_dir} source artdev || exit 1
  # pulling binaries is allowed to fail
  ./pullProducts-${sver} ${working_dir} ${flvr} artdev ${basequal} ${build_type} 
  ./pullProducts-${sver} ${working_dir} ${flvr} nu ${basequal} ${build_type} 
 # have to get some s5 parts (cetbuildtools)
  curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/projects/art/v1_12_01/pullProducts-v1_12_01 || exit 1
  chmod +x pullProducts-v1_12_01
  # pulling binaries is allowed to fail
  ./pullProducts-v1_12_01 ${working_dir} ${flvr} artdev ${basequal} ${build_type} 
else
    usage
    exit 1
fi
echo
echo "begin build"
echo

source "${working_dir}/setup"

  sourcedir="${working_dir}/${project}-code"
  builddir="${working_dir}/${project}/${version}/build/"
  mkdir -p "${builddir}" || \
   { echo "ERROR: Unable to make build directory ${builddir}" 1>&2; exit 1; }
  echo "INFO: Installing ${project} ${version}."
  cd ${builddir} 
  source "${sourcedir}/ups/setup_for_development" ${btopt} ${qual_set} || exit $?
  buildtool -c -I ${working_dir} -A -R || exit $?
  mv "${project}-"*.tar.bz2 "${working_dir}"

unsetup_all

  source "${sourcedir}/ups/setup_for_development" ${btopt} ${qual_set}:nu || exit $?
  buildtool -c -I ${working_dir} -A -R || exit $?
  mv "${project}-"*.tar.bz2 "${working_dir}"


exit 0
