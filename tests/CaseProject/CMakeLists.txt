cmake_minimum_required(VERSION 3.20)
project(RcmCase LANGUAGES C)
enable_testing()

cmake_path(GET RCM_CASE PARENT_PATH _case_dir)
cmake_path(GET _case_dir PARENT_PATH _tests_dir)
set(SRC "${_tests_dir}/src")

include("${CMAKE_CURRENT_LIST_DIR}/Assert.cmake")
include("${RCM_MODULE}")
include("${RCM_CASE}")