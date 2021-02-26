#/bin/bash
# edit package and version

# don't forget to fix the source code tarball
package=tensorflow
pkgver=v2_3_1
pkgdotver=2.3.1

working_dir=/home/garren/scratch/playground/fixit/${package}
pdir=/SciSoft/packages/${package}/${pkgver} 
# cleanup
rm -rf ${working_dir}
# clean working dir
mkdir -p ${working_dir} || exit 1
cd ${working_dir} || exit 1

set -x
for OS in sl7
do
  for qual in c7 e19 e20
  do
      tardir=${working_dir}/${OS}/${qual}
      mkdir -p ${tardir} || exit 1
      if [[ ${OS} == sl7 ]] ; then
        ls ${pdir}/${package}-${pkgdotver}-${OS}-x86_64-${qual}.tar.bz2
        cd ${tardir} || exit 1
        tar xf ${pdir}/${package}-${pkgdotver}-${OS}-x86_64-${qual}.tar.bz2 || exit 1
        cp -p /home/garren/scratch/playground/fixit/ups/* ${tardir}/${package}/${pkgver}/ups/ || exit 1
        tar cjf ${working_dir}/${package}-${pkgdotver}-${OS}-x86_64-${qual}.tar.bz2 . || exit 1
      fi
  done
done
set +x

exit 0

