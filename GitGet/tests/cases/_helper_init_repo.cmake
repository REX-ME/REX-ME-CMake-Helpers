find_package(Git REQUIRED)

function(create_dummy_repo OUT_REPO_DIR)
    set(REPO_DIR "${CMAKE_CURRENT_BINARY_DIR}/dummy_remote")
    file(REMOVE_RECURSE "${REPO_DIR}")
    file(MAKE_DIRECTORY "${REPO_DIR}")

    execute_process(COMMAND "${GIT_EXECUTABLE}" init -b master WORKING_DIRECTORY "${REPO_DIR}" OUTPUT_QUIET ERROR_QUIET)
    execute_process(COMMAND "${GIT_EXECUTABLE}" config user.email "test@example.com" WORKING_DIRECTORY "${REPO_DIR}")
    execute_process(COMMAND "${GIT_EXECUTABLE}" config user.name "Test" WORKING_DIRECTORY "${REPO_DIR}")

    file(WRITE "${REPO_DIR}/CMakeLists.txt" "cmake_minimum_required(VERSION 3.20)\nproject(dummy)\nset(DUMMY_VERSION 1 PARENT_SCOPE)\n")
    execute_process(COMMAND "${GIT_EXECUTABLE}" add . WORKING_DIRECTORY "${REPO_DIR}")
    execute_process(COMMAND "${GIT_EXECUTABLE}" commit -m "v1" WORKING_DIRECTORY "${REPO_DIR}" OUTPUT_QUIET)

    execute_process(COMMAND "${GIT_EXECUTABLE}" branch stable WORKING_DIRECTORY "${REPO_DIR}")
    file(WRITE "${REPO_DIR}/CMakeLists.txt" "cmake_minimum_required(VERSION 3.20)\nproject(dummy)\nset(DUMMY_VERSION 2 PARENT_SCOPE)\n")
    execute_process(COMMAND "${GIT_EXECUTABLE}" add . WORKING_DIRECTORY "${REPO_DIR}")
    execute_process(COMMAND "${GIT_EXECUTABLE}" commit -m "v2" WORKING_DIRECTORY "${REPO_DIR}" OUTPUT_QUIET)

    set(${OUT_REPO_DIR} "${REPO_DIR}" PARENT_SCOPE)
endfunction()