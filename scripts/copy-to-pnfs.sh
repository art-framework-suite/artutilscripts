#!/usr/bin/env bash

# copy files from SciSoft to /pnfs/scisoft
# this must be done as user scisoft on oink
# transfer the directory structure from SciSoft to /pnfs/scisoft
#
# This script will accept a single file, but not wildcards.

usage()
{
  echo "Usage: $(basename ${0}) <scisoft_directory>"
  echo "       copy all files in the  <scisoft_directory> tree"
}

check_directory()
{
  this_dir=${1}
  if [ -z ${this_dir} ];then
     echo "ERROR: check_directory called without an argument"
  fi
  dir_file_list=`/bin/ls ${this_dir}`
  for fn in ${dir_file_list}; do
    check_file_type  ${this_dir}/${fn}
  done
}

make_directory()
{
  local this_dir=${1}
  # make the directory if it does not exist
  local pnfs_dir=`echo ${this_dir} | sed -e s%${scisoft_top}%${pnfs_top}%`
  ##echo "scisoft directory ${this_dir}"
  ##echo "checking diretory ${pnfs_dir}"
  if [ ! -d ${pnfs_dir} ]; then
     echo "make ${pnfs_dir}"
     mkdir -p ${pnfs_dir}
  fi
}

copy_file()
{
  file_to_copy=${1}
  if [ -z ${file_to_copy} ];then
     echo "ERROR: copy_file called without an argument"
  fi
  # make the directory if it does not exist
  sci_dir=`dirname ${file_to_copy}`
  pnfs_dir=`echo ${sci_dir} | sed -e s%${scisoft_top}%${pnfs_top}%`
  ##echo "scisoft directory ${sci_dir}"
  ##echo "checking diretory ${pnfs_dir}"
  if [ ! -d ${pnfs_dir} ]; then
     echo "make ${pnfs_dir}"
     mkdir -p ${pnfs_dir}
  fi
  pnfs_file=`echo ${file_to_copy} | sed -e s%${scisoft_top}%${pnfs_top}%`
  if [ ! -e ${pnfs_file} ]; then
    echo "copying ${file_to_copy} to ${pnfs_file}"
    cp ${file_to_copy} ${pnfs_file}
  fi
}


check_file_type()
{
  this_file=${1}
  if [ -z ${this_file} ];then
     echo "ERROR: check_file_type called without an argument"
  fi
  ##echo "check_file_type called for ${this_file}"
  if [ -d ${this_file} ]; then
     ##echo "found directory ${this_file}"
     ##check_directory ${this_file}
     make_directory ${this_file}
  elif [ -f ${this_file} ]; then
     ##echo "found file ${this_file}"
     copy_file ${this_file}
  else
     echo "${this_file} is of unknown type"
  fi
}

find_pnfs_top()
{
pnfs_top="UNKOWN"
if [[ ${scisoft_directory} == "/nasroot/SciSoft/packages/"* ]]; then
  pnfs_top="/pnfs/scisoft/packages/"
  scisoft_top="/nasroot/SciSoft/packages/"
elif [[ ${scisoft_directory} == "/nasroot/SciSoft/bundles/"* ]]; then
  pnfs_top="/pnfs/scisoft/bundles/"
  scisoft_top="/nasroot/SciSoft/bundles/"
elif [[ ${scisoft_directory} == "/nasroot/SciSoft/reference_tarballs/"* ]]; then
  pnfs_top="/pnfs/scisoft/reference_tarballs"
  scisoft_top="/nasroot/SciSoft/reference_tarballs"
else
  echo "ERROR: the directory MUST be in /nasroot/SciSoft/ packages, bundles, or reference_tarballs"
  usage
  exit 1
fi
if [[ ${pnfs_top} == "UNKOWN" ]]; then
  echo "ERROR: unsupported directory ${scisoft_directory}"
  echo "ERROR: the directory MUST be in /nasroot/SciSoft/packages/ or /nasroot/SciSoft/bundles/"
  usage
  exit 1
fi
}

check_files()
{
echo "checking files in ${scisoft_directory}"
#file_list=`/bin/ls ${scisoft_directory}`
file_list=`/bin/find ${scisoft_directory}`
for fn in ${file_list}; do
  ##echo "checking ${fn} in ${scisoft_directory}"
  if [ -e ${fn} ]; then
    check_file_type  ${fn}
  else
    echo "${fn} does not exist"
    #check_file_type  ${scisoft_directory}/${fn}
  fi
done
}

my_username=`whoami`
my_host=`hostname`
if [[ ${my_username} != "scisoft" ]]; then
  echo "ERROR: you must be logged in as scisoft on oink to use this script"
  exit 1
fi
if [[ ${my_host} != "oink.fnal.gov" ]]; then
  echo "ERROR: you must be logged in as scisoft on oink to use this script"
  exit 1
fi
if (( $# < 1 )); then
  usage
  exit 1
fi

for scisoft_directory in $@; do
  find_pnfs_top
  check_files
done


exit 0

