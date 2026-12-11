include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupCaseProject()

add_executable(app "${SRC}/prefix.c")
rcmGenerateBuildInfo(TARGETS app PREFIX APP_ DISABLE_RCM_PREFIX)
add_test(NAME build_prefix COMMAND app)