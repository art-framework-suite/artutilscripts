#!/bin/sh

# Set up spack configured to install into a ups like directory structure
git clone https://github.com/FNALssi/spack-infrastructure $1/spack-infrastructure
cd $1/spack-infrastructure
git checkout v2_17_01_01
cd -
export PATH=$PATH:$1/spack-infrastructure/bin
make_spack --minimal -u $1
cp -p $1/patchelf/*/*/bin/patchelf $1/spack-infrastructure/bin/
source $1/setup-env.sh
echo
type patchelf
echo
echo "packages:" >> $1/spack/current/NULL/etc/spack/packages.yaml
echo "  zlib:" >> $1/spack/current/NULL/etc/spack/packages.yaml
echo "    externals: [{spec: zlib@1.2.7, prefix: /usr}]"  >> $1/spack/current/NULL/etc/spack/packages.yaml

# Install the dependencies with spack
spack install --cache-only libpng@1.6.37%gcc@4.8.5\ arch=x86_64
spack install --cache-only libjpeg-turbo@2.1.0%gcc@4.8.5\ arch=x86_64
spack install --cache-only giflib@5.2.1%gcc@4.8.5\ arch=x86_64
spack module ups_version refresh -y libjpeg-turbo@2.1.0 libpng@1.6.37 giflib@5.2.1 zlib@1.2.7
spack module ups_table refresh -y libjpeg-turbo@2.1.0 libpng@1.6.37 giflib@5.2.1 zlib@1.2.7
