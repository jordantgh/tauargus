find_package(SWIG 4 REQUIRED)
find_package(Java 17 REQUIRED COMPONENTS Development)
find_package(JNI REQUIRED COMPONENTS JVM)

set(TAUARGUS_GENERATED_JAVA_DIR
    "${CMAKE_BINARY_DIR}/generated-java" CACHE PATH "Generated Java source directory")
file(MAKE_DIRECTORY "${TAUARGUS_GENERATED_JAVA_DIR}")

set(TAUARGUS_COMMON_COMPILE_OPTIONS -O2 -fPIC -fno-strict-aliasing)
set(TAUARGUS_RPATH "$ORIGIN")

function(tauargus_configure_native target output_name)
  set_target_properties("${target}" PROPERTIES
    OUTPUT_NAME "${output_name}"
    INSTALL_RPATH "${TAUARGUS_RPATH}"
    BUILD_RPATH "${TAUARGUS_RPATH}")
  target_compile_features("${target}" PRIVATE cxx_std_11)
  target_compile_options("${target}" PRIVATE ${TAUARGUS_COMMON_COMPILE_OPTIONS})
endfunction()

set(CSP_SOURCES
  "${TAUARGUS_CSP_SOURCE_DIR}/src/Cspbridg.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/Cspcard.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/Cspmain.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/Cspnet.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/Jjsolver.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/MT1RC.C"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/My_time.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspback.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspbranc.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspcapa.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspcover.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspdebug.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspgomo.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspheur.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspprep.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspprice.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspsep.c"
  "${TAUARGUS_CSP_SOURCE_DIR}/src/cspsolve.c")
set_source_files_properties(${CSP_SOURCES} PROPERTIES LANGUAGE CXX)
add_library(tauargus_csp SHARED ${CSP_SOURCES})
tauargus_configure_native(tauargus_csp CSPlibSCIP)
target_compile_definitions(tauargus_csp PRIVATE MICROSOFT2 VSCIP soplex)
target_include_directories(tauargus_csp PRIVATE
  "${TAUARGUS_CSP_SOURCE_DIR}/src"
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src"
  "${TAUARGUS_SCIP_INCLUDE_DIR}"
  "${TAUARGUS_SOPLEX_INCLUDE_DIR}")
target_link_libraries(tauargus_csp PRIVATE
  tauargus_scip tauargus_objscip tauargus_lpispx2 tauargus_nlpi_cppad tauargus_soplex m)

set(CRP_SOURCES
  "${TAUARGUS_CRP_SOURCE_DIR}/src/crpSmain.c"
  "${TAUARGUS_CRP_SOURCE_DIR}/src/crpSaudit.c"
  "${TAUARGUS_CRP_SOURCE_DIR}/src/WrapCRP.c")
add_library(tauargus_crp SHARED ${CRP_SOURCES})
set_target_properties(tauargus_crp PROPERTIES LINKER_LANGUAGE CXX)
tauargus_configure_native(tauargus_crp CRP)
target_compile_options(tauargus_crp PRIVATE -fcommon)
target_compile_definitions(tauargus_crp PRIVATE SCIPV DYNAMIC)
target_include_directories(tauargus_crp PRIVATE
  "${TAUARGUS_CRP_SOURCE_DIR}/src"
  "${TAUARGUS_SCIP_INCLUDE_DIR}"
  "${TAUARGUS_SOPLEX_INCLUDE_DIR}")
target_link_libraries(tauargus_crp PRIVATE
  tauargus_scip tauargus_objscip tauargus_lpispx2 tauargus_nlpi_cppad tauargus_soplex m)

function(tauargus_add_swig_library target component swg wrapper package output_name)
  set(source_dir "${TAUARGUS_${component}_SOURCE_DIR}")
  set(java_dir "${TAUARGUS_GENERATED_JAVA_DIR}/tauargus/extern/${package}")
  set(wrapper_file "${CMAKE_BINARY_DIR}/generated/${component}/${wrapper}")
  file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/generated/${component}" "${java_dir}")
  add_custom_command(
    OUTPUT "${wrapper_file}"
    COMMAND "${SWIG_EXECUTABLE}" ${ARGN} -c++ "-I${source_dir}/src" -java
            -package "tauargus.extern.${package}"
            -outdir "${java_dir}" -o "${wrapper_file}" "${source_dir}/${swg}"
    DEPENDS "${source_dir}/${swg}"
    VERBATIM)
  add_library("${target}" SHARED ${wrapper_file})
  set_source_files_properties("${wrapper_file}" PROPERTIES GENERATED TRUE)
  target_include_directories("${target}" PRIVATE "${source_dir}/src" ${JNI_INCLUDE_DIRS})
  tauargus_configure_native("${target}" "${output_name}")
  set("TAUARGUS_${component}_JAVA_DIR" "${java_dir}" PARENT_SCOPE)
  set("TAUARGUS_${component}_WRAPPER" "${wrapper_file}" PARENT_SCOPE)
endfunction()

tauargus_add_swig_library(tauargus_tauhitas tauhitas hitasctrl.swg HiTaSCtrl_wrap.cpp
  tauhitas TauHitas)
target_compile_definitions(tauargus_tauhitas PRIVATE SECBOUNDS LPSC)
target_compile_options(tauargus_tauhitas PRIVATE -Wno-unused-function)
target_include_directories(tauargus_tauhitas PRIVATE
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src"
  "${TAUARGUS_SCIP_INCLUDE_DIR}"
  "${TAUARGUS_SOPLEX_INCLUDE_DIR}"
  ${JNI_INCLUDE_DIRS})
target_sources(tauargus_tauhitas PRIVATE
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src/ALList.cpp"
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src/AMiscFunc.cpp"
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src/AMyLoadProb.cpp"
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src/ATabs.cpp"
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src/Adefs.cpp"
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src/Ahier.cpp"
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src/Amyio.cpp"
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src/HiTaSCtrl.cpp"
  "${TAUARGUS_tauhitas_SOURCE_DIR}/src/WrapCSP.cpp")
target_link_libraries(tauargus_tauhitas PRIVATE
  tauargus_csp tauargus_scip tauargus_objscip tauargus_lpispx2 tauargus_nlpi_cppad tauargus_soplex)

tauargus_add_swig_library(tauargus_taurounder taurounder RounderCtrl.swg RounderCtrl_wrap.cpp
  taurounder TauRounder "-D__declspec(attribute)=")
target_compile_options(tauargus_taurounder PRIVATE -Wno-unused-function "-D__declspec(attribute)=")
target_include_directories(tauargus_taurounder PRIVATE
  "${TAUARGUS_taurounder_SOURCE_DIR}/src" ${JNI_INCLUDE_DIRS})
target_sources(tauargus_taurounder PRIVATE
  "${TAUARGUS_taurounder_SOURCE_DIR}/src/RounderCtrl.cpp")
target_link_libraries(tauargus_taurounder PRIVATE tauargus_crp)

tauargus_add_swig_library(tauargus_libtauargus libtauargus src/TauArgusJava.swg
  TauArgusJava_wrap.cpp dataengine TauArgusJava)
target_include_directories(tauargus_libtauargus PRIVATE
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src" ${JNI_INCLUDE_DIRS})
target_sources(tauargus_libtauargus PRIVATE
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/AMPL.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/Code.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/DataCell.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/General.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/Ghmiter.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/Hitas.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/JJFormat.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/Properties.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/PTable.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/PTableCont.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/SubCodeList.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/Table.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/TauArgus.cpp"
  "${TAUARGUS_libtauargus_SOURCE_DIR}/src/Variable.cpp")
