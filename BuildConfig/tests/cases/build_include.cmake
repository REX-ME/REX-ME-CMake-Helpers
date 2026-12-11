include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupCaseProject()

add_executable(app "${SRC}/include.c")
rcmGenerateBuildInfo(TARGETS app INCLUDE "<stdint.h>" stddef.h)
add_test(NAME build_include COMMAND app)