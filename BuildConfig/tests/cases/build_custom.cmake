include("${CMAKE_CURRENT_LIST_DIR}/../helpers.cmake")
setupCaseProject()

add_executable(app "${SRC}/custom.c")
rcmGenerateBuildInfo(TARGETS app CUSTOM_PREFIX CP_
    CUSTOM
    A 1
    PREFIX Q_ B 2
    C "\"text\""
    D "(1 + 2)")
add_test(NAME build_custom COMMAND app)