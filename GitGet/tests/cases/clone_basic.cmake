include("${CMAKE_CURRENT_LIST_DIR}/_helper_init_repo.cmake")
create_dummy_repo(REMOTE_REPO)

rcmGitRepoGet(dummy REPO "${REMOTE_REPO}")

if(NOT EXISTS "${PROJECT_SOURCE_DIR}/third-party/dummy/CMakeLists.txt")
    message(FATAL_ERROR "Repo was not cloned to default third-party directory!")
endif()
if(NOT "${DUMMY_VERSION}" STREQUAL "2")
    message(FATAL_ERROR "Expected master (v2), got '${DUMMY_VERSION}'")
endif()
include("${CMAKE_CURRENT_LIST_DIR}/_helper_delete_repo.cmake")