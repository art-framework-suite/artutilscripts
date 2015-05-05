#!/bin/bash

echo ""
echo "result of df"
df -h

echo
pwd
echo

OS=`uname`
if [ "${OS}" = "Linux" ]
then
  du -sh /scratch/*
  echo
  du -sh /scratch/workspace/*
elif [ "${OS}" = "Darwin" ]
then
  du -sh /Users/macdev*
  echo
  du -sh /Users/macdev/workspace/*
else
  echo "unrecognized OS ${OS}"
fi
echo ""

