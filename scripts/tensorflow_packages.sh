#!/bin/sh

package_dir="${1}"

[[ -n "$package_dir" ]] && \
  [[ -d "${package_dir}" ]] && \
  [[ -w "${package_dir}" ]] || \
  { echo "ERROR: Could not write to specified product directory \"${package_dir}\"." 1>&2; exit 1; }

export PATH=$PATH:${package_dir}/spack-infrastructure/bin

source ${package_dir}/setup-env.sh

# Install the dependencies with spack
spack install --cache-only libpng@1.6.37%gcc@4.8.5\ arch=x86_64
spack install --cache-only libjpeg-turbo@2.1.0%gcc@4.8.5\ arch=x86_64
spack install --cache-only giflib@5.2.1%gcc@4.8.5\ arch=x86_64
spack module ups_version refresh -y libjpeg-turbo@2.1.0 libpng@1.6.37 giflib@5.2.1 zlib@1.2.7
spack module ups_table refresh -y libjpeg-turbo@2.1.0 libpng@1.6.37 giflib@5.2.1 zlib@1.2.7

