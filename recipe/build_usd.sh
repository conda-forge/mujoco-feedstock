#!/bin/sh
set -ex

if [[ "${target_platform}" == osx-* ]]; then
    # See https://conda-forge.org/docs/maintainer/knowledge_base.html#newer-c-features-with-old-sdk
    CXXFLAGS="${CXXFLAGS} -D_LIBCPP_DISABLE_AVAILABILITY"
fi

rm -rf build_usd
mkdir build_usd
cd build_usd

cmake ${CMAKE_ARGS} -GNinja \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS:BOOL=ON \
      -DMUJOCO_SOURCE_DIR="${SRC_DIR}" \
      -Dpxr_DIR="${PREFIX}" \
      -DPython3_EXECUTABLE="${PYTHON}" \
      -DFETCHCONTENT_SOURCE_DIR_NEWTON-USD-SCHEMAS="${SP_DIR}" \
      "${RECIPE_DIR}/usd_standalone"

cmake --build . --config Release --target install

cp "${SP_DIR}"/newton_usd_schemas-*.dist-info/licenses/LICENSE* "${SRC_DIR}/NEWTON_USD_SCHEMAS_LICENSE.md"

cd "${SRC_DIR}/python/usd"
bash -xe make_sdist.sh
cd dist
export CMAKE_GENERATOR=Ninja
export MUJOCO_PATH="${PREFIX}"
export MUJOCO_PLUGIN_PATH="${PREFIX}/bin/mujoco_plugin"
export MUJOCO_CMAKE_ARGS="-DMUJOCO_PYTHON_USE_SYSTEM_PYBIND11:BOOL=ON -Dpxr_DIR=${PREFIX} ${CMAKE_ARGS} -DCMAKE_PROJECT_TOP_LEVEL_INCLUDES=${RECIPE_DIR}/fetchcontent_to_find_package_provider.cmake"
python -m pip install --no-deps mujoco_usd-*.tar.gz
