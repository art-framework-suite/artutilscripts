#!/bin/bash

# see if we can get some useful diagnostic information

OS=`uname -s`
echo 
echo "system information"
if [ "${OS}" = "Darwin" ]
then
  vm_stat
  echo
  hostinfo
  # check XCode version
  xcodebuild -version
  xcode-select -v
elif [ "${OS}" = "Linux" ]
then 
  free -m
fi
echo 

# possible refinement
#vm_stat | perl -ne '/page size of (\d+)/ and $size=$1; /Pages\s+([^:]+)[^\d]+(\d+)/ and printf("%-16s % 16.2f Mi\n", "$1:", $2 * $size / 1048576);'

exit 0

