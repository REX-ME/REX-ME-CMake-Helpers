rcmConfigureProfile(prof DEFINE FROM_PROFILE)
rcmAddTest(my_test
    SOURCES "${SRC}/main.c"
    PROFILE prof
    ARGS one two
    LABELS fast unit
    WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}")

assertProperty(my_test TYPE EXECUTABLE)
assertPropertyContains(my_test LINK_LIBRARIES prof)

get_test_property(my_test LABELS labels)
get_test_property(my_test WORKING_DIRECTORY workingDirectory)
assertEqual("${labels}" "fast;unit" "LABELS")
assertEqual("${workingDirectory}" "${CMAKE_CURRENT_BINARY_DIR}" "WORKING_DIRECTORY")