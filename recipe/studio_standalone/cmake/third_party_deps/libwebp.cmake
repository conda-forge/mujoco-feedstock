find_package(WebP CONFIG REQUIRED)

if(NOT TARGET webp)
  add_library(webp INTERFACE)
  target_link_libraries(webp INTERFACE WebP::webp)
endif()
