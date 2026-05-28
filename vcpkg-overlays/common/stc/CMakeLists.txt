cmake_minimum_required(VERSION 3.20)
project(stc C)

add_library(stc STATIC
    src/cregex.c
    src/cspan.c
    src/cstr_core.c
    src/cstr_io.c
    src/cstr_utf8.c
    src/csview.c
    src/fmt.c
    src/random.c
    src/stc_core.c
)

target_include_directories(stc PUBLIC
    "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>"
    "$<INSTALL_INTERFACE:include>"
)

find_library(MATH_LIBRARY m)
if(MATH_LIBRARY)
    target_link_libraries(stc PUBLIC "${MATH_LIBRARY}")
endif()

install(TARGETS stc ARCHIVE DESTINATION lib)
install(DIRECTORY include/ DESTINATION include)

configure_file(stc.pc.in stc.pc @ONLY)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/stc.pc" DESTINATION lib/pkgconfig)
