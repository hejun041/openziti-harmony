vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO libuv/libuv
    REF "v${VERSION}"
    SHA512 920727ebcfae39db665e518d4d90abef0ca838efcddca2b0f5ba0effc38f2d7e60df79fa5e7aa94dba8ea6e8e800d498c89ee01b36e46ed0b455b6c284852fe9
    HEAD_REF v1.x
    PATCHES
        fix-build-type.patch
        ssize_t.patch
)

if(VCPKG_CMAKE_SYSTEM_NAME STREQUAL "OHOS")
    vcpkg_replace_string(
        "${SOURCE_PATH}/CMakeLists.txt"
        "if(APPLE OR CMAKE_SYSTEM_NAME MATCHES \"Android|Linux\")"
        "if(APPLE OR CMAKE_SYSTEM_NAME MATCHES \"Android|Linux|OHOS\")"
    )
    vcpkg_replace_string(
        "${SOURCE_PATH}/CMakeLists.txt"
        "if(CMAKE_SYSTEM_NAME STREQUAL \"Linux\")"
        "if(CMAKE_SYSTEM_NAME MATCHES \"Linux|OHOS\")"
    )
    vcpkg_replace_string(
        "${SOURCE_PATH}/CMakeLists.txt"
        "if(APPLE OR CMAKE_SYSTEM_NAME MATCHES \"DragonFly|FreeBSD|Linux|NetBSD|OpenBSD\")"
        "if(APPLE OR CMAKE_SYSTEM_NAME MATCHES \"DragonFly|FreeBSD|Linux|NetBSD|OpenBSD|OHOS\")"
    )
    vcpkg_replace_string(
        "${SOURCE_PATH}/src/unix/internal.h"
        "#if defined(__linux__) || (defined(__FreeBSD__) && __FreeBSD_version >= 1301000)"
        "#if (defined(__linux__) && !defined(__OHOS__)) || (defined(__FreeBSD__) && __FreeBSD_version >= 1301000)"
    )
    vcpkg_replace_string(
        "${SOURCE_PATH}/src/unix/core.c"
        "#if defined(__linux__) || defined (__FreeBSD__)"
        "#if (defined(__linux__) && !defined(__OHOS__)) || defined (__FreeBSD__)"
    )
    vcpkg_replace_string(
        "${SOURCE_PATH}/src/unix/core.c"
        "#ifdef __linux__\n  cpu_set_t set;"
        "#if defined(__linux__) && !defined(__OHOS__)\n  cpu_set_t set;"
    )
    vcpkg_replace_string(
        "${SOURCE_PATH}/src/unix/udp.c"
        "#if defined(__linux__) || defined(__FreeBSD__) || defined(__APPLE__)"
        "#if (defined(__linux__) && !defined(__OHOS__)) || defined(__FreeBSD__) || defined(__APPLE__)"
    )
    vcpkg_replace_string(
        "${SOURCE_PATH}/src/unix/udp.c"
        "#if defined(__linux__) || defined(__FreeBSD__) || defined(__APPLE__) || \\"
        "#if (defined(__linux__) && !defined(__OHOS__)) || defined(__FreeBSD__) || defined(__APPLE__) || \\"
    )
    vcpkg_replace_string(
        "${SOURCE_PATH}/src/unix/thread.c"
        "#if defined(_AIX) || defined(__MVS__) || defined(__PASE__)"
        "#if defined(__OHOS__) || defined(_AIX) || defined(__MVS__) || defined(__PASE__)"
    )
    vcpkg_replace_string(
        "${SOURCE_PATH}/src/unix/thread.c"
        "#if (defined(__ANDROID_API__) && __ANDROID_API__ < 26) || \\\n    defined(_AIX) || \\"
        "#if defined(__OHOS__) || \\\n    (defined(__ANDROID_API__) && __ANDROID_API__ < 26) || \\\n    defined(_AIX) || \\"
    )
endif()

string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "dynamic" LIBUV_BUILD_SHARED)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DLIBUV_BUILD_TESTS=OFF
        -DLIBUV_BUILD_BENCH=OFF
        -DLIBUV_BUILD_SHARED=${LIBUV_BUILD_SHARED}
        -DQEMU=OFF
        -DASAN=OFF
        -DTSAN=OFF
)

vcpkg_cmake_install()
vcpkg_copy_pdbs()

vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/libuv)
vcpkg_fixup_pkgconfig()

if(VCPKG_LIBRARY_LINKAGE STREQUAL "dynamic")
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/uv.h" "defined(USING_UV_SHARED)" "1")
else()
    vcpkg_replace_string("${CURRENT_PACKAGES_DIR}/include/uv.h" "defined(USING_UV_SHARED)" "0")
endif()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share" "${CURRENT_PACKAGES_DIR}/debug/include")

file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
file(INSTALL "${SOURCE_PATH}/LICENSE" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}" RENAME copyright)
