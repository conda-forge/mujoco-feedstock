file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/_deps/atkinson_hyperlegible_mono-src/fonts/ttf")
configure_file(
  "${MUJOCO_STUDIO_FONTS_DIR}/AtkinsonHyperlegibleMono-Regular.ttf"
  "${CMAKE_BINARY_DIR}/_deps/atkinson_hyperlegible_mono-src/fonts/ttf/AtkinsonHyperlegibleMono-Regular.ttf"
  COPYONLY
)
