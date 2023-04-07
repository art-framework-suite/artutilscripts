#!/bin/sh

# Set up spack configured to install into a ups like directory structure

package_dir="${1}"

[[ -n "$package_dir" ]] && \
  [[ -d "${package_dir}" ]] && \
  [[ -w "${package_dir}" ]] || \
  { echo "ERROR: Could not write to specified product directory \"${package_dir}\"." 1>&2; exit 1; }

git clone -b v2_17_01_01 https://github.com/FNALssi/spack-infrastructure ${package_dir}/spack-infrastructure
export PATH=$PATH:${package_dir}/spack-infrastructure/bin
make_spack --minimal -u ${package_dir}
cp -p ${package_dir}/patchelf/*/*/bin/patchelf ${package_dir}/spack-infrastructure/bin/

source ${package_dir}/setup-env.sh
echo "packages:" >> ${package_dir}/spack/current/NULL/etc/spack/packages.yaml
echo "  zlib:" >> ${package_dir}/spack/current/NULL/etc/spack/packages.yaml
echo "    externals: [{spec: zlib@1.2.7, prefix: /usr}]"  >> ${package_dir}/spack/current/NULL/etc/spack/packages.yaml

