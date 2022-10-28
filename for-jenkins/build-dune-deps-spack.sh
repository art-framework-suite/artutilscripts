#!/bin/sh

# Set up spack configured to install into a ups like directory structure
git clone https://github.com/FNALssi/spack-infrastructure $1/spack-infrastructure
export PATH=$PATH:$1/spack-infrastructure/bin
make_spack -u $1
source $1/setup-env.sh
cat <<EOF >> $1/spack/current/NULL/etc/spack/packages.yaml
  cmake:
    target:
      - x86_64
    compiler:
      - gcc@9.3.0
    externals:
      - spec:  "cmake @3.24.1 os=scientific7 "
        prefix: /cvmfs/larsoft.opensciencegrid.org/products/cmake/v3_24_1/Linux64bit+3.10-2.17/
  py-pybind11:
    target:
      - x86_64
    compiler:
      - gcc@9.3.0
    externals:
      - spec: "py-pybind11 @2.6.2 os=scientific7 "
        prefix: /cvmfs/larsoft.opensciencegrid.org/products/pybind11/v2_6_2
  boost:
    target:
      - x86_64
    compiler:
      - gcc@9.3.0
    externals:
      - spec: "boost @1.73.0 os=scientific7 "
        prefix: /cvmfs/larsoft.opensciencegrid.org/products/boost/v1_73_0
  hdf5:
    target:
      - x86_64
    compiler:
      - gcc@9.3.0
    externals:
      - spec: "hdf5 @1.12.0 ~mpi "
        prefix: /cvmfs/larsoft.opensciencegrid.org/products/hdf5/v1_12_0b/Linux64bit+3.10-2.17-e20-prof/
  zlib:
    externals: [{spec: zlib@1.2.7, prefix: /usr}]
EOF
ls /cvmfs/fermilab.opensciencegrid.org/
export PATH=$PATH:/cvmfs/larsoft.opensciencegrid.org/products/cmake/v3_24_1/Linux64bit+3.10-2.17/bin
spack compiler add --scope site /cvmfs/fermilab.opensciencegrid.org/packages/external/gcc/9.3.0/linux-scientific7-x86_64-gcc-4.8.5-arqo2nne2somynanmkuhpgjpx6xa53gi/bin
spack compiler list
cd $1
spack gpg init
if [ -n "$SPACK_BUILDCACHE_SECRET" ]; then
  keyid="$(spack gpg trust "$SPACK_BUILDCACHE_SECRET" 2>&1 | sed -Ene '1 s&^gpg: key ([^:]+).*$&\1&p')"
  extra_buildcache_opts+=(--key "$keyid")
else
  extra_buildcache_opts+=(-u)
  extra_install_opts+=(--no-check-signature)
fi
spack gpg list --signing
curl -OL https://github.com/DUNE-DAQ/daq-release/files/9826459/spack-repo-hdf5libs-dunedaq-v3.2.0.tar.gz
tar xvzf spack-repo-hdf5libs-dunedaq-v3.2.0.tar.gz
git clone -b dingpf/gcc12 https://github.com/DUNE-DAQ/daq-release.git
rsync -auv daq-release/spack-repos/externals/ spack-repo-hdf5libs-dunedaq-v3.2.0/
spack repo add --scope site $PWD/spack-repo-hdf5libs-dunedaq-v3.2.0/

# Install the dependencies with spack
spack spec -I ers%gcc@9.3.0 arch=x86_64
spack install --no-cache ers%gcc@9.3.0 arch=x86_64
spack spec -I highfive%gcc@9.3.0^hdf5@1.12.0~mpi arch=x86_64
spack install --no-cache highfive%gcc@9.3.0^hdf5@1.12.0~mpi arch=x86_64
spack spec -I nlohmann-json%gcc@9.3.0 arch=x86_64
spack install --no-cache nlohmann-json%gcc@9.3.0 arch=x86_64
spack module ups_version refresh -y ers highfive nlohmann-json daq-cmake
spack module ups_table refresh -y ers highfive nlohmann-json daq-cmake
spack buildcache create ${extra_buildcache_opts[*]:+"${extra_buildcache_opts[@]}"} -a -d ${WORKSPACE:-$PWD}/copyBack daq-cmake
spack buildcache create ${extra_buildcache_opts[*]:+"${extra_buildcache_opts[@]}"} -a -d ${WORKSPACE:-$PWD}/copyBack nlohmann-json
spack buildcache create ${extra_buildcache_opts[*]:+"${extra_buildcache_opts[@]}"} -a -d ${WORKSPACE:-$PWD}/copyBack highfive
spack buildcache create ${extra_buildcache_opts[*]:+"${extra_buildcache_opts[@]}"} -a -d ${WORKSPACE:-$PWD}/copyBack ers
