find_package(SDL2 CONFIG REQUIRED)

if(NOT TARGET SDL2::SDL2-static)
  add_library(SDL2::SDL2-static INTERFACE IMPORTED)
  target_link_libraries(SDL2::SDL2-static INTERFACE SDL2::SDL2)
endif()
