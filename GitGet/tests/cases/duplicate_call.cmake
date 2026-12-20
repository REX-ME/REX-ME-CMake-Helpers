include("${CMAKE_CURRENT_LIST_DIR}/_helper_init_repo.cmake")
create_dummy_repo(REMOTE_REPO)
set(DEST "${CMAKE_CURRENT_BINARY_DIR}/dest_dup")

rcmGitRepoGet(dummy REPO "${REMOTE_REPO}" TO "${DEST}")
rcmGitRepoGet(dummy REPO "${REMOTE_REPO}" TO "${DEST}")
include("${CMAKE_CURRENT_LIST_DIR}/_helper_delete_repo.cmake")