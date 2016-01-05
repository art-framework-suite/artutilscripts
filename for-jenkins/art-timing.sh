#!/bin/bash

# timing test
# the slaves have 32 cores


#working_dir=/data/build/artdev-${dotver}/${qualdir}/${build_type}
working_dir=${WORKSPACE}

blddir=${working_dir}/build
# start with clean directories
rm -rf ${blddir}
# now make the dfirectories
mkdir -p ${blddir} || exit 1

source /cvmfs/fermilab.opensciencegrid.org/products/larsoft/setup
setup git 
setup gitflow
setup mrb 
export MRB_PROJECT=art

cd ${blddir}
mrb newDev -v v1_17_05 -q e9:nu:prof
source localProducts_art_v1_17_05*/setup
cd $MRB_SOURCE
mrb g -r -t v1_17_05 art_suite
cd $MRB_BUILDDIR

mrb z
mrbsetenv
time buildtool -j20

mrb z
mrbsetenv
time buildtool -j2

mrb z
mrbsetenv
time buildtool -j4

mrb z
mrbsetenv
time buildtool -j6

mrb z
mrbsetenv
time buildtool -j10

mrb z
mrbsetenv
time buildtool -j20

exit 0

