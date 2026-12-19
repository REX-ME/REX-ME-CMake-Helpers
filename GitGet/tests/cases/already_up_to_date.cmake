include("${CMAKE_CURRENT_LIST_DIR}/_helper_init_repo.cmake")
create_dummy_repo(REMOTE_REPO)
set(DEST "${CMAKE_CURRENT_BINARY_DIR}/dest_up2date")

rcmGitRepoGet(dummy1 REPO "${REMOTE_REPO}" TO "${DEST}")
file(WRITE "${DEST}/marker.txt" "keep_me")

rcmGitRepoGet(dummy2 REPO "${REMOTE_REPO}" TO "${DEST}")

if(NOT EXISTS "${DEST}/marker.txt")
    message(FATAL_ERROR "Directory was unnecessarily re-cloned although already up to date!")
endif()

include("${CMAKE_CURRENT_LIST_DIR}/_helper_delete_repo.cmake")