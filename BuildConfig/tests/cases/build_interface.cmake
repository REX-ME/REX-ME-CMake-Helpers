include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupCaseProject()

add_library(info INTERFACE)
rcmGenerateBuildInfo(TARGETS info CUSTOM ANSWER 42)

add_executable(app "${SRC}/basic.c")
target_link_libraries(app PRIVATE info)
add_test(NAME build_interface COMMAND app)