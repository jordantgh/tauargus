#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SUPERBUILD_DIR=$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)
TAUARGUS_ROOT=${TAUARGUS_ROOT:-$(CDPATH= cd -- "${SUPERBUILD_DIR}/.." && pwd)}
BUILD_ROOT=${TAUARGUS_BUILD_ROOT:-${TAUARGUS_ROOT}/.tauargus-build/linux}
COMPONENTS_DIR=${TAUARGUS_COMPONENTS_DIR:-${BUILD_ROOT}/src}
LOCK_FILE=${TAUARGUS_COMPONENTS_LOCK:-${SUPERBUILD_DIR}/components.lock}
NATIVE_DIR=${TAUARGUS_NATIVE_DIR:-${BUILD_ROOT}/native}
GENERATED_JAVA_DIR=${TAUARGUS_GENERATED_JAVA_DIR:-${BUILD_ROOT}/generated-java}
SCIP_ROOT=${BUILD_ROOT}/scip-src
OBJECT_ROOT=${BUILD_ROOT}/objects
MAKEJOBS=${MAKEJOBS:-2}

# shellcheck disable=SC1090
. "${LOCK_FILE}"

JAVA_HOME=${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")}
JAVA_INCLUDE="-I${JAVA_HOME}/include -I${JAVA_HOME}/include/linux"

mkdir -p "${BUILD_ROOT}" "${NATIVE_DIR}" "${GENERATED_JAVA_DIR}"

# All removed directories are fixed descendants of BUILD_ROOT and contain only
# generated files. Recreating them keeps repeated builds deterministic.
case "${SCIP_ROOT}:${OBJECT_ROOT}" in
  "${BUILD_ROOT}"/*:"${BUILD_ROOT}"/*) ;;
  *) echo "Refusing unsafe build directories" >&2; exit 1 ;;
esac
rm -rf "${SCIP_ROOT}" "${OBJECT_ROOT}"
mkdir -p "${SCIP_ROOT}" "${OBJECT_ROOT}"
find "${NATIVE_DIR}" -mindepth 1 -maxdepth 1 -delete
find "${GENERATED_JAVA_DIR}" -mindepth 1 -delete

build_scip() {
  archive=${SCIP_ROOT}/${SCIP_ARCHIVE}

  if [ -n "${SCIP_ARCHIVE_PATH:-}" ]; then
    cp "${SCIP_ARCHIVE_PATH}" "${archive}"
  else
    wget -q -O "${archive}" "${SCIPOPTSUITE_URL}"
  fi

  echo "${SCIPOPTSUITE_SHA256}  ${archive}" | sha256sum -c -
  tar -xzf "${archive}" -C "${SCIP_ROOT}"

  suite=${SCIP_ROOT}/scipoptsuite-${SCIP_VERSION}
  tar -xzf "${suite}/soplex-${SOPLEX_VERSION}.tgz" -C "${suite}"
  tar -xzf "${suite}/scip-${SCIP_VERSION}.tgz" -C "${suite}"

  if ! make -C "${suite}/soplex-${SOPLEX_VERSION}" -j"${MAKEJOBS}" \
      SHARED=true GMP=false ZLIB=false READLINE=false OPT=opt \
      >"${BUILD_ROOT}/soplex-build.log" 2>&1; then
    cat "${BUILD_ROOT}/soplex-build.log"
    exit 1
  fi

  scip_dir=${suite}/scip-${SCIP_VERSION}
  mkdir -p "${scip_dir}/lib"
  ln -sf "../../soplex-${SOPLEX_VERSION}/src" "${scip_dir}/lib/spxinc"
  ln -sf "../../soplex-${SOPLEX_VERSION}/lib/libsoplex-${SOPLEX_VERSION}.linux.x86_64.gnu.opt.so" \
    "${scip_dir}/lib/libsoplex.linux.x86_64.gnu.opt.a"
  ln -sf "../../soplex-${SOPLEX_VERSION}/lib/libsoplex-${SOPLEX_VERSION}.linux.x86_64.gnu.opt.so" \
    "${scip_dir}/lib/libsoplex.linux.x86_64.gnu.opt.so"

  if ! make -C "${scip_dir}" -j"${MAKEJOBS}" \
      LPS=spx2 ZIMPL=false GMP=false ZLIB=false READLINE=false \
      SHARED=true OPT=opt >"${BUILD_ROOT}/scip-build.log" 2>&1; then
    cat "${BUILD_ROOT}/scip-build.log"
    exit 1
  fi

  cp -a "${suite}/soplex-${SOPLEX_VERSION}/lib/"*.so* "${NATIVE_DIR}/"
  cp -a "${scip_dir}/lib/"*.so* "${NATIVE_DIR}/"
}

compile_csp() {
  out=${OBJECT_ROOT}/CSP
  mkdir -p "${out}"
  cd "${COMPONENTS_DIR}/CSP"
  cxxflags="-O2 -w -fPIC -fno-strict-aliasing -std=c++11 -DMICROSOFT2 -DVSCIP -Dsoplex -I${COMPONENTS_DIR}/tauhitas/src ${SCIP_INCLUDE}"
  sources="src/Cspbridg.c src/Cspcard.c src/Cspmain.c src/Cspnet.c src/Jjsolver.c src/MT1RC.C src/My_time.c src/cspback.c src/cspbranc.c src/cspcapa.c src/cspcover.c src/cspdebug.c src/cspgomo.c src/cspheur.c src/cspprep.c src/cspprice.c src/cspsep.c src/cspsolve.c"
  objects=""
  for source_file in ${sources}; do
    object=${out}/$(basename "${source_file}").o
    # Word splitting is intentional: the upstream projects expose their flags
    # as traditional Make-style strings rather than shell arrays.
    # shellcheck disable=SC2086
    g++ -c ${cxxflags} -o "${object}" "${source_file}"
    objects="${objects} ${object}"
  done
  # shellcheck disable=SC2086
  g++ -shared -o "${NATIVE_DIR}/libCSPlibSCIP.so" ${objects} ${RPATH_FLAGS} ${SCIP_LIBS}
}

compile_crp() {
  out=${OBJECT_ROOT}/CRP
  mkdir -p "${out}"
  cd "${COMPONENTS_DIR}/CRP"
  cflags="-O2 -w -fPIC -fcommon -DSCIPV -DDYNAMIC ${SCIP_INCLUDE}"
  objects=""
  for source_file in src/crpSmain.c src/crpSaudit.c src/WrapCRP.c; do
    object=${out}/$(basename "${source_file}").o
    # shellcheck disable=SC2086
    gcc -c ${cflags} -o "${object}" "${source_file}"
    objects="${objects} ${object}"
  done
  # shellcheck disable=SC2086
  g++ -shared -o "${NATIVE_DIR}/libCRP.so" ${objects} ${RPATH_FLAGS} ${SCIP_LIBS}
}

compile_tauhitas() {
  out=${OBJECT_ROOT}/tauhitas
  generated=${GENERATED_JAVA_DIR}/tauargus/extern/tauhitas
  mkdir -p "${out}" "${generated}"
  cd "${COMPONENTS_DIR}/tauhitas"
  swig -c++ -I./src -java -package tauargus.extern.tauhitas \
    -outdir "${generated}" -o "${out}/HiTaSCtrl_wrap.cpp" hitasctrl.swg

  cxxflags="-O2 -w -fPIC -fno-strict-aliasing -std=c++11 -DSECBOUNDS -DLPSC -I./src ${SCIP_INCLUDE} ${JAVA_INCLUDE}"
  sources="src/ALList.cpp src/AMiscFunc.cpp src/AMyLoadProb.cpp src/ATabs.cpp src/Adefs.cpp src/Ahier.cpp src/Amyio.cpp src/HiTaSCtrl.cpp ${out}/HiTaSCtrl_wrap.cpp src/WrapCSP.cpp"
  objects=""
  for source_file in ${sources}; do
    object=${out}/$(basename "${source_file}").o
    # shellcheck disable=SC2086
    g++ -c ${cxxflags} -Wno-unused-function -o "${object}" "${source_file}"
    objects="${objects} ${object}"
  done
  # shellcheck disable=SC2086
  g++ -shared -o "${NATIVE_DIR}/libTauHitas.so" ${objects} ${RPATH_FLAGS} \
    -L"${NATIVE_DIR}" -lCSPlibSCIP ${SCIP_LIBS}
}

compile_taurounder() {
  out=${OBJECT_ROOT}/taurounder
  generated=${GENERATED_JAVA_DIR}/tauargus/extern/taurounder
  mkdir -p "${out}" "${generated}"
  cd "${COMPONENTS_DIR}/taurounder"
  # Upstream declares its public controller with Microsoft's __declspec.
  # Defining that declaration as empty is ordinary non-Windows toolchain
  # configuration: it lets us build the untouched, locked upstream source and
  # avoids carrying a source-only fork or rewriting the checkout during build.
  swig '-D__declspec(attribute)=' -c++ -I./src -java \
    -package tauargus.extern.taurounder \
    -outdir "${generated}" -o "${out}/RounderCtrl_wrap.cpp" RounderCtrl.swg

  cxxflags="-O2 -w -fPIC -fno-strict-aliasing -std=c++11 -D__declspec(attribute)= -I./src ${JAVA_INCLUDE}"
  objects=""
  for source_file in src/RounderCtrl.cpp "${out}/RounderCtrl_wrap.cpp"; do
    object=${out}/$(basename "${source_file}").o
    # shellcheck disable=SC2086
    g++ -c ${cxxflags} -Wno-unused-function -o "${object}" "${source_file}"
    objects="${objects} ${object}"
  done
  # shellcheck disable=SC2086
  g++ -shared -o "${NATIVE_DIR}/libTauRounder.so" ${objects} ${RPATH_FLAGS} \
    -L"${NATIVE_DIR}" -lCRP ${SCIP_LIBS}
}

compile_libtauargus() {
  out=${OBJECT_ROOT}/libtauargus
  generated=${GENERATED_JAVA_DIR}/tauargus/extern/dataengine
  mkdir -p "${out}" "${generated}"
  cd "${COMPONENTS_DIR}/libtauargus"
  swig -c++ -I./src -java -package tauargus.extern.dataengine \
    -outdir "${generated}" -o "${out}/TauArgusJava_wrap.cpp" src/TauArgusJava.swg

  cxxflags="-O2 -w -fPIC -fno-strict-aliasing -std=c++11 -I./src ${JAVA_INCLUDE}"
  objects=""
  for source_file in src/*.cpp; do
    case $(basename "${source_file}") in
      GhmiterANCO.cpp|NewTauArgus.cpp|StdAfx.cpp|TauArgCtrl.cpp|TauArgusJava_wrap.cpp) continue ;;
    esac
    object=${out}/$(basename "${source_file}").o
    # shellcheck disable=SC2086
    g++ -c ${cxxflags} -o "${object}" "${source_file}"
    objects="${objects} ${object}"
  done
  source_file=${out}/TauArgusJava_wrap.cpp
  object=${out}/TauArgusJava_wrap.cpp.o
  # shellcheck disable=SC2086
  g++ -c ${cxxflags} -o "${object}" "${source_file}"
  objects="${objects} ${object}"
  # shellcheck disable=SC2086
  g++ -shared -o "${NATIVE_DIR}/libTauArgusJava.so" ${objects} ${RPATH_FLAGS}
}

build_scip

SCIP_DIR=${SCIP_ROOT}/scipoptsuite-${SCIP_VERSION}/scip-${SCIP_VERSION}
SCIP_INCLUDE="-I${SCIP_DIR}/src -I${SCIP_DIR}/lib/spxinc"
SCIP_LIBS="-L${NATIVE_DIR} -lscip -lobjscip -llpispx2 -lnlpi.cppad -lsoplex -lm"
RPATH_FLAGS='-Wl,-rpath,$ORIGIN'

compile_csp
compile_crp
compile_tauhitas
compile_taurounder
compile_libtauargus

# SCIP creates some convenience links whose relative targets only make sense in
# its own build tree. Drop only those broken links; valid local SONAME links are
# retained and remain self-contained when the native directory is copied.
find "${NATIVE_DIR}" -maxdepth 1 -xtype l -delete

find "${NATIVE_DIR}" -maxdepth 1 -type f -name '*.so*' \
  -exec strip --strip-unneeded {} +
