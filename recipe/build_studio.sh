#!/bin/sh
set -ex

rm -rf build_studio
mkdir build_studio
cd build_studio

SITE_PACKAGES=$("${PYTHON}" -c "import sysconfig; print(sysconfig.get_path('purelib'))")

cmake ${CMAKE_ARGS} -GNinja \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS:BOOL=ON \
      -DMUJOCO_SOURCE_DIR="${SRC_DIR}" \
      -DMUJOCO_STUDIO_FONTS_DIR="${SRC_DIR}/studio_fonts" \
      -DPython3_EXECUTABLE="${PYTHON}" \
      -DMUJOCO_PYTHON_SITE_DIR="${SITE_PACKAGES}" \
      "${RECIPE_DIR}/studio_standalone"

cmake --build . --config Release --target install
