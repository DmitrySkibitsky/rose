# The Windows side of rose_shell: every app of the family builds it as a
# plugin, so the runners share it instead of copying it.
cmake_minimum_required(VERSION 3.14)

set(PROJECT_NAME "rose_shell")
project(${PROJECT_NAME} LANGUAGES CXX)

set(PLUGIN_NAME "rose_shell_plugin")

add_library(${PLUGIN_NAME} SHARED
  "messages.g.cpp"
  "rose_shell_plugin.cpp"
  "system_fonts.cpp"
  "window_geometry.cpp"
)
apply_standard_settings(${PLUGIN_NAME})
set_target_properties(${PLUGIN_NAME} PROPERTIES CXX_VISIBILITY_PRESET hidden)
target_compile_definitions(${PLUGIN_NAME} PRIVATE FLUTTER_PLUGIN_IMPL NOMINMAX)
target_include_directories(${PLUGIN_NAME} INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_link_libraries(${PLUGIN_NAME} PRIVATE flutter flutter_wrapper_plugin
  dwrite)

set(rose_shell_bundled_libraries "" PARENT_SCOPE)
