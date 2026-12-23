cmake_minimum_required(VERSION 3.18)
project(mujoco_studio_standalone LANGUAGES C CXX)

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
set(MUJOCO_ENABLE_RPATH OFF)
set(MUJOCO_BUILD_MACOS_FRAMEWORKS OFF)

find_package(mujoco REQUIRED)
add_library(mujoco INTERFACE)
target_link_libraries(mujoco INTERFACE mujoco::mujoco)

find_package(absl CONFIG REQUIRED)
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

set(_studio_platform_sys_libs "")
if(APPLE)
  find_library(COCOA_FRAMEWORK Cocoa REQUIRED)
  target_link_libraries(mujoco_studio_platform ${COCOA_FRAMEWORK})
  set(_studio_platform_sys_libs "${COCOA_FRAMEWORK}")
elseif(UNIX)
  target_link_libraries(mujoco_studio_platform ${CMAKE_DL_LIBS})
  set(_studio_platform_sys_libs "${CMAKE_DL_LIBS}")
endif()

# Stage internal headers and emit a preload file so upstream
# python/mujoco/CMakeLists.txt reuses these prebuilt targets directly.
set(_mj_studio_inc "${CMAKE_CURRENT_BINARY_DIR}/studio_include")
file(COPY "${MUJOCO_SOURCE_DIR}/src/render/filament/support/imgui_bridge.h"
     DESTINATION "${_mj_studio_inc}/mujoco/render/filament/support")
file(COPY "${MUJOCO_SOURCE_DIR}/studio/"
     DESTINATION "${_mj_studio_inc}/mujoco/studio"
     FILES_MATCHING PATTERN "*.h")

file(GENERATE OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/StudioCxxPreload.cmake" CONTENT "
find_package(Filament CONFIG REQUIRED)
find_package(WebP CONFIG REQUIRED)
find_package(SDL2 CONFIG REQUIRED)

if(NOT TARGET mujoco::dep::dear_imgui)
  add_library(mujoco::dep::dear_imgui STATIC IMPORTED GLOBAL)
  set_target_properties(mujoco::dep::dear_imgui PROPERTIES
    IMPORTED_LOCATION \"$<TARGET_FILE:dear_imgui>\"
    INTERFACE_INCLUDE_DIRECTORIES \"${dear_imgui_SOURCE_DIR};${dear_imgui_SOURCE_DIR}/backends\"
  )
endif()

if(NOT TARGET mujoco::dep::dear_imgui_stdlib)
  add_library(mujoco::dep::dear_imgui_stdlib STATIC IMPORTED GLOBAL)
  set_target_properties(mujoco::dep::dear_imgui_stdlib PROPERTIES
    IMPORTED_LOCATION \"$<TARGET_FILE:dear_imgui_stdlib>\"
    INTERFACE_INCLUDE_DIRECTORIES \"${dear_imgui_SOURCE_DIR}/misc/cpp\"
    INTERFACE_LINK_LIBRARIES \"mujoco::dep::dear_imgui\"
  )
endif()

if(NOT TARGET mujoco::dep::dear_imgui_SDL2)
  add_library(mujoco::dep::dear_imgui_SDL2 STATIC IMPORTED GLOBAL)
  set_target_properties(mujoco::dep::dear_imgui_SDL2 PROPERTIES
    IMPORTED_LOCATION \"$<TARGET_FILE:dear_imgui_SDL2>\"
    INTERFACE_LINK_LIBRARIES \"mujoco::dep::dear_imgui;SDL2::SDL2\"
  )
endif()

if(NOT TARGET mujoco::dep::dear_imgui_OpenGL3)
  add_library(mujoco::dep::dear_imgui_OpenGL3 STATIC IMPORTED GLOBAL)
  set_target_properties(mujoco::dep::dear_imgui_OpenGL3 PROPERTIES
    IMPORTED_LOCATION \"$<TARGET_FILE:dear_imgui_OpenGL3>\"
    INTERFACE_LINK_LIBRARIES \"mujoco::dep::dear_imgui\"
  )
endif()

if(NOT TARGET mujoco::dep::implot)
  add_library(mujoco::dep::implot STATIC IMPORTED GLOBAL)
  set_target_properties(mujoco::dep::implot PROPERTIES
    IMPORTED_LOCATION \"$<TARGET_FILE:implot>\"
    INTERFACE_INCLUDE_DIRECTORIES \"${implot_SOURCE_DIR}\"
    INTERFACE_LINK_LIBRARIES \"mujoco::dep::dear_imgui\"
  )
endif()

if(NOT TARGET mujoco::filament)
  add_library(mujoco::filament STATIC IMPORTED GLOBAL)
  set_target_properties(mujoco::filament PROPERTIES
    IMPORTED_LOCATION \"$<TARGET_FILE:mujoco_filament>\"
    INTERFACE_INCLUDE_DIRECTORIES \"${MUJOCO_SOURCE_DIR}/src;${MUJOCO_SOURCE_DIR}/include\"
    INTERFACE_LINK_LIBRARIES \"Filament::filament;Filament::image;Filament::ktxreader;WebP::webp\"
  )
endif()

if(NOT TARGET mujoco::platform)
  add_library(mujoco::platform STATIC IMPORTED GLOBAL)
  set_target_properties(mujoco::platform PROPERTIES
    IMPORTED_LOCATION \"$<TARGET_FILE:mujoco_studio_platform>\"
    INTERFACE_INCLUDE_DIRECTORIES \"${_mj_studio_inc};${_mj_studio_inc}/mujoco;${MUJOCO_SOURCE_DIR}/include\"
    INTERFACE_COMPILE_FEATURES \"cxx_std_20\"
    INTERFACE_LINK_LIBRARIES \"mujoco::filament;mujoco::dep::dear_imgui_SDL2;mujoco::dep::dear_imgui_OpenGL3;mujoco::dep::dear_imgui_stdlib;mujoco::dep::implot;mujoco::dep::dear_imgui;Filament::filament;Filament::image;Filament::ktxreader;WebP::webp;SDL2::SDL2;${_studio_platform_sys_libs}\"
  )
endif()
")
