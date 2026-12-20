include("${CMAKE_CURRENT_LIST_DIR}/_helper_init_repo.cmake")
create_dummy_repo(REMOTE_REPO)
set(CUSTOM_DEST "${CMAKE_CURRENT_BINARY_DIR}/custom_dest")

rcmGitRepoGet(dummy REPO "${REMOTE_REPO}" TAG stable SHALLOW TO "${CUSTOM_DEST}")

if(NOT "${DUMMY_VERSION}" STREQUAL "1")
    message(FATAL_ERROR "Expected stable (v1), got '${DUMMY_VERSION}'")
endif()
execute_process(COMMAND "${GIT_EXECUTABLE}" rev-list --count HEAD WORKING_DIRECTORY "${CUSTOM_DEST}" OUTPUT_VARIABLE COUNT OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT "${COUNT}" STREQUAL "1")
    message(FATAL_ERROR "Expected shallow clone with 1 commit, got ${COUNT}")
endif()
include("${CMAKE_CURRENT_LIST_DIR}/_helper_delete_repo.cmake")