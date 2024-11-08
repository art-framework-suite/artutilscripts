#!/bin/bash

# pull source code in $WORKSPACE/source
# build in $WORKSPACE/build
# copyback directory is $WORKSPACE/copyBack

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       env WORKSPACE=<workspace> GVER=<geant4 version> QUAL=<qualifier> BUILDTYPE=<debug|prof> $(basename ${0})
       Optional VECGEOMK=yes will eneable building with VecGeom extension 
       Optional LQUAL=none will disable qt and mt builds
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

working_dir=${WORKSPACE}
version=${GVER}
qual_set="${QUAL}"
lqual="${LQUAL}"
build_type=${BUILDTYPE}
vecgeom=${VECGEOM}

if [[ "${qual_set}" =~ ^([ec])([0-9]+)$ ]]; then
  basequal=${qual_set}
else
  echo "ERROR: unrecognized qualifier ${qual_set}"
  usage
  exit 1
fi

case ${build_type} in
  debug) ;;
  prof) ;;
  *)
    echo "ERROR: unrecognized build type ${build_type}"
    usage
    exit 1
esac

export UPS_OVERRIDE='-H Linux64bit+3.10-2.17'

dotver=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`

echo "building the geant4 distribution for ${version} ${dotver} ${qual_set} ${build_type}"

# create copyBack so artifact copy does not fail on early exit
rm -rf $WORKSPACE/copyBack 
mkdir -p $WORKSPACE/copyBack || exit 1

# check XCode
if [[ `uname -s` == Darwin ]] 
then
  OSnum=`uname -r | cut -f1 -d"."`
  xver=`xcodebuild -version | grep Xcode | cut -f2 -d" " | cut -f1 -d"."`
  xcver=`xcodebuild -version | grep Xcode`
  if [[ ${basequal} == e* ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}"
    echo "${basequal} build not supported on `uname -s`${OSnum} with ${xcver}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
  # disable unsupported El Capitan c2 builds
  if [[ ${basequal} == c* ]] && [[ ${OSnum} < 16 ]]
  then
    echo "${basequal} build not supported on `uname -s`${OSnum}"
    echo "${basequal} build not supported on `uname -s`${OSnum}" > $WORKSPACE/copyBack/skipping_build
    exit 0
  fi
fi

OS=`uname`
if [ "${OS}" = "Linux" ]
then
  id=`lsb_release -is`
  if [ "${id}" = "Ubuntu" ]
  then
    flvr=u`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
  else
    flvr=slf`lsb_release -r | sed -e 's/[[:space:]]//g' | cut -f2 -d":" | cut -f1 -d"."`
  fi
elif [ "${OS}" = "Darwin" ]
then
  flvr=d`uname -r | cut -f1 -d"."`
else 
  echo "ERROR: unrecognized operating system ${OS}"
  exit 1
fi
echo "build flavor is ${flvr}"
echo ""

# create working directories
srcdir=${working_dir}/source
blddir=${working_dir}/build
# start with clean directories
(cd "${working_dir}"; ls -l; du -sh *)
rm -rf ${blddir}
rm -rf ${srcdir}
# now make the dfirectories
mkdir -p ${srcdir} || exit 1
mkdir -p ${blddir} || exit 1
(cd "${working_dir}"; ls -l; du -sh *)

##buildFW="${WORKSPACE}/artutilscripts/tools/buildFW"

if [ -z "${lqual}" ]; then
   mtqual="-l mt"
   qtqual="-l qt"
   vgqual="-l vg"
   mtvgqual="-l mt:vg"
elif [[ "${lqual}" == "none" ]]; then
   localqual=""
else
   mtqual="${lqual}:mt"
   qtqual="${lqual}:qt"
   vgqual="${lqual}:vg"
   mtvgqual="${lqual}:mt:vg"
fi

set -x

# now start the build
cd ${blddir} || exit 1

curl --fail --silent --location --insecure -O http://scisoft.fnal.gov/scisoft/bundles/tools/buildFW || exit 1
chmod +x buildFW

echo
echo "begin build"
echo
 ./buildFW -t -b ${basequal} ${localqual} ${blddir} ${build_type} geant4-${version} || \
{ mv ${blddir}/*.log  $WORKSPACE/copyBack/
  mv ${blddir}/*source* ${srcdir}/
  mv ${blddir}/*noarch* ${srcdir}/
  mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
  exit 1 
}

if [[ "${vecgeom}" == "yes"  ]]; then

  # VecGeom-based option
   ./buildFW -t -b ${basequal} ${vgqual} ${blddir} ${build_type} geant4-${version} || \
  { mv ${blddir}/*.log  $WORKSPACE/copyBack/
    mv ${blddir}/*source* ${srcdir}/
    mv ${blddir}/*noarch* ${srcdir}/
    mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
    exit 1 
  }

fi

if [[ "${lqual}" != "none" ]]; then
  # multi threaded option
   ./buildFW -t -b ${basequal} ${mtqual} ${blddir} ${build_type} geant4-${version} || \
  { mv ${blddir}/*.log  $WORKSPACE/copyBack/
    mv ${blddir}/*source* ${srcdir}/
    mv ${blddir}/*noarch* ${srcdir}/
    mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
    exit 1 
  }

#  # VecGeom-based option
#   ./buildFW -t -b ${basequal} ${vgqual} ${blddir} ${build_type} geant4-${version} || \
#  { mv ${blddir}/*.log  $WORKSPACE/copyBack/
#    mv ${blddir}/*source* ${srcdir}/
#    mv ${blddir}/*noarch* ${srcdir}/
#    mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
#    exit 1 
#  }

  if [[ "${vecgeom}" == "yes" ]]; then
   # VecGeom-based multi threaded option
   ./buildFW -t -b ${basequal} ${mtvgqual} ${blddir} ${build_type} geant4-${version} || \
   { mv ${blddir}/*.log  $WORKSPACE/copyBack/
    mv ${blddir}/*source* ${srcdir}/
    mv ${blddir}/*noarch* ${srcdir}/
    mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
    exit 1 
   }
  fi

  # QT on SLF7 only
  if [[ ${flvr} == slf7 ]]; then
   ./buildFW -t -b ${basequal} ${qtqual} ${blddir} ${build_type} geant4-${version} || \
   { mv ${blddir}/*.log  $WORKSPACE/copyBack/
     mv ${blddir}/*source* ${srcdir}/
     mv ${blddir}/*noarch* ${srcdir}/
     mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
     exit 1 
   }
  fi
fi

echo
echo "move files"
echo
mv ${blddir}/*source* ${srcdir}/
mv ${blddir}/*noarch* ${srcdir}/
mv ${blddir}/*.bz2  $WORKSPACE/copyBack/
mv ${blddir}/*.txt  $WORKSPACE/copyBack/
echo
echo "cleanup"
echo
rm -rf ${blddir}
rm -rf ${srcdir}

exit 0
