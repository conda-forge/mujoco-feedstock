# Dependency provider for the Emscripten (WASM) build of mujoco-studio-wasm.
# The native unvendoring patches (0002, 0017, 0018, 0019) switch Qhull,
# tinyxml2, ccd, absl, tinyobjloader, miniz and lodepng to find_package().
# Since conda-forge does not ship emscripten-wasm32 builds of these C++
# libraries, this provider intercepts those find_package() calls during the
# WASM build and builds them from the local vendored source directories in
# WASM_DEPS_DIR.

if(NOT DEFINED WASM_DEPS_DIR)
  message(FATAL_ERROR "WASM_DEPS_DIR must be defined when using wasm_deps_provider.cmake")
endif()

macro(wasm_deps_provider method package_name)
  if("${method}" STREQUAL "FIND_PACKAGE")
    if("${package_name}" STREQUAL "Qhull")
      if(NOT TARGET qhullstatic_r)
        add_subdirectory("${WASM_DEPS_DIR}/qhull" "${CMAKE_BINARY_DIR}/_wasm_deps/qhull" EXCLUDE_FROM_ALL)
        target_include_directories(
          qhullstatic_r INTERFACE "$<BUILD_INTERFACE:${WASM_DEPS_DIR}/qhull/src/libqhull_r>"
        )
      endif()
      set(Qhull_FOUND TRUE CACHE INTERNAL "")
    elseif("${package_name}" STREQUAL "tinyxml2")
      if(NOT TARGET tinyxml2)
        add_subdirectory("${WASM_DEPS_DIR}/tinyxml2" "${CMAKE_BINARY_DIR}/_wasm_deps/tinyxml2" EXCLUDE_FROM_ALL)
      endif()
      set(tinyxml2_FOUND TRUE CACHE INTERNAL "")
    elseif("${package_name}" STREQUAL "ccd")
      if(NOT TARGET ccd)
        add_subdirectory("${WASM_DEPS_DIR}/ccd" "${CMAKE_BINARY_DIR}/_wasm_deps/ccd" EXCLUDE_FROM_ALL)
      endif()
      set(ccd_FOUND TRUE CACHE INTERNAL "")
    elseif("${package_name}" STREQUAL "tinyobjloader")
      if(NOT TARGET tinyobjloader)
        add_subdirectory("${WASM_DEPS_DIR}/tinyobjloader" "${CMAKE_BINARY_DIR}/_wasm_deps/tinyobjloader" EXCLUDE_FROM_ALL)
      endif()
      set(tinyobjloader_FOUND TRUE CACHE INTERNAL "")
    elseif("${package_name}" STREQUAL "miniz")
      if(NOT TARGET miniz)
        set(CMAKE_POLICY_VERSION_MINIMUM 3.16)
        add_subdirectory("${WASM_DEPS_DIR}/miniz" "${CMAKE_BINARY_DIR}/_wasm_deps/miniz" EXCLUDE_FROM_ALL)
      endif()
      set(miniz_FOUND TRUE CACHE INTERNAL "")
    elseif("${package_name}" STREQUAL "lodepng")
      if(NOT TARGET lodepng)
        add_library(lodepng STATIC "${WASM_DEPS_DIR}/lodepng/lodepng.cpp")
        target_include_directories(lodepng PUBLIC "${WASM_DEPS_DIR}/lodepng")
      endif()
      set(lodepng_FOUND TRUE CACHE INTERNAL "")
    elseif("${package_name}" STREQUAL "absl")
      if(NOT TARGET absl::core_headers)
        add_subdirectory("${WASM_DEPS_DIR}/abseil-cpp" "${CMAKE_BINARY_DIR}/_wasm_deps/abseil-cpp" EXCLUDE_FROM_ALL)
      endif()
      set(absl_FOUND TRUE CACHE INTERNAL "")
    else()
      find_package(${package_name} ${ARGN} BYPASS_PROVIDER)
    endif()
  endif()
endmacro()

cmake_language(
  SET_DEPENDENCY_PROVIDER wasm_deps_provider
  SUPPORTED_METHODS FIND_PACKAGE
)
