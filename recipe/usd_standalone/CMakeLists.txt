cmake_minimum_required(VERSION 3.18)
project(mujoco_usd_standalone LANGUAGES C CXX)

include(GNUInstallDirs)

find_package(mujoco REQUIRED)
add_library(mujoco INTERFACE)
target_link_libraries(mujoco INTERFACE mujoco::mujoco)

find_package(tinyxml2 REQUIRED)
add_library(tinyxml2 INTERFACE)
target_link_libraries(tinyxml2 INTERFACE tinyxml2::tinyxml2)

# Conda-forge OpenUSD's MaterialXTargets/pxrTargets require OpenGL::GL.
find_package(OpenGL)

list(APPEND CMAKE_MODULE_PATH "${MUJOCO_SOURCE_DIR}/cmake")
include(third_party_deps/openusd)

get_filename_component(USD_INSTALL_ROOT "${pxr_DIR}/lib" ABSOLUTE)

add_subdirectory("${MUJOCO_SOURCE_DIR}/src/experimental/usd" usd)
add_subdirectory("${MUJOCO_SOURCE_DIR}/plugin/usd_decoder" usd_decoder)
