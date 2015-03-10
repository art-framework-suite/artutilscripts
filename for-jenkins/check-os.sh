#!/bin/bash

basequal=${1}

if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  if [[ ${OSnum} < 14 ]] && [[ ${basequal} != e7 ]]
  then
  echo "${basequal} build not supported on this platform"
  exit 0
  fi
fi

echo "building for ${basequal} on `uname -s`${OSnum}"

exit 0
