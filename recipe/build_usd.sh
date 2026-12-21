#!/bin/sh
set -ex

rm -rf build_usd
mkdir build_usd
cd build_usd

cmake ${CMAKE_ARGS} -GNinja \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS:BOOL=ON \
      -DMUJOCO_SOURCE_DIR="${SRC_DIR}" \
      -Dpxr_DIR="${PREFIX}" \
      -DPython3_EXECUTABLE="${PYTHON}" \
      -DMUJOCO_PYTHON_SITE_DIR="${SP_DIR}" \
      -DFETCHCONTENT_SOURCE_DIR_NEWTON-USD-SCHEMAS="${SP_DIR}" \
      "${RECIPE_DIR}/usd_standalone"

cmake --build . --config Release
cmake --build . --config Release --target install

cp "${SP_DIR}"/newton_usd_schemas-*.dist-info/licenses/LICENSE* "${SRC_DIR}/NEWTON_USD_SCHEMAS_LICENSE.md"
