#!/bin/sh
set -ex

rm -rf build_studio
mkdir build_studio
cd build_studio

cmake ${CMAKE_ARGS} -GNinja \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS:BOOL=ON \
      -DMUJOCO_SOURCE_DIR="${SRC_DIR}" \
      -DPython3_EXECUTABLE="${PYTHON}" \
      -DMUJOCO_PYTHON_SITE_DIR="${SP_DIR}" \
      "${RECIPE_DIR}/studio_standalone"

cmake --build . --config Release --target install
