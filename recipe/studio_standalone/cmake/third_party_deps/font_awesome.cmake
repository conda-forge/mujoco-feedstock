file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/_deps/font_awesome-src/fonts")
configure_file(
  "${MUJOCO_STUDIO_FONTS_DIR}/fontawesome-webfont.ttf"
  "${CMAKE_BINARY_DIR}/_deps/font_awesome-src/fonts/fontawesome-webfont.ttf"
  COPYONLY
)
