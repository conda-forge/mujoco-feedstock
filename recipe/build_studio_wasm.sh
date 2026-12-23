#!/bin/bash
set -ex

# Stage host Filament tools (matc, resgen, cmgen) from BUILD_PREFIX and
# pre-compile the .filamat shaders so Filament's WASM cross-build finds them
# under MUJOCO_NATIVE_BUILD_DIR.
HOST_TOOLS_DIR="${SRC_DIR}/build_wasm_host"
rm -rf "${HOST_TOOLS_DIR}" "${SRC_DIR}/build_wasm"
mkdir -p "${HOST_TOOLS_DIR}/bin" "${HOST_TOOLS_DIR}/src/render/filament/assets"

for tool in matc resgen cmgen; do
  ln -sf "${BUILD_PREFIX}/bin/${tool}" "${HOST_TOOLS_DIR}/bin/${tool}"
done

for mat_file in "${SRC_DIR}"/src/render/filament/assets/*.mat; do
  mat_name="$(basename "${mat_file}" .mat)"
  "${BUILD_PREFIX}/bin/matc" \
    --platform=all \
    --api=vulkan \
    --api=opengl \
    --variant-filter skinning \
    --optimize-size \
    --output "${HOST_TOOLS_DIR}/src/render/filament/assets/${mat_name}.filamat" \
    "${mat_file}"
done

# Stage Filament under build_wasm/_deps/filament-src so MuJoCo's relative
# IMPORT_EXECUTABLES_DIR ("../../") resolves to build_wasm/.
mkdir -p "${SRC_DIR}/build_wasm/_deps"
ln -s "${SRC_DIR}/wasm_deps/filament" "${SRC_DIR}/build_wasm/_deps/filament-src"

# Apply MuJoCo's Emscripten patches for qhull and ccd.
patch -d "${SRC_DIR}/wasm_deps/qhull" -p1 -N < "${SRC_DIR}/cmake/qhull-support-emscripten.patch"
patch -d "${SRC_DIR}/wasm_deps/ccd" -p1 -N < "${SRC_DIR}/cmake/ccd-support-emscripten.patch"

# Stage the Studio fonts in the exact _deps/*-src layout expected by
# python/mujoco/studio/web/CMakeLists.txt and studio/CMakeLists.txt.
mkdir -p \
  "${SRC_DIR}/build_wasm/_deps/atkinson_hyperlegible_next-src/fonts/variable" \
  "${SRC_DIR}/build_wasm/_deps/atkinson_hyperlegible_mono-src/fonts/ttf" \
  "${SRC_DIR}/build_wasm/_deps/font_awesome-src/fonts"
cp "${SRC_DIR}/studio_fonts/AtkinsonHyperlegibleNext[wght].ttf" \
   "${SRC_DIR}/build_wasm/_deps/atkinson_hyperlegible_next-src/fonts/variable/"
cp "${SRC_DIR}/studio_fonts/AtkinsonHyperlegibleMono-Regular.ttf" \
   "${SRC_DIR}/build_wasm/_deps/atkinson_hyperlegible_mono-src/fonts/ttf/"
cp "${SRC_DIR}/studio_fonts/fontawesome-webfont.ttf" \
   "${SRC_DIR}/build_wasm/_deps/font_awesome-src/fonts/"

# Clear host compiler flags set by conda activation so emcmake uses pure
# Emscripten flags. Pass -O1 at link time because conda-forge emscripten 4.0.9
# pins binaryen 117 whose wasm-opt does not understand the binaryen 123 flags
# (--no-stack-ir, --enable-bulk-memory-opt) invoked by em++ at -O2/-O3.
# Compilation units still build with -O3 -flto=thin.
unset CFLAGS CXXFLAGS LDFLAGS CPPFLAGS DEBUG_CFLAGS DEBUG_CXXFLAGS

emcmake cmake -S "${SRC_DIR}" -B "${SRC_DIR}/build_wasm" -G Ninja \
  -Wno-unused-cli \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_EXE_LINKER_FLAGS="-O1" \
  -DCMAKE_PROJECT_TOP_LEVEL_INCLUDES="${RECIPE_DIR}/wasm_deps_provider.cmake" \
  -DWASM_DEPS_DIR="${SRC_DIR}/wasm_deps" \
  -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
  -DFETCHCONTENT_SOURCE_DIR_FILAMENT="${SRC_DIR}/build_wasm/_deps/filament-src" \
  -DFETCHCONTENT_SOURCE_DIR_DEAR_IMGUI="${SRC_DIR}/studio_deps/dear_imgui" \
  -DFETCHCONTENT_SOURCE_DIR_IMPLOT="${SRC_DIR}/studio_deps/implot" \
  -DFETCHCONTENT_SOURCE_DIR_LIBWEBP="${SRC_DIR}/wasm_deps/libwebp" \
  -DFETCHCONTENT_SOURCE_DIR_MARCHINGCUBECPP="${SRC_DIR}/wasm_deps/marchingcubecpp" \
  -DFETCHCONTENT_SOURCE_DIR_SDL2="${SRC_DIR}/wasm_deps/sdl2" \
  -DFETCHCONTENT_SOURCE_DIR_ATKINSON_HYPERLEGIBLE_NEXT="${SRC_DIR}/build_wasm/_deps/atkinson_hyperlegible_next-src" \
  -DFETCHCONTENT_SOURCE_DIR_ATKINSON_HYPERLEGIBLE_MONO="${SRC_DIR}/build_wasm/_deps/atkinson_hyperlegible_mono-src" \
  -DFETCHCONTENT_SOURCE_DIR_FONT_AWESOME="${SRC_DIR}/build_wasm/_deps/font_awesome-src" \
  -DMUJOCO_BUILD_STUDIO=ON \
  -DMUJOCO_USE_FILAMENT=ON \
  -DMUJOCO_BUILD_TESTS_WASM=OFF \
  -DMUJOCO_WASM_THREADS=OFF \
  -DMUJOCO_NATIVE_BUILD_DIR="${HOST_TOOLS_DIR}"

cmake --build "${SRC_DIR}/build_wasm" --target web_client -j"${CPU_COUNT}"

# Package the staged dist/ artifacts into the mujoco-studio-wasm Python package.
cd "${SRC_DIR}/python/studio_wasm"
PATH="${PREFIX}/bin:${PATH}" bash -xe make_sdist.sh
"${PYTHON}" -m pip install --no-deps --no-build-isolation -vv dist/mujoco_studio_wasm-*.tar.gz
