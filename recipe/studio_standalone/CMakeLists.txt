cmake_minimum_required(VERSION 3.18)
project(mujoco_studio_standalone LANGUAGES C CXX)

file(TO_CMAKE_PATH "${MUJOCO_SOURCE_DIR}" MUJOCO_SOURCE_DIR)
file(TO_CMAKE_PATH "${MUJOCO_PYTHON_SITE_DIR}" MUJOCO_PYTHON_SITE_DIR)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")

if(WIN32)
  add_compile_definitions(_CRT_SECURE_NO_WARNINGS _CRT_SECURE_NO_DEPRECATE NOMINMAX)
endif()
if(CMAKE_CXX_COMPILER_ID STREQUAL "MSVC")
  add_compile_options(/Zc:preprocessor)
endif()

include(GNUInstallDirs)

set(MUJOCO_USE_FILAMENT ON)
set(MUJOCO_ENABLE_RPATH OFF)
set(MUJOCO_BUILD_MACOS_FRAMEWORKS OFF)

find_package(mujoco REQUIRED)
add_library(mujoco INTERFACE)
target_link_libraries(mujoco INTERFACE mujoco::mujoco)

find_package(absl CONFIG REQUIRED)
find_package(Eigen3 CONFIG REQUIRED)
find_package(Python3 COMPONENTS Interpreter Development.Module REQUIRED)
find_package(pybind11 CONFIG REQUIRED)
find_package(Filament CONFIG REQUIRED)
find_package(WebP CONFIG REQUIRED)
find_package(SDL2 CONFIG REQUIRED)

# Map conda-forge imported targets to the target names upstream MuJoCo expects.
foreach(_pair "filament;Filament::filament" "image;Filament::image" "ktxreader;Filament::ktxreader" "webp;WebP::webp")
  list(GET _pair 0 _dst)
  list(GET _pair 1 _src)
  if(NOT TARGET ${_dst})
    add_library(${_dst} INTERFACE)
    target_link_libraries(${_dst} INTERFACE ${_src})
  endif()
endforeach()
if(NOT TARGET matc)
  add_executable(matc IMPORTED GLOBAL)
  if(CMAKE_CROSSCOMPILING)
    find_program(_matc_loc matc PATHS "$ENV{BUILD_PREFIX}/bin" NO_DEFAULT_PATH)
  endif()
  if(NOT _matc_loc)
    get_target_property(_matc_loc Filament::matc IMPORTED_LOCATION)
  endif()
  set_target_properties(matc PROPERTIES IMPORTED_LOCATION "${_matc_loc}")
endif()
if(NOT TARGET SDL2::SDL2-static)
  add_library(SDL2::SDL2-static INTERFACE IMPORTED)
  target_link_libraries(SDL2::SDL2-static INTERFACE SDL2::SDL2)
endif()

# Build pinned docking-branch dear_imgui and implot using upstream CMakeLists.txt.
set(dear_imgui_SOURCE_DIR "${MUJOCO_SOURCE_DIR}/studio_deps/dear_imgui")
include("${MUJOCO_SOURCE_DIR}/cmake/third_party_deps/dear_imgui/CMakeLists.txt")
add_library(mujoco::dep::dear_imgui ALIAS dear_imgui)
add_library(mujoco::dep::dear_imgui_stdlib ALIAS dear_imgui_stdlib)

set(implot_SOURCE_DIR "${MUJOCO_SOURCE_DIR}/studio_deps/implot")
include("${MUJOCO_SOURCE_DIR}/cmake/third_party_deps/implot/CMakeLists.txt")
add_library(mujoco::dep::implot ALIAS implot)

# Stage pre-downloaded fonts where upstream studio/CMakeLists.txt expects them.
set(_studio_fonts_dir "${MUJOCO_SOURCE_DIR}/studio_fonts")
configure_file("${_studio_fonts_dir}/fontawesome-webfont.ttf"
  "${CMAKE_BINARY_DIR}/_deps/font_awesome-src/fonts/fontawesome-webfont.ttf" COPYONLY)
configure_file("${_studio_fonts_dir}/AtkinsonHyperlegibleMono-Regular.ttf"
  "${CMAKE_BINARY_DIR}/_deps/atkinson_hyperlegible_mono-src/fonts/ttf/AtkinsonHyperlegibleMono-Regular.ttf" COPYONLY)
configure_file("${_studio_fonts_dir}/AtkinsonHyperlegibleNext[wght].ttf"
  "${CMAKE_BINARY_DIR}/_deps/atkinson_hyperlegible_next-src/fonts/variable/AtkinsonHyperlegibleNext[wght].ttf" COPYONLY)

# All third-party dependencies above are already satisfied; skip FetchContent in
# upstream cmake/third_party_deps/*.cmake.
macro(fetchpackage)
endmacro()

list(APPEND CMAKE_MODULE_PATH "${MUJOCO_SOURCE_DIR}/cmake")

# Upstream src/render/filament and studio reference ${PROJECT_SOURCE_DIR}/{include,src}.
set(PROJECT_SOURCE_DIR "${MUJOCO_SOURCE_DIR}")

add_subdirectory("${MUJOCO_SOURCE_DIR}/src/render/filament" src/render/filament)
add_subdirectory("${MUJOCO_SOURCE_DIR}/studio" studio)

if(TARGET mujoco_studio_platform)
  if(APPLE)
    find_library(COCOA_FRAMEWORK Cocoa REQUIRED)
    target_link_libraries(mujoco_studio_platform ${COCOA_FRAMEWORK})
  elseif(UNIX)
    target_link_libraries(mujoco_studio_platform ${CMAKE_DL_LIBS})
  endif()
endif()

# --- Python bindings for mujoco._render_filament and mujoco.studio ---

set(MUJOCO_PY_DIR "${MUJOCO_SOURCE_DIR}/python/mujoco")

file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/py_mujoco")
add_custom_command(
  OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/py_mujoco/render_filament_generated.cc.inc"
  COMMAND ${CMAKE_COMMAND} -E env "PYTHONPATH=${MUJOCO_PY_DIR}"
          "${Python3_EXECUTABLE}"
          "${MUJOCO_PY_DIR}/codegen/generate_mjrf_bindings.py"
          > "${CMAKE_CURRENT_BINARY_DIR}/py_mujoco/render_filament_generated.cc.inc"
  DEPENDS "${MUJOCO_PY_DIR}/codegen/generate_mjrf_bindings.py"
  COMMENT "Generating render_filament_generated.cc.inc"
)
add_custom_target(generate_render_filament_inc
  DEPENDS "${CMAKE_CURRENT_BINARY_DIR}/py_mujoco/render_filament_generated.cc.inc"
)

macro(mujoco_pybind11_module name)
  pybind11_add_module(${name} ${ARGN})
  target_include_directories(${name} PRIVATE "${MUJOCO_PY_DIR}" "${MUJOCO_SOURCE_DIR}/include")
  if(APPLE)
    set_target_properties(${name} PROPERTIES INSTALL_RPATH "@loader_path" BUILD_WITH_INSTALL_RPATH TRUE)
  elseif(NOT WIN32)
    set_target_properties(${name} PROPERTIES INSTALL_RPATH "$ORIGIN" BUILD_WITH_INSTALL_RPATH TRUE)
  endif()
endmacro()

set(_mj_studio_inc "${CMAKE_CURRENT_BINARY_DIR}/studio_include")
file(COPY "${MUJOCO_SOURCE_DIR}/src/render/filament/support/imgui_bridge.h"
     DESTINATION "${_mj_studio_inc}/mujoco/render/filament/support")
file(COPY "${MUJOCO_SOURCE_DIR}/studio/"
     DESTINATION "${_mj_studio_inc}/mujoco/studio"
     FILES_MATCHING PATTERN "*.h")

mujoco_pybind11_module(_studio
  "${MUJOCO_PY_DIR}/render_filament.cc"
  "${MUJOCO_PY_DIR}/studio/studio.cc"
  "${MUJOCO_PY_DIR}/studio/native_viewer.cc"
  "${MUJOCO_PY_DIR}/studio/ux.cc"
  "${MUJOCO_PY_DIR}/studio/sim.cc"
  "${MUJOCO_PY_DIR}/studio/window.cc"
)
target_compile_definitions(_studio PRIVATE MUJOCO_STUDIO_COMBINED_MODULE)
target_include_directories(_studio PRIVATE
  "${_mj_studio_inc}"
  "${_mj_studio_inc}/mujoco"
  "${CMAKE_CURRENT_BINARY_DIR}/py_mujoco"
)
target_link_libraries(_studio PRIVATE
  Eigen3::Eigen
  absl::flat_hash_map
  absl::span
  mujoco
  mujoco::filament
  mujoco::platform
)
add_dependencies(_studio generate_render_filament_inc)
add_subdirectory("${MUJOCO_PY_DIR}/studio/web" py_studio_web)

mujoco_pybind11_module(py_dear_imgui "${MUJOCO_PY_DIR}/studio/dear_imgui/dear_imgui.cc")
set_target_properties(py_dear_imgui PROPERTIES OUTPUT_NAME dear_imgui)
target_link_libraries(py_dear_imgui PRIVATE
  mujoco::dep::dear_imgui
  mujoco::dep::dear_imgui_stdlib
)
target_include_directories(py_dear_imgui PRIVATE "${MUJOCO_PY_DIR}/studio/dear_imgui")

mujoco_pybind11_module(py_implot "${MUJOCO_PY_DIR}/studio/implot/implot.cc")
set_target_properties(py_implot PROPERTIES OUTPUT_NAME implot)
target_link_libraries(py_implot PRIVATE
  mujoco::dep::implot
  mujoco::dep::dear_imgui
)
target_include_directories(py_implot PRIVATE "${MUJOCO_PY_DIR}/studio/dear_imgui")

if(UNIX AND NOT APPLE)
  set_property(TARGET _studio APPEND PROPERTY INSTALL_RPATH "$ORIGIN/..")
elseif(APPLE)
  set_property(TARGET _studio APPEND PROPERTY INSTALL_RPATH "@loader_path/..")
  foreach(target py_dear_imgui py_implot)
    set_property(TARGET ${target} APPEND PROPERTY INSTALL_RPATH "@loader_path/../..")
  endforeach()
endif()

install(FILES "${MUJOCO_PY_DIR}/studio/_render_filament.py"
  DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco"
)
install(TARGETS _studio
  LIBRARY DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/studio"
  RUNTIME DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/studio"
)
install(TARGETS py_dear_imgui
  LIBRARY DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/studio/dear_imgui"
  RUNTIME DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/studio/dear_imgui"
)
install(TARGETS py_implot
  LIBRARY DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/studio/implot"
  RUNTIME DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/studio/implot"
)

install(DIRECTORY "${MUJOCO_PY_DIR}/studio/"
  DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/studio"
  FILES_MATCHING
    PATTERN "*.py"
    PATTERN "*.html"
    PATTERN "_render_filament.py" EXCLUDE
    PATTERN "*_test.py" EXCLUDE
)

install(DIRECTORY "${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/assets/"
  DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/studio/assets"
)
