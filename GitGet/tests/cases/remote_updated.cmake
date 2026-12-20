include("${CMAKE_CURRENT_LIST_DIR}/_helper_init_repo.cmake")
create_dummy_repo(REMOTE_REPO)
set(DEST "${CMAKE_CURRENT_BINARY_DIR}/dest_update")

rcmGitRepoGet(dummy1 REPO "${REMOTE_REPO}" TAG stable TO "${DEST}")
execute_process(COMMAND "${GIT_EXECUTABLE}" branch -f stable master WORKING_DIRECTORY "${REMOTE_REPO}")
rcmGitRepoGet(dummy2 REPO "${REMOTE_REPO}" TAG stable TO "${DEST}")

if(NOT "${DUMMY_VERSION}" STREQUAL "2")
    message(FATAL_ERROR "Expected updated stable (v2), got '${DUMMY_VERSION}'")
endif()
include("${CMAKE_CURRENT_LIST_DIR}/_helper_delete_repo.cmake")