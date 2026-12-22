cmake_minimum_required(VERSION 3.18)
project(mujoco_usd_standalone LANGUAGES C CXX)

file(TO_CMAKE_PATH "${MUJOCO_SOURCE_DIR}" MUJOCO_SOURCE_DIR)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

include(GNUInstallDirs)

find_package(mujoco REQUIRED)
add_library(mujoco INTERFACE)
target_link_libraries(mujoco INTERFACE mujoco::mujoco)

find_package(tinyxml2 REQUIRED)
add_library(tinyxml2 INTERFACE)
target_link_libraries(tinyxml2 INTERFACE tinyxml2::tinyxml2)

list(APPEND CMAKE_MODULE_PATH "${MUJOCO_SOURCE_DIR}/cmake")
include(third_party_deps/openusd)

add_subdirectory("${MUJOCO_SOURCE_DIR}/src/experimental/usd" usd)
add_subdirectory("${MUJOCO_SOURCE_DIR}/plugin/usd_decoder" usd_decoder)
