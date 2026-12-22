cmake_minimum_required(VERSION 3.18)
project(mujoco_studio_standalone LANGUAGES C CXX)

file(TO_CMAKE_PATH "${MUJOCO_SOURCE_DIR}" MUJOCO_SOURCE_DIR)
file(TO_CMAKE_PATH "${MUJOCO_PYTHON_SITE_DIR}" MUJOCO_PYTHON_SITE_DIR)
file(TO_CMAKE_PATH "${MUJOCO_STUDIO_FONTS_DIR}" MUJOCO_STUDIO_FONTS_DIR)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")

if(WIN32)
  add_compile_definitions(_CRT_SECURE_NO_WARNINGS _CRT_SECURE_NO_DEPRECATE NOMINMAX)
endif()

include(GNUInstallDirs)

set(MUJOCO_USE_FILAMENT ON)
set(MUJOCO_BUILD_STUDIO ON)
set(MUJOCO_ENABLE_RPATH OFF)
set(MUJOCO_BUILD_MACOS_FRAMEWORKS OFF)

find_package(mujoco REQUIRED)
add_library(mujoco INTERFACE)
target_link_libraries(mujoco INTERFACE mujoco::mujoco)

find_package(absl CONFIG REQUIRED)
find_package(Eigen3 CONFIG REQUIRED)
find_package(Python3 COMPONENTS Interpreter Development.Module REQUIRED)
find_package(pybind11 CONFIG REQUIRED)

list(PREPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")
list(APPEND CMAKE_MODULE_PATH "${MUJOCO_SOURCE_DIR}/cmake")

# Upstream src/render/filament and studio reference ${PROJECT_SOURCE_DIR}/{include,src}.
set(PROJECT_SOURCE_DIR "${MUJOCO_SOURCE_DIR}")

add_subdirectory("${MUJOCO_SOURCE_DIR}/src/render/filament" src/render/filament)
add_subdirectory("${MUJOCO_SOURCE_DIR}/studio" studio)

if(UNIX AND NOT APPLE AND TARGET mujoco_studio_platform)
  target_link_libraries(mujoco_studio_platform ${CMAKE_DL_LIBS})
endif()

# --- Python bindings for mujoco._render_filament and mujoco.studio ---

set(MUJOCO_PY_DIR "${MUJOCO_SOURCE_DIR}/python/mujoco")

add_library(crossplatform INTERFACE)
target_include_directories(crossplatform INTERFACE "${MUJOCO_PY_DIR}")

add_library(raw INTERFACE)
target_include_directories(raw INTERFACE "${MUJOCO_PY_DIR}")
target_link_libraries(raw INTERFACE mujoco)

add_library(structs_header INTERFACE)
target_include_directories(structs_header INTERFACE "${MUJOCO_PY_DIR}")
target_link_libraries(structs_header INTERFACE
  absl::flat_hash_map
  absl::span
  crossplatform
  mujoco
  raw
)

add_library(_render_filament_header INTERFACE)
target_include_directories(_render_filament_header INTERFACE
  "${MUJOCO_PY_DIR}"
  "${CMAKE_CURRENT_BINARY_DIR}/py_mujoco"
)
target_link_libraries(_render_filament_header INTERFACE
  mujoco
  structs_header
  mujoco::filament
)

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

macro(mujoco_fixup_filament_rpath name)
endmacro()

mujoco_pybind11_module(_render_filament "${MUJOCO_PY_DIR}/render_filament.cc")
target_link_libraries(_render_filament PRIVATE
  Eigen3::Eigen
  mujoco
  mujoco::filament
  raw
  structs_header
  _render_filament_header
)
add_dependencies(_render_filament generate_render_filament_inc)

set(STUDIO_COMMON_LIBS
  Eigen3::Eigen
  mujoco
  mujoco::platform
  raw
  structs_header
  _render_filament_header
)

set(_mj_studio_inc "${CMAKE_CURRENT_BINARY_DIR}/studio_include")
file(COPY "${MUJOCO_SOURCE_DIR}/src/render/filament/support/imgui_bridge.h"
     DESTINATION "${_mj_studio_inc}/mujoco/render/filament/support")
file(COPY "${MUJOCO_SOURCE_DIR}/studio/"
     DESTINATION "${_mj_studio_inc}/mujoco/studio"
     FILES_MATCHING PATTERN "*.h")

mujoco_pybind11_module(_studio
  "${MUJOCO_PY_DIR}/studio/studio.cc"
  "${MUJOCO_PY_DIR}/studio/native_viewer.cc"
  "${MUJOCO_PY_DIR}/studio/ux.cc"
  "${MUJOCO_PY_DIR}/studio/sim.cc"
  "${MUJOCO_PY_DIR}/studio/window.cc"
)
target_compile_definitions(_studio PRIVATE MUJOCO_STUDIO_COMBINED_MODULE)
target_include_directories(_studio PRIVATE "${_mj_studio_inc}" "${_mj_studio_inc}/mujoco")
target_link_libraries(_studio PRIVATE ${STUDIO_COMMON_LIBS})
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

install(TARGETS mujoco_filament
  LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
  ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
  RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)
install(TARGETS _render_filament
  LIBRARY DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco"
  RUNTIME DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco"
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
    PATTERN "*_test.py" EXCLUDE
)

install(DIRECTORY "${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/assets/"
  DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/studio/assets"
)
