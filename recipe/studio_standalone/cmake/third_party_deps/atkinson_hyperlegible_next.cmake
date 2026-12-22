file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/_deps/atkinson_hyperlegible_next-src/fonts/variable")
configure_file(
  "${MUJOCO_STUDIO_FONTS_DIR}/AtkinsonHyperlegibleNext[wght].ttf"
  "${CMAKE_BINARY_DIR}/_deps/atkinson_hyperlegible_next-src/fonts/variable/AtkinsonHyperlegibleNext[wght].ttf"
  COPYONLY
)
