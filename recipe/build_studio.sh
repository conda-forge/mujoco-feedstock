#!/bin/sh
set -ex

rm -rf build_studio
mkdir build_studio
cd build_studio

cmake ${CMAKE_ARGS} -GNinja \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS:BOOL=ON \
      -DMUJOCO_SOURCE_DIR="${SRC_DIR}" \
      "${RECIPE_DIR}/studio_standalone"

cmake --build . --config Release --target install

cd "${SRC_DIR}/python/studio"
bash -xe make_sdist.sh
cd dist
export CMAKE_GENERATOR=Ninja
export MUJOCO_PATH="${PREFIX}"
export MUJOCO_CMAKE_ARGS="-DMUJOCO_PYTHON_USE_SYSTEM_PYBIND11:BOOL=ON -DCMAKE_PROJECT_mujoco_python_INCLUDE=${SRC_DIR}/build_studio/StudioCxxPreload.cmake ${CMAKE_ARGS} -DCMAKE_PROJECT_TOP_LEVEL_INCLUDES=${RECIPE_DIR}/fetchcontent_to_find_package_provider.cmake"
python -m pip install --no-deps mujoco_studio-*.tar.gz

mkdir -p "${SP_DIR}/mujoco/studio/assets"
cp -r "${SRC_DIR}/build_studio/bin/assets/." "${SP_DIR}/mujoco/studio/assets/"
