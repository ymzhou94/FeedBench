cmake_minimum_required(VERSION 3.5)
project(feedwave)

include(${PACKAGE_FIND_FILE})
add_library(kn SHARED IMPORTED)
set_target_properties(kn PROPERTIES IMPORTED_LOCATION "${CMAKE_CURRENT_SOURCE_DIR}/../../../libs/arm64-v8a/libkn.so")
add_library(entry SHARED napi_init.cpp)
target_include_directories(entry PRIVATE include)
target_link_libraries(entry PRIVATE libace_napi.z.so kn compose::skikobridge)
