# fetchcontent_to_find_package_provider.cmake
cmake_minimum_required(VERSION 3.24)

include(FetchContent)

# Dependencies this recipe has always let MuJoCo download at build time:
# marchingcubecpp (header-only, not packaged by conda-forge), and googletest
# and benchmark (fetched with USE_SYSTEM_PACKAGE OFF and EXCLUDE_FROM_ALL, so
# never built with BUILD_TESTING OFF). Up to 4.0.x MuJoCo fetched them with
# FetchContent_Populate(), which bypasses dependency providers; 4.1.0 switched
# to FetchContent_MakeAvailable(). Let FetchContent handle them as before,
# every other dependency must come from the host environment.
set(FETCHCONTENT_TO_FIND_PACKAGE_PROVIDER_PASSTHROUGH
  marchingcubecpp
  googletest
  benchmark
)

macro(fetchcontent_to_find_package_provider method dep_name)
  list(FIND FETCHCONTENT_TO_FIND_PACKAGE_PROVIDER_PASSTHROUGH "${dep_name}" _fcfp_passthrough)
  if("${method}" STREQUAL "FETCHCONTENT_MAKEAVAILABLE_SERIAL" AND _fcfp_passthrough EQUAL -1)
    message(STATUS "fetchcontent_to_find_package_provider: redirecting FetchContent_MakeAvailable(${dep_name}) to find_package(${dep_name} REQUIRED)")
    find_package(${dep_name} REQUIRED)
    FetchContent_SetPopulated(${dep_name})
  endif()
  unset(_fcfp_passthrough)
endmacro()

cmake_language(
  SET_DEPENDENCY_PROVIDER fetchcontent_to_find_package_provider
  SUPPORTED_METHODS
    FETCHCONTENT_MAKEAVAILABLE_SERIAL
)
