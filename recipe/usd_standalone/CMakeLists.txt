cmake_minimum_required(VERSION 3.18)
project(mujoco_usd_standalone LANGUAGES C CXX)

file(TO_CMAKE_PATH "${MUJOCO_SOURCE_DIR}" MUJOCO_SOURCE_DIR)
file(TO_CMAKE_PATH "${MUJOCO_PYTHON_SITE_DIR}" MUJOCO_PYTHON_SITE_DIR)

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

# Python bindings for mujoco.usd (writer, layer_sink, MjcPhysics)
find_package(Python3 COMPONENTS Interpreter Development.Module REQUIRED)
find_package(pybind11 CONFIG REQUIRED)

set(USD_PYTHON_COMMON_LIBS
  ${PXR_LIBRARIES}
  usd sdf tf gf vt arch usdGeom usdLux usdShade
)
if(TARGET python)
  list(APPEND USD_PYTHON_COMMON_LIBS python)
elseif(TARGET pxr_boost_python)
  list(APPEND USD_PYTHON_COMMON_LIBS pxr_boost_python)
endif()

pybind11_add_module(writer MODULE
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/writer_module.cc"
)
target_include_directories(writer PRIVATE
  "${MUJOCO_SOURCE_DIR}/include"
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd"
)
target_compile_options(writer PRIVATE -Wno-deprecated)
target_link_libraries(writer PRIVATE mujoco mujoco_usd ${USD_PYTHON_COMMON_LIBS})

pybind11_add_module(layer_sink MODULE
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/layer_sink_module.cc"
)
target_include_directories(layer_sink PRIVATE
  "${MUJOCO_SOURCE_DIR}/include"
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd"
)
target_compile_options(layer_sink PRIVATE -Wno-deprecated)
target_link_libraries(layer_sink PRIVATE mujoco mujoco_usd ${USD_PYTHON_COMMON_LIBS})

file(GLOB MJC_PHYSICS_WRAP_SRCS
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/MjcPhysics/*.cpp"
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/MjcPhysics/*.cc"
)
add_library(_mjcPhysics MODULE ${MJC_PHYSICS_WRAP_SRCS})
set_target_properties(_mjcPhysics PROPERTIES
  PREFIX ""
  OUTPUT_NAME "_mjcPhysics"
  CXX_VISIBILITY_PRESET default
)
if(WIN32)
  set_target_properties(_mjcPhysics PROPERTIES SUFFIX ".pyd")
elseif(APPLE)
  set_target_properties(_mjcPhysics PROPERTIES SUFFIX ".so")
endif()
target_compile_definitions(_mjcPhysics PRIVATE
  MFB_PACKAGE_NAME=mjcPhysics
  MFB_ALT_PACKAGE_NAME=mjcPhysics
  MFB_PACKAGE_MODULE=MjcPhysics
)
target_include_directories(_mjcPhysics PRIVATE
  ${Python3_INCLUDE_DIRS}
  "${MUJOCO_SOURCE_DIR}/include"
)
target_compile_options(_mjcPhysics PRIVATE -Wno-deprecated)
target_link_libraries(_mjcPhysics PRIVATE mujoco mjcPhysics ${USD_PYTHON_COMMON_LIBS})
if(WIN32)
  target_link_libraries(_mjcPhysics PRIVATE Python3::Module)
elseif(APPLE)
  target_link_options(_mjcPhysics PRIVATE -Wl,-undefined,dynamic_lookup)
endif()

install(TARGETS writer layer_sink
  LIBRARY DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/usd"
  RUNTIME DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/usd"
)
install(TARGETS _mjcPhysics
  LIBRARY DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/usd/MjcPhysics"
  RUNTIME DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/usd/MjcPhysics"
)
install(FILES "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/_usd_init.py"
  DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/_usd"
  RENAME "__init__.py"
)
install(FILES
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/camera.py"
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/demo.py"
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/exporter.py"
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/lights.py"
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/objects.py"
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/shapes.py"
  "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/utils.py"
  DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/usd"
)
install(FILES "${MUJOCO_SOURCE_DIR}/python/mujoco/usd/MjcPhysics/__init__.py"
  DESTINATION "${MUJOCO_PYTHON_SITE_DIR}/mujoco/usd/MjcPhysics"
)
