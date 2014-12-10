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
ls /cvmfs/oasis.opensciencegrid.org/fermilab/echo ""
echo "can we find fermi cvmfs?"
ls /cvmfs/fermilab.opensciencegrid.org/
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

exit 0
