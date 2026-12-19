include("${CMAKE_CURRENT_LIST_DIR}/_helper_init_repo.cmake")
create_dummy_repo(REMOTE_REPO)
set(ORIG_GIT "${GIT_EXECUTABLE}")
set(DEST "${CMAKE_CURRENT_BINARY_DIR}/dest_git")

rcmGitRepoGet(dummy REPO "${REMOTE_REPO}" GIT "${ORIG_GIT}" TO "${DEST}")

if(NOT "${GIT_EXECUTABLE}" STREQUAL "${ORIG_GIT}")
    message(FATAL_ERROR "GIT_EXECUTABLE was not restored properly!")
endif()
include("${CMAKE_CURRENT_LIST_DIR}/_helper_delete_repo.cmake")