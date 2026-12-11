cmake_minimum_required(VERSION 3.20)
# No native compiler needed on Linux/macOS; RCMInstaller.cmake enables C when targeting Windows.
project(RCMHelpers VERSION 1.1.0 LANGUAGES C)

include(installer/RCMInstaller.cmake)

# Every <Dir>/RCM_<Name>.cmake becomes its own installer (rcm_installer_<Name>).
# rcm_installer_All is created automatically at the end of this file.
file(GLOB RCM_MODULE_FILES CONFIGURE_DEPENDS LIST_DIRECTORIES false
    "${CMAKE_CURRENT_SOURCE_DIR}/*/RCM_*.cmake")

foreach(module_file IN LISTS RCM_MODULE_FILES)
    cmake_path(GET module_file FILENAME module_file_name)
    string(REGEX REPLACE "^RCM_(.+)\\.cmake$" "\\1" module_id "${module_file_name}")

    # Optional per-module version: set(RCM_VERSION_<Name> x.y.z) before this loop.
    set(module_version "${PROJECT_VERSION}")
    if(DEFINED RCM_VERSION_${module_id})
        set(module_version "${RCM_VERSION_${module_id}}")
    endif()

    rcmAddInstaller(${module_id}
        MODULES "${module_file}"
        VERSION "${module_version}")
endforeach()

option(RCM_BUILD_TESTING "Register the RCM module tests with CTest" ON)
if(RCM_BUILD_TESTING)
    enable_testing()
    include(tests/RCMTesting.cmake)

    file(GLOB RCM_TEST_LISTS CONFIGURE_DEPENDS LIST_DIRECTORIES false
        "${CMAKE_CURRENT_SOURCE_DIR}/*/tests/CMakeLists.txt")

    foreach(test_list IN LISTS RCM_TEST_LISTS)
        cmake_path(GET test_list PARENT_PATH test_dir)
        cmake_path(GET test_dir PARENT_PATH module_dir)
        cmake_path(GET module_dir FILENAME module_name)
        add_subdirectory("${test_dir}" "${CMAKE_CURRENT_BINARY_DIR}/tests/${module_name}")
    endforeach()
endif()