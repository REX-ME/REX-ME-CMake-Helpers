include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupCaseProject()

add_executable(first "${SRC}/basic.c")
add_executable(second "${SRC}/basic.c")
rcmGenerateBuildInfo(TARGETS first CUSTOM ANSWER 42)
rcmGenerateBuildInfo(TARGETS second CUSTOM ANSWER 42)
add_test(NAME first COMMAND first)
add_test(NAME second COMMAND second)