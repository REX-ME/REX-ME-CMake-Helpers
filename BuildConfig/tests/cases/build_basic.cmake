include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupCaseProject()

add_executable(app "${SRC}/basic.c")
rcmGenerateBuildInfo(TARGETS app CUSTOM ANSWER 42)
add_test(NAME build_basic COMMAND app)