#!/bin/bash

# given a product name, version, and optionally qualifiers, 
# generate the expected distribution tarball name

usage()
{
  cat 1>&2 <<EOF
Usage: $(basename ${0}) [-h]
       $(basename ${0}) <options> <product_name> <product_version>

Options:

  -h    This help.
  -q     Qualifiers (e.g. e7:nu:prof)

Arguments:

  product_name     Product name, e.g., larcore
  product_version  Product version, e.g., v04_12_00

EOF
}

function tar_qualstring() {
  local dop=$(printf "${1}" | tr ':' '\n' | \
              grep -e '^\(debug\|prof\|opt\)$' 2>/dev/null)
#  local squals=($(printf "${1}" | tr ':' '\n' | \
#                  grep -v -e "^${dop}\$" 2>/dev/null | sort) ${dop})
  local squals=($(printf "${1}" | tr ':' '\n' | \
                  grep -v -e "^${dop}\$" 2>/dev/null) ${dop})
  echo "${squals[@]}" | tr ' ' '-'
}

while getopts :q:h OPT; do
  case ${OPT} in
    q)
      qual_string="-q $OPTARG"
      ;;
    h)
      usage
      exit 0
      ;;
    *)
      usage
      exit 1
  esac
done
shift `expr $OPTIND - 1`
OPTIND=1

product_name="${1}"
product_version="${2}"

if [ -z ${product_name} ]
then
   echo "ERROR: please specify a product name"
   usage
   exit 1
fi
if [ -z ${product_version} ]
then
   echo "INFO: no version specified, listing all versions"
fi

if [ -z ${UPS_DIR} ]
then
   echo "ERROR: please setup ups"
   exit 1
fi
source `${UPS_DIR}/bin/ups setup ${SETUP_UPS}`

echo "INFO: checking $PRODUCTS for ${product_name} ${product_version} ${qual_string}"
echo

ups list -aK+ ${product_name} ${product_version} ${qual_string} | while read line
do
  ##echo "parsing $line"
  words=($(echo $line | tr " " "\n"))
  product=$(echo ${words[0]} | tr -d \"[:space:] )
  version=$(echo ${words[1]} | tr -d [:space:]\" )
  dotversion=`echo ${version} | sed -e 's/_/./g' | sed -e 's/^v//'`
  flvr=$(echo ${words[2]} | tr -d \"[:space:] )
  quals=$(echo ${words[3]} | tr -d \"[:space:] )
  tarquals=$(tar_qualstring "${quals}")
    if [ "${product}" = "ups" ]; then
        mytar=${product}-${dotversion}-${flvr}${tarquals:+-${tarquals}}.tar.bz2
    elif [ "${flvr}" = "Linux64bit+2.6-2.5" ]; then
        mytar=${product}-${dotversion}-slf5-x86_64${tarquals:+-${tarquals}}.tar.bz2
    elif [ "${flvr}" = "Linux64bit+2.6-2.12" ]; then
        mytar=${product}-${dotversion}-slf6-x86_64${tarquals:+-${tarquals}}.tar.bz2
    elif [ "${flvr}" = "Linux64bit+3.13-2.19" ]; then
        mytar=${product}-${dotversion}-u14-x86_64${tarquals:+-${tarquals}}.tar.bz2
    elif [ "${flvr}" = "Darwin64bit+13" ]; then
        mytar=${product}-${dotversion}-d13-x86_64${tarquals:+-${tarquals}}.tar.bz2
    elif [ "${flvr}" = "Darwin64bit+14" ]; then
        mytar=${product}-${dotversion}-d14-x86_64${tarquals:+-${tarquals}}.tar.bz2
    elif [ "${flvr}" = "NULL" ]; then
        mytar=${product}-${dotversion}-noarch${tarquals:+-${tarquals}}.tar.bz2
    else
        echo "ERROR: unrecognized product flavor --${flvr}--"
        exit 1
    fi
  echo "${product} ${version} ${quals} ${mytar}"
done || exit $?


exit 0

