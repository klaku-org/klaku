# klaku_window's native part on Linux: a window made see-through where the
# compositor blurs what is behind it (see_through.cc), called over FFI.
cmake_minimum_required(VERSION 3.10)

set(PROJECT_NAME "klaku_window")
project(${PROJECT_NAME} LANGUAGES C CXX)

add_library(${PROJECT_NAME} SHARED
  "see_through.cc"
  # wayland-scanner's, from wayland-protocols' staging/ext-background-effect.
  "ext-background-effect-v1-protocol.c"
)

apply_standard_settings(${PROJECT_NAME})
set_target_properties(${PROJECT_NAME} PROPERTIES CXX_VISIBILITY_PRESET hidden)

pkg_check_modules(WAYLAND_CLIENT REQUIRED IMPORTED_TARGET wayland-client)
target_link_libraries(${PROJECT_NAME} PRIVATE flutter PkgConfig::GTK PkgConfig::WAYLAND_CLIENT)

# Found where they were built against: under Nix the loader looks nowhere
# else, and Nix's Flutter adds only its own libraries' folders.
set_target_properties(${PROJECT_NAME} PROPERTIES
  BUILD_RPATH "${WAYLAND_CLIENT_LIBRARY_DIRS};${GTK_LIBRARY_DIRS}"
  INSTALL_RPATH "${WAYLAND_CLIENT_LIBRARY_DIRS};${GTK_LIBRARY_DIRS}")

set(klaku_window_bundled_libraries
  $<TARGET_FILE:${PROJECT_NAME}>
  PARENT_SCOPE
)
