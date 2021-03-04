#!/bin/sh

usage()
{
  print_version
  cat 1>&2 <<EOF
Usage: $(basename ${0}) <directory>
       Provide full path to directory
EOF
}

print_version()
{
  echo "${0##*/} 1.00.01"
}

print_header()
{
echo '<!--#set var="META_TITLE" value="SciSoft"-->'
echo '<!--#set var="PAGE_HEADER" value="Scientific Software for Relocatable UPS"-->'
echo '<!--#set var="BODY_CLASSES" value="section-default"-->'

echo '<!--#include virtual="/fnalincludes/wide-page-top.html"-->'

##echo '<h2 class="page-title">Scientific Software for Relocatable UPS</h2>'
echo '<h2 class="page-title">'
echo '<button><a href="https://scisoft.fnal.gov/">SciSoft</a></button>'
echo '<button><a href="https://scisoft.fnal.gov/scisoft/bundles/">Bundles</a></button>'
echo '<button><a href="https://scisoft.fnal.gov/scisoft/packages/">Packages</a></button></h2>'
}
print_footer()
{
echo '<script language="Javascript">'
echo 'document.write("Last Modified: " + document.lastModified +"");'
echo '</script>'
echo '&nbsp;&nbsp;These pages maintained by the SciSoft Team:&nbsp;<a class="email" href="mailto:scisoft-team@fnal.gov">scisoft-team@fnal.gov</a>'

echo '<!--#include virtual="/fnalincludes/page-bottom.html"-->'
}

find_depth()
{
  fname=$(basename ${bundledir})
  ##echo "building index for ${fname} at ${bundledir}, directory ${bundledir}"
  darray=(`echo ${bundledir} | sed -e s'%/% %g'`)
  dsize=${#darray[@]}
  ##echo "darray ${darray[@]} has size ${dsize}"
  for i in ${!darray[@]}; do
    ##echo "element $i is ${darray[$i]}"
    if [[ ${darray[$i]} == "bundles" ]]; then
      ##echo "this is a bundle"
      have_bundle=$i
      depth=$((${dsize}-${i}-1))
    elif [[ ${darray[$i]} == "packages" ]]; then
      ##echo "this is a package"
      have_package=$i
      depth=$((${dsize}-${i}-1))
    fi
  done
  ##echo "found bundle ${have_bundle}, package  ${have_package} at depth ${depth}"
  if [ -z ${have_bundle} ] && [ -z ${have_package} ]; then
    echo "ERROR: unrecognized directory type ${bundledir}"
    echo "Recognized directory paths must include bundles or packages"
    echo "Please specify a full directory path"
    exit 1
  fi
  if (( ${depth} == 0 )); then
    ##echo "building top level ${fname} index"
    toptype=${fname}
    want_size=no
    want_reverse=no
  elif (( ${depth} == 1 )); then
    ##echo "building index for package or bundle ${fname}"
    pkgname=${fname}
    want_size=no
    if [[ ${fname} == "tools" ]]; then
      want_reverse=no
    else
      want_reverse=yes
    fi
  elif (( ${depth} == 2 )); then
    pkgname=${darray[${dsize}-2]}
    vname=${fname}
    ##echo "building index for ${pkgname} ${fname}"
    if [[ ${have_package} ]]; then
      want_size=yes
    else
      want_size=no
    fi
    want_reverse=no
  else
    pkgname=${darray[${dsize}-${depth}]}
    vname=${darray[${dsize}-${depth}+1]}
    ##echo "generic index for ${pkgname} ${vname} ${fname}"
    want_size=no
    want_reverse=no
  fi
}

#################################3

bundledir=${1}
if [ -z ${bundledir} ]; then
  usage
  exit 1
fi
find_depth
cd ${bundledir}
(
    print_header
    if [[ ${toptype} ]]; then
      echo "<h3>SciSoft ${fname}</h3>"
    elif [[ ${have_package} ]]; then
      if [[ ${vname} ]]; then
        echo "<h3>index of the SciSoft ${pkgname} ${vname} package directory</h3>"
      else
        echo "<h3>SciSoft ${pkgname} packages</h3>"
      fi
    elif [[ ${have_bundle} ]]; then
      if [[ ${fname} == "tools" ]]; then
        echo "<h3>SciSoft ${fname}</h3>"
      elif [[ ${vname} ]]; then
        if [[ ${fname} == ${vname} ]]; then
          echo "<h3>index of the SciSoft ${pkgname} ${vname} bundle directory</h3>"
        else
          echo "<h3>index of the SciSoft ${pkgname} ${vname} ${fname} directory</h3>"
        fi
      else
        echo "<h3>SciSoft ${pkgname} bundles</h3>"
      fi
    else
      echo "ERROR: something is wrong, this is neither a package nor a bundle"
      exit 1
    fi
    echo "<table>"
    if [[ ${want_size} == "yes" ]]; then
      echo "<tr><th>Name</th><th>Date</th><th>Size</th></tr>"
    else
      echo "<tr><th>Name</th><th>Date</th></tr>"
    fi
    if [[ ${want_reverse} == "yes" ]]; then
      file_list=`ls -1 -r`
    else
      file_list=`ls -1`
    fi
    for i in ${file_list}
    do 
      if [[ ${i} != index.html ]]; then
        last_mod=`du -d0 --time=ctime $i | cut -f2 | cut -f1 -d" "`
        if [[ ${want_size} == "yes" ]]; then
           fsz=`du -h $i| cut -f1`
           echo "<tr><td><a href=$i>$i</a></td><td>${last_mod}</td><td>${fsz}</td></tr>" 
        else
           echo "<tr><td><a href=$i>$i</a></td><td>${last_mod}</td></tr>" 
        fi
      fi
    done 
    echo "</table>"
    print_footer
) > index.html

exit 0

