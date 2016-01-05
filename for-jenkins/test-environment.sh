#!/bin/bash

working_dir=$WORKSPACE

echo "default workspace is $WORKSPACE"
echo ""
echo "result of printnenv"
printenv

echo ""
echo "result of df"
df

echo ""
echo "can we find oasis cvmfs?"
set -x
ls /cvmfs/oasis.opensciencegrid.org/fermilab/
ls /cvmfs/oasis.opensciencegrid.org/fermilab/products
ls /cvmfs/oasis.opensciencegrid.org/fermilab/mu2e
ls /cvmfs/oasis.opensciencegrid.org/mu2e
ls /cvmfs/mu2e.opensciencegrid.org/
set +x
echo ""
echo "can we find fermi cvmfs?"
set -x
ls /cvmfs/fermilab.opensciencegrid.org/
ls /cvmfs/fermilab.opensciencegrid.org/products
set +x
echo ""
echo "where am I right now?"
pwd

echo ""
echo "is there a lsb_release and what does it say?"
have_lsb_release=`which lsb_release | wc -w`
if [[ $have_lsb_release > 0 ]]
then
   lsb_release -a
fi
echo ""
echo "result of uname"
uname
uname -r
echo ""

OS=`uname`
(( result = 0 ))
if [ "${OS}" = "Linux" ]
then
  flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
        (( result = `cat /proc/cpuinfo 2>/dev/null | grep -c -e '^processor'` ))
elif [ "${OS}" = "Darwin" ]
then
  flvr=d`uname -r | cut -f1 -d"."`
        (( result = `sysctl -n hw.ncpu` ))
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "build flavor is ${flvr}"
echo ""
echo "have ${result} cores"
echo ""

./artutilscripts/for-jenkins/query-resources.sh


exit 0
