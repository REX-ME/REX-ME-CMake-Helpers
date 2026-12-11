include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupCaseProject()

add_executable(app "${SRC}/timestamp.c")
rcmGenerateBuildInfo(TARGETS app INCLUDE_TIMESTAMP)
add_test(NAME build_timestamp COMMAND app)