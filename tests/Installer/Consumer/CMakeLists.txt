cmake_minimum_required(VERSION 3.20)
project(RcmConsume LANGUAGES C)
enable_testing()

include(FetchContent)
FetchContent_Declare(rcm
    GIT_REPOSITORY https://github.com/REX-ME/REX-ME-CMake-Helpers.git
    GIT_TAG main
    SOURCE_SUBDIR rcm_no_project)
FetchContent_MakeAvailable(rcm)

include("${rcm_SOURCE_DIR}/Embed/RCM_Embed.cmake")

set(consumer "${CMAKE_CURRENT_LIST_DIR}/../Installer/Consumer")
add_executable(app "${consumer}/main.c")
rcmEmbedFiles(TARGET app FILES "${consumer}/hello.txt")
add_test(NAME app COMMAND app)