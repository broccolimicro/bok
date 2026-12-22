cmake_minimum_required(VERSION 3.26)

if(CMAKE_SOURCE_DIR STREQUAL CMAKE_BINARY_DIR)
    message(FATAL_ERROR "In-source builds are not supported. Configure with cmake -S . -B build-cmake.")
endif()

file(STRINGS "${CMAKE_CURRENT_SOURCE_DIR}/VERSION" BOK_VERSION LIMIT_COUNT 1)
project(Bok VERSION "${BOK_VERSION}" LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
include(CTest)

find_package(Python3 REQUIRED COMPONENTS Development)
find_package(OpenCL REQUIRED)
find_path(GRAPHVIZ_INCLUDE_DIR graphviz/gvc.h REQUIRED)
find_library(GRAPHVIZ_GVC_LIBRARY NAMES gvc REQUIRED)
find_library(GRAPHVIZ_CGRAPH_LIBRARY NAMES cgraph REQUIRED)

add_compile_definitions(
    CL_HPP_MINIMUM_OPENCL_VERSION=120
    CL_HPP_TARGET_OPENCL_VERSION=120
    CL_HPP_ENABLE_EXCEPTIONS
    $<$<PLATFORM_ID:Linux>:LINUX>
    $<$<PLATFORM_ID:Darwin>:OSX>
    $<$<PLATFORM_ID:Windows>:WIN32>)

if(BUILD_TESTING)
    set(BUILD_GMOCK OFF CACHE BOOL "Build Google Mock")
    add_subdirectory(googletest EXCLUDE_FROM_ALL)
endif()

add_subdirectory(lib/gdstk EXCLUDE_FROM_ALL)

set(BOK_MODULES
    common parse parse_expression parse_prs parse_spice parse_astg parse_dot
    parse_gc parse_chp parse_cog parse_bok parse_verilog boolean arithmetic
    phy sch verilog prs petri hse gc chp flow bok interpret_boolean
    interpret_arithmetic interpret_phy interpret_sch interpret_verilog
    interpret_prs interpret_hse interpret_gc interpret_chp interpret_flow
    interpret_bok)
foreach(module IN LISTS BOK_MODULES)
    add_subdirectory("lib/${module}")
endforeach()

add_subdirectory(bin/ckt)
