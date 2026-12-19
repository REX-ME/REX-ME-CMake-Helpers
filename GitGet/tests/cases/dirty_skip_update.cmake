include("${CMAKE_CURRENT_LIST_DIR}/_helper_init_repo.cmake")
create_dummy_repo(REMOTE_REPO)
set(DEST "${CMAKE_CURRENT_BINARY_DIR}/dest_dirty")

rcmGitRepoGet(dummy1 REPO "${REMOTE_REPO}" TAG stable TO "${DEST}")
file(WRITE "${DEST}/untracked_local.txt" "do_not_delete")
execute_process(COMMAND "${GIT_EXECUTABLE}" branch -f stable master WORKING_DIRECTORY "${REMOTE_REPO}")
rcmGitRepoGet(dummy2 REPO "${REMOTE_REPO}" TAG stable TO "${DEST}")

if(NOT EXISTS "${DEST}/untracked_local.txt")
    message(FATAL_ERROR "Dirty directory was overwritten despite uncommitted changes!")
endif()
include("${CMAKE_CURRENT_LIST_DIR}/_helper_delete_repo.cmake")